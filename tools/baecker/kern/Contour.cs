using System;
using System.Collections.Generic;
using System.Numerics;
using System.Threading;
using System.Threading.Tasks;

namespace Baecker;

/// <summary>Netz aus Dreiecken über gemeinsame Punkte. Umlaufsinn: Kreuzprodukt (b-a)×(c-a) zeigt nach außen.</summary>
public sealed class Net
{
	public Vector3[] P;
	public int[] T;
	public int[] Key; // je Dreieck: Farbfläche (Look.Key)
	public int Count => T.Length / 3;
}

/// <summary>Macht aus einer Abstandsfunktion ein wasserdichtes Netz: Dual Contouring mit scharfen Kanten,
/// nur in Blöcken nahe der Oberfläche, bei mehrdeutigen Zellen mit mehreren Punkten je Zelle.</summary>
static class Contour
{
	const int B = 8, B3 = B * B * B;
	public static readonly ParallelOptions Cores = new() { MaxDegreeOfParallelism = Math.Max(2, Environment.ProcessorCount - 2) };

	static readonly int[][] Loops = new int[256][]; // je Vorzeichenmuster: Kantenmasken der Teilflächen
	static readonly byte[] Part = new byte[256 * 12]; // zu welcher Teilfläche eine Kante gehört

	// Kante e: Achse a = e/4, dazu Lage (ou, ov) in den beiden anderen Achsen (a+1)%3 und (a+2)%3
	static int Corner(int a, int along, int ou, int ov) => along << a | ou << (a + 1) % 3 | ov << (a + 2) % 3;

	static Contour()
	{
		var link = new List<int>[12];
		for (int m = 1; m < 255; m++)
		{
			for (int e = 0; e < 12; e++) link[e] = new List<int>();
			for (int a = 0; a < 3; a++)
				for (int side = 0; side < 2; side++) // Seite quer zu Achse a
				{
					int u = (a + 1) % 3, v = (a + 2) % 3;
					int C(int cu, int cv) => side << a | cu << u | cv << v;
					int[] c = { C(0, 0), C(1, 0), C(1, 1), C(0, 1) };
					int EdgeId(int c1, int c2)
					{
						int x = c1 ^ c2, ax = x == 1 ? 0 : x == 2 ? 1 : 2, lo = c1 & c2;
						return ax * 4 + (lo >> (ax + 1) % 3 & 1) + 2 * (lo >> (ax + 2) % 3 & 1);
					}
					var cut = new List<int>();
					for (int i = 0; i < 4; i++) if ((m >> c[i] & 1) != (m >> c[(i + 1) % 4] & 1)) cut.Add(EdgeId(c[i], c[(i + 1) % 4]));
					if (cut.Count == 2) { link[cut[0]].Add(cut[1]); link[cut[1]].Add(cut[0]); }
					else if (cut.Count == 4) // Innenecken trennen, in beiden Nachbarzellen gleich
						for (int i = 0; i < 4; i++)
							if ((m >> c[i] & 1) == 1)
							{
								int e1 = EdgeId(c[(i + 3) % 4], c[i]), e2 = EdgeId(c[i], c[(i + 1) % 4]);
								link[e1].Add(e2); link[e2].Add(e1);
							}
				}
			var loops = new List<int>();
			int seen = 0;
			for (int e = 0; e < 12; e++)
			{
				if (link[e].Count == 0 || (seen >> e & 1) == 1) continue;
				int mask = 0;
				var todo = new Stack<int>(); todo.Push(e);
				while (todo.Count > 0)
				{
					int x = todo.Pop();
					if ((mask >> x & 1) == 1) continue;
					mask |= 1 << x;
					Part[m * 12 + x] = (byte)loops.Count;
					foreach (int y in link[x]) todo.Push(y);
				}
				seen |= mask;
				loops.Add(mask);
			}
			Loops[m] = loops.ToArray();
		}
	}

	sealed class Block
	{
		public int X, Y, Z;
		public Form F;
		public float[] V = new float[B3];
		public int[] Edge; // Nummer des Schnittpunkts + 1 je Probe und Achse
		public List<(Vector3 p, Vector3 n)> Hits;
		public int[] Cell; // erster Punkt + 1
		public byte[] Mask;
		public List<Vector3> Verts;
		public List<int> Tris;
		public int Base;
	}

	sealed class Grid
	{
		public Vector3 Org; public float C; public int NX, NY, NZ;
		public Block[] At; public sbyte[] Sign;
		public int Id(int x, int y, int z) => x + NX * (y + NY * z);
		public bool In(int x, int y, int z) => x >= 0 && y >= 0 && z >= 0 && x < NX && y < NY && z < NZ;
		public Vector3 Pos(int x, int y, int z) => Org + new Vector3(x, y, z) * C;
	}

	public static Net Run(Form form, Box3 box, float cell)
	{
		var g = new Grid { C = cell, Org = box.Min - new Vector3(1.37f, 1.41f, 1.43f) * cell };
		var n = (box.Max - g.Org) / cell + new Vector3(2.5f);
		g.NX = (int)n.X / B + 1; g.NY = (int)n.Y / B + 1; g.NZ = (int)n.Z / B + 1;
		long all = (long)g.NX * g.NY * g.NZ;
		if (all > 60_000_000) throw new Exception($"Netzweite {cell} m ist für {box.Size} viel zu fein.");
		g.At = new Block[all]; g.Sign = new sbyte[all];
		var active = new List<Block>();

		// 1. Grob nach fein: Blöcke, durch die keine Oberfläche gehen kann, fallen weg.
		const int S = 4;
		int sx = (g.NX + S - 1) / S, sy = (g.NY + S - 1) / S, sz = (g.NZ + S - 1) / S;
		Parallel.For(0, sx * sy * sz, Cores, i =>
		{
			var mine = new List<Block>();
			Probe(g, form, i % sx * S, i / sx % sy * S, i / sx / sy * S, S, mine);
			if (mine.Count > 0) lock (active) active.AddRange(mine);
		});
		for (int z = 0; z < g.NZ; z++) for (int y = 0; y < g.NY; y++) for (int x = 0; x < g.NX; x++) // Sprünge zwischen leeren Blöcken
				{
					int i = g.Id(x, y, z);
					if (g.At[i] != null) continue;
					foreach (var (dx, dy, dz) in new[] { (1, 0, 0), (0, 1, 0), (0, 0, 1) })
					{
						if (!g.In(x + dx, y + dy, z + dz)) continue;
						int j = g.Id(x + dx, y + dy, z + dz);
						if (g.At[j] == null && g.Sign[j] != g.Sign[i] && g.At[i] == null) active.Add(g.At[i] = new Block { X = x, Y = y, Z = z, F = form });
					}
				}
		var fresh = active;
		while (fresh.Count > 0) // 2. Proben; läuft die Fläche in einen leeren Block, kommt er dazu
		{
			var now = fresh;
			Parallel.ForEach(now, Cores, b =>
			{
				for (int z = 0, i = 0; z < B; z++) for (int y = 0; y < B; y++) for (int x = 0; x < B; x++, i++)
							b.V[i] = b.F.D(g.Pos(b.X * B + x, b.Y * B + y, b.Z * B + z));
			});
			fresh = new List<Block>();
			foreach (var b in now)
				for (int dz = -1; dz <= 1; dz++) for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++)
						{
							if (!g.In(b.X + dx, b.Y + dy, b.Z + dz)) continue;
							int j = g.Id(b.X + dx, b.Y + dy, b.Z + dz);
							if (g.At[j] != null) continue;
							bool neg = g.Sign[j] < 0, other = false;
							for (int z = dz > 0 ? B - 1 : 0; z < (dz < 0 ? 1 : B) && !other; z++) for (int y = dy > 0 ? B - 1 : 0; y < (dy < 0 ? 1 : B) && !other; y++)
									for (int x = dx > 0 ? B - 1 : 0; x < (dx < 0 ? 1 : B); x++) if (b.V[x + B * (y + B * z)] < 0 != neg) { other = true; break; }
							if (other) fresh.Add(g.At[j] = new Block { X = b.X + dx, Y = b.Y + dy, Z = b.Z + dz, F = form });
						}
			if (!ReferenceEquals(now, active)) active.AddRange(now);
		}
		active.Sort((a, b) => g.Id(a.X, a.Y, a.Z).CompareTo(g.Id(b.X, b.Y, b.Z)));

		Parallel.ForEach(active, Cores, b => Hits(g, b)); // 3. Schnittpunkte der Kanten
		Parallel.ForEach(active, Cores, b => Cells(g, b)); // 4. ein Punkt je Teilfläche einer Zelle
		int sum = 0;
		foreach (var b in active) { b.Base = sum; sum += b.Verts.Count; }
		Parallel.ForEach(active, Cores, b => Quads(g, b)); // 5. Vierecke
		var net = new Net { P = new Vector3[sum] };
		int tris = 0;
		foreach (var b in active) tris += b.Tris.Count;
		net.T = new int[tris];
		tris = 0;
		foreach (var b in active) { b.Verts.CopyTo(net.P, b.Base); b.Tris.CopyTo(net.T, tris); tris += b.Tris.Count; }
		return net;
	}

	static void Probe(Grid g, Form f, int x, int y, int z, int s, List<Block> to)
	{
		if (x >= g.NX || y >= g.NY || z >= g.NZ) return;
		var mid = g.Pos(x * B, y * B, z * B) + new Vector3(s * B * 0.5f * g.C);
		float r = s * B * 0.5f * 1.7321f * g.C + g.C, d = f.D(mid);
		if (MathF.Abs(d) > r * f.Lip)
		{
			for (int k = z; k < Math.Min(z + s, g.NZ); k++) for (int j = y; j < Math.Min(y + s, g.NY); j++) for (int i = x; i < Math.Min(x + s, g.NX); i++)
						g.Sign[g.Id(i, j, k)] = (sbyte)(d < 0 ? -1 : 1);
			return;
		}
		f = f.Near(mid, r);
		if (s == 1) { to.Add(g.At[g.Id(x, y, z)] = new Block { X = x, Y = y, Z = z, F = f }); return; }
		s /= 2;
		for (int i = 0; i < 8; i++) Probe(g, f, x + (i & 1) * s, y + (i >> 1 & 1) * s, z + (i >> 2) * s, s, to);
	}

	/// <summary>9×9×9 Proben: der Block und der Anfang seiner Nachbarn.</summary>
	static void Fill(Grid g, Block b, float[] s)
	{
		for (int z = 0, i = 0; z <= B; z++) for (int y = 0; y <= B; y++) for (int x = 0; x <= B; x++, i++)
				{
					int bx = x >> 3, by = y >> 3, bz = z >> 3;
					if ((bx | by | bz) == 0) { s[i] = b.V[x + B * (y + B * z)]; continue; }
					if (!g.In(b.X + bx, b.Y + by, b.Z + bz)) { s[i] = 1; continue; }
					int j = g.Id(b.X + bx, b.Y + by, b.Z + bz);
					var o = g.At[j];
					s[i] = o == null ? g.Sign[j] : o.V[(x & 7) + B * ((y & 7) + B * (z & 7))];
				}
	}

	static readonly ThreadLocal<float[]> Samples = new(() => new float[729]);
	static readonly int[] Step9 = { 1, 9, 81 };

	static void Hits(Grid g, Block b)
	{
		var s = Samples.Value;
		Fill(g, b, s);
		b.Edge = new int[B3 * 3]; b.Hits = new();
		float e = g.C * 0.05f;
		for (int z = 0; z < B; z++) for (int y = 0; y < B; y++) for (int x = 0; x < B; x++)
				{
					int i = x + 9 * (y + 9 * z);
					for (int a = 0; a < 3; a++)
					{
						float f0 = s[i], f1 = s[i + Step9[a]];
						if (f0 < 0 == f1 < 0) continue;
						var p = g.Pos(b.X * B + x, b.Y * B + y, b.Z * B + z);
						var dir = (a == 0 ? Vector3.UnitX : a == 1 ? Vector3.UnitY : Vector3.UnitZ) * g.C;
						float lo = 0, hi = 1, t = 0.5f;
						bool neg = f0 < 0;
						for (int k = 0; k < 7; k++)
						{
							t = k == 3 ? (lo + hi) * 0.5f : M.Clamp(lo + (hi - lo) * f0 / (f0 - f1), lo + (hi - lo) * 0.02f, hi - (hi - lo) * 0.02f);
							float f = b.F.D(p + dir * t);
							if (MathF.Abs(f) < g.C * 1e-4f) break;
							if (f < 0 == neg) { lo = t; f0 = f; } else { hi = t; f1 = f; }
						}
						p += dir * t;
						b.Hits.Add((p, b.F.Normal(p, e)));
						b.Edge[(x + B * (y + B * z)) * 3 + a] = b.Hits.Count;
					}
				}
	}

	static void Cells(Grid g, Block b)
	{
		var s = Samples.Value;
		Fill(g, b, s);
		b.Cell = new int[B3]; b.Mask = new byte[B3]; b.Verts = new();
		for (int z = 0, i = 0; z < B; z++) for (int y = 0; y < B; y++) for (int x = 0; x < B; x++, i++)
				{
					int o = x + 9 * (y + 9 * z), m = 0;
					for (int c = 0; c < 8; c++) if (s[o + (c & 1) + (c >> 1 & 1) * 9 + (c >> 2) * 81] < 0) m |= 1 << c;
					if (m == 0 || m == 255) continue;
					b.Mask[i] = (byte)m; b.Cell[i] = b.Verts.Count + 1;
					var low = g.Pos(b.X * B + x, b.Y * B + y, b.Z * B + z);
					foreach (int loop in Loops[m]) b.Verts.Add(Solve(g, b, x, y, z, loop, low));
				}
	}

	static Vector3 Solve(Grid g, Block b, int x, int y, int z, int loop, Vector3 low)
	{
		Span<Vector3> ps = stackalloc Vector3[12]; Span<Vector3> ns = stackalloc Vector3[12];
		int n = 0;
		var mass = Vector3.Zero; var mean = Vector3.Zero;
		for (int e = 0; e < 12; e++)
		{
			if ((loop >> e & 1) == 0) continue;
			int c = Corner(e >> 2, 0, e & 1, e >> 1 & 1);
			int cx = x + (c & 1), cy = y + (c >> 1 & 1), cz = z + (c >> 2);
			var o = (cx | cy | cz) < B ? b : g.At[g.Id(b.X + (cx >> 3), b.Y + (cy >> 3), b.Z + (cz >> 3))];
			var h = o.Hits[o.Edge[((cx & 7) + B * ((cy & 7) + B * (cz & 7))) * 3 + (e >> 2)] - 1];
			ps[n] = h.p; ns[n++] = h.n;
			mass += h.p; mean += h.n;
		}
		mass /= n;
		double xx = 0, xy = 0, xz = 0, yy = 0, yz = 0, zz = 0, rx = 0, ry = 0, rz = 0;
		for (int i = 0; i < n; i++)
		{
			var v = ns[i];
			double d = Vector3.Dot(v, ps[i] - mass);
			xx += v.X * v.X; xy += v.X * v.Y; xz += v.X * v.Z; yy += v.Y * v.Y; yz += v.Y * v.Z; zz += v.Z * v.Z;
			rx += v.X * d; ry += v.Y * d; rz += v.Z * d;
		}
		var p = mass + Eigen.Solve(xx, xy, xz, yy, yz, zz, rx, ry, rz, 0.08);
		p = Vector3.Clamp(p, low, low + new Vector3(g.C));
		float off = b.F.D(p);
		if (MathF.Abs(off) > g.C * 0.01f && mean.LengthSquared() > 0.05f) p -= Vector3.Normalize(mean) * M.Clamp(off / b.F.Lip, -g.C * 0.4f, g.C * 0.4f);
		return p;
	}

	static void Quads(Grid g, Block b)
	{
		b.Tris = new();
		Span<int> q = stackalloc int[4];
		Span<int> w = stackalloc int[3];
		for (int z = 0, i = 0; z < B; z++) for (int y = 0; y < B; y++) for (int x = 0; x < B; x++, i++)
					for (int a = 0; a < 3; a++)
					{
						if (b.Edge[i * 3 + a] == 0) continue;
						int u = (a + 1) % 3, v = (a + 2) % 3;
						bool ok = true;
						for (int k = 0; k < 4; k++)
						{
							int ou = k == 1 || k == 2 ? 1 : 0, ov = k >= 2 ? 1 : 0;
							w[0] = b.X * B + x; w[1] = b.Y * B + y; w[2] = b.Z * B + z;
							w[u] -= ou; w[v] -= ov;
							if (w[0] < 0 || w[1] < 0 || w[2] < 0) { ok = false; break; }
							var o = g.At[g.Id(w[0] >> 3, w[1] >> 3, w[2] >> 3)];
							int c = (w[0] & 7) + B * ((w[1] & 7) + B * (w[2] & 7));
							if (o == null || o.Cell[c] == 0) { ok = false; break; }
							q[k] = o.Base + o.Cell[c] - 1 + Part[o.Mask[c] * 12 + a * 4 + ou + 2 * ov];
						}
						if (!ok) continue;
						if (b.V[i] >= 0) (q[1], q[3]) = (q[3], q[1]);
						Vector3 A = At(g, q[0]), C = At(g, q[2]), D = At(g, q[1]), E = At(g, q[3]);
						if (MathF.Abs(b.F.D((A + C) * 0.5f)) <= MathF.Abs(b.F.D((D + E) * 0.5f)) * 1.0001f) { Tri(b, q[0], q[1], q[2]); Tri(b, q[0], q[2], q[3]); }
						else { Tri(b, q[1], q[2], q[3]); Tri(b, q[1], q[3], q[0]); }
					}

		Vector3 At(Grid gr, int id) => id >= b.Base && id < b.Base + b.Verts.Count ? b.Verts[id - b.Base] : Look(gr, id);
		static void Tri(Block to, int i, int j, int k) { if (i != j && j != k && i != k) { to.Tris.Add(i); to.Tris.Add(j); to.Tris.Add(k); } }
		Vector3 Look(Grid gr, int id)
		{
			for (int k = 1; k < 8; k++)
			{
				int x = b.X - (k & 1), y = b.Y - (k >> 1 & 1), z = b.Z - (k >> 2);
				if (!gr.In(x, y, z)) continue;
				var o = gr.At[gr.Id(x, y, z)];
				if (o != null && id >= o.Base && id < o.Base + o.Verts.Count) return o.Verts[id - o.Base];
			}
			return default;
		}
	}
}

static class Eigen
{
	/// <summary>Löst A x = r für symmetrisches A; Richtungen mit kleinem Eigenwert (unter cut × größter) bleiben unverändert.</summary>
	public static Vector3 Solve(double xx, double xy, double xz, double yy, double yz, double zz, double rx, double ry, double rz, double cut)
	{
		Span<double> a = stackalloc double[] { xx, xy, xz, xy, yy, yz, xz, yz, zz }; Span<double> v = stackalloc double[] { 1, 0, 0, 0, 1, 0, 0, 0, 1 };
		for (int sweep = 0; sweep < 6; sweep++)
			for (int p = 0; p < 2; p++)
				for (int q = p + 1; q < 3; q++)
				{
					double apq = a[p * 3 + q];
					if (Math.Abs(apq) < 1e-12) continue;
					double th = (a[q * 3 + q] - a[p * 3 + p]) / (2 * apq), t = Math.Sign(th) / (Math.Abs(th) + Math.Sqrt(th * th + 1));
					if (th == 0) t = 1;
					double c = 1 / Math.Sqrt(t * t + 1), s = t * c;
					for (int k = 0; k < 3; k++) { double kp = a[k * 3 + p], kq = a[k * 3 + q]; a[k * 3 + p] = c * kp - s * kq; a[k * 3 + q] = s * kp + c * kq; }
					for (int k = 0; k < 3; k++) { double pk = a[p * 3 + k], qk = a[q * 3 + k]; a[p * 3 + k] = c * pk - s * qk; a[q * 3 + k] = s * pk + c * qk; }
					for (int k = 0; k < 3; k++) { double kp = v[k * 3 + p], kq = v[k * 3 + q]; v[k * 3 + p] = c * kp - s * kq; v[k * 3 + q] = s * kp + c * kq; }
				}
		double top = Math.Max(a[0], Math.Max(a[4], a[8]));
		double x = 0, y = 0, z = 0;
		for (int i = 0; i < 3; i++)
		{
			double l = a[i * 3 + i];
			if (l < top * cut) continue;
			double k = (v[i] * rx + v[3 + i] * ry + v[6 + i] * rz) / l;
			x += v[i] * k; y += v[3 + i] * k; z += v[6 + i] * k;
		}
		return new Vector3((float)x, (float)y, (float)z);
	}
}
