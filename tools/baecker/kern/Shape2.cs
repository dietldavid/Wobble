using System;
using System.Collections.Generic;
using System.Numerics;
using System.Runtime.Intrinsics;

namespace Baecker;

/// <summary>Flacher Umriss (x, y) zum Ausziehen, Drehen und Entlangziehen.</summary>
public abstract class Shape2
{
	public Vector2 Min, Max;
	public abstract float D(Vector2 p);

	public static Shape2 operator |(Shape2 a, Shape2 b) => new Mixed(a, b, 0, 0);
	public static Shape2 operator -(Shape2 a, Shape2 b) => new Mixed(a, b, 1, 0);
	public static Shape2 operator &(Shape2 a, Shape2 b) => new Mixed(a, b, 2, 0);
	public Shape2 Add(Shape2 b, float k) => new Mixed(this, b, 0, k);
	public Shape2 Cut(Shape2 b, float k) => new Mixed(this, b, 1, k);

	/// <summary>Rundum r breiter; rundet Außenecken.</summary>
	public Shape2 Grow(float r) => new Free(p => D(p) - r, Min - new Vector2(r), Max + new Vector2(r));
	/// <summary>Nur die Randlinie, Breite t nach innen.</summary>
	public Shape2 Rim(float t) => new Free(p => MathF.Abs(D(p) + t * 0.5f) - t * 0.5f, Min, Max);
	public Shape2 Move(float x, float y) { var v = new Vector2(x, y); return new Free(p => D(p - v), Min + v, Max + v); }
	public Shape2 Scale(float s) => new Free(p => D(p / s) * s, Min * s, Max * s);
	public Shape2 Turn(float degrees)
	{
		var (s, c) = MathF.SinCos(M.Rad(-degrees));
		float r = MathF.Max(Min.Length(), Max.Length());
		return new Free(p => D(new Vector2(p.X * c - p.Y * s, p.X * s + p.Y * c)), new Vector2(-r), new Vector2(r));
	}
	public Shape2 MirrorX() => new Free(p => D(new Vector2(MathF.Abs(p.X), p.Y)), new Vector2(-Max.X, Min.Y), Max);

	sealed class Mixed : Shape2
	{
		readonly Shape2 _a, _b; readonly int _op; readonly float _k;
		public Mixed(Shape2 a, Shape2 b, int op, float k)
		{
			_a = a; _b = b; _op = op; _k = k;
			Min = op == 0 ? Vector2.Min(a.Min, b.Min) : a.Min; Max = op == 0 ? Vector2.Max(a.Max, b.Max) : a.Max;
		}
		public override float D(Vector2 p) => _op == 0 ? M.SMin(_a.D(p), _b.D(p), _k) : _op == 1 ? M.SMax(_a.D(p), -_b.D(p), _k) : M.SMax(_a.D(p), _b.D(p), _k);
	}
}

/// <summary>Umriss aus einer eigenen Abstandsfunktion.</summary>
public sealed class Free : Shape2
{
	readonly Func<Vector2, float> _f;
	public Free(Func<Vector2, float> f, Vector2 min, Vector2 max) { _f = f; Min = min; Max = max; }
	public override float D(Vector2 p) => _f(p);
}

/// <summary>Vieleck, 8 Kanten auf einmal gerechnet.</summary>
sealed class Poly : Shape2
{
	readonly Vector256<float>[] _ax, _ay, _ex, _ey, _inv, _by;

	public Poly(IList<Vector2> v)
	{
		int n = v.Count, m = (n + 7) / 8;
		_ax = new Vector256<float>[m]; _ay = new Vector256<float>[m]; _ex = new Vector256<float>[m]; _ey = new Vector256<float>[m]; _inv = new Vector256<float>[m]; _by = new Vector256<float>[m];
		Min = new Vector2(1e9f); Max = new Vector2(-1e9f);
		foreach (var p in v) { Min = Vector2.Min(Min, p); Max = Vector2.Max(Max, p); }
		Span<float> ax = stackalloc float[8], ay = stackalloc float[8], ex = stackalloc float[8], ey = stackalloc float[8], inv = stackalloc float[8], by = stackalloc float[8];
		for (int j = 0; j < m; j++)
		{
			for (int k = 0; k < 8; k++)
			{
				int i = j * 8 + k;
				var a = i < n ? v[i] : new Vector2(1e6f); var b = i < n ? v[(i + 1) % n] : new Vector2(1e6f);
				ax[k] = a.X; ay[k] = a.Y; ex[k] = b.X - a.X; ey[k] = b.Y - a.Y; by[k] = b.Y;
				inv[k] = 1 / MathF.Max(Vector2.DistanceSquared(a, b), 1e-16f);
			}
			_ax[j] = Vector256.Create<float>(ax); _ay[j] = Vector256.Create<float>(ay); _ex[j] = Vector256.Create<float>(ex); _ey[j] = Vector256.Create<float>(ey);
			_inv[j] = Vector256.Create<float>(inv); _by[j] = Vector256.Create<float>(by);
		}
	}

	public override float D(Vector2 p)
	{
		var px = Vector256.Create(p.X); var py = Vector256.Create(p.Y);
		var best = Vector256.Create(1e18f);
		var flip = Vector256<float>.Zero;
		for (int j = 0; j < _ax.Length; j++)
		{
			var wx = px - _ax[j]; var wy = py - _ay[j]; var ex = _ex[j]; var ey = _ey[j];
			var t = Vector256.Min(Vector256.Max((wx * ex + wy * ey) * _inv[j], Vector256<float>.Zero), Vector256<float>.One);
			var dx = wx - ex * t; var dy = wy - ey * t;
			best = Vector256.Min(best, dx * dx + dy * dy);
			var c1 = Vector256.GreaterThanOrEqual(py, _ay[j]); var c2 = Vector256.LessThan(py, _by[j]); var c3 = Vector256.GreaterThan(ex * wy, ey * wx);
			flip ^= (c1 & c2 & c3) | ~(c1 | c2 | c3);
		}
		float d = 1e18f;
		for (int k = 0; k < 8; k++) d = MathF.Min(d, best.GetElement(k));
		d = MathF.Sqrt(d);
		return (BitOperations.PopCount(flip.ExtractMostSignificantBits()) & 1) == 1 ? -d : d;
	}
}

sealed class LatheForm : Form
{
	readonly Shape2 _s;
	public LatheForm(Shape2 s)
	{
		_s = s;
		float r = MathF.Max(MathF.Abs(s.Min.X), MathF.Abs(s.Max.X));
		Box = new Box3(new Vector3(-r, s.Min.Y, -r), new Vector3(r, s.Max.Y, r));
	}
	public override float D(Vector3 p) => _s.D(new Vector2(MathF.Sqrt(p.X * p.X + p.Z * p.Z), p.Y));
}

/// <summary>Umriss in der XZ-Ebene (x, y des Umrisses = x, z), Höhe entlang Y, mittig.</summary>
sealed class ExtrudeForm : Form
{
	readonly Shape2 _s; readonly float _h, _r;
	public ExtrudeForm(Shape2 s, float h, float round)
	{
		_s = s; _r = MathF.Min(round, h * 0.4999f); _h = h * 0.5f - _r;
		Box = new Box3(new Vector3(s.Min.X, -h * 0.5f, s.Min.Y), new Vector3(s.Max.X, h * 0.5f, s.Max.Y));
	}
	public override float D(Vector3 p)
	{
		float a = _s.D(new Vector2(p.X, p.Z)) + _r, b = MathF.Abs(p.Y) - _h;
		return MathF.Min(MathF.Max(a, b), 0) + new Vector2(MathF.Max(a, 0), MathF.Max(b, 0)).Length() - _r;
	}
}
