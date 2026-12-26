using System;
using System.Collections.Generic;
using System.Linq;
using System.Numerics;
using System.Threading.Tasks;

namespace Baecker;

/// <summary>Ein fertiges Netz mit allen Angaben je Punkt.</summary>
sealed class Mesh
{
	public Vector3[] P, N; public Vector4[] C; public byte[] X;
	public int[] I; // Umlaufsinn noch wie in Net
	public int[] Spot; // Punkt -> gemeinsamer Ort
	public int[] Key; // je Dreieck
	public readonly List<(float error, int[] index)> Lods = new();
}

sealed class Baked
{
	public string Name; public bool IsLand;
	public List<Mesh> Tiles = new();
	public List<Vector3[]> Walk = new(); // je Stück: Dreiecke der Kollision
	public Vector3[] Hull;
	public Dictionary<string, List<Place>> Spots = new();
	public Dictionary<string, Place> Points = new();
	public string Note, Tint;
}

static class Bakery
{
	static readonly ParallelOptions Cores = Contour.Cores;

	sealed class Setup { public Form F; public float Cell, Size, Reach, Edge, Thick, Crease, Floor, Attr; }

	public static Baked Bake(string name, Model m)
	{
		var f = m.Form;
		float size = f.Box.Longest, cell = m.Cell > 0 ? m.Cell : size / 110;
		var dims = new[] { f.Box.Size.X, f.Box.Size.Y, f.Box.Size.Z };
		Array.Sort(dims);
		var s = new Setup { F = f, Cell = cell, Size = size, Reach = size * 0.22f, Edge = MathF.Max(size * 0.02f, cell * 1.5f), Thick = m.Thick > 0 ? m.Thick : dims[1] * 0.5f,
			Crease = m.Crease, Floor = m.Ground ? f.Box.Min.Y - size * 0.05f : -1e9f, Attr = size * 0.035f };
		var net = Contour.Run(f, f.Box, cell);
		int raw = net.Count;
		if (raw == 0) throw new Exception("leeres Netz");
		net = Regions(net, f, cell);
		net = Coarsen(net, s, 60_000, 1e9f, size / 45);
		net = Refine(net, s, m.Tris, size * 0.03f, m.Error > 0 ? m.Error : cell * 0.08f);
		var mesh = Finish(net, s);
		Levels(mesh, null, size * 0.05f, s.Attr, f);
		var b = new Baked { Name = name, Note = $"roh {raw}, Löcher {Gaps(net, 1)}, Mehrfachkanten {Gaps(net, 3)}, Abweichung {Off(f, mesh.P, mesh.I) * 1000:0} mm, LOD {string.Join("/", mesh.Lods.Select(x => $"{x.error * 1000:0}"))} mm", Tint = m.Tint };
		if (Environment.GetEnvironmentVariable("BAECKER_SUCHE") != null) Console.WriteLine("  " + Where(net, f, mesh));
		if (m.Collide != Collide.None)
		{
			var walk = Simple(net, null, m.Collide == Collide.Hull ? 90 : Math.Min(m.Walk, m.Tris / 2), size * 0.03f, cell * 0.4f);
			if (m.Collide == Collide.Mesh) b.Walk.Add(Soup(walk, -m.Pivot));
			b.Hull = Simple(net, null, 90, size * 0.1f, 0).P.Select(p => p - m.Pivot).ToArray();
		}
		for (int i = 0; i < mesh.P.Length; i++) mesh.P[i] -= m.Pivot;
		foreach (var (k, p) in m.Points) b.Points[k] = p with { Pos = p.Pos - m.Pivot };
		b.Tiles.Add(mesh);
		return b;
	}

	public static Baked Bake(string name, Land l)
	{
		var f = l.Form & new Custom(p => // seitlich und unten abschneiden
		{
			var q = Vector3.Max(l.Bounds.Min - p, p - l.Bounds.Max);
			return MathF.Max(q.X, MathF.Max(q.Y, q.Z));
		}, l.Bounds, 1);
		var s = new Setup { F = l.Form, Cell = l.Cell, Size = l.Bounds.Longest, Reach = l.Reach, Edge = MathF.Max(0.3f, l.Cell), Thick = l.Thick, Crease = l.Crease, Floor = -1e9f, Attr = 0.12f };
		var net = Contour.Run(f, l.Bounds, l.Cell);
		int raw = net.Count;
		net = Open(net, l.Bounds, l.Cell);
		net = Regions(net, l.Form, l.Cell);
		net = Coarsen(net, s, 40_000, l.Tile, 1.6f);
		net = Refine(net, s, l.Tris, 1, l.Error);
		var mesh = Finish(net, s);
		var b = new Baked { Name = name, IsLand = true, Note = $"roh {raw}, gesamt {net.Count}" };
		foreach (var (k, p) in l.Points) b.Points[k] = p;
		Scatter(b, l, net);

		int Tile(Net n, int t)
		{
			var c = (n.P[n.T[t * 3]] + n.P[n.T[t * 3 + 1]] + n.P[n.T[t * 3 + 2]]) / 3 - l.Bounds.Min;
			return (int)(c.X / l.Tile) + 1000 * (int)(c.Z / l.Tile);
		}
		var whole = new Net { P = net.P, T = net.T };
		var groups = Enumerable.Range(0, net.Count).GroupBy(t => Tile(net, t)).OrderBy(g => g.Key).Select(g => g.ToArray()).ToArray();
		var edge = Border(net, groups);
		var tiles = new Mesh[groups.Length]; var walks = new Vector3[groups.Length][];
		Parallel.For(0, groups.Length, Cores, i =>
		{
			tiles[i] = Extract(mesh, groups[i], edge, out var locked);
			Levels(tiles[i], locked, 1.2f, s.Attr, l.Form);
			var sub = Sub(whole, groups[i], edge, out var hold, out _);
			walks[i] = Soup(Simple(sub, hold, 0, l.WalkError, l.WalkError), Vector3.Zero);
		});
		b.Tiles.AddRange(tiles); b.Walk.AddRange(walks);
		return b;
	}

	// --- Netz ---

	static Vector3 Mid(Net n, int t) => (n.P[n.T[t * 3]] + n.P[n.T[t * 3 + 1]] + n.P[n.T[t * 3 + 2]]) / 3;

	/// <summary>Entfernt die Schnittflächen an Rand und Unterseite.</summary>
	static Net Open(Net n, Box3 b, float cell)
	{
		var keep = new List<int>();
		float e = cell * 0.2f;
		for (int t = 0; t < n.Count; t++)
		{
			var c = Mid(n, t);
			if (c.X < b.Min.X + e || c.Y < b.Min.Y + e || c.Z < b.Min.Z + e || c.X > b.Max.X - e || c.Z > b.Max.Z - e) continue;
			for (int k = 0; k < 3; k++) keep.Add(n.T[t * 3 + k]);
		}
		return new Net { P = n.P, T = keep.ToArray() };
	}

	static Look See(Form f, Vector3 p, float e, float ao = 1, float curve = 0)
	{
		var n = f.Normal(p, e);
		var look = new Look(new Vector3(0.9f), Stoff.Guss);
		f.See(new Hit { P = p, N = n, World = p, Up = n, Ao = ao, Curve = curve }, ref look);
		return look;
	}

	/// <summary>Teilt Dreiecke entlang der Farbgrenzen, damit diese glatt und scharf werden, und nennt je Dreieck die Fläche.</summary>
	static Net Regions(Net n, Form f, float cell)
	{
		var key = new int[n.Count];
		if (!f.Painted) return new Net { P = n.P, T = n.T, Key = key };
		float e = cell * 0.05f;
		var at = new int[n.P.Length];
		Parallel.For(0, n.P.Length, Cores, i => at[i] = See(f, n.P[i], e).Key);
		Parallel.For(0, n.Count, Cores, t => key[t] = See(f, Mid(n, t), e).Key);
		if (key.Take(20000).Distinct().Count() > 60) Console.WriteLine("ACHTUNG: sehr viele Farbflächen. Verläufe mit look.Mix(...) malen, nicht mit new Look(...) je Stelle.");
		var near = new bool[n.P.Length];
		for (int t = 0; t < key.Length; t++)
		{
			int a = n.T[t * 3], b = n.T[t * 3 + 1], c = n.T[t * 3 + 2];
			if (at[a] != key[t] || at[b] != key[t] || at[c] != key[t]) near[a] = near[b] = near[c] = true;
		}
		static long Id(int a, int b) => a < b ? (long)a << 32 | (uint)b : (long)b << 32 | (uint)a;
		var ids = new HashSet<long>();
		for (int t = 0; t < key.Length; t++)
			for (int k = 0; k < 3; k++)
			{
				int a = n.T[t * 3 + k], b = n.T[t * 3 + (k + 1) % 3];
				if (near[a] && near[b]) ids.Add(Id(a, b));
			}
		var list = ids.ToArray();
		var cut = new Vector3?[list.Length];
		Parallel.For(0, list.Length, Cores, i =>
		{
			Vector3 a = n.P[(int)(list[i] >> 32)], b = n.P[(int)(list[i] & 0xffffffff)];
			float lo = 0.06f, hi = 0.94f;
			int ka = See(f, Vector3.Lerp(a, b, lo), e).Key;
			if (ka == See(f, Vector3.Lerp(a, b, hi), e).Key) return;
			for (int k = 0; k < 8; k++) { float m = (lo + hi) * 0.5f; if (See(f, Vector3.Lerp(a, b, m), e).Key == ka) lo = m; else hi = m; }
			var p = Vector3.Lerp(a, b, (lo + hi) * 0.5f);
			float d = f.D(p);
			cut[i] = p - f.Normal(p, e) * M.Clamp(d, -cell * 0.3f, cell * 0.3f);
		});
		var pts = new List<Vector3>(n.P);
		var where = new Dictionary<long, int>();
		for (int i = 0; i < list.Length; i++) if (cut[i] != null) { where[list[i]] = pts.Count; pts.Add(cut[i].Value); }
		var tri = new List<int>(n.T.Length); var keys = new List<int>(key.Length);
		var redo = new List<int>();
		void Put(int a, int b, int c, int k) { tri.Add(a); tri.Add(b); tri.Add(c); keys.Add(k); }
		for (int t = 0; t < key.Length; t++)
		{
			int a = n.T[t * 3], b = n.T[t * 3 + 1], c = n.T[t * 3 + 2];
			int x = -1, y = -1, z = -1;
			if (near[a] || near[b] || near[c])
			{
				if (!where.TryGetValue(Id(a, b), out x)) x = -1;
				if (!where.TryGetValue(Id(b, c), out y)) y = -1;
				if (!where.TryGetValue(Id(c, a), out z)) z = -1;
			}
			int cuts = (x >= 0 ? 1 : 0) + (y >= 0 ? 1 : 0) + (z >= 0 ? 1 : 0);
			if (cuts == 0) { Put(a, b, c, key[t]); continue; }
			int first = keys.Count;
			if (cuts == 3)
			{
				int g = pts.Count;
				pts.Add((pts[x] + pts[y] + pts[z]) / 3);
				Put(a, x, g, 0); Put(a, g, z, 0); Put(b, y, g, 0); Put(b, g, x, 0); Put(c, z, g, 0); Put(c, g, y, 0);
			}
			else
			{
				while (cuts == 2 ? y >= 0 : x < 0) { (a, b, c) = (b, c, a); (x, y, z) = (y, z, x); } // drehen, bis der Schnitt passt
				if (cuts == 2) { Put(a, x, z, 0); Put(x, b, c, 0); Put(x, c, z, 0); }
				else { Put(a, x, c, 0); Put(x, b, c, 0); }
			}
			for (int i = first; i < keys.Count; i++) redo.Add(i);
		}
		var net = new Net { P = pts.ToArray(), T = tri.ToArray(), Key = keys.ToArray() };
		Parallel.ForEach(redo, Cores, i => net.Key[i] = See(f, Mid(net, i), e).Key);
		return net;
	}

	static bool[] Border(Net n, int[][] groups)
	{
		var owner = new int[n.P.Length]; var edge = new bool[n.P.Length];
		for (int g = 0; g < groups.Length; g++)
			foreach (int t in groups[g])
				for (int k = 0; k < 3; k++)
				{
					int v = n.T[t * 3 + k];
					if (owner[v] == 0) owner[v] = g + 1; else if (owner[v] != g + 1) edge[v] = true;
				}
		return edge;
	}

	static Net Sub(Net n, int[] tris, bool[] edge, out bool[] locked, out List<int> global)
	{
		var map = new Dictionary<int, int>();
		var g = global = new List<int>();
		var t = new int[tris.Length * 3];
		for (int i = 0; i < t.Length; i++)
		{
			int v = n.T[tris[i / 3] * 3 + i % 3];
			if (!map.TryGetValue(v, out int l)) { map[v] = l = g.Count; g.Add(v); }
			t[i] = l;
		}
		locked = g.Select(v => edge != null && edge[v]).ToArray();
		return new Net { P = g.Select(v => n.P[v]).ToArray(), T = t, Key = n.Key == null ? null : tris.Select(i => n.Key[i]).ToArray() };
	}

	/// <summary>Große Netze zuerst stückweise auf allen Kernen kürzen; nur die Form zählt.</summary>
	static Net Coarsen(Net n, Setup s, int enough, float tile, float longest)
	{
		if (n.Count < enough) return n;
		if (tile > 1e8f) tile = s.Size / 3;
		int[][] groups = Enumerable.Range(0, n.Count).GroupBy(t =>
		{
			var c = Mid(n, t) / tile;
			return ((int)MathF.Floor(c.X), (int)MathF.Floor(c.Y), (int)MathF.Floor(c.Z));
		}).Select(g => g.ToArray()).ToArray();
		var edge = Border(n, groups);
		var part = new Net[groups.Length]; var ids = new int[groups.Length][];
		Parallel.For(0, groups.Length, Cores, i =>
		{
			var sub = Sub(n, groups[i], edge, out var locked, out var global);
			var d = new Decimator(sub, null, null, 0, 0, locked) { MaxLen = longest };
			d.Run(0, s.Cell * 0.06f, s.Cell * 0.06f);
			part[i] = d.Result(out var from);
			ids[i] = from.Select(v => locked[v] ? global[v] : -1).ToArray();
		});
		var pts = new List<Vector3>(); var tri = new List<int>(); var key = new List<int>();
		var shared = new Dictionary<int, int>();
		for (int i = 0; i < part.Length; i++)
		{
			var map = new int[part[i].P.Length];
			for (int v = 0; v < map.Length; v++)
			{
				int g = ids[i][v];
				if (g >= 0 && shared.TryGetValue(g, out map[v])) continue;
				map[v] = pts.Count; pts.Add(part[i].P[v]);
				if (g >= 0) shared[g] = map[v];
			}
			foreach (int v in part[i].T) tri.Add(map[v]);
			key.AddRange(part[i].Key);
		}
		return new Net { P = pts.ToArray(), T = tri.ToArray(), Key = key.ToArray() };
	}

	/// <summary>Eckenarten: ein Ort hat je angrenzender Farbfläche eine eigene.</summary>
	static int[] Wedges(Net n, out List<int> corner)
	{
		var first = new int[n.P.Length]; var next = new List<int> { 0 }; var keys = new List<int> { 0 };
		corner = new List<int>();
		var w = new int[n.T.Length];
		for (int c = 0; c < w.Length; c++)
		{
			int v = n.T[c], k = n.Key[c / 3], i = first[v];
			while (i > 0 && keys[i] != k) i = next[i];
			if (i == 0) { i = keys.Count; keys.Add(k); next.Add(first[v]); first[v] = i; corner.Add(c); }
			w[c] = i - 1;
		}
		return w;
	}

	static Look Corner(Net n, Setup s, int c, float ao, float curve)
	{
		int t = c / 3;
		Vector3 p = n.P[n.T[c]], mid = Mid(n, t);
		Look look = default;
		foreach (float f in stackalloc float[] { 0, 0.04f, 0.15f, 0.4f, 1 })
		{
			look = See(s.F, Vector3.Lerp(p, mid, f), s.Cell * 0.1f, ao, curve);
			if (look.Key == n.Key[t]) break;
		}
		return look;
	}

	static readonly Vector3[] Rays = MakeRays(20);
	static Vector3[] MakeRays(int n)
	{
		var r = new Vector3[n];
		for (int i = 0; i < n; i++)
		{
			float y = MathF.Sqrt(1 - (i + 0.5f) / n * 0.94f), q = MathF.Sqrt(1 - y * y), a = i * 2.399963f; // nach Kosinus verteilt
			r[i] = new Vector3(MathF.Cos(a) * q, y, MathF.Sin(a) * q);
		}
		return r;
	}

	/// <summary>Verdeckung, Krümmung und Dicke an einem Punkt.</summary>
	static Vector3 Shade(Setup s, Vector3 p, Vector3 n)
	{
		M.Across(n, out var a, out var b);
		float ao = 0;
		p += n * (s.Cell * 0.15f);
		foreach (var r in Rays)
		{
			var dir = a * r.X + n * r.Y + b * r.Z;
			float vis = 1;
			foreach (float k in stackalloc float[] { 0.07f, 0.2f, 0.5f, 1 })
			{
				float t = s.Reach * k;
				var q = p + dir * t;
				vis = MathF.Min(vis, M.Clamp(MathF.Min(s.F.D(q), q.Y - s.Floor) / (t * r.Y * 0.92f)) + k * 0.35f);
			}
			ao += MathF.Min(vis, 1);
		}
		ao /= Rays.Length;
		float curve = 0, e = s.Edge;
		p -= n * (s.Cell * 0.15f);
		for (int i = 0; i < 14; i++)
		{
			var d = i < 6 ? new Vector3(i == 0 ? 1 : i == 1 ? -1 : 0, i == 2 ? 1 : i == 3 ? -1 : 0, i == 4 ? 1 : i == 5 ? -1 : 0)
				: new Vector3((i & 1) * 2 - 1, (i >> 1 & 1) * 2 - 1, (i - 6 >> 2) * 2 - 1) * 0.57735f;
			curve += s.F.D(p + (a * d.X + n * d.Y + b * d.Z) * e);
		}
		curve = curve / 14 / e * 2.6f;
		float thick = s.Cell * 0.5f;
		for (int i = 0; i < 14 && thick < s.Thick; i++)
		{
			float d = s.F.D(p - n * thick);
			if (d > 0) break;
			thick += MathF.Max(-d, s.Thick * 0.04f);
		}
		return new Vector3(ao, M.Clamp(curve, -1), M.Clamp(thick / s.Thick));
	}

	static Net Refine(Net n, Setup s, int tris, float limit, float free)
	{
		var shade = new Vector3[n.P.Length];
		Parallel.For(0, n.P.Length, Cores, i => shade[i] = Shade(s, n.P[i], s.F.Normal(n.P[i], s.Cell * 0.3f)));
		var wedge = Wedges(n, out var corner);
		const int K = 5;
		var attr = new float[corner.Count * K];
		Parallel.For(0, corner.Count, Cores, i =>
		{
			var a = shade[n.T[corner[i]]];
			var l = Corner(n, s, corner[i], a.X, a.Y);
			attr[i * K] = l.Rgb.X * l.Solid; attr[i * K + 1] = l.Rgb.Y; attr[i * K + 2] = l.Rgb.Z; attr[i * K + 3] = a.X * 0.7f; attr[i * K + 4] = a.Y * 0.4f;
		});
		var d = new Decimator(n, attr, wedge, K, s.Attr, null);
		d.Run(tris, limit, free);
		return d.Result(out _);
	}

	static Vector3 Face(Net n, int t) => M.Unit(Vector3.Cross(n.P[n.T[t * 3 + 1]] - n.P[n.T[t * 3]], n.P[n.T[t * 3 + 2]] - n.P[n.T[t * 3]]));

	/// <summary>Normalen, harte Kanten, Farben und Stoffe je Punkt.</summary>
	static Mesh Finish(Net n, Setup s)
	{
		int nv = n.P.Length;
		var wedge = Wedges(n, out var corner);
		var cn = new Vector3[n.T.Length];
		var span = new float[nv]; var count = new int[nv];
		for (int c = 0; c < n.T.Length; c++) { int v = n.T[c]; span[v] += Vector3.Distance(n.P[v], n.P[n.T[c - c % 3 + (c + 1) % 3]]); count[v]++; }
		Parallel.For(0, n.T.Length, Cores, c =>
		{
			var p = n.P[n.T[c]]; var to = Mid(n, c / 3) - p;
			float l = to.Length(), step = MathF.Min(l * 0.5f, s.Cell * 1.2f);
			cn[c] = s.F.Normal(p + to * (step / MathF.Max(l, 1e-9f)), MathF.Max(MathF.Min(step * 0.4f, s.Cell * 0.35f), s.Cell * 0.03f));
			var g = Face(n, c / 3); // in engen Falten zeigt die Form-Normale vom Dreieck weg
			if (Vector3.Dot(cn[c], g) < 0.25f) cn[c] = M.Unit(g + cn[c] * 0.3f);
		});
		var smooth = new Vector3[nv]; var shade = new Vector3[nv];
		Parallel.For(0, nv, Cores, v =>
		{
			smooth[v] = s.F.Normal(n.P[v], M.Clamp(span[v] / Math.Max(count[v], 1) * 0.2f, s.Cell * 0.2f, s.Cell * 2));
			shade[v] = Shade(s, n.P[v], smooth[v]);
		});
		var looks = new Look[corner.Count];
		Parallel.For(0, corner.Count, Cores, i => { var a = shade[n.T[corner[i]]]; looks[i] = Corner(n, s, corner[i], a.X, a.Y); });

		// Ecken eines Orts nach Normalenrichtung bündeln
		float cos = MathF.Cos(M.Rad(s.Crease));
		var around = new List<int>[nv];
		for (int c = 0; c < n.T.Length; c++) (around[n.T[c]] ??= new List<int>(6)).Add(c);
		var normal = new Vector3[n.T.Length];
		Parallel.For(0, nv, Cores, v =>
		{
			if (around[v] == null) return;
			bool flat = true;
			foreach (int c in around[v]) if (Vector3.Dot(cn[c], smooth[v]) < cos) { flat = false; break; }
			if (flat) { foreach (int c in around[v]) normal[c] = smooth[v]; return; }
			var left = new List<int>(around[v]);
			while (left.Count > 0)
			{
				var sum = cn[left[0]]; var got = new List<int> { left[0] };
				left.RemoveAt(0);
				for (bool more = true; more;)
				{
					more = false;
					for (int i = left.Count - 1; i >= 0; i--)
						if (Vector3.Dot(cn[left[i]], Vector3.Normalize(sum)) > cos) { sum += cn[left[i]]; got.Add(left[i]); left.RemoveAt(i); more = true; }
				}
				foreach (int c in got) normal[c] = M.Unit(sum);
			}
		});
		for (int c = 0; c < n.T.Length; c++) if (Vector3.Dot(normal[c], Face(n, c / 3)) < 0.15f) normal[c] = cn[c];
		var m = new Mesh { I = new int[n.T.Length], Key = n.Key };
		var pts = new List<Vector3>(); var ns = new List<Vector3>(); var cs = new List<Vector4>(); var xs = new List<byte>(); var spot = new List<int>();
		var have = new Dictionary<(int, Vector3), int>();
		for (int c = 0; c < n.T.Length; c++)
		{
			if (!have.TryGetValue((wedge[c], normal[c]), out int id))
			{
				have[(wedge[c], normal[c])] = id = pts.Count;
				int v = n.T[c];
				var l = looks[wedge[c]]; var a = shade[v];
				pts.Add(n.P[v]); ns.Add(normal[c]); cs.Add(new Vector4(l.Rgb, l.Solid)); spot.Add(v);
				xs.Add((byte)l.Stoff); xs.Add(Byte(a.X)); xs.Add(Byte(a.Y * 0.5f + 0.5f)); xs.Add(Byte(a.Z));
			}
			m.I[c] = id;
		}
		m.P = pts.ToArray(); m.N = ns.ToArray(); m.C = cs.ToArray(); m.X = xs.ToArray(); m.Spot = spot.ToArray();
		return m;
		static byte Byte(float x) => (byte)(M.Clamp(x) * 255 + 0.5f);
	}

	static Mesh Extract(Mesh m, int[] tris, bool[] edge, out bool[] locked)
	{
		var map = new Dictionary<int, int>(); var use = new List<int>(); var spots = new Dictionary<int, int>(); var hold = new List<bool>();
		var o = new Mesh { I = new int[tris.Length * 3], Key = tris.Select(t => m.Key[t]).ToArray() };
		var sp = new List<int>();
		for (int i = 0; i < o.I.Length; i++)
		{
			int v = m.I[tris[i / 3] * 3 + i % 3];
			if (!map.TryGetValue(v, out int l))
			{
				map[v] = l = use.Count; use.Add(v);
				if (!spots.TryGetValue(m.Spot[v], out int q)) { spots[m.Spot[v]] = q = hold.Count; hold.Add(edge[m.Spot[v]]); }
				sp.Add(q);
			}
			o.I[i] = l;
		}
		o.P = use.Select(v => m.P[v]).ToArray(); o.N = use.Select(v => m.N[v]).ToArray(); o.C = use.Select(v => m.C[v]).ToArray();
		o.X = use.SelectMany(v => new[] { m.X[v * 4], m.X[v * 4 + 1], m.X[v * 4 + 2], m.X[v * 4 + 3] }).ToArray(); o.Spot = sp.ToArray();
		locked = hold.ToArray();
		return o;
	}

	/// <summary>LOD-Stufen: gleiche Punkte, weniger Dreiecke; Farbgrenzen und Stückränder bleiben.</summary>
	static void Levels(Mesh m, bool[] locked, float limit, float attrScale, Form f)
	{
		int ns = m.Spot.Length == 0 ? 0 : m.Spot.Max() + 1, tris = m.I.Length / 3;
		var pos = new Vector3[ns]; var at = new List<int>[ns];
		for (int v = 0; v < m.P.Length; v++) { pos[m.Spot[v]] = m.P[v]; (at[m.Spot[v]] ??= new()).Add(v); }
		var keyOf = new int[m.P.Length];
		for (int c = 0; c < m.I.Length; c++) keyOf[m.I[c]] = m.Key[c / 3];
		const int K = 6;
		var attr = new float[m.P.Length * K];
		for (int v = 0; v < m.P.Length; v++)
		{
			attr[v * K] = m.N[v].X * 0.4f; attr[v * K + 1] = m.N[v].Y * 0.4f; attr[v * K + 2] = m.N[v].Z * 0.4f;
			attr[v * K + 3] = m.C[v].X; attr[v * K + 4] = m.C[v].Y; attr[v * K + 5] = m.C[v].Z;
		}
		var d = new Decimator(new Net { P = pos, T = m.I.Select(v => m.Spot[v]).ToArray(), Key = m.Key }, attr, m.I, K, attrScale, locked) { Subset = true };
		int last = tris;
		foreach (float share in new[] { 0.45f, 0.18f, 0.06f })
		{
			d.Run(Math.Max((int)(tris * share), 24), limit, 0);
			if (d.Alive > last * 0.8f) continue;
			last = d.Alive;
			var ix = new List<int>(d.Alive * 3);
			for (int t = 0; t < tris; t++)
			{
				if (d.Dead[t]) continue;
				for (int k = 0; k < 3; k++)
				{
					int c = t * 3 + k, old = m.I[c], spot = d.T[c];
					if (m.Spot[old] == spot) { ix.Add(old); continue; }
					int best = at[spot][0]; float score = -9;
					foreach (int v in at[spot])
					{
						float x = Vector3.Dot(m.N[v], m.N[old]) + (keyOf[v] == m.Key[t] ? 4 : 0);
						if (x > score) { score = x; best = v; }
					}
					ix.Add(best);
				}
			}
			var part = ix.ToArray();
			m.Lods.Add((MathF.Max(MathF.Max(d.Worst, Off(f, m.P, part)), 1e-4f), part));
		}
	}

	/// <summary>Fehlersuche (BAECKER_SUCHE=1): Lage der Löcher und der größten Abweichungen.</summary>
	static string Where(Net n, Form f, Mesh m)
	{
		var c = new Dictionary<(int, int), int>();
		for (int i = 0; i < n.T.Length; i++) { int a = n.T[i], b = n.T[i - i % 3 + (i + 1) % 3]; var k = a < b ? (a, b) : (b, a); c[k] = c.GetValueOrDefault(k) + 1; }
		var holes = c.Where(k => k.Value == 1).Select(k => n.P[k.Key.Item1]).ToList();
		var off = Enumerable.Range(0, m.I.Length / 3).Select(t => (m.P[m.I[t * 3]] + m.P[m.I[t * 3 + 1]] + m.P[m.I[t * 3 + 2]]) / 3).OrderByDescending(p => MathF.Abs(f.D(p))).ToList();
		string S(Vector3 p) => $"({p.X:0.0} {p.Y:0.0} {p.Z:0.0})";
		return "Löcher bei " + string.Join(" ", holes.Where((_, i) => i % Math.Max(1, holes.Count / 8) == 0).Select(S)) + "  weit weg bei " + string.Join(" ", off.Where((_, i) => i % 40 == 0).Take(12).Select(p => S(p) + $"={f.D(p):0.00}"));
	}

	/// <summary>Abstand des Netzes zur Form: 98 % der Dreiecks- und Kantenmitten liegen näher.</summary>
	static float Off(Form f, Vector3[] p, int[] ix)
	{
		var e = new float[ix.Length / 3 * 2];
		Parallel.For(0, ix.Length / 3, Cores, t =>
		{
			Vector3 a = p[ix[t * 3]], b = p[ix[t * 3 + 1]], c = p[ix[t * 3 + 2]];
			float ab = Vector3.DistanceSquared(a, b), bc = Vector3.DistanceSquared(b, c), ca = Vector3.DistanceSquared(c, a);
			e[t * 2] = MathF.Abs(f.D((a + b + c) / 3));
			e[t * 2 + 1] = MathF.Abs(f.D(ab > bc && ab > ca ? (a + b) / 2 : bc > ca ? (b + c) / 2 : (c + a) / 2));
		});
		Array.Sort(e);
		return e.Length == 0 ? 0 : e[(int)((e.Length - 1) * 0.98f)];
	}

	/// <summary>Kanten mit genau einem (sides = 1: Loch) oder mehr als zwei Dreiecken (sides = 3).</summary>
	static int Gaps(Net n, int sides)
	{
		var c = new Dictionary<(int, int), int>();
		for (int i = 0; i < n.T.Length; i++) { int a = n.T[i], b = n.T[i - i % 3 + (i + 1) % 3]; var k = a < b ? (a, b) : (b, a); c[k] = c.GetValueOrDefault(k) + 1; }
		return c.Values.Count(v => sides == 1 ? v == 1 : v > 2);
	}

	static Net Simple(Net n, bool[] locked, int tris, float limit, float free)
	{
		var d = new Decimator(new Net { P = n.P, T = n.T }, null, null, 0, 0, locked);
		d.Run(tris, limit, free);
		return d.Result(out _);
	}

	static Vector3[] Soup(Net n, Vector3 by)
	{
		var o = new Vector3[n.T.Length];
		for (int t = 0; t < n.Count; t++) { o[t * 3] = n.P[n.T[t * 3]] + by; o[t * 3 + 1] = n.P[n.T[t * 3 + 2]] + by; o[t * 3 + 2] = n.P[n.T[t * 3 + 1]] + by; }
		return o;
	}

	// --- Streuen ---

	static void Scatter(Baked b, Land l, Net n)
	{
		var sum = new double[n.Count];
		double area = 0;
		for (int t = 0; t < n.Count; t++)
		{
			Vector3 a = n.P[n.T[t * 3]], x = n.P[n.T[t * 3 + 1]], y = n.P[n.T[t * 3 + 2]];
			sum[t] = area += Vector3.Cross(x - a, y - a).Length() * 0.5;
		}
		var taken = new List<(Vector3 p, float r)>();
		int salt = 0;
		foreach (var (name, row) in l.Rows) { b.Spots[name] = row; foreach (var p in row) taken.Add((p.Pos, p.Scale)); }
		foreach (var (name, s) in l.Spots)
		{
			var rng = new Rng(name.Aggregate(17, (h, c) => h * 31 + c) + salt++);
			int tries = (int)Math.Min(area / (s.Dist * s.Dist) * 5, 400_000);
			var from = new Vector3[tries];
			for (int i = 0; i < tries; i++)
			{
				int t = Array.BinarySearch(sum, rng.F() * area);
				if (t < 0) t = Math.Min(~t, n.Count - 1);
				float u = rng.F(), v = rng.F();
				if (u + v > 1) { u = 1 - u; v = 1 - v; }
				Vector3 a = n.P[n.T[t * 3]];
				from[i] = a + (n.P[n.T[t * 3 + 1]] - a) * u + (n.P[n.T[t * 3 + 2]] - a) * v;
			}
			var hits = new Hit?[tries];
			Parallel.For(0, tries, Cores, i =>
			{
				var p = from[i];
				var up = l.Form.Normal(p, 0.1f);
				p -= up * M.Clamp(l.Form.D(p), -0.3f, 0.3f);
				var h = new Hit { P = p, N = up, World = p, Up = up, Ao = 1 };
				if (s.Where == null || s.Where(h)) hits[i] = h;
			});
			var grid = new Dictionary<(int, int, int), List<Vector3>>();
			(int, int, int) Cell(Vector3 p) => ((int)MathF.Floor(p.X / s.Dist), (int)MathF.Floor(p.Y / s.Dist), (int)MathF.Floor(p.Z / s.Dist));
			var list = new List<Place>();
			foreach (var hit in hits)
			{
				if (hit == null || list.Count >= s.Most) continue;
				var h = hit.Value;
				var (cx, cy, cz) = Cell(h.P);
				bool free = true;
				for (int i = 0; i < 27 && free; i++)
					if (grid.TryGetValue((cx + i % 3 - 1, cy + i / 3 % 3 - 1, cz + i / 9 - 1), out var near))
						foreach (var q in near) if (Vector3.DistanceSquared(q, h.P) < s.Dist * s.Dist) { free = false; break; }
				if (free) foreach (var (q, r) in taken) if (Vector3.DistanceSquared(q, h.P) < r * r) { free = false; break; }
				if (!free) continue;
				if (!grid.TryGetValue((cx, cy, cz), out var cell)) grid[(cx, cy, cz)] = cell = new();
				cell.Add(h.P);
				float size = rng.F(s.Small, s.Big) * (s.Size?.Invoke(h) ?? 1);
				var dir = M.Unit(M.Mix(Vector3.UnitY, h.N, s.Align) + rng.Dir() * MathF.Tan(M.Rad(s.Tilt)) * rng.F());
				list.Add(Place.At(h.P - dir * s.Sink * size, dir, rng.F(0, 360), size));
			}
			if (s.Free > 0) foreach (var p in list) taken.Add((p.Pos, s.Free * p.Scale));
			b.Spots[name] = list;
		}
	}
}
