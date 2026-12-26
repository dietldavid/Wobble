using System.Runtime.CompilerServices;

namespace Klang;

/// Filter zweiter Ordnung (Formeln nach R. Bristow-Johnson).
public struct Biquad
{
	double _b0, _b1, _b2, _a1, _a2, _z1, _z2;

	Biquad(double b0, double b1, double b2, double a0, double a1, double a2)
	{
		_b0 = b0 / a0; _b1 = b1 / a0; _b2 = b2 / a0; _a1 = a1 / a0; _a2 = a2 / a0;
		_z1 = _z2 = 0;
	}

	static (double c, double s) W(double f)
	{
		var w = TAU * Clamp(f, 1, SR * 0.49) / SR;
		return (Math.Cos(w), Math.Sin(w));
	}

	public static Biquad Low(double f, double q = 0.7071)
	{
		var (c, s) = W(f); var a = s / (2 * q);
		return new((1 - c) / 2, 1 - c, (1 - c) / 2, 1 + a, -2 * c, 1 - a);
	}
	public static Biquad High(double f, double q = 0.7071)
	{
		var (c, s) = W(f); var a = s / (2 * q);
		return new((1 + c) / 2, -(1 + c), (1 + c) / 2, 1 + a, -2 * c, 1 - a);
	}
	/// Bandpass mit Spitze 1.
	public static Biquad Band(double f, double q)
	{
		var (c, s) = W(f); var a = s / (2 * q);
		return new(a, 0, -a, 1 + a, -2 * c, 1 - a);
	}
	public static Biquad Notch(double f, double q)
	{
		var (c, s) = W(f); var a = s / (2 * q);
		return new(1, -2 * c, 1, 1 + a, -2 * c, 1 - a);
	}
	public static Biquad All(double f, double q)
	{
		var (c, s) = W(f); var a = s / (2 * q);
		return new(1 - a, -2 * c, 1 + a, 1 + a, -2 * c, 1 - a);
	}
	public static Biquad Peak(double f, double q, double db)
	{
		var (c, s) = W(f); var a = s / (2 * q); var g = Math.Pow(10, db / 40);
		return new(1 + a * g, -2 * c, 1 - a * g, 1 + a / g, -2 * c, 1 - a / g);
	}
	public static Biquad LowShelf(double f, double db, double slope = 0.7)
	{
		var (c, s) = W(f); var g = Math.Pow(10, db / 40);
		var a = s / 2 * Math.Sqrt((g + 1 / g) * (1 / slope - 1) + 2); var r = 2 * Math.Sqrt(g) * a;
		return new(g * (g + 1 - (g - 1) * c + r), 2 * g * (g - 1 - (g + 1) * c), g * (g + 1 - (g - 1) * c - r),
			g + 1 + (g - 1) * c + r, -2 * (g - 1 + (g + 1) * c), g + 1 + (g - 1) * c - r);
	}
	public static Biquad HighShelf(double f, double db, double slope = 0.7)
	{
		var (c, s) = W(f); var g = Math.Pow(10, db / 40);
		var a = s / 2 * Math.Sqrt((g + 1 / g) * (1 / slope - 1) + 2); var r = 2 * Math.Sqrt(g) * a;
		return new(g * (g + 1 + (g - 1) * c + r), -2 * g * (g - 1 + (g + 1) * c), g * (g + 1 + (g - 1) * c - r),
			g + 1 - (g - 1) * c + r, 2 * (g - 1 - (g + 1) * c), g + 1 - (g - 1) * c - r);
	}

	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	public double Run(double x)
	{
		var y = _b0 * x + _z1;
		_z1 = _b1 * x - _a1 * y + _z2;
		_z2 = _b2 * x - _a2 * y;
		return y;
	}

	public void Run(float[] x)
	{
		for (var i = 0; i < x.Length; i++) x[i] = (float)Run(x[i]);
	}
}

/// Regelbares Filter, dessen Grenzfrequenz sich während des Tons ändern darf.
public struct Svf
{
	double _g, _k, _a1, _a2, _a3, _s1, _s2;
	public double Lo, Bp, Hi;

	public void Set(double f, double q)
	{
		_g = Math.Tan(Math.PI * Clamp(f, 5, SR * 0.47) / SR);
		_k = 1 / q;
		_a1 = 1 / (1 + _g * (_g + _k));
		_a2 = _g * _a1;
		_a3 = _g * _a2;
	}

	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	public void Run(double x)
	{
		var v3 = x - _s2;
		var v1 = _a1 * _s1 + _a2 * v3;
		var v2 = _s2 + _a2 * _s1 + _a3 * v3;
		_s1 = 2 * v1 - _s1;
		_s2 = 2 * v2 - _s2;
		Lo = v2;
		Bp = v1 * _k; // Spitze 1
		Hi = x - _k * v1 - v2;
	}
}

/// Einfacher Tiefpass erster Ordnung.
public struct OnePole
{
	double _a, _y;
	public OnePole(double f) { _a = 1 - Math.Exp(-TAU * f / SR); _y = 0; }
	public void Set(double f) => _a = 1 - Math.Exp(-TAU * f / SR);
	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	public double Low(double x) => _y += (x - _y) * _a;
	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	public double High(double x) => x - Low(x);
	public double Y { readonly get => _y; set => _y = value; }
}

/// Rauschen, weiß oder rosa.
public sealed class Noise
{
	readonly Rng _r;
	double _b0, _b1, _b2, _b3, _b4, _b5, _b6;
	public Noise(Rng r) => _r = r.Fork();
	public double White() => _r.Bi();
	public double Pink()
	{
		var w = _r.Bi();
		_b0 = 0.99886 * _b0 + w * 0.0555179;
		_b1 = 0.99332 * _b1 + w * 0.0750759;
		_b2 = 0.96900 * _b2 + w * 0.1538520;
		_b3 = 0.86650 * _b3 + w * 0.3104856;
		_b4 = 0.55000 * _b4 + w * 0.5329522;
		_b5 = -0.7616 * _b5 - w * 0.0168980;
		var p = _b0 + _b1 + _b2 + _b3 + _b4 + _b5 + _b6 + w * 0.5362;
		_b6 = w * 0.115926;
		return p * 0.17;
	}
}

/// Verzögerungsleitung mit krummen Längen (kubisch gelesen).
public sealed class DelayLine
{
	readonly float[] _d;
	readonly int _mask;
	int _w;
	public DelayLine(int max)
	{
		var n = 1;
		while (n < max + 8) n <<= 1;
		_d = new float[n];
		_mask = n - 1;
	}
	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	public void Push(double x) { _d[_w & _mask] = (float)x; _w++; }
	/// Wert von vor n Abtastwerten; 1 = der zuletzt geschriebene.
	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	public double Tap(int n) => _d[(_w - n) & _mask];
	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	public double Read(double n)
	{
		var i = (int)n;
		var f = n - i;
		double ym = _d[(_w - i + 1) & _mask], y0 = _d[(_w - i) & _mask], y1 = _d[(_w - i - 1) & _mask], y2 = _d[(_w - i - 2) & _mask];
		var c1 = 0.5 * (y1 - ym);
		var c2 = ym - 2.5 * y0 + 2 * y1 - 0.5 * y2;
		var c3 = 0.5 * (y2 - ym) + 1.5 * (y0 - y1);
		return ((c3 * f + c2) * f + c1) * f + y0;
	}
}
