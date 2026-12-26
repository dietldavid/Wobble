namespace Klang;

/// Einstimmige Instrumente mit durchgehendem Luftstrom: Holz, Blech, Pfeifen. Eine Phrase wird am Stück
/// gerechnet, Tonhöhe, Druck und Klangfarbe laufen über die Notengrenzen weiter. Mehrere Stimmen gleichzeitig
/// verteilen sich auf mehrere Spieler.
public sealed class Blas : Instrument
{
	/// Teiltonstärke aus Nummer, Grundton und Druck (0..1).
	public Func<int, double, double, double> Partial;
	public int Max = 26;
	public double Attack = 0.035, Release = 0.075, Slur = 0.016, Dip = 0.22, Tongue = 0.6;
	public double Vib = 12, VibHz = 5.2, VibLate = 0.28, VibAmp = 0.05;
	public double Scoop = -18, ScoopT = 0.045;
	public double Breath = 0.02, BreathHz = 3000, Air = 0.03, Chiff = 0.05;
	public double Wander = 3;      ///< Tonhöhe wandert, Cent
	public double Swell = 0.12;    ///< lange Töne schwellen an
	public double Hold = 0.9;      ///< Druck nach dem Anblasen
	public int Players = 1;
	public double Tune = 5, Loose = 0.012, Wide = 0.35;
	public double Staccato = 0.11;
	public double Bloom = 0;       ///< Höhen kommen beim Anblasen später (Blech), in s

	static double Bump(double f, double fc, double oct, double db)
	{
		var x = Math.Log2(f / fc) / oct;
		return Math.Pow(10, db / 20 * Math.Exp(-x * x));
	}
	static double Roll(double f, double fc, double order) => 1 / Math.Sqrt(1 + Math.Pow(f / fc, 2 * order));

	public static Blas Klarinette() => new()
	{
		Partial = (h, f0, lev) =>
		{
			var f = h * f0;
			var reg = 0.06 + 0.8 * Smooth(280, 760, f0);
			var a = (h & 1) == 1 ? (h == 1 ? 1 : 0.6 * Math.Pow(h / 3.0, -1.05)) : reg * 0.3 * Math.Pow(h / 2.0, -0.8);
			return a * Roll(f, 1300 + 2700 * lev, 1.9) * Bump(f, 1500, 0.8, 2);
		},
		Attack = 0.03, Release = 0.06, Vib = 5, Breath = 0.012, BreathHz = 3500, Air = 0.02, Chiff = 0.03, Scoop = -14, Wander = 2.5, Dip = 0.15,
	};
	public static Blas Floete() => new()
	{
		Partial = (h, f0, lev) => h switch { 1 => 1, 2 => 0.16 + 0.34 * lev, 3 => 0.03 + 0.2 * lev, 4 => 0.01 + 0.08 * lev, 5 => 0.04 * lev, 6 => 0.02 * lev, _ => 0 },
		Max = 6, Attack = 0.045, Release = 0.09, Vib = 14, VibAmp = 0.12, Breath = 0.05, BreathHz = 4200, Air = 0.1, Chiff = 0.12, Scoop = -10,
	};
	/// Gepfiffen, wie jemand, der gute Laune hat.
	public static Blas Pfeifen() => new()
	{
		Partial = (h, f0, lev) => h switch { 1 => 1, 2 => 0.018, 3 => 0.006, _ => 0 },
		Max = 3, Attack = 0.028, Release = 0.06, Slur = 0.026, Vib = 16, VibHz = 5.6, VibLate = 0.16, Breath = 0.022, BreathHz = 5200, Air = 0.12, Chiff = 0.05, Scoop = -45, ScoopT = 0.05, Wander = 5,
	};
	public static Blas Oboe() => new()
	{
		Partial = (h, f0, lev) => Math.Pow(h, -0.35) * Bump(h * f0, 1050, 0.7, 9) * Bump(h * f0, 2900, 0.4, 6) * Roll(h * f0, 2300 + 2200 * lev, 2.2),
		Attack = 0.025, Vib = 11, Breath = 0.006, Air = 0.01, Chiff = 0.02,
	};
	public static Blas Fagott() => new()
	{
		Partial = (h, f0, lev) => Math.Pow(h, -0.3) * Bump(h * f0, 460, 0.75, 11) * Bump(h * f0, 1180, 0.45, 4) * Roll(h * f0, 900 + 1900 * lev, 2.2),
		Max = 34, Attack = 0.022, Release = 0.05, Vib = 7, Breath = 0.01, BreathHz = 1800, Air = 0.02, Chiff = 0.05, Staccato = 0.1,
	};
	public static Blas Horn(int players = 1) => new()
	{
		Partial = (h, f0, lev) => Math.Pow(h, -0.35) * Bump(h * f0, 430, 1.0, 7) * Roll(h * f0, 430 + 1900 * Math.Pow(lev, 1.7), 2.1),
		Max = 30, Attack = 0.055, Release = 0.12, Slur = 0.022, Vib = 6, VibHz = 4.8, Breath = 0.006, BreathHz = 1500, Air = 0.015, Chiff = 0.03, Scoop = -25, ScoopT = 0.05, Bloom = 0.03, Players = players, Swell = 0.22,
	};
	public static Blas Trompete(int players = 1) => new()
	{
		Partial = (h, f0, lev) => Bump(h * f0, 1150, 0.9, 6) * Roll(h * f0, 1300 + 4300 * Math.Pow(lev, 1.5), 1.9),
		Max = 30, Attack = 0.022, Release = 0.07, Vib = 9, VibHz = 5.4, VibLate = 0.35, Breath = 0.006, Air = 0.012, Chiff = 0.04, Scoop = -30, ScoopT = 0.03, Bloom = 0.02, Players = players,
	};
	/// Trompete mit Dämpfer: näselnd und frech.
	public static Blas Gestopft() => new()
	{
		Partial = (h, f0, lev) =>
		{
			var f = h * f0;
			return Math.Min(1, Math.Pow(f / 1100, 1.1)) * Bump(f, 1650, 0.45, 11) * Bump(f, 3300, 0.35, 8) * Roll(f, 3200 + 2600 * lev, 2.4);
		},
		Max = 32, Attack = 0.02, Release = 0.05, Vib = 14, VibLate = 0.2, Breath = 0.004, Air = 0.01, Chiff = 0.03, Scoop = -40, ScoopT = 0.04, Bloom = 0.012,
	};
	public static Blas Posaune(int players = 1) => new()
	{
		Partial = (h, f0, lev) => Bump(h * f0, 540, 0.9, 6) * Roll(h * f0, 620 + 3200 * Math.Pow(lev, 1.8), 1.9),
		Max = 36, Attack = 0.03, Release = 0.08, Slur = 0.035, Vib = 7, Breath = 0.006, Air = 0.01, Chiff = 0.04, Scoop = -30, ScoopT = 0.04, Bloom = 0.025, Players = players,
	};
	public static Blas Tuba() => new()
	{
		Partial = (h, f0, lev) => Math.Pow(h, -0.2) * Bump(h * f0, 235, 1.1, 7) * Roll(h * f0, 300 + 1050 * Math.Pow(lev, 1.5), 1.9),
		Max = 34, Attack = 0.028, Release = 0.07, Vib = 4, Breath = 0.012, BreathHz = 700, Air = 0.015, Chiff = 0.07, Scoop = -35, ScoopT = 0.035, Bloom = 0.018, Staccato = 0.13,
	};
	/// Singende Säge/Wal: gleitet lange zwischen den Tönen, fast nur Grundton mit wandernden Formanten.
	public static Blas Wal() => new()
	{
		Partial = (h, f0, lev) => (h == 1 ? 1 : h == 2 ? 0.45 : h == 3 ? 0.32 : 0.5 * Math.Pow(h, -1.1)) * Bump(h * f0, 520, 0.6, 6) * Bump(h * f0, 1300, 0.4, 5) * Roll(h * f0, 700 + 1500 * lev, 2),
		Max = 16, Attack = 0.16, Release = 0.35, Slur = 0.11, Dip = 0.05, Tongue = 0.1, Vib = 26, VibHz = 4.3, VibLate = 0.35, VibAmp = 0.14, Breath = 0.012, BreathHz = 900, Air = 0.05, Chiff = 0,
		Scoop = -160, ScoopT = 0.14, Wander = 9, Swell = 0.25,
	};

	public override void Play(IReadOnlyList<Ton> tones, Buf to, bool loop, Rng rng)
	{
		if (tones.Count == 0) return;
		// Stimmen verteilen: jede Note an den Spieler, der frei ist und am nächsten liegt
		var lanes = new List<List<Ton>>();
		foreach (var t in tones.OrderBy(t => t.T).ThenBy(t => -t.Midi))
		{
			var best = lanes.Where(l => l[^1].T + l[^1].Dur <= t.T + 0.015).OrderBy(l => Math.Abs(l[^1].Midi - t.Midi)).FirstOrDefault();
			if (best == null) lanes.Add(best = new());
			best.Add(t);
		}
		var jobs = new List<(List<Ton> phrase, Rng r, double pan, double late, double cents, double gain)>();
		var norm = 1 / Math.Sqrt(Players);
		for (var li = 0; li < lanes.Count; li++)
			for (var p = 0; p < Players; p++)
			{
				var side = Players > 1 ? ((p + 0.5) / Players * 2 - 1) * Wide : lanes.Count > 1 ? ((li + 0.5) / lanes.Count * 2 - 1) * Wide * 0.6 : 0;
				var cents = Players > 1 ? Tune * rng.Bi() : 0;
				List<Ton> cur = null;
				foreach (var t in lanes[li])
				{
					if (cur == null || cur[^1].T + cur[^1].Dur < t.T - 0.02 || cur[^1].Has('s'))
					{
						cur = new();
						jobs.Add((cur, rng.Fork(), Pan + side, Late + rng.Gauss() * Human + (Players > 1 ? Math.Abs(rng.Gauss()) * Loose : 0), cents, norm));
					}
					cur.Add(t);
				}
			}
		var done = new float[jobs.Count][];
		Parallel.For(0, jobs.Count, i => done[i] = Phrase(jobs[i].phrase, jobs[i].cents, jobs[i].r));
		for (var i = 0; i < jobs.Count; i++)
		{
			var at = S(jobs[i].phrase[0].T + jobs[i].late);
			to.AddPan(done[i], jobs[i].gain, jobs[i].pan, loop ? at : Math.Max(0, at), loop);
		}
	}

	float[] Phrase(List<Ton> p, double cents, Rng r)
	{
		const int H = 32;
		var t0 = p[0].T;
		double End(Ton t) => t.Has('s') ? Math.Min(t.Dur, Staccato) : t.Dur;
		var end = p[^1].T - t0 + End(p[^1]);
		var steps = (int)((end + Release * 5 + 0.03) * SR / H) + 2;
		var y = new float[steps * H];
		double lev = 0, pitch = p[0].Midi, phase = r.Unit(), noisePhase = r.Unit();
		double dt = (double)H / SR, bright = 0;
		var vibHz = VibHz * (1 + 0.06 * r.Bi());
		var vibP = r.Unit();
		var wander = new Drift(r, 1.3);
		var shake = new Drift(r, 3.1);
		var noise = new Noise(r);
		var bp = new Svf();
		bp.Set(BreathHz, 0.7);
		OnePole air = new(90), air2 = new(90);
		var amp = new float[Max + 1];
		var next = new float[Max + 1];
		var vel = p.Select(t => Clamp(t.Vel * (1 + r.Gauss() * VelHuman), 0.05, 1.1)).ToArray();
		var k = 0;
		var chiff = 0.0;
		var fresh = true;
		var ph = new double[H];
		for (var s = 0; s < steps; s++)
		{
			var t = s * dt;
			while (k + 1 < p.Count && t >= p[k + 1].T - t0) { k++; fresh = true; }
			var n = p[k];
			var into = t - (n.T - t0);
			var tied = k > 0 && p[k - 1].Has('l');
			if (fresh && !tied) chiff = 1;
			fresh = false;
			// Druck
			var dur = End(n);
			var want = 0.0;
			if (into < dur)
			{
				want = vel[k];
				var rel = Clamp(into / Math.Max(dur, 0.05));
				want *= Lerp(1, Hold, Smooth(0.04, 0.18, into));
				if (dur > 0.45) want *= 1 + Swell * Math.Sin(Math.PI * Math.Pow(rel, 0.8)) - Swell * 0.3 * rel;
				if (n.Has('a')) want *= 1 + 0.3 * Math.Exp(-into / 0.06);
				if (k > 0 && into < 0.03) want *= tied ? 1 - Dip : 1 - Tongue * 0.6;
				if (k + 1 < p.Count && !n.Has('l') && dur - into < 0.026) want *= 1 - Tongue;
			}
			var rate = want > lev ? Attack * (n.Has('a') ? 0.6 : 1) : into >= dur ? Release : 0.03;
			lev += (want - lev) * (1 - Math.Exp(-dt / (rate * 0.45)));
			// Klangfarbe folgt dem Druck, beim Blech etwas verspätet
			bright += (lev - bright) * (Bloom > 0 ? 1 - Math.Exp(-dt / Bloom) : 1);
			// Tonhöhe
			var target = n.Midi;
			if (n.Has('g') && k + 1 < p.Count) target = Lerp(n.Midi, p[k + 1].Midi, Smooth(0.35, 1, into / Math.Max(dur, 0.01)));
			var glide = tied ? Slur : 0.004;
			pitch += (target - pitch) * (1 - Math.Exp(-dt / glide));
			var bend = !tied && k == 0 || !tied && into < 0.2 ? Scoop * Math.Exp(-into / ScoopT) : 0;
			var vibIn = Smooth(VibLate * 0.4, VibLate * 1.8, into) * Clamp((dur - 0.12) / 0.2);
			var vib = SinT(vibP + vibHz * t);
			var m = pitch + (cents + bend + Vib * vibIn * vib + Wander * wander.At(t)) / 100;
			var f0 = Hz(m);
			var gain = Math.Pow(Math.Max(lev, 0) / 0.7, 1.25) * (1 + VibAmp * vibIn * vib) * (1 + 0.035 * shake.At(t));
			// Teiltöne
			double sum = 0;
			for (var h = 1; h <= Max; h++)
			{
				var a = h * f0 < SR * 0.44 ? Partial(h, f0, Clamp(bright * (1 + 0.06 * shake.At(t + 7)))) : 0;
				next[h] = (float)a;
				var e = Ear(h * f0) * a;
				sum += e * e;
			}
			var g = (float)(gain * 0.14 / Math.Sqrt(sum + 1e-9));
			for (var h = 1; h <= Max; h++) next[h] *= g;
			if (s == 0) Array.Clear(amp);
			var inc = f0 / SR;
			for (var i = 0; i < H; i++) { ph[i] = phase; phase += inc; }
			phase -= Math.Floor(phase);
			var o = s * H;
			for (var h = 1; h <= Max; h++)
			{
				if (amp[h] < 1e-6f && next[h] < 1e-6f) continue;
				float a = amp[h], da = (next[h] - amp[h]) / H;
				for (var i = 0; i < H; i++) { y[o + i] += SinT(ph[i] * h) * a; a += da; }
				amp[h] = next[h];
			}
			// Atem: breit und als Rauheit um den Grundton
			chiff *= Math.Exp(-dt / 0.022);
			var wide = Breath * Math.Sqrt(Math.Max(lev, 0)) + Chiff * chiff * Math.Max(want, lev);
			var narrow = Air * gain;
			for (var i = 0; i < H; i++)
			{
				var w = noise.White();
				bp.Run(w);
				y[o + i] += (float)(bp.Bp * wide * 0.5 + air2.Low(air.Low(w)) * SinT(ph[i] + noisePhase) * narrow * 1.6);
			}
		}
		var fade = Math.Min(S(0.01), y.Length);
		for (var i = 0; i < fade; i++) y[y.Length - 1 - i] *= (float)i / fade;
		return y;
	}
}
