namespace Klang;

/// Bauplan eines Tons: Zahl der Varianten, Schleife, Tonhöhe (0 = ungestimmt), Lautheit gegenüber den anderen.
public sealed record Klangart(int Count, Func<Rng, int, Buf> Make, double Loud = 0, bool Loop = false, double Midi = 0, bool Stereo = false);

public static partial class Toene_
{
	/// Lautheit im lautesten Zehntel, passend zu den alten Tönen aus sfx.gd (-6 bis -10 LUFS).
	public const double LAUT = -9.5;
	/// Gestimmte Töne sind alle auf C5 gestimmt, siehe Sfx.note().
	public const int STIMMTON = 72;

	public static readonly Dictionary<string, Klangart> Alle = new()
	{
		["kipp_fest"] = new(3, KippFest, -4), ["kipp_fluessig"] = new(3, KippFluessig, -4),
		["wal_1"] = new(2, (r, k) => WalRuf(r, 2.4, new[] { (0.0, 45.0), (0.7, 45.3), (1.2, 52), (2.0, 52) }, new[] { (0.0, 0), (1.0, 1), (2.0, 2) })),
		["wal_2"] = new(2, (r, k) => WalRuf(r, 2.0, new[] { (0.0, 50.0), (0.5, 47), (1.0, 50), (1.5, 57), (1.8, 59) }, new[] { (0.0, 1), (0.8, 0), (1.6, 3) })),
		["wal_3"] = new(2, (r, k) => WalRuf(r, 3.8, new[] { (0.0, 57.0), (0.8, 59), (1.5, 66), (2.4, 64), (3.0, 57), (3.6, 50) }, new[] { (0.0, 1), (1.4, 2), (2.6, 1), (3.6, 0) })),
		["wal_ha"] = new(2, (r, k) => Luftholen(r, 0.55, 48, 55, 0)), ["wal_haa"] = new(2, (r, k) => Luftholen(r, 1.0, 50, 62, 1)), ["wal_hatschi"] = new(2, Hatschi, 1.5),
		["haut_knack"] = new(4, HautKnack, -1), ["haut_reiss"] = new(2, HautReiss, 1),
		["fontaene"] = new(1, Fontaene, -5, true), ["strudel"] = new(1, Strudel, -4, true, 0, true),
		["pfeife"] = new(2, Orgelpfeife, -1, false, STIMMTON), ["perle"] = new(2, (r, k) => Fertig(Stab.Perle().One(STIMMTON, 1, 0.7 + 0.2 * k, r), Hall.Glass, 0.16), -1, false, STIMMTON),
		["krabbe_lauf"] = new(4, KrabbeLauf, -5), ["krabbe_fang"] = new(3, KrabbeFang),
		["kaugummi_roll"] = new(1, KaugummiRoll, -5, true), ["kaugummi_platz"] = new(3, KaugummiPlatz, 1),
		["zahnrad"] = new(1, Zahnrad, -7, true), ["tick"] = new(2, (r, k) => Schlag(r, "tick"), -8), ["tack"] = new(2, (r, k) => Schlag(r, "tock"), -8),
		["baron_lach"] = new(3, BaronLach), ["baron_ohje"] = new(2, BaronOhje), ["baron_wut"] = new(2, BaronWut, 1),
		["aufblasen"] = new(2, Aufblasen, -2), ["luft_raus"] = new(2, LuftRaus),
		["bett_haut"] = new(1, BettHaut, -9, true, 0, true), ["bett_tief"] = new(1, BettTief, -9, true, 0, true), ["bett_strom"] = new(1, BettStrom, -6, true, 0, true),
		["bett_haus"] = new(1, BettHaus, -9, true, 0, true), ["bett_bauch"] = new(1, BettBauch, -9, true, 0, true), ["bett_abend"] = new(1, BettAbend, -9, true, 0, true),
		["bett_menge"] = new(1, BettMenge, -9, true, 0, true),
	};

	// --- Bausteine ---

	static Buf Fertig(float[] y, Hall h = null, double wet = 0) => Fertig(Buf.Mono(y), h, wet);

	static Buf Fertig(Buf b, Hall h = null, double wet = 0)
	{
		if (h != null)
		{
			var lang = new Buf(b.N + S(Math.Min(h.T60, 1.6)));
			lang.Add(b);
			var nass = h.Wet(lang, false);
			lang.Add(nass, wet);
			b = lang;
		}
		b.L[0] = b.R[0] = 0;
		return b.FadeIn(0.001).Trim(-54, 0.03);
	}

	/// Aus einem längeren Stück eine Schleife machen: Das Ende blendet mit gleicher Leistung in den Anfang.
	static Buf Naht(Buf b, double x)
	{
		var c = S(x);
		var o = b.Slice(0, b.N - c);
		for (var i = 0; i < c; i++)
		{
			float ein = (float)Math.Sin(Math.PI / 2 * i / c), aus = (float)Math.Cos(Math.PI / 2 * i / c);
			o.L[i] = b.L[i] * ein + b.L[o.N + i] * aus;
			o.R[i] = b.R[i] * ein + b.R[o.N + i] * aus;
		}
		return o;
	}

	static Buf Schlag(Rng r, string kind, double midi = 0, double v = 0.8) => Fertig(Schlagzeug.Hit(kind, v, midi, 0.4, r));

	// u, o, a, i, e: Lage, Breite und Stärke der drei Formanten
	static readonly (double f, double b, double g)[][] VOKAL = {
		new[] { (320.0, 90.0, 1.0), (700, 110, 0.35), (2300, 200, 0.05) }, new[] { (460.0, 100.0, 1.0), (820, 120, 0.6), (2500, 200, 0.08) },
		new[] { (760.0, 120.0, 1.0), (1220, 140, 0.7), (2650, 220, 0.25) }, new[] { (300.0, 80.0, 0.8), (2200, 180, 0.6), (3000, 240, 0.4) },
		new[] { (520.0, 100.0, 1.0), (1780, 160, 0.5), (2600, 220, 0.3) } };

	/// Stimme aus Stimmbändern (Sägezahn), Hauch und drei wandernden Formanten. size > 1: größerer Körper.
	static float[] Stimme(Rng r, double len, Func<double, double> midi, Func<double, double> amp, (double t, int v)[] vokale, double size = 1, double air = 0.05, double rough = 0)
	{
		var y = new float[S(len)];
		var n = new Noise(r);
		var f = new Svf[3];
		var g = new double[3];
		var zittern = new Drift(r, 5);
		double p = r.Unit(), glatt = 0, a = 0, hz = 0;
		for (var i = 0; i < y.Length; i++)
		{
			var t = (double)i / SR;
			if ((i & 31) == 0)
			{
				var j = 0;
				while (j < vokale.Length - 2 && t >= vokale[j + 1].t) j++;
				var k = vokale.Length < 2 ? 0 : Smooth(vokale[j].t, vokale[j + 1].t, t);
				var (v0, v1) = (VOKAL[vokale[j].v], VOKAL[vokale[Math.Min(j + 1, vokale.Length - 1)].v]);
				for (var q = 0; q < 3; q++)
				{
					var ff = Lerp(v0[q].f, v1[q].f, k) / size;
					f[q].Set(ff, ff / (Lerp(v0[q].b, v1[q].b, k) / size));
					g[q] = Lerp(v0[q].g, v1[q].g, k);
				}
				hz = Hz(midi(t) + zittern.At(t) * 0.15);
				a = Math.Max(0, amp(t));
			}
			var d = hz / SR;
			p += d;
			if (p >= 1) p -= 1;
			var saw = 2 * p - 1;
			if (p < d) { var u = p / d; saw -= u + u - u * u - 1; }
			else if (p > 1 - d) { var u = (p - 1) / d; saw -= u * u + u + u + 1; }
			if (rough > 0) saw *= 1 - rough * (0.5 + 0.5 * SinT(t * 31 + 0.3 * zittern.At(t * 3)));
			glatt += (saw - glatt) * Math.Min(1, 5 * d + 0.03); // Stimmbänder sind oben weich
			var x = glatt + n.White() * air;
			var sum = 0.18 * glatt;
			for (var q = 0; q < 3; q++) { f[q].Run(x); sum += f[q].Bp * g[q]; }
			y[i] = (float)(sum * a);
		}
		return y;
	}

	static void Blasen(float[] y, Rng r, int n, double from, double to, double lo, double hi, double gain, bool wrap = false)
	{
		for (var i = 0; i < n; i++)
			Buf.AddMono(y, Schlagzeug.Hit("bubble", 0.7, r.Range(lo, hi), 0.3, r), gain * r.Range(0.35, 1), S(r.Range(from, to)), wrap);
	}

	/// Rauschen mit wandernder Farbe und Stärke.
	static void Wind(float[] y, Rng r, Func<double, double> hz, double q, Func<double, double> amp)
	{
		var n = new Noise(r);
		var s = new Svf();
		var a = 0.0;
		for (var i = 0; i < y.Length; i++)
		{
			if ((i & 31) == 0) { var t = (double)i / SR; s.Set(hz(t), q); a = amp(t); }
			s.Run(n.White());
			y[i] += (float)(s.Bp * a);
		}
	}

	// --- Pudding ---

	/// Zusatzschicht beim Kippen: Der Pudding zieht an, das Wackeln wird schneller und steht mit einem Klopfen still.
	static Buf KippFest(Rng r, int k)
	{
		var y = new float[S(0.6)];
		double p = 0, q = 0, f = r.Range(150, 170);
		for (var i = 0; i < S(0.24); i++)
		{
			var t = (double)i / SR;
			q += (14 + 120 * t) / SR;
			p += f * (1 + 1.6 * t / 0.24) * (1 + 0.16 * (1 - t / 0.24) * SinT(q)) / SR;
			y[i] += (float)(SinT(p) * Math.Min(1, t * 80) * Math.Min(1, (0.24 - t) * 60) * 0.5);
		}
		for (var i = 0; i < 9; i++) Schlagzeug.Hiss(y, r, r.Range(1800, 3400), 3, 0.35, 0.012, 0.2 * Math.Sqrt(i / 9.0));
		Buf.AddMono(y, Schlagzeug.Hit("wood", 0.8, 62 + k, 0.2, r), 0.9, S(0.225), false);
		Schlagzeug.Sweep(y, 210, 120, 0.02, 0.8, 0.14, 0.225);
		return Fertig(y);
	}

	/// Zusatzschicht beim Kippen: ein Schmelzer nach unten, das Wackeln wird langsam und gluckst nach.
	static Buf KippFluessig(Rng r, int k)
	{
		var y = new float[S(0.8)];
		double p = 0, q = 0, f = r.Range(400, 440);
		for (var i = 0; i < S(0.42); i++)
		{
			var t = (double)i / SR;
			q += (26 - 44 * t) / SR;
			p += f * Math.Exp(-t * 3.4) * (1 + 0.2 * t / 0.42 * SinT(q)) / SR;
			y[i] += (float)(SinT(p) * Math.Min(1, t * 120) * Math.Pow(1 - t / 0.42, 0.7) * 0.8);
		}
		Schlagzeug.Hiss(y, r, 900, 0.8, 0.5, 0.22, 0.02, 0.04, 350);
		Blasen(y, r, 5, 0.12, 0.45, 55, 74, 0.7);
		return Fertig(y);
	}

	/// Riss in der Haut: ein paar trockene Knackser und ein kurzes Ziehen von Leder.
	static Buf HautKnack(Rng r, int k)
	{
		var y = new float[S(0.5)];
		var at = 0.002;
		for (var i = 0; i < 4 + k; i++)
		{
			var g = i == 0 ? 1 : r.Range(0.25, 0.7);
			Schlagzeug.Hiss(y, r, r.Range(1500, 4200), 1.2, 1.6 * g, r.Range(0.008, 0.02), at);
			Schlagzeug.Sweep(y, r.Range(500, 900), r.Range(200, 320), 0.006, 0.7 * g, 0.05, at);
			at += r.Range(0.012, 0.06);
		}
		var leder = Stimme(r, 0.28, t => 50 + 12 * t, t => Math.Sin(Math.PI * Math.Min(1, t / 0.28)) * 0.5, new[] { (0.0, 4) }, 0.8, 0.2, 0.9);
		Buf.AddMono(y, leder, 0.5, S(0.03), false);
		return Fertig(y, Hall.Room, 0.12);
	}

	/// Die Haut bricht: Reißen, das immer dichter und heller wird, dann Schlag, Platsch und Blasen.
	static Buf HautReiss(Rng r, int k)
	{
		var y = new float[S(2.2)];
		for (double t = 0; t < 0.55; t += r.Range(0.3, 1) * Lerp(0.03, 0.004, t / 0.55))
			Schlagzeug.Hiss(y, r, Lerp(900, 3600, t / 0.55) * r.Range(0.8, 1.25), 1.5, 0.5 + 0.9 * t, 0.014, t);
		Wind(y, r, t => 500 + 3200 * t, 1.2, t => t < 0.56 ? 0.5 * t : 0);
		Schlagzeug.Sweep(y, 170, 44, 0.05, 2.0, 0.8, 0.56);
		Schlagzeug.Hiss(y, r, 700, 0.6, 1.8, 0.35, 0.56, 0.002, 260);
		Schlagzeug.Hiss(y, r, 3500, 0.7, 0.7, 0.18, 0.56);
		Blasen(y, r, 16, 0.7, 1.7, 48, 72, 0.5);
		return Fertig(y, Hall.Stage, 0.2);
	}

	// --- Wal ---

	static Buf WalRuf(Rng r, double len, (double t, double v)[] hoehe, (double t, int v)[] vokale)
	{
		var tief = r.Range(-0.6, 0.6);
		double Midi(double t) => Bogen(hoehe, t) + tief + 0.28 * Smooth(0.4, 1.2, t) * SinT(t * 4.6);
		double Amp(double t) => Smooth(0, 0.22, t) * Smooth(len, len - 0.5, t) * (0.8 + 0.2 * SinT(t * 0.9));
		var y = Stimme(r, len, Midi, Amp, vokale, 1.25, 0.05);
		var tiefer = Stimme(r, len, t => Midi(t) - 12, Amp, vokale, 1.7, 0.02, 0.25);
		Buf.AddMono(y, tiefer, 0.45, 0, false);
		Blasen(y, r, 5, len * 0.6, len - 0.3, 58, 76, 0.08);
		return Fertig(y, Hall.Under, 0.38);
	}

	static double Bogen((double t, double v)[] p, double t)
	{
		var j = 0;
		while (j < p.Length - 2 && t >= p[j + 1].t) j++;
		return Lerp(p[j].v, p[j + 1].v, Smooth(p[j].t, p[j + 1].t, t));
	}

	/// „Ha“ und „Haaa“: Luft holen, die Stimme klettert und zittert, stufe 1 bleibt oben hängen.
	static Buf Luftholen(Rng r, double len, double von, double bis, int stufe)
	{
		var y = Stimme(r, len, t => Lerp(von, bis, Math.Pow(t / len, 0.7)) + stufe * 0.7 * SinT(t * 9) * t / len, t => Smooth(0, 0.1, t) * Smooth(len, len - 0.07, t) * (0.45 + 0.55 * t / len), new[] { (0.0, 1), (len * 0.8, 2) }, 1.3, 0.35);
		Wind(y, r, t => 500 + 1500 * t / len, 1.1, t => 0.5 * Smooth(0, 0.08, t) * Smooth(len, len - 0.06, t) * (0.4 + t / len));
		return Fertig(y, Hall.Stage, 0.14);
	}

	/// „Hatschi“: Explosion aus Luft, Stimme von i nach u abwärts, Sprühregen und Nachbeben.
	static Buf Hatschi(Rng r, int k)
	{
		var y = new float[S(2.4)];
		Schlagzeug.Hiss(y, r, 3800, 0.8, 1.3, 0.12, 0.005, 0.01, 5200); // T-sch
		Schlagzeug.Hiss(y, r, 1500, 0.5, 2.0, 0.7, 0.06, 0.01, 500);
		var i = Stimme(r, 0.75, t => 64 + k - 22 * Math.Pow(t / 0.75, 0.8), t => Smooth(0, 0.02, t) * Math.Pow(Math.Max(0, 1 - t / 0.75), 0.8), new[] { (0.0, 3), (0.25, 3), (0.7, 0) }, 1.25, 0.3, 0.3);
		Buf.AddMono(y, i, 1.4, S(0.07), false);
		Schlagzeug.Sweep(y, 150, 38, 0.07, 1.7, 0.9, 0.06);
		for (var n = 0; n < 34; n++) Buf.AddMono(y, Schlagzeug.Hit("drop", 0.6, r.Range(70, 96), 0.2, r), 0.16 * r.Range(0.3, 1), S(0.3 + 1.4 * Math.Pow(r.Unit(), 1.5)), false);
		return Fertig(y, Hall.Big, 0.24);
	}

	// --- Dauertöne ---

	static Buf Fontaene(Rng r, int k)
	{
		var b = new Buf(S(3.6));
		var druck = new Drift(r, 2.2);
		Wind(b.L, r, t => 700 + 160 * druck.At(t), 0.5, t => 0.9 + 0.2 * druck.At(t * 1.7));
		Wind(b.L, r, t => 3200 + 500 * druck.At(t + 9), 0.6, t => 0.35 + 0.1 * druck.At(t * 2.3));
		Wind(b.L, r, _ => 130, 0.9, t => 1.1 + 0.3 * druck.At(t * 3));
		Blasen(b.L, r, 60, 0, 3.5, 58, 88, 0.16);
		Array.Copy(b.L, b.R, b.N);
		return Naht(b, 0.6);
	}

	/// Badewannenabfluss in groß: Das Rauschen kreist einmal je Sekunde durchs Stereobild, darunter gluckst es.
	static Buf Strudel(Rng r, int k)
	{
		var b = new Buf(S(4.7));
		foreach (var (y, seite) in new[] { (b.L, 0.0), (b.R, 0.5) })
		{
			var q = r.Fork();
			Wind(y, q, t => 520 + 260 * SinT(t + seite), 0.8, t => 0.75 + 0.45 * SinT(t + seite));
			Wind(y, q, t => 1900 + 900 * SinT(t + seite + 0.1), 1.0, t => 0.22 + 0.17 * SinT(t + seite));
		}
		var mitte = new float[b.N];
		Wind(mitte, r, t => 75 + 12 * SinT(t * 2), 1.4, t => 1.5 + 0.5 * SinT(t * 2 + 0.2));
		for (var i = 0; i < 26; i++) Schlagzeug.Sweep(mitte, r.Range(90, 160), r.Range(190, 380), 0.06, 0.4 * r.Range(0.4, 1), r.Range(0.09, 0.2), r.Range(0, 4.4), 0.01);
		b.Add(Buf.Mono(mitte));
		return Naht(b, 0.7);
	}

	/// Kaugummikugel: weiches Grollen, das je Umdrehung schwillt; dabei löst sich Klebriges vom Boden.
	static Buf KaugummiRoll(Rng r, int k)
	{
		var b = new Buf(S(3.5));
		Wind(b.L, r, t => 120 + 30 * SinT(t * 2), 0.9, t => 1.2 + 0.7 * SinT(t * 2));
		Wind(b.L, r, _ => 420, 0.8, t => 0.3 + 0.2 * SinT(t * 2 + 0.25));
		var o = Naht(b, 0.5);
		for (var i = 0; i < 12; i++) // zwei Schmatzer je halber Sekunde, über die Naht hinweg
		{
			var y = new float[S(0.25)];
			Schlagzeug.Sweep(y, r.Range(240, 320), r.Range(560, 760), 0.04, 0.55, 0.09, 0, 0.012);
			Schlagzeug.Hiss(y, r, 1900, 2, 0.4, 0.02, 0.07);
			Buf.AddMono(o.L, y, r.Range(0.35, 0.8), S(i * 0.25 + r.Range(0, 0.06)), true);
		}
		Array.Copy(o.L, o.R, o.N);
		return o;
	}

	/// Räderwerk: acht Zähne je Sekunde, dazu ein großes Holzrad.
	static Buf Zahnrad(Rng r, int k)
	{
		var o = new float[S(2)];
		for (var i = 0; i < 16; i++)
		{
			var y = new float[S(0.3)];
			var f = i % 2 == 0 ? 1450 : 1180;
			foreach (var (m, g, t) in new[] { (1.0, 0.5, 0.05), (2.41, 0.4, 0.035), (3.87, 0.25, 0.025) }) Stab.Add(y, f * m * (1 + 0.01 * r.Bi()), g, t, 0.0006, r.Unit());
			Schlagzeug.Hiss(y, r, 2600, 0.9, 0.5, 0.012);
			Buf.AddMono(o, y, (i % 4 == 0 ? 0.75 : 0.5) * r.Range(0.85, 1.1), S(i * 0.125 + r.Range(0, 0.004)), true);
		}
		for (var i = 0; i < 4; i++) Buf.AddMono(o, Schlagzeug.Hit("wood", 0.7, i % 2 == 0 ? 50 : 45, 0.3, r), 1.0, S(i * 0.5 + 0.06), true);
		return Buf.Mono(o);
	}

	// --- Orgel, Krabbe, Kaugummi ---

	static Buf Orgelpfeife(Rng r, int k)
	{
		var b = new Buf(S(1.6));
		Pfeife.Drehorgel().Play(new[] { new Ton(0.004, 0.75, STIMMTON, 0.75, "") }, b, false, r);
		Schlagzeug.Hiss(b.L, r, 2400, 1.5, 0.04 * (k + 1), 0.05, 0.004);
		Array.Copy(b.L, b.R, b.N);
		return Fertig(b, Hall.Room, 0.2);
	}

	static Buf KrabbeLauf(Rng r, int k)
	{
		var y = new float[S(0.4)];
		var at = 0.003;
		for (var i = 0; i < 6; i++)
		{
			Stab.Add(y, r.Range(1500, 2100) * (i % 2 == 0 ? 1 : 0.8), 0.6, 0.03, 0.0008, r.Unit(), S(at));
			Schlagzeug.Hiss(y, r, 3400, 2, 0.5, 0.008, at);
			at += r.Range(0.03, 0.048);
		}
		return Fertig(y);
	}

	/// Gefangen: Quieken nach oben, dazu klappern die Scheren.
	static Buf KrabbeFang(Rng r, int k)
	{
		var y = Stimme(r, 0.42, t => 79 + 2 * k + 9 * Math.Sin(Math.PI * Math.Min(1, t / 0.3)) + SinT(t * 24), t => Smooth(0, 0.02, t) * Smooth(0.38, 0.2, t), new[] { (0.0, 4), (0.2, 3) }, 0.6, 0.06);
		foreach (var at in new[] { 0.05, 0.14, 0.23 }) { Stab.Add(y, 1700, 0.5, 0.04, 0.0008, 0.2, S(at)); Schlagzeug.Hiss(y, r, 3000, 1.6, 0.7, 0.012, at); }
		return Fertig(y, Hall.Room, 0.12);
	}

	static Buf KaugummiPlatz(Rng r, int k)
	{
		var y = new float[S(0.9)];
		Schlagzeug.Hiss(y, r, 1800, 0.5, 2.2, 0.03, 0.002);
		Schlagzeug.Sweep(y, 620 + 60 * k, 95, 0.018, 1.6, 0.22, 0.002);
		for (var i = 0; i < 6; i++) // Fetzen klatschen nach
		{
			var at = 0.09 + 0.07 * i + r.Range(0, 0.04);
			Schlagzeug.Hiss(y, r, r.Range(500, 1100), 1, 0.55 * (1 - i / 7.0), 0.05, at);
			Schlagzeug.Sweep(y, 260, 140, 0.02, 0.35 * (1 - i / 7.0), 0.06, at);
		}
		return Fertig(y, Hall.Room, 0.15);
	}

	// --- Baron Blubber ---

	/// „Ho ho ho ho“: hochnäsig, mit Anlauf in jeder Silbe, die letzte Silbe gluckst.
	static Buf BaronLach(Rng r, int k)
	{
		var silben = 4 + k;
		double takt = 0.2 - 0.012 * k, len = silben * takt + 0.25;
		int Nr(double t) => Math.Min((int)(t / takt), silben - 1);
		var y = Stimme(r, len, t => 50 + (k == 1 ? 1.2 : -0.9) * Nr(t) + 5 * Math.Exp(-Math.Max(0, t - Nr(t) * takt) * 22),
			t => { var u = t - Nr(t) * takt; return Smooth(0.02, 0.05, u) * Smooth(Nr(t) == silben - 1 ? 0.4 : takt * 0.95, takt * 0.5, u); }, new[] { (0.0, 1), (len * 0.5, 2), (len, 1) }, 1.15, 0.08, 0.15);
		for (var i = 0; i < silben; i++) Schlagzeug.Hiss(y, r, 1000, 0.8, 0.35, 0.05, i * takt, 0.01);
		Blasen(y, r, 3, len - 0.3, len - 0.05, 52, 62, 0.35);
		return Fertig(y, Hall.Stage, 0.14);
	}

	/// „Ooh-jeee“: Ächzen, das mit dem Pudding zusammensackt.
	static Buf BaronOhje(Rng r, int k)
	{
		var y = Stimme(r, 1.5, t => (t < 0.55 ? 55 + 4 * Math.Sin(Math.PI * t / 0.55) : Lerp(58, 43, Smooth(0.55, 1.45, t))) - k + 0.5 * SinT(t * 6), t => Smooth(0, 0.08, t) * Smooth(1.48, 1.0, t) * (1 - 0.7 * Math.Exp(-Math.Pow((t - 0.55) / 0.04, 2))), new[] { (0.0, 1), (0.5, 0), (0.7, 4), (1.45, 1) }, 1.15, 0.1, 0.3);
		Blasen(y, r, 6, 0.9, 1.4, 48, 62, 0.25);
		return Fertig(y, Hall.Stage, 0.14);
	}

	static Buf BaronWut(Rng r, int k)
	{
		var y = Stimme(r, 1.0, t => 45 + 7 * Math.Sin(Math.PI * Math.Min(1, t / 0.7)) + k, t => Smooth(0, 0.05, t) * Smooth(1, 0.6, t), new[] { (0.0, 0), (0.25, 2), (0.9, 1) }, 1.2, 0.25, 0.95);
		Schlagzeug.Sweep(y, 120, 55, 0.08, 0.8, 0.5);
		return Fertig(y, Hall.Stage, 0.16);
	}

	/// Bläht sich auf: Luft strömt, die Haut quietscht stoßweise höher.
	static Buf Aufblasen(Rng r, int k)
	{
		var y = new float[S(1.7)];
		double Stoss(double t) => 0.35 + 0.65 * Math.Pow(Math.Abs(SinT(t * 1.55)), 0.6);
		double Ende(double t) => Smooth(0, 0.05, t) * Smooth(1.65, 1.5, t);
		Wind(y, r, t => 900 + 900 * t, 1.1, t => 0.7 * Stoss(t) * Ende(t));
		double p = 0;
		for (var i = 0; i < y.Length; i++)
		{
			var t = (double)i / SR;
			p += (260 + 30 * k) * Math.Pow(2, t * 0.95) * (1 + 0.05 * SinT(t * 17) + 0.1 * Stoss(t)) / SR;
			y[i] += (float)((SinT(p) + 0.35 * SinT(2 * p) + 0.2 * SinT(3 * p)) * 0.4 * Stoss(t) * Ende(t));
		}
		return Fertig(y, Hall.Room, 0.12);
	}

	/// Die Luft fährt heraus: flatternder Ballonhals, der erst jault und dann blubbert.
	static Buf LuftRaus(Rng r, int k)
	{
		var y = new float[S(2.0)];
		double p = 0, q = 0;
		var d = new Drift(r, 6);
		for (var i = 0; i < y.Length; i++)
		{
			var t = (double)i / SR;
			q += Lerp(62, 15, Math.Pow(t / 2, 0.8)) * (1 + 0.15 * d.At(t)) / SR;
			p += Lerp(620, 130, Math.Pow(t / 2, 0.6)) * (1 + 0.14 * d.At(t * 1.4) + 0.12 * SinT(t * 3.1)) / SR;
			var flattern = Math.Pow(0.5 + 0.5 * SinT(q), 2.5);
			y[i] = (float)((SinT(p) + 0.5 * SinT(2 * p) + 0.3 * SinT(3 * p) + 0.2 * SinT(5 * p)) * (0.15 + flattern) * Smooth(0, 0.02, t) * Smooth(2, 1.4, t) * 0.6);
		}
		Wind(y, r, t => 2200 - 700 * t, 0.7, t => 0.35 * Smooth(0, 0.02, t) * Smooth(1.95, 1.2, t));
		return Fertig(y, Hall.Room, 0.12);
	}
}
