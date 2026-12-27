namespace Klang;

/// Klangkulissen: lange, leise Schleifen unter der Musik (Sfx.bed). Alles hier darf nie auffallen, nur fehlen.
public static partial class Toene_
{
	static readonly int[] PENTA = { 0, 2, 4, 7, 9 };

	/// Seltene einzelne Töne aus der Ferne, verhallt, zufällig im Stereobild.
	static void Funkeln(Buf b, Rng r, Stab wer, int n, int lo, double vel, double gain, Hall h)
	{
		var trocken = new Buf(b.N);
		for (var i = 0; i < n; i++)
		{
			var y = wer.One(lo + PENTA[r.Int(5)] + 12 * r.Int(2), r.Range(0.4, 1.2), vel * r.Range(0.5, 1), r);
			var seite = r.Range(0.15, 0.85);
			var at = S((i + r.Range(0.1, 0.9)) * b.Seconds / n);
			Buf.AddMono(trocken.L, y.L, gain * Math.Cos(seite * Math.PI / 2), at, true);
			Buf.AddMono(trocken.R, y.R, gain * Math.Sin(seite * Math.PI / 2), at, true);
		}
		b.Add(trocken, 0.35);
		b.Add(h.Wet(trocken, true), 0.9);
	}

	static void Luft(Buf b, Rng r, double hz, double weit, double q, double amp, double tempo = 0.25)
	{
		foreach (var y in new[] { b.L, b.R })
		{
			var q2 = r.Fork();
			var d = new Drift(q2, tempo);
			Wind(y, q2, t => hz + weit * d.At(t), q, t => amp * (0.75 + 0.45 * d.At(t + 31)));
		}
	}

	/// Draußen auf dem Pudding: warme Brise, in der Haut gluckst es, weit weg klingelt Zucker.
	static Buf BettHaut(Rng r, int k)
	{
		var b = new Buf(S(17));
		Luft(b, r, 620, 260, 0.6, 0.5);
		Luft(b, r, 2600, 900, 0.7, 0.13, 0.4);
		var o = Naht(b, 2);
		for (var i = 0; i < 9; i++)
		{
			var y = new float[S(0.5)];
			Schlagzeug.Sweep(y, r.Range(110, 160), r.Range(230, 330), 0.07, 0.5, r.Range(0.12, 0.22), 0, 0.015);
			var s = r.Range(0.2, 0.8);
			var at = S(r.Range(0, 15));
			Buf.AddMono(o.L, y, 0.35 * (1 - s), at, true);
			Buf.AddMono(o.R, y, 0.35 * s, at, true);
		}
		Funkeln(o, r, Stab.Celesta(), 7, 84, 0.5, 0.16, Hall.Big);
		return o;
	}

	/// Unter Wasser: tiefes Rollen, Blasenketten, ferne Glastöne.
	static Buf BettTief(Rng r, int k)
	{
		var b = new Buf(S(18));
		Luft(b, r, 95, 28, 1.1, 1.5, 0.2);
		Luft(b, r, 260, 90, 0.8, 0.42, 0.3);
		var o = Naht(b, 2);
		for (var i = 0; i < 7; i++)
		{
			var von = r.Range(0, 15.5);
			var s = r.Range(0.15, 0.85);
			for (var j = 0; j < 7; j++) // eine Kette steigt auf: jede Blase etwas höher
			{
				var y = Schlagzeug.Hit("bubble", 0.7, 58 + i % 3 * 3 + j * 1.6, 0.3, r);
				var at = S(von + j * r.Range(0.09, 0.15));
				Buf.AddMono(o.L, y, 0.2 * (1 - s) * (1 - j * 0.09), at, true);
				Buf.AddMono(o.R, y, 0.2 * s * (1 - j * 0.09), at, true);
			}
		}
		Funkeln(o, r, Stab.Glas(), 5, 72, 0.4, 0.13, Hall.Under);
		return o;
	}

	/// Stromschnelle: breites Rauschen, das in Schüben an den Felsen bricht.
	static Buf BettStrom(Rng r, int k)
	{
		var b = new Buf(S(10));
		Luft(b, r, 420, 160, 0.5, 1.1, 1.3);
		Luft(b, r, 1500, 600, 0.6, 0.45, 1.9);
		Luft(b, r, 70, 14, 1.2, 1.3, 0.8);
		var o = Naht(b, 1.5);
		Blasen(o.L, r, 26, 0, 8.4, 52, 78, 0.16, true);
		Blasen(o.R, r, 26, 0, 8.4, 52, 78, 0.16, true);
		return o;
	}

	/// Versunkenes Haus: großer Raum, langsames Pendel, Holz arbeitet, eine Spieluhr erinnert sich.
	static Buf BettHaus(Rng r, int k)
	{
		var b = new Buf(S(18));
		Luft(b, r, 82, 16, 1.4, 1.2, 0.15);
		Luft(b, r, 480, 150, 1.0, 0.16, 0.3);
		var o = Naht(b, 2);
		var trocken = new Buf(o.N);
		for (var i = 0; i < 16; i++)
		{
			var y = new float[S(0.2)];
			Schlagzeug.Sweep(y, i % 2 == 0 ? 900 : 700, i % 2 == 0 ? 780 : 610, 0.01, 0.3, 0.05);
			Schlagzeug.Hiss(y, r, i % 2 == 0 ? 3200 : 2400, 3, 0.25, 0.02);
			Buf.AddMono(trocken.L, y, i % 2 == 0 ? 0.22 : 0.1, S(i), true);
			Buf.AddMono(trocken.R, y, i % 2 == 0 ? 0.1 : 0.22, S(i), true);
		}
		for (var i = 0; i < 4; i++) // Knarzen: viele kleine Rucke, die langsamer werden
		{
			var von = r.Range(0, 15);
			var s = r.Range(0.2, 0.8);
			double t = 0, dt = 0.012;
			for (var j = 0; j < 24; j++)
			{
				var y = new float[S(0.06)];
				Schlagzeug.Sweep(y, 330 + 60 * i, 300 + 60 * i, 0.01, 0.3, 0.02);
				var g = 0.13 * Math.Sin(Math.PI * (j + 1) / 25);
				Buf.AddMono(trocken.L, y, g * (1 - s), S(von + t), true);
				Buf.AddMono(trocken.R, y, g * s, S(von + t), true);
				t += dt;
				dt *= 1.06;
			}
		}
		o.Add(trocken, 0.7);
		o.Add(Hall.Under.Wet(trocken, true), 0.7);
		Funkeln(o, r, Stab.Spieluhr(), 5, 79, 0.45, 0.12, Hall.Under);
		return o;
	}

	/// Im Bauch: Er atmet, es gluckert, irgendwo tropft es.
	static Buf BettBauch(Rng r, int k)
	{
		const double ATEM = 5.0;
		var b = new Buf(S(17));
		foreach (var y in new[] { b.L, b.R })
		{
			var q = r.Fork();
			Wind(y, q, t => 170 + 110 * SinT(t / ATEM), 0.9, t => 0.5 + 0.42 * SinT(t / ATEM - 0.1));
			Wind(y, q, t => 60, 1.5, t => 1.2 + 0.3 * SinT(t / ATEM + 0.3));
		}
		var o = Naht(b, 2);
		var trocken = new Buf(o.N);
		for (var i = 0; i < 8; i++) // Gluckern: Tonhöhe purzelt
		{
			var von = r.Range(0, 14.5);
			var s = r.Range(0.2, 0.8);
			for (var j = 0; j < 5 + r.Int(5); j++)
			{
				var y = new float[S(0.3)];
				var f = r.Range(80, 190);
				Schlagzeug.Sweep(y, f, f * r.Range(1.3, 2.1), 0.05, 0.5, r.Range(0.07, 0.14), 0, 0.01);
				Buf.AddMono(trocken.L, y, 0.3 * (1 - s), S(von + j * 0.13), true);
				Buf.AddMono(trocken.R, y, 0.3 * s, S(von + j * 0.13), true);
			}
		}
		for (var i = 0; i < 6; i++)
			Buf.AddMono(i % 2 == 0 ? trocken.L : trocken.R, Schlagzeug.Hit("bubble", 0.7, r.Range(76, 90), 0.3, r), 0.2, S(r.Range(0, 15)), true);
		o.Add(trocken, 0.6);
		o.Add(Hall.Belly.Wet(trocken, true), 0.8);
		return o;
	}

	/// Abend auf dem Meer: Wellen rollen heran, Wind in den Ohren.
	static Buf BettAbend(Rng r, int k)
	{
		var b = new Buf(S(18));
		Luft(b, r, 380, 130, 0.6, 0.55, 0.3);
		foreach (var (y, seite) in new[] { (b.L, 0.0), (b.R, 0.35) })
		{
			var q = r.Fork();
			Wind(y, q, t => 700 + 500 * SinT(t / 4 + seite), 0.5, t => 0.32 * Math.Pow(0.5 + 0.5 * SinT(t / 4 + seite), 2.2));
			Wind(y, q, t => 2800, 0.7, t => 0.16 * Math.Pow(0.5 + 0.5 * SinT(t / 4 + seite - 0.08), 4));
		}
		return Naht(b, 2);
	}

	/// Publikum aus Gummibärchen: viele kleine Stimmen murmeln durcheinander, mal lacht eine auf.
	static Buf BettMenge(Rng r, int k)
	{
		var trocken = new Buf(S(12));
		for (var i = 0; i < 170; i++)
		{
			var grund = r.Range(230, 480);
			var von = r.Range(0, 12);
			var s = r.Range(0.05, 0.95);
			var silben = 1 + r.Int(4);
			for (var j = 0; j < silben; j++)
			{
				var y = new float[S(0.22)];
				var f = grund * r.Range(0.86, 1.2);
				Schlagzeug.Sweep(y, f, f * r.Range(0.85, 1.2), 0.05, 0.3, r.Range(0.09, 0.16), 0, 0.018);
				Schlagzeug.Sweep(y, f * 2, f * 2 * r.Range(0.9, 1.15), 0.05, 0.16, 0.08, 0, 0.018);
				Schlagzeug.Hiss(y, r, r.Range(900, 1700), 4, 0.1, 0.07, 0, 0.02);
				var at = S(von + j * r.Range(0.12, 0.18));
				Buf.AddMono(trocken.L, y, 0.1 * (1 - s), at, true);
				Buf.AddMono(trocken.R, y, 0.1 * s, at, true);
			}
		}
		var o = new Buf(trocken.N);
		o.Add(trocken, 0.7);
		o.Add(Hall.Stage.Wet(trocken, true), 0.7);
		return o;
	}
}
