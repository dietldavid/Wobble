using System;
using System.Collections.Generic;
using System.Numerics;

namespace Baecker;

/// <summary>Vereinfacht ein Netz nach Quadrik-Fehler (Garland/Heckbert, Merkmale nach Hoppe). Grenzen zwischen
/// Farbflächen und offene Ränder bleiben als Linie erhalten, Festgehaltenes bewegt sich nicht.</summary>
sealed class Decimator
{
	public Vector3[] P;
	public readonly int[] T, Key;
	public readonly bool[] Dead; // je Dreieck
	public int Alive;
	public float Worst; // größter bisher begangener Fehler in Metern
	public float MaxLen = 1e9f; // längste erlaubte Kante
	public bool Subset; // Punkte nur weglassen, nie verschieben (für LOD-Stufen)

	readonly int _k; // Merkmale je Punkt
	readonly double[] _q; // 11 je Punkt: A (6), b (3), c, Fläche
	readonly double[] _g; // 4 je Merkmal: Steigung, Versatz
	readonly int[] _head, _next, _ver, _mark;
	readonly byte[] _type; // 0 frei, 1 auf einer Grenzlinie, 2 fest
	int _stamp;

	struct Item { public float Cost; public int A, B, Va, Vb; }
	Item[] _heap = new Item[1024]; int _n;

	/// <summary>attr: k Merkmale je Eckenart; wedge nennt für jede Dreiecksecke ihre Eckenart.</summary>
	public Decimator(Net net, float[] attr, int[] wedge, int k, float attrScale, bool[] locked)
	{
		P = (Vector3[])net.P.Clone(); T = (int[])net.T.Clone(); Key = net.Key;
		int nv = P.Length, nt = T.Length / 3;
		Dead = new bool[nt]; Alive = nt; _k = attr == null ? 0 : k;
		_q = new double[nv * 11]; _g = new double[nv * 4 * _k]; _head = new int[nv]; _next = new int[nt * 3]; _ver = new int[nv]; _mark = new int[nv]; _type = new byte[nv];
		Array.Fill(_head, -1);
		for (int c = 0; c < T.Length; c++) { _next[c] = _head[T[c]]; _head[T[c]] = c; }

		Span<double> fq = stackalloc double[11]; Span<double> fg = stackalloc double[4 * Math.Max(_k, 1)];
		for (int t = 0; t < nt; t++)
		{
			int i0 = T[t * 3], i1 = T[t * 3 + 1], i2 = T[t * 3 + 2];
			Vector3 a = P[i0], e1 = P[i1] - a, e2 = P[i2] - a, n = Vector3.Cross(e1, e2);
			double area = n.Length();
			if (area < 1e-14) continue;
			n /= (float)area; area *= 0.5;
			fq.Clear(); fg.Clear();
			AddPlane(fq, n, -Vector3.Dot(n, a), area);
			fq[10] = area;
			if (_k > 0) // Merkmal als lineare Funktion über dem Dreieck
			{
				double d11 = e1.LengthSquared(), d12 = Vector3.Dot(e1, e2), d22 = e2.LengthSquared(), det = d11 * d22 - d12 * d12;
				if (det > 1e-20)
					for (int j = 0; j < _k; j++)
					{
						double s0 = attr[wedge[t * 3] * k + j] * attrScale, s1 = attr[wedge[t * 3 + 1] * k + j] * attrScale - s0, s2 = attr[wedge[t * 3 + 2] * k + j] * attrScale - s0;
						double u = (d22 * s1 - d12 * s2) / det, v = (d11 * s2 - d12 * s1) / det;
						var gr = e1 * (float)u + e2 * (float)v;
						double off = s0 - Vector3.Dot(gr, a);
						fq[0] += area * gr.X * gr.X; fq[1] += area * gr.X * gr.Y; fq[2] += area * gr.X * gr.Z; fq[3] += area * gr.Y * gr.Y; fq[4] += area * gr.Y * gr.Z; fq[5] += area * gr.Z * gr.Z;
						fq[6] += area * gr.X * off; fq[7] += area * gr.Y * off; fq[8] += area * gr.Z * off; fq[9] += area * off * off;
						fg[j * 4] = area * gr.X; fg[j * 4 + 1] = area * gr.Y; fg[j * 4 + 2] = area * gr.Z; fg[j * 4 + 3] = area * off;
					}
			}
			for (int c = 0; c < 3; c++)
			{
				int v = T[t * 3 + c];
				for (int j = 0; j < 11; j++) _q[v * 11 + j] += fq[j];
				for (int j = 0; j < 4 * _k; j++) _g[v * 4 * _k + j] += fg[j];
			}
		}

		// Grenzlinien: eigene Ebenen senkrecht zur Fläche halten sie fest
		var lines = new int[nv];
		for (int c = 0; c < T.Length; c++)
		{
			int a = T[c], b = T[c - c % 3 + (c + 1) % 3], t = c / 3, other = Across(a, b, t, out int shared);
			if (shared == 2 && (Key == null || Key[other] == Key[t])) continue;
			if (shared > 2) { _type[a] = _type[b] = 2; continue; }
			if (shared == 1) { lines[a]++; lines[b]++; } else { lines[a]++; }
			Vector3 e = P[b] - P[a], n = Vector3.Cross(P[T[t * 3 + 1]] - P[T[t * 3]], P[T[t * 3 + 2]] - P[T[t * 3]]), m = Vector3.Cross(e, n);
			float l = m.Length();
			if (l < 1e-16f) continue;
			m /= l;
			double w = e.LengthSquared() * 3;
			AddPlane(_q.AsSpan(a * 11, 11), m, -Vector3.Dot(m, P[a]), w);
			AddPlane(_q.AsSpan(b * 11, 11), m, -Vector3.Dot(m, P[a]), w);
		}
		for (int v = 0; v < nv; v++)
		{
			if (locked != null && locked[v]) _type[v] = 2;
			else if (_type[v] == 0 && lines[v] > 0) _type[v] = (byte)(lines[v] == 2 ? 1 : 2);
		}
	}

	static void AddPlane(Span<double> q, Vector3 n, double d, double w)
	{
		q[0] += w * n.X * n.X; q[1] += w * n.X * n.Y; q[2] += w * n.X * n.Z; q[3] += w * n.Y * n.Y; q[4] += w * n.Y * n.Z; q[5] += w * n.Z * n.Z;
		q[6] += w * n.X * d; q[7] += w * n.Y * d; q[8] += w * n.Z * d; q[9] += w * d * d;
	}

	/// <summary>Dreieck auf der anderen Seite der Kante a-b; shared = Zahl der Dreiecke an der Kante.</summary>
	int Across(int a, int b, int t, out int shared)
	{
		int other = -1;
		shared = 0;
		for (int c = _head[a]; c >= 0; c = _next[c])
		{
			int f = c / 3;
			if (Dead[f] || T[f * 3] != b && T[f * 3 + 1] != b && T[f * 3 + 2] != b) continue;
			shared++;
			if (f != t) other = f;
		}
		return other;
	}

	double Error(ReadOnlySpan<double> q, ReadOnlySpan<double> g, Vector3 p)
	{
		double x = p.X, y = p.Y, z = p.Z;
		double e = q[0] * x * x + q[3] * y * y + q[5] * z * z + 2 * (q[1] * x * y + q[2] * x * z + q[4] * y * z + q[6] * x + q[7] * y + q[8] * z) + q[9];
		double w = Math.Max(q[10], 1e-30);
		for (int j = 0; j < _k; j++) { double s = g[j * 4] * x + g[j * 4 + 1] * y + g[j * 4 + 2] * z + g[j * 4 + 3]; e -= s * s / w; }
		return Math.Max(e, 0) / w;
	}

	bool Rate(int a, int b, out Vector3 at, out float cost)
	{
		at = default; cost = 0;
		byte ta = _type[a], tb = _type[b];
		if (ta == 2 && tb == 2) return false;
		if (ta > 0 && tb > 0)
		{
			int t = Across(a, b, -1, out int shared); // zwei Grenzpunkte nur entlang der Grenze
			if (shared == 2 && Key != null)
			{
				int u = Across(a, b, t, out _);
				if (Key[t] == Key[u]) return false;
			}
			else if (shared == 2) return false;
		}
		Span<double> q = stackalloc double[11]; Span<double> g = stackalloc double[4 * Math.Max(_k, 1)];
		for (int j = 0; j < 11; j++) q[j] = _q[a * 11 + j] + _q[b * 11 + j];
		for (int j = 0; j < 4 * _k; j++) g[j] = _g[a * 4 * _k + j] + _g[b * 4 * _k + j];
		Vector3 pa = P[a], pb = P[b];
		float len = Vector3.DistanceSquared(pa, pb);
		double e;
		if (ta != tb && Math.Max(ta, tb) >= 1) { at = ta > tb ? pa : pb; e = Error(q, g, at); }
		else if (Subset || ta == 2)
		{
			double ea = Error(q, g, pa), eb = Error(q, g, pb);
			at = ea <= eb ? pa : pb; e = Math.Min(ea, eb);
		}
		else
		{
			var mid = (pa + pb) * 0.5f;
			double w = Math.Max(q[10], 1e-30);
			double xx = q[0], xy = q[1], xz = q[2], yy = q[3], yz = q[4], zz = q[5], bx = q[6], by = q[7], bz = q[8];
			for (int j = 0; j < _k; j++)
			{
				double gx = g[j * 4], gy = g[j * 4 + 1], gz = g[j * 4 + 2], d = g[j * 4 + 3];
				xx -= gx * gx / w; xy -= gx * gy / w; xz -= gx * gz / w; yy -= gy * gy / w; yz -= gy * gz / w; zz -= gz * gz / w;
				bx -= gx * d / w; by -= gy * d / w; bz -= gz * d / w;
			}
			// um die Kantenmitte lösen; flache Richtungen bleiben dort
			double rx = -(xx * mid.X + xy * mid.Y + xz * mid.Z + bx), ry = -(xy * mid.X + yy * mid.Y + yz * mid.Z + by), rz = -(xz * mid.X + yz * mid.Y + zz * mid.Z + bz);
			double reg = (xx + yy + zz) * 1e-3 + 1e-30;
			xx += reg; yy += reg; zz += reg;
			double c0 = yy * zz - yz * yz, c1 = xz * yz - xy * zz, c2 = xy * yz - xz * yy, det = xx * c0 + xy * c1 + xz * c2;
			at = mid;
			if (Math.Abs(det) > 1e-60)
			{
				var off = new Vector3((float)((c0 * rx + c1 * ry + c2 * rz) / det), (float)((c1 * rx + (xx * zz - xz * xz) * ry + (xy * xz - xx * yz) * rz) / det),
					(float)((c2 * rx + (xy * xz - xx * yz) * ry + (xx * yy - xy * xy) * rz) / det));
				if (off.LengthSquared() < len * 1.0f) at = mid + off;
			}
			e = Error(q, g, at);
		}
		cost = (float)(e + 1e-7 * len);
		return !float.IsNaN(cost);
	}

	void Push(int a, int b)
	{
		if (!Rate(a, b, out _, out float cost)) return;
		if (_n == _heap.Length) Array.Resize(ref _heap, _n * 2);
		var it = new Item { Cost = cost, A = a, B = b, Va = _ver[a], Vb = _ver[b] };
		int i = _n++;
		while (i > 0) { int p = (i - 1) >> 1; if (_heap[p].Cost <= cost) break; _heap[i] = _heap[p]; i = p; }
		_heap[i] = it;
	}

	Item Pop()
	{
		var top = _heap[0]; var last = _heap[--_n];
		int i = 0;
		while (true)
		{
			int c = i * 2 + 1;
			if (c >= _n) break;
			if (c + 1 < _n && _heap[c + 1].Cost < _heap[c].Cost) c++;
			if (_heap[c].Cost >= last.Cost) break;
			_heap[i] = _heap[c]; i = c;
		}
		_heap[i] = last;
		return top;
	}

	bool _ready;

	/// <summary>Kürzt, bis höchstens target Dreiecke übrig sind oder der Fehler limit überschreitet.
	/// Darunter geht es weiter, solange der Fehler unter free bleibt.</summary>
	public void Run(int target, float limit, float free)
	{
		if (!_ready)
		{
			_ready = true;
			for (int c = 0; c < T.Length; c++)
			{
				int t = c / 3, a = T[c], b = T[t * 3 + (c + 1) % 3];
				if (Dead[t]) continue;
				if (a < b || Across(a, b, t, out _) < 0) Push(a, b);
			}
		}
		float l2 = limit * limit, f2 = free * free;
		while (_n > 0)
		{
			if (Alive <= target && _heap[0].Cost > f2 || _heap[0].Cost > l2) break;
			var it = Pop();
			if (it.Va != _ver[it.A] || it.Vb != _ver[it.B]) continue;
			if (!Rate(it.A, it.B, out var at, out float cost) || !Fits(it.A, it.B, at)) continue;
			Worst = MathF.Max(Worst, MathF.Sqrt(cost));
			Merge(it.A, it.B, at);
		}
	}

	bool Fits(int a, int b, Vector3 at)
	{
		int s = ++_stamp, common = 0, shared = 0;
		float max2 = MaxLen * MaxLen;
		for (int c = _head[a]; c >= 0; c = _next[c])
		{
			int f = c / 3;
			if (Dead[f]) continue;
			for (int k = 0; k < 3; k++) _mark[T[f * 3 + k]] = s;
		}
		int s2 = ++_stamp;
		for (int c = _head[b]; c >= 0; c = _next[c])
		{
			int f = c / 3;
			if (Dead[f]) continue;
			bool both = false;
			for (int k = 0; k < 3; k++)
			{
				int v = T[f * 3 + k];
				if (v == a) both = true;
				if (v != a && v != b && _mark[v] == s) { common++; _mark[v] = s2; }
			}
			if (both) shared++;
		}
		if (common != shared) return false; // sonst entstünden doppelte Wände
		return Ring(a, b, at, max2) && Ring(b, a, at, max2);
	}

	bool Ring(int v, int skip, Vector3 at, float max2)
	{
		for (int c = _head[v]; c >= 0; c = _next[c])
		{
			int f = c / 3;
			if (Dead[f]) continue;
			int i = T[f * 3 + (c + 1) % 3], j = T[f * 3 + (c + 2) % 3];
			if (i == skip || j == skip) continue;
			Vector3 pi = P[i], pj = P[j], n0 = Vector3.Cross(pi - P[v], pj - P[v]), n1 = Vector3.Cross(pi - at, pj - at);
			float l0 = n0.Length(), l1 = n1.Length();
			if (l0 > 1e-14f && Vector3.Dot(n0, n1) < 0.35f * l0 * l1) return false;
			float a = Vector3.DistanceSquared(pi, at), b = Vector3.DistanceSquared(pj, at), e = Vector3.DistanceSquared(pi, pj), most = MathF.Max(a, MathF.Max(b, e));
			if (a > max2 || b > max2) return false;
			float old = MathF.Max(Vector3.DistanceSquared(pi, P[v]), MathF.Max(Vector3.DistanceSquared(pj, P[v]), e));
			if (l1 < most * 0.05f && l1 / most < l0 / old * 0.9f) return false; // keine neuen Splitter
		}
		return true;
	}

	void Merge(int a, int b, Vector3 at)
	{
		if (_type[b] > _type[a] || Subset && at == P[b] && _type[a] == _type[b]) (a, b) = (b, a); // der festere Punkt bleibt
		P[a] = at;
		_type[a] = Math.Max(_type[a], _type[b]);
		for (int j = 0; j < 11; j++) _q[a * 11 + j] += _q[b * 11 + j];
		for (int j = 0; j < 4 * _k; j++) _g[a * 4 * _k + j] += _g[b * 4 * _k + j];
		_ver[a]++; _ver[b] = -1 << 20;
		int last = -1;
		for (int c = _head[b]; c >= 0;)
		{
			int f = c / 3, n = _next[c];
			if (!Dead[f])
			{
				if (T[f * 3] == a || T[f * 3 + 1] == a || T[f * 3 + 2] == a) { Dead[f] = true; Alive--; }
				else { T[c] = a; _next[c] = last; last = c; }
			}
			c = n;
		}
		int keep = last; // lebende Ecken von a anhängen
		for (int c = _head[a]; c >= 0;)
		{
			int n = _next[c];
			if (!Dead[c / 3]) { _next[c] = keep; keep = c; }
			c = n;
		}
		_head[a] = keep; _head[b] = -1;
		int s = ++_stamp;
		for (int c = keep; c >= 0; c = _next[c])
			for (int k = 1; k < 3; k++)
			{
				int v = T[c / 3 * 3 + (c + k) % 3];
				if (_mark[v] == s) continue;
				_mark[v] = s;
				Push(a, v);
			}
	}

	/// <summary>Verbliebenes Netz, unbenutzte Punkte entfernt. from: neuer Punkt -> alter Punkt.</summary>
	public Net Result(out int[] from)
	{
		var map = new int[P.Length];
		var pts = new List<Vector3>(); var src = new List<int>();
		var t = new int[Alive * 3]; var key = Key == null ? null : new int[Alive];
		int n = 0;
		for (int f = 0; f < Dead.Length; f++)
		{
			if (Dead[f]) continue;
			if (key != null) key[n] = Key[f];
			for (int k = 0; k < 3; k++)
			{
				int v = T[f * 3 + k];
				if (map[v] == 0) { pts.Add(P[v]); src.Add(v); map[v] = pts.Count; }
				t[n * 3 + k] = map[v] - 1;
			}
			n++;
		}
		from = src.ToArray();
		return new Net { P = pts.ToArray(), T = t, Key = key };
	}
}
