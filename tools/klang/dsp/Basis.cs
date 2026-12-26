global using static Klang.Basis;
using System.Runtime.CompilerServices;

namespace Klang;

/// Konstanten und kleine Rechenhelfer.
public static class Basis
{
	public const int SR = 44100;
	public const double TAU = Math.PI * 2;

	public static double Db(double db) => Math.Pow(10, db / 20);
	public static double ToDb(double x) => 20 * Math.Log10(Math.Max(x, 1e-9));
	public static double Hz(double midi) => 440 * Math.Pow(2, (midi - 69) / 12);
	public static double Midi(double hz) => 69 + 12 * Math.Log2(hz / 440);
	public static double Cents(double c) => Math.Pow(2, c / 1200);
	public static double Lerp(double a, double b, double t) => a + (b - a) * t;
	public static double Clamp(double x, double lo = 0, double hi = 1) => x < lo ? lo : x > hi ? hi : x;
	public static double Smooth(double a, double b, double x)
	{
		var t = Clamp((x - a) / (b - a));
		return t * t * (3 - 2 * t);
	}
	public static int S(double seconds) => (int)Math.Round(seconds * SR);
	/// Abklingfaktor je Abtastwert für eine Nachklingzeit T60.
	public static double Decay(double t60) => Math.Pow(10, -3 / (Math.Max(t60, 1e-4) * SR));

	static readonly float[] _sin = MakeSin();
	const int SIN_BITS = 12, SIN_N = 1 << SIN_BITS;

	static float[] MakeSin()
	{
		var t = new float[SIN_N + 1];
		for (var i = 0; i <= SIN_N; i++) t[i] = (float)Math.Sin(TAU * i / SIN_N);
		return t;
	}

	/// Sinus aus der Tabelle; phase in Umläufen, nicht negativ.
	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	public static float SinT(double phase)
	{
		var x = (phase - Math.Floor(phase)) * SIN_N;
		var i = (int)x;
		var f = (float)(x - i);
		return _sin[i] + (_sin[i + 1] - _sin[i]) * f;
	}
}

/// Zufall mit festem Startwert, damit jedes Backen dasselbe ergibt.
public sealed class Rng
{
	ulong _s;
	public Rng(ulong seed) { _s = seed * 0x9E3779B97F4A7C15UL + 0x1234567; Next(); Next(); }
	public Rng(string name) : this(Hash(name)) { }

	public static ulong Hash(string text)
	{
		var h = 14695981039346656037UL;
		foreach (var c in text) h = (h ^ c) * 1099511628211UL;
		return h;
	}

	public ulong Next()
	{
		_s += 0x9E3779B97F4A7C15UL;
		var z = _s;
		z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9UL;
		z = (z ^ (z >> 27)) * 0x94D049BB133111EBUL;
		return z ^ (z >> 31);
	}

	public double Unit() => (Next() >> 11) * (1.0 / (1UL << 53));
	public double Range(double a, double b) => a + (b - a) * Unit();
	public double Bi() => Unit() * 2 - 1;
	public int Int(int n) => (int)(Next() % (ulong)n);
	public double Gauss()
	{
		var u = Math.Max(Unit(), 1e-12);
		return Math.Sqrt(-2 * Math.Log(u)) * Math.Cos(TAU * Unit());
	}
	public Rng Fork() => new(Next());
	public T Pick<T>(params T[] of) => of[Int(of.Length)];
}

/// Stereopuffer. In Schleifen läuft alles, was hinten übersteht, vorne weiter.
public sealed class Buf
{
	public readonly float[] L, R;
	public int N => L.Length;
	public double Seconds => (double)N / SR;

	public Buf(int n) { L = new float[n]; R = new float[n]; }
	public Buf(float[] l, float[] r) { L = l; R = r; }
	public static Buf Mono(float[] m) => new(m, (float[])m.Clone());

	public Buf Copy() => new((float[])L.Clone(), (float[])R.Clone());

	public void Add(Buf b, double gain = 1, int at = 0, bool wrap = false)
	{
		AddMono(L, b.L, gain, at, wrap);
		AddMono(R, b.R, gain, at, wrap);
	}

	public static void AddMono(float[] to, float[] from, double gain, int at, bool wrap)
	{
		var n = to.Length;
		var g = (float)gain;
		if (wrap)
		{
			at = ((at % n) + n) % n;
			for (var i = 0; i < from.Length; i++)
			{
				to[at] += from[i] * g;
				if (++at == n) at = 0;
			}
			return;
		}
		var begin = Math.Max(0, -at);
		var end = Math.Min(from.Length, n - at);
		for (var i = begin; i < end; i++) to[at + i] += from[i] * g;
	}

	/// Einkanalige Quelle ins Stereobild: gleiche Leistung, dazu ein winziger Laufzeitunterschied.
	public void AddPan(float[] mono, double gain, double pan, int at, bool wrap)
	{
		var a = (Clamp(pan, -1, 1) + 1) * Math.PI / 4;
		var late = (int)Math.Round(Math.Abs(pan) * 0.0004 * SR);
		AddMono(L, mono, gain * Math.Cos(a) * Math.Sqrt(2), at + (pan > 0 ? late : 0), wrap);
		AddMono(R, mono, gain * Math.Sin(a) * Math.Sqrt(2), at + (pan < 0 ? late : 0), wrap);
	}

	public Buf Gain(double g)
	{
		var f = (float)g;
		for (var i = 0; i < N; i++) { L[i] *= f; R[i] *= f; }
		return this;
	}

	/// Stereobreite: 0 = einkanalig, 1 = unverändert, darüber breiter.
	public Buf Width(double w)
	{
		for (var i = 0; i < N; i++)
		{
			var m = (L[i] + R[i]) * 0.5f;
			var s = (L[i] - R[i]) * 0.5f * (float)w;
			L[i] = m + s;
			R[i] = m - s;
		}
		return this;
	}

	public double Peak()
	{
		var p = 0f;
		for (var i = 0; i < N; i++) p = Math.Max(p, Math.Max(Math.Abs(L[i]), Math.Abs(R[i])));
		return p;
	}

	public double Rms()
	{
		var s = 0.0;
		for (var i = 0; i < N; i++) s += (double)L[i] * L[i] + (double)R[i] * R[i];
		return Math.Sqrt(s / Math.Max(1, 2 * N));
	}

	public Buf Slice(int from, int count)
	{
		var b = new Buf(count);
		Array.Copy(L, from, b.L, 0, Math.Min(count, N - from));
		Array.Copy(R, from, b.R, 0, Math.Min(count, N - from));
		return b;
	}

	/// Stille am Ende abschneiden und weich ausblenden.
	public Buf Trim(double floorDb = -66, double fade = 0.02)
	{
		var floor = Peak() * Db(floorDb);
		var last = N - 1;
		while (last > 0 && Math.Abs(L[last]) < floor && Math.Abs(R[last]) < floor) last--;
		var n = Math.Min(N, last + 1 + S(fade));
		var b = Slice(0, Math.Max(n, 16));
		b.FadeOut(fade);
		return b;
	}

	public Buf FadeOut(double seconds)
	{
		var f = Math.Min(S(seconds), N);
		for (var i = 0; i < f; i++)
		{
			var g = (float)(0.5 - 0.5 * Math.Cos(Math.PI * i / f));
			L[N - 1 - i] *= g;
			R[N - 1 - i] *= g;
		}
		return this;
	}

	public Buf FadeIn(double seconds)
	{
		var f = Math.Min(S(seconds), N);
		for (var i = 0; i < f; i++)
		{
			var g = (float)(0.5 - 0.5 * Math.Cos(Math.PI * i / f));
			L[i] *= g;
			R[i] *= g;
		}
		return this;
	}
}

/// Hüllkurve aus Stützpunkten (Zeit in s, Wert), dazwischen gerade oder gekrümmt.
public sealed class Env
{
	readonly (double t, double v, double bend)[] _p;
	int _i;
	public Env(params (double t, double v)[] points) => _p = points.Select(p => (p.t, p.v, 0.0)).ToArray();
	Env((double, double, double)[] p) => _p = p;
	/// bend > 0: erst schnell, dann langsam.
	public static Env Curve(double bend, params (double t, double v)[] points) => new(points.Select(p => (p.t, p.v, bend)).ToArray());

	public double At(double t)
	{
		if (t <= _p[0].t) return _p[0].v;
		if (t >= _p[^1].t) return _p[^1].v;
		if (_i > 0 && t < _p[_i].t) _i = 0;
		while (_i < _p.Length - 2 && t >= _p[_i + 1].t) _i++;
		var a = _p[_i];
		var b = _p[_i + 1];
		var k = (t - a.t) / Math.Max(b.t - a.t, 1e-9);
		if (b.bend != 0) k = (1 - Math.Exp(-b.bend * k)) / (1 - Math.Exp(-b.bend));
		return a.v + (b.v - a.v) * k;
	}
	public double End => _p[^1].t;
}

/// Langsam wandernder Zufallswert um 0 (etwa -1..1), für Tonhöhe, Lautstärke, Klangfarbe.
public sealed class Drift
{
	readonly double _w1, _w2, _w3, _p1, _p2, _p3;
	public Drift(Rng r, double hz)
	{
		_w1 = hz * r.Range(0.35, 0.6);
		_w2 = hz * r.Range(0.9, 1.2);
		_w3 = hz * r.Range(1.9, 2.7);
		_p1 = r.Unit(); _p2 = r.Unit(); _p3 = r.Unit();
	}
	public double At(double t) => 0.5 * SinT(_p1 + _w1 * t) + 0.33 * SinT(_p2 + _w2 * t) + 0.2 * SinT(_p3 + _w3 * t);
}
