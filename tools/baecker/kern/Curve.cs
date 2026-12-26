using System;
using System.Collections.Generic;
using System.Numerics;

namespace Baecker;

/// <summary>Raumkurve mit mitlaufenden Achsen: Grundlage für Schläuche, Bänder, Streifen und Wege.</summary>
public sealed class Curve
{
	public readonly Vector3[] P, T, U, W; // Punkte, Laufrichtung, zwei Querachsen (U zeigt am Anfang möglichst nach oben)
	public readonly float[] S; // Weglänge bis zum Punkt
	public readonly bool Closed;
	public float Length => S[^1];

	// Bündel von je 8 Stücken mit Hüllkugel, für schnelles Suchen
	internal readonly Vector3[] Ball; internal readonly float[] BallR;

	public struct Near
	{
		public float T; // 0..1 entlang der Kurve
		public float S; // Meter entlang der Kurve
		public float Dist; // Abstand zur Mittellinie
		public float Angle; // Winkel um die Kurve, 0 = Richtung U
		public float X, Y; // Lage quer: X entlang U, Y entlang W
		public Vector3 At; // nächster Punkt der Mittellinie
	}

	Curve(Vector3[] p, bool closed)
	{
		P = p; Closed = closed;
		int n = p.Length;
		T = new Vector3[n]; U = new Vector3[n]; W = new Vector3[n]; S = new float[n];
		for (int i = 0; i < n; i++)
		{
			var a = i > 0 ? p[i - 1] : closed ? p[n - 2] : p[0];
			var b = i < n - 1 ? p[i + 1] : closed ? p[1] : p[n - 1];
			T[i] = M.Unit(b - a);
			if (i > 0) S[i] = S[i - 1] + Vector3.Distance(p[i], p[i - 1]);
		}
		var up = MathF.Abs(T[0].Y) < 0.95f ? Vector3.UnitY : Vector3.UnitX;
		for (int i = 0; i < n; i++)
		{
			up = M.Unit(up - T[i] * Vector3.Dot(up, T[i]));
			U[i] = up;
			W[i] = Vector3.Cross(T[i], up);
		}
		if (closed) // Achsen am Schluss wieder auf den Anfang drehen
		{
			float off = MathF.Atan2(Vector3.Dot(U[0], W[n - 1]), Vector3.Dot(U[0], U[n - 1]));
			for (int i = 0; i < n; i++)
			{
				var (s, c) = MathF.SinCos(off * S[i] / S[n - 1]);
				var u = U[i] * c + W[i] * s;
				W[i] = W[i] * c - U[i] * s;
				U[i] = u;
			}
		}
		int m = (n - 1 + 7) / 8;
		Ball = new Vector3[m]; BallR = new float[m];
		for (int j = 0; j < m; j++)
		{
			var box = Box3.Nothing;
			for (int i = j * 8; i <= Math.Min(j * 8 + 8, n - 1); i++) box = box.With(p[i]);
			Ball[j] = box.Mid;
			for (int i = j * 8; i <= Math.Min(j * 8 + 8, n - 1); i++) BallR[j] = MathF.Max(BallR[j], Vector3.Distance(p[i], box.Mid));
		}
	}

	/// <summary>Weiche Kurve durch die Punkte.</summary>
	public static Curve Through(params Vector3[] pts) => new(Spline(pts, false, 10), false);
	/// <summary>Weiche geschlossene Kurve.</summary>
	public static Curve Loop(params Vector3[] pts) => new(Spline(pts, true, 10), true);
	/// <summary>Gerade Stücke von Punkt zu Punkt.</summary>
	public static Curve Line(params Vector3[] pts)
	{
		if (pts.Length == 2)
		{
			var fine = new Vector3[9];
			for (int i = 0; i < 9; i++) fine[i] = Vector3.Lerp(pts[0], pts[1], i / 8f);
			pts = fine;
		}
		return new Curve(pts, false);
	}
	/// <summary>Kurve aus einer Funktion von t = 0..1.</summary>
	public static Curve Of(int n, Func<float, Vector3> f, bool closed = false)
	{
		var p = new Vector3[n + 1];
		for (int i = 0; i <= n; i++) p[i] = f((float)i / n);
		if (closed) p[n] = p[0];
		return new Curve(p, closed);
	}
	/// <summary>Kreis um die Y-Achse.</summary>
	public static Curve Circle(float r, int n = 48) => Of(n, t => new Vector3(MathF.Cos(t * M.Tau) * r, 0, MathF.Sin(t * M.Tau) * r), true);
	/// <summary>Schraube um die Y-Achse, Radius von r0 (unten) nach r1 (oben).</summary>
	public static Curve Helix(float r0, float r1, float h, float turns, int perTurn = 28) => Of(Math.Max(8, (int)(perTurn * turns)), t =>
	{
		float a = t * turns * M.Tau, r = M.Mix(r0, r1, t);
		return new Vector3(MathF.Cos(a) * r, h * t, MathF.Sin(a) * r);
	});

	internal static Vector3[] Spline(Vector3[] c, bool closed, int per)
	{
		int n = c.Length, spans = closed ? n : n - 1;
		var list = new List<Vector3>();
		for (int i = 0; i < spans; i++)
		{
			var a = c[closed ? (i - 1 + n) % n : Math.Max(i - 1, 0)]; var b = c[i]; var d = c[(i + 1) % n]; var e = c[closed ? (i + 2) % n : Math.Min(i + 2, n - 1)];
			for (int j = 0; j < per; j++)
			{
				float t = (float)j / per, t2 = t * t, t3 = t2 * t;
				list.Add(0.5f * (2 * b + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t2 + (3 * b - a - 3 * d + e) * t3));
			}
		}
		list.Add(closed ? c[0] : c[^1]);
		return list.ToArray();
	}

	public Vector3 At(float t)
	{
		float s = M.Clamp(t) * Length;
		int i = Array.BinarySearch(S, s);
		if (i < 0) i = ~i;
		i = Math.Clamp(i, 1, P.Length - 1);
		float l = S[i] - S[i - 1];
		return Vector3.Lerp(P[i - 1], P[i], l > 0 ? (s - S[i - 1]) / l : 0);
	}

	/// <summary>Laufrichtung bei t.</summary>
	public Vector3 Dir(float t) => M.Unit(At(MathF.Min(t + 0.01f, 1)) - At(MathF.Max(t - 0.01f, 0)));

	/// <summary>Nächste Stelle der Kurve.</summary>
	public Near Find(Vector3 p)
	{
		float best = 1e18f, bh = 0;
		int bi = 0;
		for (int j = 0; j < Ball.Length; j++)
		{
			float far = Vector3.Distance(p, Ball[j]) - BallR[j];
			if (far > 0 && far * far > best) continue;
			for (int i = j * 8, end = Math.Min(j * 8 + 8, P.Length - 1); i < end; i++)
			{
				var ab = P[i + 1] - P[i]; var q = p - P[i];
				float h = M.Clamp(Vector3.Dot(q, ab) / MathF.Max(ab.LengthSquared(), 1e-12f));
				float d = (q - ab * h).LengthSquared();
				if (d < best) { best = d; bi = i; bh = h; }
			}
		}
		var at = Vector3.Lerp(P[bi], P[bi + 1], bh);
		var v = p - at;
		float x = Vector3.Dot(v, Vector3.Lerp(U[bi], U[bi + 1], bh)), y = Vector3.Dot(v, Vector3.Lerp(W[bi], W[bi + 1], bh)), s = M.Mix(S[bi], S[bi + 1], bh);
		return new Near { T = s / Length, S = s, Dist = MathF.Sqrt(best), Angle = MathF.Atan2(y, x), X = x, Y = y, At = at };
	}
}

/// <summary>Schlauch um eine Kurve mit Radiusverlauf und wahlweise Rippen (Spritztülle).</summary>
sealed class TubeForm : Form
{
	readonly Curve _c; readonly float[] _r; readonly int _lobes; readonly float _depth, _twist, _rMax; readonly int[] _seg;

	public TubeForm(Curve c, Func<float, float> radius, int lobes, float depth, float twist)
	{
		_c = c; _lobes = lobes; _depth = lobes > 0 ? depth : 0; _twist = twist;
		_r = new float[c.P.Length];
		Box = Box3.Nothing;
		for (int i = 0; i < _r.Length; i++)
		{
			_r[i] = MathF.Max(radius(c.S[i] / c.Length), 1e-4f);
			_rMax = MathF.Max(_rMax, _r[i]);
			Box = Box.With(new Box3(c.P[i], c.P[i]).Grow(_r[i]));
		}
		float slope = 0;
		for (int i = 1; i < _r.Length; i++) slope = MathF.Max(slope, MathF.Abs(_r[i] - _r[i - 1]) / MathF.Max(c.S[i] - c.S[i - 1], 1e-5f));
		float rib = _depth * lobes * 0.5f;
		Lip = MathF.Sqrt(1 + MathF.Min(slope, 2) * MathF.Min(slope, 2) + rib * rib);
	}

	TubeForm(TubeForm o, int[] seg) { _c = o._c; _r = o._r; _lobes = o._lobes; _depth = o._depth; _twist = o._twist; _rMax = o._rMax; _seg = seg; Box = o.Box; Lip = o.Lip; }

	float Seg(int i, Vector3 p, float best)
	{
		var a = _c.P[i];
		var ab = _c.P[i + 1] - a; var q = p - a;
		float h = M.Clamp(Vector3.Dot(q, ab) / MathF.Max(ab.LengthSquared(), 1e-12f));
		q -= ab * h;
		float r = M.Mix(_r[i], _r[i + 1], h), len = q.Length(), d = len - r;
		if (_depth <= 0 || d >= best) return d;
		float ang = MathF.Atan2(Vector3.Dot(q, Vector3.Lerp(_c.W[i], _c.W[i + 1], h)), Vector3.Dot(q, Vector3.Lerp(_c.U[i], _c.U[i + 1], h)));
		float w = MathF.Cos((ang * _lobes + _twist * M.Mix(_c.S[i], _c.S[i + 1], h)) * 0.5f);
		return d + r * _depth * (1 - MathF.Sqrt(w * w + 0.012f)); // runde Rippen, enge Täler
	}

	public override float D(Vector3 p)
	{
		float best = 1e9f;
		if (_seg != null)
		{
			foreach (int i in _seg) best = MathF.Min(best, Seg(i, p, best));
			return best;
		}
		for (int j = 0; j < _c.Ball.Length; j++)
		{
			if (Vector3.Distance(p, _c.Ball[j]) - _c.BallR[j] - _rMax >= best) continue;
			for (int i = j * 8, end = Math.Min(j * 8 + 8, _c.P.Length - 1); i < end; i++) best = MathF.Min(best, Seg(i, p, best));
		}
		return best;
	}

	public override Form Near(Vector3 c, float r)
	{
		float top = D(c) + Lip * r;
		var keep = new List<int>();
		int count = _seg?.Length ?? _c.P.Length - 1;
		for (int k = 0; k < count; k++)
		{
			int i = _seg != null ? _seg[k] : k;
			var ab = _c.P[i + 1] - _c.P[i]; var q = c - _c.P[i];
			float h = M.Clamp(Vector3.Dot(q, ab) / MathF.Max(ab.LengthSquared(), 1e-12f));
			if ((q - ab * h).Length() - MathF.Max(_r[i], _r[i + 1]) - r <= top + 1e-5f) keep.Add(i);
		}
		return keep.Count == 0 || keep.Count == count ? this : new TubeForm(this, keep.ToArray());
	}
}

/// <summary>Umriss, der eine Kurve entlanggezogen wird; gerade Enden.</summary>
sealed class SweptForm : Form
{
	readonly Curve _c; readonly Shape2 _s; readonly float _twist; readonly Func<float, float> _size;
	public SweptForm(Curve c, Shape2 s, float twist, Func<float, float> size)
	{
		_c = c; _s = s; _twist = twist; _size = size;
		float r = MathF.Max(s.Min.Length(), s.Max.Length()), most = 0;
		for (int i = 0; i <= 20; i++) most = MathF.Max(most, size?.Invoke(i / 20f) ?? 1);
		Box = Box3.Nothing;
		foreach (var p in c.P) Box = Box.With(p);
		Box = Box.Grow(r * most);
		Lip = 1.25f + r * MathF.Abs(twist);
	}
	public override float D(Vector3 p)
	{
		var q = _c.Find(p);
		float k = _size?.Invoke(q.T) ?? 1;
		var v = new Vector2(q.X, q.Y);
		if (_twist != 0)
		{
			var (s, c) = MathF.SinCos(-_twist * q.S);
			v = new Vector2(v.X * c - v.Y * s, v.X * s + v.Y * c);
		}
		float d = _s.D(v / k) * k;
		if (_c.Closed) return d;
		float over = q.T <= 0 ? Vector3.Dot(_c.P[0] - p, _c.T[0]) : q.T >= 0.99999f ? Vector3.Dot(p - _c.P[^1], _c.T[^1]) : -MathF.Min(q.S, _c.Length - q.S);
		return MathF.Min(MathF.Max(d, over), 0) + new Vector2(MathF.Max(d, 0), MathF.Max(over, 0)).Length();
	}
}
