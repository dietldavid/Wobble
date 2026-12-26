namespace Klang;

/// Gezupfte Saite: Verzögerungsschleife mit Verlustfilter (Karplus-Strong), zwei leicht verstimmte
/// Schwingungsebenen, Zupfstelle, weiche oder harte Fingerkuppe und ein Korpus aus Resonanzen.
public sealed class Saite : Struck
{
	public double T60 = 1.2, Ref = 60, Track = 0.5; ///< Ausklingen des Grundtons bei Ref; Track = Kürzung je Oktave nach oben
	public double Bright = 0.25, BrightHz = 4500;   ///< Ausklingen bei BrightHz als Anteil von T60
	public double Pluck = 0.22, Soft = 2600, Nail = 0.12; ///< Zupfstelle, Fingerkuppe (Hz), Geräuschanteil
	public double Stiff = 0;                        ///< Steifigkeit (Allpasskette)
	public double Beat = 0.8;                       ///< Verstimmung der beiden Ebenen in Cent
	public double Damp = 0.09;                      ///< Abdämpfen am Notenende
	public double Direct = 0.6, Thump = 0.0, ThumpHz = 110;
	public bool Pairs;                              ///< doppelte Saiten wie bei der Mandoline
	public (double f, double q, double g)[] Body = Array.Empty<(double, double, double)>();

	// --- fertige Instrumente ---

	/// Streicher, gezupft. Tief: Cello, Mitte: Bratsche, hoch: Geigen.
	public static Saite Pizz(int players = 3) => new()
	{
		T60 = 0.62, Ref = 60, Track = 0.55, Bright = 0.16, Pluck = 0.27, Soft = 2300, Nail = 0.1, Beat = 1.5, Damp = 0.16,
		Direct = 0.42, Thump = 0.16, ThumpHz = 185, Players = players, Loose = 0.009, Tune = 5, Wide = 0.3,
		Body = new[] { (196.0, 7.0, 0.75), (282, 9, 0.8), (455, 8, 0.9), (560, 9, 0.6), (820, 7, 0.42), (1150, 6, 0.35), (2400, 3, 0.4), (3300, 4, 0.2) },
	};

	public static Saite Harfe() => new()
	{
		T60 = 3.6, Ref = 60, Track = 0.62, Bright = 0.2, BrightHz = 4000, Pluck = 0.42, Soft = 2500, Nail = 0.05, Beat = 0.7, Damp = 1.6,
		Direct = 0.75, Thump = 0.07, ThumpHz = 150, KeyPan = 0.45, KeyMid = 69,
		Body = new[] { (165.0, 4.0, 0.35), (248, 5, 0.4), (410, 4, 0.4), (640, 4, 0.3), (1050, 3, 0.25), (2100, 2.5, 0.22) },
	};

	public static Saite Ukulele() => new()
	{
		T60 = 1.05, Ref = 67, Track = 0.45, Bright = 0.2, Pluck = 0.3, Soft = 3300, Nail = 0.14, Beat = 1.6, Damp = 0.12,
		Direct = 0.45, Thump = 0.14, ThumpHz = 240,
		Body = new[] { (235.0, 6.0, 0.35), (412, 9, 1.0), (575, 9, 0.6), (870, 7, 0.55), (1420, 5, 0.4), (2300, 4, 0.35), (3600, 3, 0.2) },
	};

	public static Saite Mandoline() => new()
	{
		T60 = 1.1, Ref = 72, Track = 0.5, Bright = 0.42, BrightHz = 6000, Pluck = 0.16, Soft = 6500, Nail = 0.2, Beat = 1.0, Damp = 0.1, Pairs = true,
		Direct = 0.5, Thump = 0.08, ThumpHz = 230,
		Body = new[] { (215.0, 6.0, 0.4), (395, 7, 0.6), (690, 6, 0.55), (1250, 5, 0.6), (2350, 4, 0.5), (4200, 3, 0.3) },
	};

	/// Banjo: kurzer, trockener Klang über einem Fell.
	public static Saite Banjo() => new()
	{
		T60 = 0.75, Ref = 64, Track = 0.45, Bright = 0.36, BrightHz = 6000, Pluck = 0.12, Soft = 6000, Nail = 0.16, Beat = 0.8, Damp = 0.08,
		Direct = 0.32, Thump = 0.16, ThumpHz = 285,
		Body = new[] { (290.0, 3.2, 0.5), (520, 3, 0.65), (830, 2.6, 0.8), (1400, 2.2, 0.7), (2500, 2, 0.55), (4300, 2, 0.3) },
	};

	public static Saite Kontrabass() => new()
	{
		T60 = 1.9, Ref = 36, Track = 0.5, Bright = 0.12, BrightHz = 2500, Pluck = 0.24, Soft = 1500, Nail = 0.07, Beat = 1.2, Damp = 0.13, Stiff = 0.12,
		Direct = 0.75, Thump = 0.22, ThumpHz = 92,
		Body = new[] { (62.0, 3.0, 0.4), (102, 5, 0.6), (178, 5, 0.6), (240, 5, 0.5), (420, 4, 0.55), (700, 4, 0.45), (1300, 3, 0.3) },
	};

	/// Gitarrenähnlich, warm; für Begleitung am Abend.
	public static Saite Gitarre() => new()
	{
		T60 = 2.6, Ref = 52, Track = 0.5, Bright = 0.18, BrightHz = 4500, Pluck = 0.24, Soft = 2900, Nail = 0.08, Beat = 0.9, Damp = 0.2,
		Direct = 0.55, Thump = 0.12, ThumpHz = 105,
		Body = new[] { (104.0, 9.0, 0.7), (205, 10, 0.75), (300, 8, 0.45), (410, 7, 0.45), (780, 5, 0.35), (1500, 4, 0.3), (2700, 3, 0.25) },
	};

	protected override float[] Make(double midi, double dur, double vel, string art, Rng r)
	{
		var f0 = Hz(midi);
		var t60 = T60 * Math.Pow(2, -(midi - Ref) / 12 * Track);
		if (art.Contains('s')) t60 *= 0.55;
		var ring = art.Contains('s') ? Math.Min(dur, 0.16) : dur;
		var len = Math.Min(S(Math.Min(t60 * 1.1, ring + Damp * 1.3) + 0.05), S(9));
		len = Math.Max(len, S(0.2));
		var y = new float[len];
		var pos = Clamp(Pluck * (1 + r.Bi() * 0.12), 0.05, 0.5);
		var soft = Soft * Math.Pow(vel / 0.7, 0.9) * (1 + r.Bi() * 0.08);
		var strings = Pairs ? 4 : 2;
		for (var s = 0; s < strings; s++)
		{
			var plane = s & 1;
			var cents = (plane == 0 ? -0.5 : 0.5) * Beat + (Pairs ? (s < 2 ? -2.6 : 2.6) * (1 + 0.2 * r.Bi()) : 0);
			var amp = (plane == 0 ? 0.75 : 0.42) * (Pairs ? 0.7 : 1);
			// die zweite Ebene schwingt schwächer, aber länger: der Ton klingt erst schnell, dann langsam ab
			String(y, f0 * Cents(cents), t60 * (plane == 0 ? 0.72 : 1.15), pos, soft, amp, Pairs && s >= 2 ? S(0.0012) : 0, r);
		}
		// Klopfen des Korpus beim Zupfen
		if (Thump > 0)
		{
			var n = new Noise(r);
			var bp = Biquad.Band(ThumpHz, 2.2);
			var bp2 = Biquad.Band(ThumpHz * 2.7, 2.5);
			var d = Decay(0.09);
			var e = 1.0;
			for (var i = 0; i < Math.Min(len, S(0.14)); i++)
			{
				var w = i < 60 ? n.White() * (1 - i / 60.0) * 3 : 0;
				y[i] += (float)((bp.Run(w) * 2.2 + bp2.Run(w)) * Thump * vel * e);
				e *= d;
			}
		}
		// Korpus
		var bank = new Biquad[Body.Length];
		for (var k = 0; k < bank.Length; k++) bank[k] = Biquad.Band(Body[k].f, Body[k].q);
		var hp = Biquad.High(Math.Min(f0 * 0.6, 60));
		for (var i = 0; i < len; i++)
		{
			var x = hp.Run(y[i]);
			var o = x * Direct;
			for (var k = 0; k < bank.Length; k++) o += bank[k].Run(x) * Body[k].g;
			y[i] = (float)o;
		}
		// Abdämpfen
		var end = S(ring);
		if (end < len)
		{
			var d = Decay(Damp);
			var e = 1.0;
			for (var i = end; i < len; i++) { y[i] = (float)(y[i] * e); e *= d; }
		}
		var f = Math.Min(S(0.012), len);
		for (var i = 0; i < f; i++) y[len - 1 - i] *= (float)i / f;
		return y;
	}

	void String(float[] to, double f0, double t60, double pos, double soft, double amp, int late, Rng r)
	{
		double period = SR / f0, w0 = TAU * f0 / SR, wh = TAU * BrightHz / SR;
		var hiT = Math.Max(t60 * Bright * Math.Pow(f0 / Hz(Ref), 0.25), 0.02);
		double g0 = Math.Pow(10, -3 / (f0 * t60)), gh = Math.Pow(10, -3 / (f0 * hiT)), q = gh / g0;
		double c0 = 1 - Math.Cos(w0), ch = 1 - Math.Cos(wh);
		var b0 = Clamp((1 - q) / (2 * Math.Max(ch - q * c0, 1e-6)), 0, 0.249);
		var b1 = 1 - 2 * b0;
		var g = Math.Min(g0 / (1 - 2 * b0 * c0), 0.99995);
		// Allpasskette für steife Saiten: hohe Teiltöne laufen schneller um
		const int AP = 4;
		var a = -Stiff;
		var stiffDelay = 0.0;
		if (Stiff > 0)
		{
			// Phasenlaufzeit eines Allpasses (a + z^-1) / (1 + a z^-1) bei w0
			var ph = -Math.Atan2(Math.Sin(w0), a + Math.Cos(w0)) + Math.Atan2(a * Math.Sin(w0), 1 + a * Math.Cos(w0));
			stiffDelay = -ph / w0 * AP;
		}
		var need = period - 1 - stiffDelay;
		var d = Math.Max(2, (int)Math.Floor(need - 0.5));
		var frac = need - d;
		var c = Math.Sin((1 - frac) * w0 / 2) / Math.Sin((1 + frac) * w0 / 2);
		// Anregung: die angezupfte Saite schnellt zurück, das ergibt einen Rechteckpuls so lang wie der Weg zur Zupfstelle
		var n0 = (int)Math.Round(period);
		var exc = new double[Math.Max(n0 * 2, 64) + S(0.002)];
		var hold = Math.Max(1.0, pos * period);
		for (var i = 0; i < n0; i++) exc[i] = Clamp(hold - i, 0, 1) - hold / period;
		var noise = new Noise(r);
		for (var i = 0; i < n0; i++) exc[i] += noise.White() * Nail * 0.6;
		OnePole l1 = new(soft), l2 = new(soft * 1.6);
		for (var i = 0; i < exc.Length; i++) exc[i] = l2.Low(l1.Low(exc[i]));
		var line = new double[d];
		double x1 = 0, x2 = 0, px = 0, py = 0;
		Span<double> sx = stackalloc double[AP], sy = stackalloc double[AP];
		var at = 0;
		for (var i = 0; i < to.Length - late; i++)
		{
			var v = line[at];
			var s = g * (b1 * x1 + b0 * (v + x2));
			x2 = x1;
			x1 = v;
			if (Stiff > 0)
				for (var k = 0; k < AP; k++)
				{
					var o = a * s + sx[k] - a * sy[k];
					sx[k] = s;
					sy[k] = o;
					s = o;
				}
			var y = c * s + px - c * py;
			px = s;
			py = y;
			if (i < exc.Length) y += exc[i];
			line[at] = y;
			if (++at == d) at = 0;
			to[i + late] += (float)(y * amp);
		}
	}
}
