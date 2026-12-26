namespace Klang;

/// Angeschlagene Körper als Summe schwingender Moden: Marimba, Xylophon, Glocken, Celesta, Spieluhr, Glas.
public sealed class Stab : Struck
{
	public (double ratio, double amp, double t60)[] Modes = { (1, 1, 1) };
	public double T60 = 1.5, Ref = 60, Track = 0.8;  ///< Ausklingen des Grundtons; Track = Kürzung je Oktave
	public double Contact = 0.0012;                  ///< wie lange der Schlägel anliegt (s): lang = weich
	public double Knock = 0.1, KnockHz = 900, KnockT = 0.03;
	public double Click = 0, ClickHz = 4000;         ///< feines Mechanikgeräusch
	public double Bloom = 0;                         ///< Resonanzröhre: Grundton schwillt nach
	public double Tremolo = 0, TremoloHz = 5.2;
	public double Split = 0;                         ///< jede Mode doppelt, leicht verstimmt (Hz): Schweben wie bei Glas
	public double Damp = 0;                          ///< 0 = klingt frei aus, sonst Abdämpfen am Notenende
	public double Off = 0;                           ///< feste zufällige Verstimmung je Ton in Cent (alte Spieluhr)
	public double Warm = 0;                          ///< zusätzlicher, weicher Grundton in %, macht rund

	public static Stab Marimba() => new()
	{
		Modes = new[] { (1.0, 1.0, 1.0), (3.932, 0.34, 0.2), (9.2, 0.13, 0.09), (0.998, 0.35, 1.25) },
		T60 = 1.35, Ref = 60, Track = 0.85, Contact = 0.0016, Knock = 0.2, KnockHz = 520, KnockT = 0.035, Bloom = 0.35, KeyPan = 0.35, KeyMid = 70,
	};
	public static Stab Xylophon() => new()
	{
		Modes = new[] { (1.0, 1.0, 1.0), (3.0, 0.5, 0.34), (6.16, 0.24, 0.14), (10.3, 0.12, 0.07) },
		T60 = 0.62, Ref = 72, Track = 0.6, Contact = 0.0005, Knock = 0.22, KnockHz = 1500, KnockT = 0.018, KeyPan = 0.35, KeyMid = 79,
	};
	public static Stab Glockenspiel() => new()
	{
		Modes = new[] { (1.0, 1.0, 1.0), (2.756, 0.26, 0.5), (5.404, 0.13, 0.22), (8.93, 0.05, 0.12) },
		T60 = 2.6, Ref = 84, Track = 0.6, Contact = 0.00034, Knock = 0.03, KnockHz = 3500, KnockT = 0.01, KeyPan = 0.3, KeyMid = 88,
	};
	public static Stab Celesta() => new()
	{
		Modes = new[] { (1.0, 1.0, 1.0), (2.0, 0.1, 0.6), (2.77, 0.09, 0.28), (4.02, 0.11, 0.3), (5.4, 0.045, 0.14) },
		T60 = 2.0, Ref = 72, Track = 0.65, Contact = 0.0009, Knock = 0.07, KnockHz = 700, KnockT = 0.03, Damp = 0.5, KeyPan = 0.3, KeyMid = 79, Split = 0.35,
	};
	public static Stab Spieluhr() => new()
	{
		Modes = new[] { (1.0, 1.0, 1.0), (2.0, 0.07, 0.7), (3.01, 0.06, 0.45), (6.27, 0.16, 0.2), (17.5, 0.03, 0.05) },
		T60 = 1.9, Ref = 76, Track = 0.55, Contact = 0.00025, Knock = 0.03, KnockHz = 1200, KnockT = 0.02, Click = 0.05, ClickHz = 5200, Split = 0.8, KeyPan = 0.2, KeyMid = 84,
	};
	public static Stab Vibraphon() => new()
	{
		Modes = new[] { (1.0, 1.0, 1.0), (3.98, 0.2, 0.25), (10.1, 0.05, 0.08) },
		T60 = 4.5, Ref = 60, Track = 0.6, Contact = 0.0013, Knock = 0.05, KnockHz = 600, Tremolo = 0.35, TremoloHz = 5.1, Damp = 0.5, KeyPan = 0.3, KeyMid = 72,
	};
	public static Stab Kalimba() => new()
	{
		Modes = new[] { (1.0, 1.0, 1.0), (2.0, 0.12, 0.6), (5.9, 0.16, 0.12), (12.1, 0.05, 0.05) },
		T60 = 1.1, Ref = 67, Track = 0.6, Contact = 0.0006, Knock = 0.24, KnockHz = 380, KnockT = 0.05, KeyPan = 0.25, KeyMid = 72,
	};
	/// Angeschlagenes Trinkglas mit schwebenden Doppelmoden.
	public static Stab Glas() => new()
	{
		Modes = new[] { (1.0, 1.0, 1.0), (2.32, 0.34, 0.55), (4.25, 0.2, 0.32), (6.63, 0.1, 0.2), (9.38, 0.05, 0.12) },
		T60 = 2.2, Ref = 79, Track = 0.5, Contact = 0.0004, Knock = 0.02, KnockHz = 2500, KnockT = 0.01, Split = 2.2, KeyPan = 0.4, KeyMid = 84,
	};
	/// Runde, warme Perle: fast nur Grundton, dazu ein Hauch Glas.
	public static Stab Perle() => new()
	{
		Modes = new[] { (1.0, 1.0, 1.0), (2.0, 0.16, 0.7), (3.0, 0.05, 0.4), (4.2, 0.09, 0.25), (6.9, 0.04, 0.12) },
		T60 = 2.8, Ref = 72, Track = 0.55, Contact = 0.0007, Knock = 0.04, KnockHz = 900, KnockT = 0.02, Split = 1.1, KeyPan = 0.35, KeyMid = 78,
	};
	public static Stab Roehrenglocke() => new()
	{
		Modes = new[] { (0.5, 0.25, 1.2), (1.0, 1.0, 1.0), (1.51, 0.45, 0.8), (2.0, 0.6, 0.75), (2.75, 0.4, 0.5), (3.74, 0.25, 0.35), (4.8, 0.16, 0.25), (6.1, 0.08, 0.15) },
		T60 = 5, Ref = 60, Track = 0.4, Contact = 0.0006, Knock = 0.05, KnockHz = 1200, KnockT = 0.02, Split = 0.5,
	};
	/// Angeschlagene Flasche: hohl, mit einem Hauch Luft.
	public static Stab Flasche() => new()
	{
		Modes = new[] { (1.0, 1.0, 1.0), (2.7, 0.18, 0.3), (5.1, 0.08, 0.15) },
		T60 = 0.5, Ref = 72, Track = 0.5, Contact = 0.0008, Knock = 0.14, KnockHz = 700, KnockT = 0.025, KeyPan = 0.3, KeyMid = 72,
	};

	protected override float[] Make(double midi, double dur, double vel, string art, Rng r)
	{
		var own = Off > 0 ? new Rng((ulong)Math.Round(midi) * 977 + 5).Bi() * Off : 0;
		var f0 = Hz(midi + own / 100);
		var t60 = T60 * Math.Pow(2, -(midi - Ref) / 12 * Track);
		if (art.Contains('s')) t60 *= 0.45;
		var len = S(Math.Min(t60 * 1.15 * Modes.Max(m => m.t60) + 0.05, 10));
		if (Damp > 0) len = Math.Min(len, S(dur + Damp * 1.3 + 0.05));
		len = Math.Max(len, S(0.12));
		var y = new float[len];
		// kurzer Kontakt = hart = hell; stärker angeschlagen wird der Kontakt kürzer
		var tc = Contact * Math.Pow(0.7 / Math.Max(vel, 0.1), 0.45);
		var norm = 1.0;
		foreach (var (ratio, amp, t) in Modes)
		{
			var f = f0 * ratio * (ratio == 1 ? 1 : 1 + r.Bi() * 0.0015);
			if (f > SR * 0.46) continue;
			var x = f * tc;
			var hammer = Math.Abs(1 - 4 * x * x) < 1e-3 ? Math.PI / 4 : Math.Abs(Math.Cos(Math.PI * x) / (1 - 4 * x * x));
			var a = amp * Math.Max(hammer, 0.004) * (ratio == 1 ? 1 : 1 + r.Bi() * 0.18) * norm;
			var split = Split * (0.7 + 0.6 * r.Unit()) * Math.Sqrt(ratio);
			if (Split > 0)
			{
				Add(y, f - split / 2, a * 0.6, t60 * t, tc, r.Unit() * 0.1);
				Add(y, f + split / 2, a * 0.4, t60 * t * 0.93, tc, r.Unit() * 0.1);
			}
			else Add(y, f, a, t60 * t, tc, 0);
		}
		if (Bloom > 0) // die Röhre unter dem Stab nimmt den Grundton auf und gibt ihn etwas später zurück
		{
			double p = 0, w = f0 / SR, d = Decay(t60 * 1.1), e = Bloom, up = 0, k = 1 - Math.Exp(-1 / (0.012 * SR));
			for (var i = 0; i < len; i++) { up += (1 - up) * k; y[i] += (float)(SinT(p + 0.02) * e * up); p += w; e *= d; }
		}
		Noises(y, vel, r);
		if (Tremolo > 0)
		{
			var p = r.Unit();
			for (var i = 0; i < len; i++) y[i] *= (float)(1 - Tremolo * (0.5 + 0.5 * SinT(p + TremoloHz * i / SR)));
		}
		if (Damp > 0)
		{
			var end = S(dur);
			var d = Decay(Damp);
			var e = 1.0;
			for (var i = end; i < len; i++) { y[i] = (float)(y[i] * e); e *= d; }
		}
		var fade = Math.Min(S(0.01), len);
		for (var i = 0; i < fade; i++) y[len - 1 - i] *= (float)i / fade;
		return y;
	}

	void Noises(float[] y, double vel, Rng r)
	{
		var n = new Noise(r);
		if (Knock > 0)
		{
			var bp = Biquad.Band(KnockHz * (1 + r.Bi() * 0.06), 1.1);
			double d = Decay(KnockT), e = Knock * 5 * vel;
			for (var i = 0; i < Math.Min(y.Length, S(KnockT * 1.5)); i++) { y[i] += (float)(bp.Run(n.White()) * e * Math.Min(1, i / 20.0)); e *= d; }
		}
		if (Click > 0)
		{
			var hp = Biquad.Band(ClickHz, 2.5);
			double d = Decay(0.006), e = Click * 6;
			for (var i = 0; i < Math.Min(y.Length, S(0.012)); i++) { y[i] += (float)(hp.Run(n.White()) * e); e *= d; }
		}
	}

	/// Eine gedämpfte Schwingung dazugeben; weicher Beginn über die Kontaktzeit.
	public static void Add(float[] y, double f, double a, double t60, double tc, double phase, int at = 0)
	{
		if (f < 10 || f > SR * 0.47) return;
		double w = TAU * f / SR, d = Decay(t60), c = Math.Cos(w) * d, s = Math.Sin(w) * d;
		double re = Math.Cos(TAU * phase) * a, im = Math.Sin(TAU * phase) * a;
		var up = Math.Max(1, S(tc * 0.6));
		var stop = Math.Min(y.Length, at + S(t60 * 1.25) + up);
		for (var i = at; i < stop; i++)
		{
			var k = i - at < up ? (i - at + 0.5) / up : 1;
			y[i] += (float)(im * k);
			(re, im) = (re * c - im * s, re * s + im * c);
		}
	}
}
