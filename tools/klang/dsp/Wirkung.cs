using System.Runtime.CompilerServices;

namespace Klang;

/// Effekt, der einen Stereopuffer bearbeitet. In Schleifen läuft er vorher schon einmal über das
/// Ende, damit Ausklang und Schwingungen am Übergang nahtlos sind.
public abstract class Effect
{
	protected int Period = SR * 10; ///< Länge der Schleife, auf die langsame Schwingungen einrasten
	protected int Clock;
	protected virtual double Warm => 0.5;

	protected abstract void Run(float[] l, float[] r);
	protected virtual void Prepare() { }

	/// Umläufe je Abtastwert, so gewählt, dass die Schwingung genau in die Schleife passt.
	protected double Snap(double hz) => Math.Max(1, Math.Round(hz * Period / SR)) / Period;

	public void Apply(Buf b, bool loop)
	{
		Period = b.N;
		Prepare();
		if (loop)
		{
			var w = Math.Min(S(Warm), b.N);
			var pre = b.Slice(b.N - w, w);
			Clock = b.N - w;
			Run(pre.L, pre.R);
		}
		Clock = 0;
		Run(b.L, b.R);
	}
}

/// Kette fester Filter.
public sealed class Eq : Effect
{
	readonly Func<Biquad>[] _make;
	public Eq(params Func<Biquad>[] make) => _make = make;
	protected override double Warm => 0.3;
	Biquad[] _l, _r;
	protected override void Prepare()
	{
		_l = _make.Select(m => m()).ToArray();
		_r = _make.Select(m => m()).ToArray();
	}
	protected override void Run(float[] l, float[] r)
	{
		for (var k = 0; k < _l.Length; k++) { _l[k].Run(l); _r[k].Run(r); }
	}
}

/// Schwebender Chorus mit drei Stimmen je Seite.
public sealed class Chorus : Effect
{
	public double Rate = 0.6, Depth = 1.8, Base = 12, Mix = 0.35, Voices = 3;
	DelayLine _dl, _dr;
	protected override void Prepare() { _dl = new(S(0.05)); _dr = new(S(0.05)); }
	protected override void Run(float[] l, float[] r)
	{
		var n = (int)Voices;
		var w = new double[n];
		for (var v = 0; v < n; v++) w[v] = Snap(Rate * (1 + 0.23 * v));
		double ms = SR / 1000.0, g = Mix / Math.Sqrt(n);
		for (var i = 0; i < l.Length; i++, Clock++)
		{
			_dl.Push(l[i]);
			_dr.Push(r[i]);
			double a = 0, b = 0;
			for (var v = 0; v < n; v++)
			{
				var p = w[v] * Clock + v / (double)n;
				a += _dl.Read((Base + v * 3.1 + Depth * SinT(p)) * ms);
				b += _dr.Read((Base + v * 3.7 + Depth * SinT(p + 0.31)) * ms);
			}
			l[i] = (float)(l[i] * (1 - Mix * 0.4) + a * g);
			r[i] = (float)(r[i] * (1 - Mix * 0.4) + b * g);
		}
	}
}

/// Echo, das zwischen links und rechts pendelt.
public sealed class Echo : Effect
{
	public double Time = 0.38, Feedback = 0.35, Mix = 0.25, Low = 250, High = 4200;
	DelayLine _dl, _dr;
	Biquad _hl, _hr, _ll, _lr;
	protected override double Warm => Math.Min(12, Time * (3 + 40 * Feedback));
	protected override void Prepare()
	{
		_dl = new(S(Time) + 8); _dr = new(S(Time) + 8);
		_hl = Biquad.High(Low); _hr = Biquad.High(Low);
		_ll = Biquad.Low(High); _lr = Biquad.Low(High);
	}
	protected override void Run(float[] l, float[] r)
	{
		var d = S(Time);
		for (var i = 0; i < l.Length; i++)
		{
			var a = _ll.Run(_hl.Run(_dl.Tap(d)));
			var b = _lr.Run(_hr.Run(_dr.Tap(d)));
			_dl.Push((l[i] + r[i]) * 0.5 + b * Feedback);
			_dr.Push(a * Feedback * 1.6);
			l[i] += (float)(a * Mix);
			r[i] += (float)(b * Mix / Math.Max(Feedback * 1.6, 0.2));
		}
	}
}

/// Sanfte Bandsättigung: rundet Spitzen und gibt etwas Wärme.
public sealed class Tape : Effect
{
	public double Drive = 1.4, Bias = 0.08, Mix = 1;
	OnePole _l, _r;
	protected override void Prepare() { _l = new(15); _r = new(15); }
	protected override void Run(float[] l, float[] r)
	{
		var g = 1 / Math.Tanh(Drive) * 0.92;
		var off = Math.Tanh(Bias);
		for (var i = 0; i < l.Length; i++)
		{
			var a = (Math.Tanh(l[i] * Drive + Bias) - off) * g;
			var b = (Math.Tanh(r[i] * Drive + Bias) - off) * g;
			l[i] = (float)Lerp(l[i], _l.High(a), Mix);
			r[i] = (float)Lerp(r[i], _r.High(b), Mix);
		}
	}
}

/// Weicher Kompressor, der beide Seiten gemeinsam regelt.
public sealed class Glue : Effect
{
	public double Threshold = -20, Ratio = 2, Attack = 0.015, Release = 0.16, Knee = 8, Makeup = 0;
	double _e, _g;
	protected override double Warm => 1.0;
	protected override void Prepare() { _e = 0; _g = 0; }
	protected override void Run(float[] l, float[] r)
	{
		double ka = 1 - Math.Exp(-1 / (Attack * SR)), kr = 1 - Math.Exp(-1 / (Release * SR)), kd = 1 - Math.Exp(-1 / (0.008 * SR));
		var make = Db(Makeup);
		for (var i = 0; i < l.Length; i++)
		{
			var x = Math.Max(l[i] * (double)l[i], r[i] * (double)r[i]);
			_e += (x - _e) * kd;
			var over = 10 * Math.Log10(_e * 2 + 1e-12) - Threshold;
			var cut = over <= -Knee / 2 ? 0 : over >= Knee / 2 ? over : (over + Knee / 2) * (over + Knee / 2) / (2 * Knee);
			var want = -cut * (1 - 1 / Ratio);
			_g += (want - _g) * (want < _g ? ka : kr);
			var g = (float)(Db(_g) * make);
			l[i] *= g;
			r[i] *= g;
		}
	}
}

/// Begrenzer mit Vorausschau; verzerrt nicht und wirkt in Schleifen rundherum.
public static class Limiter
{
	public static void Apply(Buf b, double ceiling, bool loop, double look = 0.004)
	{
		var n = b.N;
		var need = new float[n];
		var any = false;
		for (var i = 0; i < n; i++)
		{
			var p = Math.Max(Math.Abs(b.L[i]), Math.Abs(b.R[i]));
			need[i] = p > ceiling ? (float)(ceiling / p) : 1;
			any |= p > ceiling;
		}
		if (!any) return;
		var a = Math.Max(8, S(look));
		// gleitendes Minimum über 2a+1 Werte, danach gemittelt: die Regelung ist nie zu spät
		var min = new float[n];
		var q = new int[n + 4 * a + 4];
		int head = 0, tail = 0;
		float At(int i) => loop ? need[((i % n) + n) % n] : i < 0 || i >= n ? 1 : need[i];
		for (var i = -a; i < n + a; i++)
		{
			while (tail > head && At(q[tail - 1]) >= At(i)) tail--;
			q[tail++] = i;
			var c = i - a;
			while (q[head] < c - a) head++;
			if (c >= 0 && c < n) min[c] = At(q[head]);
		}
		var w = new double[2 * a + 1];
		var sum = 0.0;
		for (var k = 0; k <= 2 * a; k++) sum += w[k] = 0.5 - 0.5 * Math.Cos(TAU * (k + 1) / (2 * a + 2));
		for (var k = 0; k <= 2 * a; k++) w[k] /= sum;
		var gain = new float[n];
		Parallel.For(0, (n + 8191) / 8192, part =>
		{
			var end = Math.Min(n, (part + 1) * 8192);
			for (var i = part * 8192; i < end; i++)
			{
				var g = 0.0;
				for (var k = 0; k <= 2 * a; k++)
				{
					var j = i + k - a;
					g += w[k] * (loop ? min[((j % n) + n) % n] : j < 0 || j >= n ? 1 : min[j]);
				}
				gain[i] = (float)g;
			}
		});
		for (var i = 0; i < n; i++) { b.L[i] *= gain[i]; b.R[i] *= gain[i]; }
	}
}

/// Hallraum: frühe Reflexionen und ein Rückkopplungsnetz aus 16 leicht schwankenden Leitungen.
/// Nachhall je nach Höhe verschieden lang. Der Hall ist so geeicht, dass er bei Anteil 1 so viel
/// Energie hat wie das trockene Signal.
public sealed class Hall
{
	public double T60 = 1.8, LowMul = 1.1, HighT60 = 0.8, HighHz = 5000, Size = 1, Pre = 0.018;
	public double Early = 0.45, Late = 1, Mod = 5, Tone = 9000, LowCut = 140, Width = 1;
	public ulong Seed = 7;

	public static Hall Room => new() { T60 = 0.55, HighT60 = 0.35, Size = 0.42, Pre = 0.004, Early = 1.1, Late = 0.8, Tone = 8500, LowCut = 180, Mod = 2 };
	public static Hall Stage => new() { T60 = 1.35, HighT60 = 0.75, Size = 0.8, Pre = 0.014, Early = 0.7, Late = 1, Tone = 8500, LowCut = 170 };
	public static Hall Big => new() { T60 = 2.6, HighT60 = 1.2, Size = 1.25, Pre = 0.028, Early = 0.4, Late = 1, Tone = 8000, LowCut = 150 };
	public static Hall Under => new() { T60 = 3.2, HighT60 = 0.9, HighHz = 3500, Size = 1.35, Pre = 0.02, Early = 0.2, Late = 1, Tone = 4200, LowCut = 160, Mod = 14 };
	public static Hall Belly => new() { T60 = 3.8, HighT60 = 0.8, HighHz = 3000, LowMul = 1.05, Size = 1.5, Pre = 0.03, Early = 0.35, Late = 1, Tone = 3600, LowCut = 130, Mod = 10 };
	public static Hall Glass => new() { T60 = 3.0, HighT60 = 2.0, HighHz = 7000, Size = 0.9, Pre = 0.012, Early = 0.3, Late = 1, Tone = 12000, LowCut = 300, Mod = 8 };

	static readonly double[] LEN = { 24.13, 27.61, 30.07, 33.89, 37.31, 40.37, 43.79, 47.23, 51.17, 54.67, 58.91, 63.29, 67.73, 72.41, 77.69, 83.17 };
	double _norm;

	public Buf Wet(Buf dry, bool loop)
	{
		if (_norm == 0)
		{
			_norm = 1;
			var one = new Buf(S(Math.Min(T60 * 1.1 + 0.3, 6)));
			one.L[0] = one.R[0] = 1;
			var ir = Process(one, false);
			var e = 0.0;
			for (var i = 0; i < ir.N; i++) e += (double)ir.L[i] * ir.L[i] + (double)ir.R[i] * ir.R[i];
			_norm = 1 / Math.Sqrt(e / 2);
		}
		return Process(dry, loop);
	}

	Buf Process(Buf dry, bool loop)
	{
		const int K = 16;
		var rng = new Rng(Seed);
		var n = dry.N;
		var wet = new Buf(n);
		var warm = loop ? (int)Math.Min((long)S(T60 * 1.15 + 0.4), 3L * n) : 0;
		// Leitungen
		var line = new DelayLine[K];
		var len = new double[K];
		double[] gl = new double[K], gm = new double[K], gh = new double[K], w = new double[K], ph = new double[K];
		var lp1 = new OnePole[K];
		var lp2 = new OnePole[K];
		for (var k = 0; k < K; k++)
		{
			len[k] = Math.Round(LEN[k] * Size * SR / 1000) + 0.37 * rng.Unit();
			line[k] = new DelayLine((int)(len[k] + Mod * 2 + 16));
			gm[k] = Math.Pow(10, -3 * len[k] / (T60 * SR));
			gl[k] = Math.Pow(10, -3 * len[k] / (T60 * LowMul * SR));
			gh[k] = Math.Pow(10, -3 * len[k] / (HighT60 * SR));
			lp1[k] = new OnePole(220);
			lp2[k] = new OnePole(HighHz * 0.5);
			var hz = rng.Range(0.13, 0.62);
			w[k] = Math.Max(1, Math.Round(hz * n / SR)) / n;
			ph[k] = rng.Unit();
		}
		// Eingang: Vorverzögerung, Diffusion
		int[] ap = { 211, 163, 563, 409 };
		double[] ag = { 0.72, 0.72, 0.6, 0.6 };
		var dl = new DelayLine[4];
		var dr = new DelayLine[4];
		for (var k = 0; k < 4; k++) { dl[k] = new(ap[k] + 40); dr[k] = new(ap[k] + 40); }
		var preMax = S(Pre + 0.12 * Size + 0.02);
		DelayLine pl = new(preMax), pr = new(preMax);
		var pre = Math.Max(2, S(Pre));
		// frühe Reflexionen
		const int E = 13;
		var et = new int[2, E];
		var eg = new double[2, E];
		for (var c = 0; c < 2; c++)
			for (var e = 0; e < E; e++)
			{
				var t = 0.006 + 0.075 * Math.Pow((e + rng.Range(0.15, 0.85)) / E, 1.35);
				et[c, e] = pre / 2 + S(t * Size);
				eg[c, e] = Math.Pow(10, -1.1 * t / 0.08) * (rng.Unit() < 0.5 ? -1 : 1) * 0.42;
			}
		Biquad inL = Biquad.Low(Tone), inR = Biquad.Low(Tone), cutL = Biquad.High(LowCut), cutR = Biquad.High(LowCut);
		OnePole eL = new(Tone * 0.7), eR = new(Tone * 0.7);
		var y = new double[K];
		double side = 0.5 * (1 + Width), cross = 0.5 * (1 - Width);
		for (var t = -warm; t < n; t++)
		{
			var i = t >= 0 ? t : ((t % n) + n) % n;
			pl.Push(cutL.Run(inL.Run(dry.L[i])));
			pr.Push(cutR.Run(inR.Run(dry.R[i])));
			double el = 0, er = 0;
			for (var e = 0; e < E; e++)
			{
				// jede zweite Reflexion kommt von der anderen Seite
				el += ((e & 1) == 0 ? pl : pr).Tap(et[0, e]) * eg[0, e];
				er += ((e & 1) == 0 ? pr : pl).Tap(et[1, e]) * eg[1, e];
			}
			var a = pl.Tap(pre);
			var b = pr.Tap(pre);
			for (var k = 0; k < 4; k++)
			{
				var da = dl[k].Tap(ap[k]);
				var va = a - ag[k] * da;
				dl[k].Push(va);
				a = da + ag[k] * va;
				var db = dr[k].Tap(ap[k] + 23);
				var vb = b - ag[k] * db;
				dr[k].Push(vb);
				b = db + ag[k] * vb;
			}
			double ol = 0, or = 0;
			for (var k = 0; k < K; k++)
			{
				var x = line[k].Read(len[k] + Mod * SinT(ph[k] + w[k] * i));
				var lo = lp1[k].Low(x);
				var lm = lp2[k].Low(x);
				x = gl[k] * lo + gm[k] * (lm - lo) + gh[k] * (x - lm);
				y[k] = x;
				if ((k & 1) == 0) ol += (k & 2) == 0 ? x : -x;
				else or += (k & 4) == 0 ? x : -x;
			}
			Hadamard(y);
			for (var k = 0; k < K; k++) line[k].Push(y[k] + ((k & 1) == 0 ? a : b) * ((k & 8) == 0 ? 0.35 : -0.35));
			if (t < 0) { eL.Low(el); eR.Low(er); continue; }
			var wl = (eL.Low(el) * Early + ol * Late * 0.5) * _norm;
			var wr = (eR.Low(er) * Early + or * Late * 0.5) * _norm;
			wet.L[t] = (float)(wl * side + wr * cross);
			wet.R[t] = (float)(wr * side + wl * cross);
		}
		return wet;
	}

	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	static void Hadamard(double[] y)
	{
		for (var h = 1; h < 16; h <<= 1)
			for (var i = 0; i < 16; i += h << 1)
				for (var j = i; j < i + h; j++)
				{
					var a = y[j];
					var b = y[j + h];
					y[j] = a + b;
					y[j + h] = a - b;
				}
		for (var i = 0; i < 16; i++) y[i] *= 0.25;
	}
}
