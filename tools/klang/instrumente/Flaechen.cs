using System.Collections.Concurrent;

namespace Klang;

/// Eine Schwingung als Tabelle, für jede Tonhöhe ohne zu hohe Teiltöne.
public sealed class Welle
{
	const int N = 2048;
	static readonly int[] LIMIT = { 1, 2, 3, 4, 6, 8, 12, 16, 24, 32, 48, 64, 96, 128, 192, 256, 384 };
	readonly float[][] _t = new float[LIMIT.Length][];

	public Welle(Func<int, double> amp, Func<int, double> phase = null)
	{
		var sum = new double[N];
		var h = 1;
		for (var k = 0; k < LIMIT.Length; k++)
		{
			for (; h <= LIMIT[k]; h++)
			{
				var a = amp(h);
				if (a == 0) continue;
				var p = phase?.Invoke(h) ?? 0;
				for (var i = 0; i < N; i++) sum[i] += a * Math.Sin(TAU * ((double)i * h / N + p));
			}
			_t[k] = new float[N + 1];
			for (var i = 0; i <= N; i++) _t[k][i] = (float)sum[i % N];
		}
	}

	public float[] For(double f0)
	{
		var max = SR * 0.45 / f0;
		var k = 0;
		while (k + 1 < LIMIT.Length && LIMIT[k + 1] <= max) k++;
		return _t[k];
	}

	public static float Read(float[] t, double phase)
	{
		var x = (phase - Math.Floor(phase)) * N;
		var i = (int)x;
		return t[i] + (t[i + 1] - t[i]) * (float)(x - i);
	}

	public static readonly Welle Saw = new(h => 2 / Math.PI / h);
	public static readonly Welle Square = new(h => (h & 1) == 1 ? 4 / Math.PI / h : 0);
	public static readonly Welle Tri = new(h => (h & 1) == 1 ? 8 / Math.PI / Math.PI / h / h * ((h & 2) == 0 ? 1 : -1) : 0);
}

/// Streicher: jeder Spieler mit eigenem Vibrato, eigener leichter Verstimmung und Bogengeräusch.
public sealed class Streicher : Struck
{
	public double Attack = 0.09, Release = 0.22, Vib = 14, VibHz = 5.6, Dark = 1;
	public double BowNoise = 0.03, Swell = 0.15, Spicc = 0.085;

	public Streicher() { Players = 7; Tune = 7; Loose = 0.018; Wide = 0.75; Human = 0.004; }

	public static Streicher Flaeche(int players = 6) => new() { Attack = 0.38, Release = 0.7, Players = players, Dark = 0.62, Vib = 11, BowNoise = 0.02, Loose = 0.05, Swell = 0.25 };
	public static Streicher Legato(int players = 8) => new() { Attack = 0.075, Release = 0.2, Players = players, Vib = 17 };
	/// Kurze, federnde Striche für Antrieb.
	public static Streicher Kurz(int players = 6) => new() { Attack = 0.014, Release = 0.09, Players = players, Vib = 0, BowNoise = 0.07, Loose = 0.007, Dark = 0.95 };
	public static Streicher Solo() => new() { Attack = 0.07, Release = 0.16, Players = 1, Vib = 20, Tune = 0, BowNoise = 0.025, Swell = 0.25 };

	protected override float[] Make(double midi, double dur, double vel, string art, Rng r)
	{
		var brief = art.Contains('s');
		var trem = art.Contains('t');
		var hold = brief ? Math.Min(dur, Spicc) : dur;
		var rel = brief ? 0.11 : Release;
		var att = brief ? Math.Min(Attack, 0.016) : Attack * (1 + 0.25 * r.Bi());
		var len = S(hold + rel * 3.2 + 0.02);
		var y = new float[len];
		var f0 = Hz(midi);
		var table = Welle.Saw.For(f0 * 1.03);
		double phase = r.Unit(), vibP = r.Unit(), vibHz = VibHz * (1 + 0.1 * r.Bi()), depth = Vib * (0.8 + 0.4 * r.Unit());
		var drift = new Drift(r, 0.9);
		var press = new Drift(r, 2.6);
		var noise = new Noise(r);
		// Korpus grob: Geigen heller, tiefe Lagen wärmer
		var up = Smooth(45, 80, midi);
		Biquad b1 = Biquad.Peak(Lerp(190, 290, up), 1.6, 3.5), b2 = Biquad.Peak(Lerp(420, 480, up), 1.8, 2.5), b3 = Biquad.Peak(Lerp(1500, 2600, up), 1.2, 3), hp = Biquad.High(f0 * 0.7);
		var lp = new Svf();
		var bow = new Svf();
		bow.Set(Lerp(1800, 4200, up), 0.8);
		double e = 0, inc = f0 / SR, stroke = r.Unit(), strokeHz = 12.5 * (1 + 0.1 * r.Bi()), g = 0;
		var ka = 1 - Math.Exp(-1 / (att * 0.42 * SR));
		var kr = 1 - Math.Exp(-1 / (rel * 0.42 * SR));
		for (var i = 0; i < len; i++)
		{
			var t = (double)i / SR;
			if ((i & 15) == 0)
			{
				var v = depth * Smooth(0.08, 0.5, t) * SinT(vibP + vibHz * t);
				inc = f0 * Cents(v + 3.5 * drift.At(t)) / SR;
				lp.Set((650 + 5200 * vel * Math.Sqrt(Math.Max(e, 0.02)) + f0 * 1.4) * Dark * (1 + 0.1 * press.At(t)), 0.68);
				g = 1 + Swell * Math.Sin(Math.PI * Clamp(t / Math.Max(hold, 0.1))) + 0.06 * press.At(t);
				if (trem) { var c = SinT(stroke + strokeHz * t * 0.5); g *= 0.35 + 0.75 * Math.Sqrt(Math.Abs(c)); }
			}
			e += ((t < hold ? 1 : 0) - e) * (t < hold ? ka : kr);
			var x = (double)Welle.Read(table, phase);
			phase += inc;
			bow.Run(noise.White());
			x += bow.Bp * BowNoise * (brief ? 1.5 * Math.Exp(-t / 0.05) + 0.4 : 1);
			lp.Run(hp.Run(x));
			y[i] = (float)(b3.Run(b2.Run(b1.Run(lp.Lo))) * e * g * 0.3);
		}
		Fade(y);
		return y;
	}

	internal static void Fade(float[] y)
	{
		var f = Math.Min(S(0.008), y.Length);
		for (var i = 0; i < f; i++) y[y.Length - 1 - i] *= (float)i / f;
	}
}

/// Chor: viele Sänger, jeder mit eigenem Vibrato und eigener Mundform.
public sealed class Chor : Struck
{
	public string Vowel = "u";     ///< u, o, a, m; zwei Zeichen = Wechsel im Ton (ua blüht auf)
	public double Attack = 0.22, Release = 0.5, Vib = 20, Air = 0.02, Size = 1, Swell = 0.2;

	public Chor() { Players = 6; Tune = 9; Loose = 0.045; Wide = 0.8; }

	// Formanten (Hz, dB, Breite) für Frauen und Männer
	static (double f, double db, double bw)[] Form(char v, double low)
	{
		(double, double, double)[] w = v switch
		{
			'a' => new[] { (800.0, 0.0, 80.0), (1150, -5, 90), (2850, -24, 120), (3700, -26, 130), (4950, -52, 140) },
			'o' => new[] { (440.0, 0.0, 60.0), (800, -10, 80), (2750, -26, 100), (3600, -28, 120), (4950, -52, 120) },
			'm' => new[] { (270.0, 0.0, 60.0), (1100, -26, 120), (2300, -34, 150), (3300, -42, 170), (4500, -60, 200) },
			_ => new[] { (330.0, 0.0, 55.0), (720, -13, 65), (2650, -32, 160), (3600, -38, 180), (4950, -60, 200) },
		};
		(double, double, double)[] m = v switch
		{
			'a' => new[] { (620.0, 0.0, 70.0), (1060, -6, 80), (2450, -12, 110), (2750, -11, 120), (3100, -22, 130) },
			'o' => new[] { (400.0, 0.0, 45.0), (780, -10, 80), (2450, -20, 100), (2750, -20, 120), (3000, -30, 120) },
			'm' => new[] { (240.0, 0.0, 60.0), (950, -26, 120), (2100, -34, 150), (2700, -40, 170), (3300, -60, 200) },
			_ => new[] { (340.0, 0.0, 45.0), (620, -17, 65), (2450, -26, 100), (2720, -24, 120), (3150, -34, 120) },
		};
		var o = new (double, double, double)[5];
		for (var i = 0; i < 5; i++) o[i] = (Lerp(w[i].Item1, m[i].Item1, low), Lerp(w[i].Item2, m[i].Item2, low), Lerp(w[i].Item3, m[i].Item3, low));
		return o;
	}

	protected override float[] Make(double midi, double dur, double vel, string art, Rng r)
	{
		var att = Attack * (0.8 + 0.5 * r.Unit());
		var len = S(dur + Release * 3 + 0.02);
		var y = new float[len];
		var f0 = Hz(midi);
		var low = 1 - Smooth(52, 62, midi);
		var table = Welle.Saw.For(f0 * 1.05);
		var a = Form(Vowel[0], low);
		var b = Form(Vowel[^1], low);
		var size = Size * (1 + 0.05 * r.Bi());
		var bank = new Svf[5];
		double phase = r.Unit(), vibP = r.Unit(), vibHz = 5.4 * (1 + 0.12 * r.Bi()), depth = Vib * (0.7 + 0.6 * r.Unit());
		var drift = new Drift(r, 1.1);
		var shim = new Drift(r, 3.5);
		var noise = new Noise(r);
		var tilt = new OnePole(1500 + 1800 * vel);
		double e = 0, inc = f0 / SR;
		var gain = new double[5];
		var ka = 1 - Math.Exp(-1 / (att * 0.42 * SR));
		var kr = 1 - Math.Exp(-1 / (Release * 0.42 * SR));
		for (var i = 0; i < len; i++)
		{
			var t = (double)i / SR;
			if ((i & 15) == 0)
			{
				inc = f0 * Cents(depth * Smooth(0.15, 0.7, t) * SinT(vibP + vibHz * t) + 6 * drift.At(t) - 30 * Math.Exp(-t / 0.06)) / SR;
				if ((i & 255) == 0)
				{
					var k = Vowel.Length > 1 ? Smooth(0.1, 0.65, t / Math.Max(dur, 0.1)) : 0;
					for (var j = 0; j < 5; j++)
					{
						var f = Lerp(a[j].f, b[j].f, k) * size;
						if (j == 0) f = Math.Max(f, f0 * 1.02); // Sänger ziehen den ersten Formanten mit nach oben
						bank[j].Set(f, f / Lerp(a[j].bw, b[j].bw, k) * 0.8);
						gain[j] = Db(Lerp(a[j].db, b[j].db, k));
					}
				}
			}
			e += ((t < dur ? 1 : 0) - e) * (t < dur ? ka : kr);
			var x = tilt.Low(Welle.Read(table, phase)) + noise.White() * Air;
			phase += inc;
			double o = 0;
			for (var j = 0; j < 5; j++) { bank[j].Run(x); o += bank[j].Bp * gain[j]; }
			y[i] = (float)(o * e * (1 + 0.06 * shim.At(t)) * (1 + Swell * Math.Sin(Math.PI * Clamp(t / Math.Max(dur, 0.1)))));
		}
		Streicher.Fade(y);
		return y;
	}
}

/// Pfeifen, Zungen und andere stehende Klänge: Drehorgel, Harmonium, Akkordeon, geriebenes Glas, Flaschen.
public sealed class Pfeife : Struck
{
	public Func<int, double> Partial = h => h == 1 ? 1 : 0;
	public (double up, double cents, double gain)[] Ranks = { (0, 0, 1) }; ///< Register: Halbtöne, Verstimmung, Anteil
	public double Attack = 0.02, Release = 0.06, Chiff = 0.1, ChiffHz = 2500, Breath = 0.01, Shake = 0, ShakeHz = 5.5, ShakeCents = 0;
	public double Bellows = 0, Wander = 1.5, Lp = 9000, Scoop = 0, Beat = 0;
	readonly ConcurrentDictionary<int, Welle> _w = new();

	public static Pfeife Drehorgel() => new()
	{
		Partial = h => h switch { 1 => 1, 2 => 0.22, 3 => 0.3, 4 => 0.08, 5 => 0.12, 7 => 0.04, _ => 0 },
		Ranks = new[] { (0.0, -3.0, 0.8), (12, 4, 0.5), (19, 0, 0.16) }, Attack = 0.018, Release = 0.045, Chiff = 0.22, ChiffHz = 2800, Breath = 0.025, Shake = 0.1, ShakeCents = 5, ShakeHz = 6.1, Lp = 6500,
	};
	public static Pfeife Akkordeon() => new()
	{
		Partial = h => 1 / Math.Pow(h, 0.85) * (h > 12 ? 0.4 : 1),
		Ranks = new[] { (0.0, -11.0, 0.6), (0, 0, 0.8), (0, 12, 0.6) }, Attack = 0.035, Release = 0.07, Chiff = 0.03, Breath = 0.008, Bellows = 0.12, Lp = 3600,
	};
	public static Pfeife Harmonium() => new()
	{
		Partial = h => 1 / Math.Pow(h, 1.05), Ranks = new[] { (0.0, -4.0, 0.7), (0, 4, 0.7), (-12, 0, 0.35) }, Attack = 0.12, Release = 0.2, Breath = 0.006, Bellows = 0.08, Lp = 2300,
	};
	/// Geriebene Gläser: der Ton wächst aus dem Nichts.
	public static Pfeife Glasharfe() => new()
	{
		Partial = h => h switch { 1 => 1, 2 => 0.05, 3 => 0.045, 5 => 0.012, _ => 0 },
		Ranks = new[] { (0.0, -1.5, 0.7), (0, 1.8, 0.6) }, Attack = 0.28, Release = 0.7, Chiff = 0.0, Breath = 0.004, Shake = 0.16, ShakeHz = 3.7, Wander = 2, Lp = 9000,
	};
	/// Angeblasene Flaschen.
	public static Pfeife Flaschen() => new()
	{
		Partial = h => h switch { 1 => 1, 2 => 0.06, 3 => 0.09, _ => 0 }, Attack = 0.05, Release = 0.09, Chiff = 0.35, ChiffHz = 1300, Breath = 0.09, Scoop = -40, Wander = 5, Lp = 4000,
	};
	/// Weiche, runde Fläche aus wenigen Teiltönen.
	public static Pfeife Weich() => new()
	{
		Partial = h => h switch { 1 => 1, 2 => 0.3, 3 => 0.12, 4 => 0.05, _ => 0 }, Ranks = new[] { (0.0, -5.0, 0.6), (0, 5, 0.6), (12, 1, 0.12) },
		Attack = 0.35, Release = 0.8, Chiff = 0, Breath = 0.003, Wander = 3, Lp = 3000,
	};

	protected override float[] Make(double midi, double dur, double vel, string art, Rng r)
	{
		if (art.Contains('s')) dur = Math.Min(dur, 0.09);
		var len = S(dur + Release * 3 + 0.02);
		var y = new float[len];
		var w = _w.GetOrAdd(0, _ => new Welle(Partial));
		var n = Ranks.Length;
		var phase = new double[n];
		var tables = new float[n][];
		var inc = new double[n];
		for (var k = 0; k < n; k++) { phase[k] = r.Unit(); tables[k] = w.For(Hz(midi + Ranks[k].up) * 1.02); }
		var drift = new Drift(r, 0.8);
		var shakeP = r.Unit();
		var noise = new Noise(r);
		var bp = new Svf();
		bp.Set(ChiffHz, 0.9);
		var lp = Biquad.Low(Lp);
		double e = 0, g = 1;
		var ka = 1 - Math.Exp(-1 / (Attack * 0.42 * SR));
		var kr = 1 - Math.Exp(-1 / (Release * 0.42 * SR));
		for (var i = 0; i < len; i++)
		{
			var t = (double)i / SR;
			if ((i & 15) == 0)
			{
				var shake = SinT(shakeP + ShakeHz * t);
				for (var k = 0; k < n; k++)
					inc[k] = Hz(midi + Ranks[k].up + (Ranks[k].cents + Wander * drift.At(t + k) + ShakeCents * shake + Scoop * Math.Exp(-t / 0.05)) / 100) / SR;
				g = 1 + Shake * shake + Bellows * drift.At(t * 2 + 3);
			}
			e += ((t < dur ? 1 : 0) - e) * (t < dur ? ka : kr);
			double x = 0;
			for (var k = 0; k < n; k++) { x += Welle.Read(tables[k], phase[k]) * Ranks[k].gain; phase[k] += inc[k]; }
			bp.Run(noise.White());
			y[i] = (float)((lp.Run(x) * g + bp.Bp * (Breath * 3 + Chiff * 3 * Math.Exp(-t / 0.018))) * e * 0.3);
		}
		Streicher.Fade(y);
		return y;
	}
}

/// Klavier mit Filz zwischen Hammer und Saite: weich, nah, mit doppeltem Ausklingen.
public sealed class Filzklavier : Struck
{
	public double Soft = 1, Pedal = 0;
	public Filzklavier() { KeyPan = 0.3; KeyMid = 64; }

	protected override float[] Make(double midi, double dur, double vel, string art, Rng r)
	{
		var f0 = Hz(midi);
		var t60 = 9 * Math.Pow(2, -(midi - 48) / 12 * 0.62);
		var ring = dur + Pedal;
		var len = S(Math.Min(t60 * 0.8, ring + 0.35) + 0.05);
		var y = new float[len];
		var stiff = 0.00035 * Math.Pow(2, (midi - 60) / 12 * 0.9);
		var cut = (420 + 1500 * vel * vel + f0 * 1.1) * Soft;
		for (var h = 1; h <= 24; h++)
		{
			var f = f0 * h * Math.Sqrt(1 + stiff * h * h);
			if (f > 8000) break;
			var a = Math.Abs(Math.Sin(Math.PI * h * 0.122)) / Math.Pow(h, 0.55) / (1 + Math.Pow(f / cut, 2.4)) * (1 + 0.15 * r.Bi());
			var t = t60 / Math.Pow(h, 0.75);
			var d = f * 0.00028 * (1 + 0.4 * r.Bi());
			Stab.Add(y, f - d, a * 0.7, t * 0.3, 0.004, 0);
			Stab.Add(y, f + d, a * 0.4, t, 0.004, 0.02);
		}
		// Filz und Holz
		var n = new Noise(r);
		Biquad b1 = Biquad.Band(210, 1.3), b2 = Biquad.Band(1100, 0.8);
		double e = 1, k = Decay(0.07);
		for (var i = 0; i < Math.Min(len, S(0.11)); i++)
		{
			var w = n.White() * Math.Min(1, i / 60.0);
			y[i] += (float)((b1.Run(w) * 0.9 + b2.Run(w) * 0.16) * e * vel * 0.5);
			e *= k;
		}
		var end = S(ring);
		var dd = Decay(0.22);
		e = 1;
		for (var i = end; i < len; i++) { y[i] = (float)(y[i] * e); e *= dd; }
		Streicher.Fade(y);
		return y;
	}
}

/// Warmer Analogbass: Sägezahn und Unterton durch ein weiches Filter.
public sealed class Analog : Struck
{
	public double Sub = 0.6, Cut = 420, EnvCut = 900, EnvT = 0.18, Q = 0.9, Attack = 0.006, Release = 0.07, Decay60 = 3, Square = 0.2, Drive = 1.4, Vib = 0;
	protected override float[] Make(double midi, double dur, double vel, string art, Rng r)
	{
		if (art.Contains('s')) dur = Math.Min(dur, 0.12);
		var len = S(dur + Release * 3 + 0.01);
		var y = new float[len];
		var f0 = Hz(midi);
		float[] saw = Welle.Saw.For(f0), sq = Welle.Square.For(f0), tri = Welle.Tri.For(f0 / 2);
		double p1 = r.Unit(), p2 = r.Unit(), p3 = 0, e = 0;
		Svf a = new(), b = new();
		var ka = 1 - Math.Exp(-1 / (Attack * 0.42 * SR));
		var kr = 1 - Math.Exp(-1 / (Release * 0.42 * SR));
		var kd = Basis.Decay(Decay60);
		var body = 1.0;
		var drift = new Drift(r, 0.7);
		double inc = f0 / SR;
		var hp = Biquad.High(28);
		for (var i = 0; i < len; i++)
		{
			var t = (double)i / SR;
			if ((i & 15) == 0)
			{
				var c = Cut + f0 * 1.5 + EnvCut * vel * Math.Exp(-t / EnvT);
				a.Set(c, 0.62);
				b.Set(c, Q);
				inc = f0 * Cents(2.5 * drift.At(t) + Vib * SinT(5.3 * t) * Smooth(0.2, 0.6, t)) / SR;
			}
			e += ((t < dur ? 1 : 0) - e) * (t < dur ? ka : kr);
			var x = Welle.Read(saw, p1) * (1 - Square) + Welle.Read(saw, p2) * 0.4 + Welle.Read(sq, p1) * Square * 0.6 + Welle.Read(tri, p3) * Sub * 0.9;
			p1 += inc; p2 += inc * 1.0031; p3 += inc / 2;
			a.Run(x);
			b.Run(a.Lo);
			body *= kd;
			y[i] = (float)(Math.Tanh(hp.Run(b.Lo) * Drive) / Drive * e * body);
		}
		Streicher.Fade(y);
		return y;
	}
}
