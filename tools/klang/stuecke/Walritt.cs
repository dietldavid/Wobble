namespace Klang;

public static partial class Lieder
{
	/// Abschnitt 8. Einmal durchkomponiert, 30 Takte: Ruf, Wal-Thema leise in D, Mittelteil, dann über B und C
	/// hinauf nach F: Höhepunkt mit beiden Themen zugleich, Schluss über Des und Es. Die Melodie ist eine eigene
	/// Spur, ihre Noten sind die Taler.
	static Stueck Walritt()
	{
		var s = new Stueck { Bpm = 108, Loop = false, Tail = 4, Normal = new[] { "begleitung", "melodie" }, Target = -18.5 };
		var sa = s.Satz = new Satz(string.Join("|",
			"Dadd9 | G/D", Thema.AKKORDE, "Bm | F#m | G | D/F# | Em7 | A7 | Bb | C",
			"F | Bb | C | F/A:1.5 Am:2.5 | Bb | Bbm6 | Gm7 C7 | F", "Db | Eb | F | F"), 4);
		const string ruf = "r/4 A4/2l D5/2l | E5/3l D5/1l B4/4l";
		const string bogen = "F#5/3l E5/1l D5/2l F#5/2l | E5/3l D5/1l C#5/2l E5/2l | D5/3l C#5/1l B4/2l D5/2l | A4/4 F#4/1l A4/1l B4/1l C#5/1l | G4/2l B4/2l D5/2l G5/2l | F#5/3l E5/1l C#5/2l E5/2l | F5/3l D5/1l F5/2l Bb5/2l | G5/3l E5/1l G5/2l C6/2";
		const string gross = "C5/3l D5/1l A5/4l | G5/3l F5/1l D5/2l F5/1l G5/1l | C5/3l D5/1l G5/4l | F5/3l E5/1l C5/2l D5/1l E5/1l | C5/3l D5/1l C6/4l | Bb5/3l A5/1l F5/4l | G5/2l A5/2l G5/2l E5/2l | F5/2l A5/2l C6/4l";
		const string schluss = "Ab5/3l F5/1l Ab5/2l C6/2l | Bb5/3l G5/1l Bb5/2l D6/2l | C6/4l A5/4l | F5/8";
		var thema = M(Thema.WAL, 2).Where(n => n.At < 9 * 4).ToList().And(M("D5/4 A4/1l B4/1l D5/1l E5/1l", 9));
		var mel = M(ruf, 0, 0, 0.6).And(thema.Vel(0.9), M(bogen, 10, 0, 0.75), M(gross, 18, 0, 0.88), M(schluss, 26, 0, 0.92));
		s.Notenliste = mel;

		var m = s.Spur("melodie", Hall.Big);
		var pf = Blas.Pfeifen();
		pf.Human = 0.002;
		m.Add("pfeifen", pf, mel.Cut(0, 40).And(mel.Cut(72, 120).Up(12).Vel(0.6)), -23, 0.35, true);
		m.Add("geigen", new Streicher { Attack = 0.05, Release = 0.2, Players = 9, Vib = 18, Human = 0.002 }, mel.Cut(24, 40).Vel(0.6).And(mel.Cut(40, 120)), -21, 0.35);
		var tr = Blas.Trompete(2);
		tr.Human = 0.002;
		m.Add("trompete", tr, mel.Cut(72, 120).Vel(0.9), -22.5, 0.35);
		m.Add("celesta", Stab.Celesta(), mel.Cut(0, 40).Up(12), -27, 0.35);
		m.Add("glocken", Stab.Glockenspiel(), mel.Cut(40, 120).Up(12), -28, 0.35);

		var b = s.Spur("begleitung", Hall.Big);
		double Bogen(double beat) => beat < 8 ? 0.7 : beat < 40 ? 0.8 : beat < 72 ? Lerp(0.85, 1.05, (beat - 40) / 32) : 1.12;
		Stimme V(Stimme v) { v.Verlauf = Bogen; return v; }
		V(b.Add("harfe", Saite.Harfe(), sa.Arp(new[] { 0, 2, 3, 4, 5, 4, 3, 2 }, 0.5, 40, 0, 18, 0.6, 2).And(sa.Arp(new[] { 0, 2, 3, 4, 5, 6, 7, 8, 9, 8, 7, 6, 5, 4, 3, 2 }, 0.25, 43, 18, 28, 0.55, 1), sa.Arp(new[] { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 }, 1 / 6.0, 41, 28, 28.5, 0.7, 3)), -26, 0.3));
		V(b.Add("streicher", Streicher.Flaeche(6), sa.Pad(4, 50, 71, 0, 18, 0.5, 1).And(sa.Pad(5, 50, 76, 18, 29.9, 0.75, 1)), -26, 0.35));
		V(b.Add("treiber", Streicher.Kurz(), sa.Comp("x.x.x.x.x.x.x.x.", 2, 55, 69, 10, 18, 0.5, 0.2, 0, "s").And(sa.Comp("x.xxx.xxx.xxx.xx", 3, 57, 74, 18, 28, 0.65, 0.2, 0, "s")), -28, 0.3));
		b.Add("bass", new Layer((Saite.Kontrabass(), 1, 0), (Streicher.Legato(4), 0.5, 0)), sa.Bass("R/4 5/4", 31, 2, 18, 0.65).And(sa.Bass("R/3 R/1 5/2 a/2", 31, 18, 28, 0.85), sa.Bass("R/8", 31, 28, 30, 0.9)), -25, 0.2);
		// Horn: erst Gegenstimme, am Höhepunkt das Thema eine Oktave tiefer
		b.Add("hoerner", Blas.Horn(4), M("F#4/8l | G4/6l F#4/2l | E4/8 | A4/6l F#4/2l | B3/8l | Bb3/8l | B3/4l C#4/4l | D4/8", 2, 0, 0.4).And(sa.Pad(3, 50, 66, 10, 18, 0.5, 0.97).Fade(40, 72, 0.8, 1.4), M(gross, 18, -12, 0.9), M(schluss, 26, -12, 0.95)), -23.5, 0.4, true);
		b.Add("klecks", Blas.Klarinette(), M(Thema.KLECKS, 2, 0, 0.42).Cut(24, 40).And(M(Thema.WACKEL, 18, 15, 0.7).Cut(72, 104)), -28, 0.3);
		b.Add("floete", Blas.Floete(), M(Thema.WACKEL, 18, 15, 0.7).Cut(72, 104).And(sa.Arp(new[] { 0, 1, 2, 3, 4, 3, 2, 1 }, 0.25, 77, 26, 28, 0.6)), -29, 0.35);
		b.Add("chor", new Chor { Vowel = "ua", Players = 7 }, sa.Pad(4, 53, 76, 16, 29.8, 0.8, 0.98), -26, 0.5);
		b.Add("tuba", Blas.Tuba(), sa.Bass("R/8", 29, 18, 30, 0.8), -29, 0.2);
		b.Drum("pauken", -25, 0.35, Schrift.Schlag("timp", "x...............", 4, 10, 16, 0.5, 38), D("timp", "xoxoxoxoxoxoxoxo", 17, 18, 0.7, 36).Fade(68, 72, 0.3, 1.1), D("timp", "x.....x.x.......", 18, 26, 0.75, 41), D("timp", "xxxxxxxxxxxxxxxx", 27.5, 28, 0.7, 36), D("timp", "x...............", 28, 29, 1, 41));
		b.Drum("trommeln", -27, 0.25, D("shaker", "o.x.o.x.o.x.o.x.", 6, 18, 0.5), D("snare", "o.xxo.x.o.xxo.xx", 18, 28, 0.55), D("tamb", "..x...x...x...x.", 18, 28, 0.6), D("boom", "x.......x.......", 18, 29, 0.8), D("crash", "x" + new string('.', 63), 18, 27, 0.9), D("crash", "x...............", 28, 29, 1), D("crash", "................", 10, 11));

		var g = s.Spur("glanz", Hall.Glass);
		g.Bass = false;
		g.Gain = 0.8;
		g.Add("glocken", Stab.Glockenspiel(), sa.Arp(new[] { 0, 2, 1, 3, 2, 4, 3, 5 }, 0.25, 77, 2, 28, 0.5, 0.4).And(sa.Arp(new[] { 0, 1, 2, 3, 4, 5, 6, 7 }, 0.125, 77, 28, 28.25, 0.7, 2)), -27, 0.4);
		g.Add("chor", new Chor { Vowel = "a", Players = 6 }, sa.Pad(3, 65, 81, 2, 29.8, 0.6, 0.97), -26, 0.5);
		g.Drum("triangel", -34, 0.3, D("tri", "x.......o.......", 2, 28, 0.6));
		return s;
	}

	/// Abschnitt 9. Anlauf: Orgelpunkt D, alles steigt. Gefroren: ein schwebender Klang ohne Terz. Klettern: das
	/// Wal-Thema nur als Spieluhr darüber. Stufe 1 bis 3.
	static Stueck Sprung()
	{
		var s = new Stueck { Bpm = 126, Normal = new[] { "anlauf" }, Target = -18.5 };
		var sa = s.Satz = new Satz("Dm | Dm | Bb/D | Bb/D | Gm/D | Gm/D | A/D | A7 | Dm | F/C | Bb | Gm | Eb | Eb | A7sus4 | A7", 4);
		var eis = new Satz(string.Join("|", Enumerable.Repeat("Dsus2", 16)), 4);
		var a = s.Spur("anlauf", Hall.Stage);
		a.Add("streicher", Streicher.Kurz(8), sa.Arp(new[] { 0, 2, 1, 2, 3, 2, 1, 2 }, 0.25, 50, 0, 8, 0.6, 0.2, "s").Fade(0, 32, 0.6, 0.95).And(sa.Arp(new[] { 0, 2, 1, 3, 4, 3, 2, 1 }, 0.25, 57, 8, 16, 0.8, 0.2, "s").Fade(32, 64, 0.85, 1.2)), -23, 0.3);
		a.Add("hoerner", Blas.Horn(4), M("r/8 | A3/3l B3/1l F4/4 | r/8 | A3/3l C4/1l G4/4 | r/8 | D4/3l E4/1l Bb4/4 | r/8 | E4/3l G4/1l C#5/4 | A4/8 | C5/8 | D5/8 | Bb4/4 D5/4 | Eb5/8 | G5/8 | E5/8 | C#5/4 E5/4", 0, 0, 0.85), -22, 0.4, true);
		a.Add("bass", new Layer((Streicher.Legato(5), 1, 0), (Blas.Tuba(), 0.7, 0)), sa.Bass("R/8", 33, 0, 16, 0.75), -25, 0.2);
		a.Add("chor", new Chor { Vowel = "o", Players = 6 }, sa.Pad(4, 53, 74, 8, 16, 0.8, 0.97), -26, 0.4);
		a.Drum("trommeln", -23, 0.3, D("taiko", "x.....x...x.....", 0, 4, 0.7), D("taiko", "x.x...x.x.x...x.", 4, 8, 0.75), D("taiko", "x.xxx.xxx.xxx.xx", 8, 16, 0.75), D("boom", "x...............", 0, 8, 0.8), D("boom", "x.......x.......", 8, 16, 0.85), D("snare", "oooooooooooooooo", 12, 16, 0.6).Fade(48, 64, 0.4, 1.2), D("timp", "xoxoxoxoxoxoxoxo", 14, 16, 0.7, 45).Fade(56, 64, 0.4, 1.2));

		var g = s.Spur("gefroren", Hall.Glass);
		g.Satz = eis;
		g.Bass = false;
		g.Gain = 1.0;
		var pad = new List<Note>();
		foreach (var (at, ms) in new[] { (0.0, new[] { 50, 57, 64, 69, 76 }), (16, new[] { 50, 57, 62, 69, 74 }), (32, new[] { 45, 57, 64, 69, 81 }), (48, new[] { 50, 57, 62, 69, 76 }) }) pad.AddRange(ms.Select(x => new Note(at, 17, x, 0.6)));
		g.Add("glasharfe", Pfeife.Glasharfe(), pad.Up(12), -26, 0.5);
		g.Add("chor", new Chor { Vowel = "u", Players = 6, Attack = 0.8, Release = 1.4 }, pad, -25, 0.5);
		g.Add("streicher", Streicher.Flaeche(5), pad.Where(n => n.Midi > 60).ToList().Up(12), -31, 0.5);
		g.Drum("eis", -36, 0.6, D("tri", "....o.......-...|..........o.....", 0, 16, 0.6), eis.Arp(new[] { 9, -1, 11, -1, -1, 8, -1, -1, 12, -1, -1, 10, -1, -1, -1, 7 }, 0.5, 57, 0, 16, 0.6).Select(n => n with { Art = "drop" }).ToList());

		var k = s.Spur("klettern", Hall.Glass);
		k.Satz = new Satz(string.Join("|", Thema.AKKORDE, "Bm | F#m | G | D/F# | Em7 | A7 | G | A7sus4"), 4);
		k.Bass = false;
		var uhr = Stab.Spieluhr();
		uhr.Off = 3;
		k.Add("spieluhr", uhr, M(Thema.WAL, 0, 12, 0.75).And(M("F#5/3 E5/1 D5/2 F#5/2 | E5/3 D5/1 C#5/4 | D5/3 C#5/1 B4/2 D5/2 | A4/8 | G4/2 B4/2 D5/2 G5/2 | F#5/3 E5/1 C#5/2 E5/2 | D5/4 B4/4 | A4/8", 8, 12, 0.75)), -22, 0.45, true);
		k.Add("spieluhr_2", Stab.Spieluhr(), k.Satz.Arp(new[] { 0, 2, 4, 2 }, 1, 62, 0, 16, 0.4, 1.5), -29, 0.4);
		return s;
	}

	/// Abschnitt 10: Baron Blubber, c-Moll, 148 BPM. Punktierter Pomp mit Tuba und Fagott, die gestopfte Trompete
	/// äfft nach. Drei Stufen türmen sich auf; im dritten Teil kämpft das Wal-Thema in Moll dagegen an.
	static Stueck Boss()
	{
		var s = new Stueck { Bpm = 148, Normal = new[] { "stufe1", "stufe2" }, Target = -18 };
		var sa = s.Satz = new Satz(string.Join("|",
			"Cm | Cm | Ab | G7 | Cm | Cm/Bb | Ab Fm | G7", "Fm | Cm | Db | G7 | Fm | Cm | D7 | G7",
			"Cm | Fm | Bb | Cm/G:1.5 Gm:2.5 | Ab | Abm6 | Fm7 G7 | Cm", "Eb | Bb/D | Cm | G/B | Ab | Fm | Db | G7"), 4);
		const string baron = "C3/3a C3/1 G3/2s Eb3/2s | C4/3a B3/1 C4/2s G3/2s | Ab3/3a Ab3/1 C4/2s Eb4/2s | D4/2a B3/2s G3/2s r/2 | C3/3a C3/1 G3/2s Eb3/2s | C4/3a D4/1 Eb4/2s C4/2s | C4/2s Ab3/2s F3/2s Ab3/2s | G3/2a D3/2s B2/2s G2/2s";
		const string baron2 = "F3/3a F3/1 C4/2s Ab3/2s | G3/3a F3/1 Eb3/2s C3/2s | Db3/3a F3/1 Ab3/2s Db4/2s | B3/2a D4/2s G3/2s r/2 | F3/3a F3/1 C4/2s Ab3/2s | G3/3a Eb3/1 C3/2s G3/2s | D3/2a F#3/2s A3/2s C4/2s | B3/2a G3/2s D3/2s G2/2s";
		const string affe = "r/8 | r/4 Eb5/1s Eb5/1s D5/2ag | r/8 | r/4 F5/1s F5/1s D5/2ag | r/8 | r/4 G5/1s G5/1s Eb5/2ag | r/8 | G5/1s F5/1s D5/1s B4/1s G4/2a r/2";
		const string held = "G4/3l A4/1l Eb5/4 | D5/3l C5/1l Ab4/4 | F4/3l G4/1l D5/4 | C5/3l Bb4/1l G4/4 | G4/3l Ab4/1l G5/4 | F5/3l Eb5/1l Cb5/4 | C5/2l Eb5/2l D5/2l B4/2l | C5/8";
		const string pomp = "Eb5/3a Eb5/1 G5/2 Bb5/2 | F5/3a Eb5/1 D5/2 Bb4/2 | Eb5/3a D5/1 C5/2 G4/2 | D5/3a C5/1 B4/2 G4/2 | C5/3a C5/1 Eb5/2 Ab5/2 | Ab5/3a G5/1 F5/2 C5/2 | Db5/3a F5/1 Ab5/2 F5/2 | G5/2a F5/2s D5/2s B4/2s";

		var a = s.Spur("stufe1", Hall.Stage);
		a.Add("tuba", Blas.Tuba(), M(baron, 0).And(M(baron2, 8), sa.Bass("R/2s 5/2s R/2s 5/2s", 33, 16, 32)), -21.5, 0.15, true);
		a.Add("fagott", Blas.Fagott(), M(baron, 0, 12, 0.7).And(M(baron2, 8, 12, 0.7), sa.Comp("..x...x...x...x.", 1, 50, 60, 16, 32, 0.6, 0.2, 0, "s")), -25, 0.18);
		var gs = Blas.Gestopft();
		gs.Pan = 0.3;
		a.Add("gestopft", gs, M(affe, 0).And(M("r/8 | r/4 Eb5/1s Eb5/1s D5/2ag | r/8 | r/4 F5/1s F5/1s D5/2ag | r/8 | r/4 Eb5/1s Eb5/1s C5/2ag | r/8 | G5/1s F5/1s D5/1s B4/1s G4/2a r/2", 8), M(pomp, 24, 0, 0.8)), -24, 0.2);
		a.Add("klarinette", Blas.Klarinette(), M(held, 16, 0, 0.7), -23.5, 0.3, true);
		a.Add("pizz", Saite.Pizz(), sa.Comp("..x...x...x...x.", 3, 58, 75, 0, 32, 0.6, 0.2, 0, "s"), -27, 0.2);
		a.Drum("trommel", -25, 0.2, D("boom", "x.......x.......", 0, 32, 0.75), D("snare", "..o...o...o.o.oo", 0, 32, 0.45), D("lid", "................|............x...", 0, 32, 0.6), D("wood", "............x.x.|................", 0, 16, 0.6, 67));

		var b = s.Spur("stufe2", Hall.Stage);
		b.Add("streicher", Streicher.Kurz(7), sa.Arp(new[] { 0, 0, 2, 0, 1, 0, 2, 1 }, 0.25, 48, 0, 32, 0.75, 0.2, "s"), -24.5, 0.25);
		b.Add("posaunen", Blas.Posaune(3), sa.Comp("x.....x.........", 2, 48, 62, 0, 16, 0.85, 0.35, 0, "a").And(sa.Pad(2, 48, 62, 16, 24, 0.7, 0.9), sa.Comp("x.....x.x...x...", 2, 48, 62, 24, 32, 0.85, 0.3, 0, "a")), -25, 0.25);
		b.Drum("taiko", -23, 0.28, D("taiko", "x..x..x.x..xx.x.", 0, 32, 0.75), D("timp", "x.......x...x...", 0, 32, 0.55, 36), D("clap", "....x.......x...", 24, 32, 0.6));

		var c = s.Spur("stufe3", Hall.Stage);
		c.Add("trompeten", Blas.Trompete(3), M(baron, 0, 24, 0.75).And(M(baron2, 8, 24, 0.75), M(held, 16, 0, 0.9), M(pomp, 24, 0, 0.9)), -24, 0.28);
		c.Add("chor", new Chor { Vowel = "a", Players = 7, Attack = 0.08 }, sa.Pad(4, 53, 75, 0, 32, 0.85, 0.9), -25, 0.4);
		c.Add("geigen", Streicher.Kurz(6), sa.Arp(new[] { 3, 4, 5, 4, 6, 5, 4, 3 }, 0.25, 60, 0, 32, 0.7, 0.2, "s"), -26, 0.3);
		c.Drum("wirbel", -24, 0.25, D("snare", "xoxxxoxxxoxxxxxx", 0, 32, 0.5), D("crash", "x" + new string('.', 63), 0, 32, 0.8), D("tamb", "x.x.x.x.x.x.x.x.", 0, 32, 0.5));
		return s;
	}

	/// Schlussrutsche: das Thema im Triumph, 172 BPM. Erst Klecks, dann beide Themen zusammen, Mittelteil, noch einmal alles.
	static Stueck Strudel()
	{
		var s = new Stueck { Bpm = 172, Target = -17.5 };
		const string A = "D | G | A | D/F#:1.5 F#m:2.5 | G | Gm6 | Em7 A7 | D";
		var sa = s.Satz = new Satz(string.Join("|", A, A, "Bm | F#m | G | D/F# | Em7 | A7 | Bb | C", A, "Bb | C | D | A7"), 4);
		const string b = "F#5/3 E5/1 D5/2 F#5/2 | E5/3 D5/1 C#5/4 | D5/3 C#5/1 B4/2 D5/2 | A4/4 A4/1 B4/1 C#5/1 D5/1 | G4/2 B4/2 D5/2 G5/2 | F#5/3 E5/1 C#5/2 E5/2 | F5/3 D5/1 F5/2 Bb5/2 | G5/3 E5/1 G5/2 C6/2";
		const string ende = "D5/2 F5/2 Bb5/4 | E5/2 G5/2 C6/4 | A5/3 F#5/1 D5/4 | C#5/2a E5/2a A5/2a r/2";
		var o = s.Spur("alles", Hall.Stage);
		o.Add("trompeten", Blas.Trompete(3), M(Thema.WAL, 8, 0, 0.8).And(M(b, 16, 0, 0.8), M(Thema.WAL, 24, 0, 0.95), M(ende, 32, 0, 0.95)), -22, 0.3, true);
		o.Add("hoerner", Blas.Horn(4), sa.Comp("x.....x.x.......", 3, 52, 68, 0, 8, 0.7, 0.4).And(M(Thema.WAL, 8, -12, 0.85), sa.Pad(3, 52, 68, 16, 24, 0.75, 0.95), M(Thema.WAL, 24, -12, 0.95), M(ende, 32, -12, 0.95)), -24, 0.35);
		o.Add("holz", new Layer((Blas.Klarinette(), 1, 0), (Blas.Floete(), 0.7, 12), (Stab.Xylophon(), 0.5, 12)), M(Thema.WACKEL, 0, 0, 0.8).And(M(Thema.KLECKS, 8, 12, 0.7), sa.Arp(new[] { 0, 1, 2, 3, 4, 3, 2, 1 }, 0.5, 69, 16, 24, 0.6), M(Thema.WACKEL, 24, 12, 0.7)), -23, 0.22, true);
		o.Add("geigen", Streicher.Kurz(8), sa.Comp("x.xxx.xxx.xxx.xx", 3, 60, 77, 0, 36, 0.65, 0.2, 0, "s"), -27, 0.25);
		o.Add("banjo", Saite.Banjo(), sa.Arp(new[] { 0, 2, 4, 1, 3, 4, 2, 4 }, 0.25, 50, 0, 36, 0.6, 0.3), -29, 0.15);
		o.Add("chor", new Chor { Vowel = "a", Players = 6, Attack = 0.12 }, sa.Pad(4, 55, 76, 22, 36, 0.8, 0.95), -26, 0.4);
		o.Add("tuba", new Layer((Blas.Tuba(), 1, 0), (Saite.Kontrabass(), 0.6, 0)), sa.Bass("R/2s R/2s 5/2s R/2s | R/2s R/2s 5/2s a/2s", 31, 0, 36), -23.5, 0.12);
		o.Add("glocken", Stab.Glockenspiel(), sa.Arp(new[] { 0, 1, 2, 3, 4, 3, 2, 1 }, 0.25, 79, 24, 36, 0.5, 0.3), -29, 0.35);
		o.Drum("trommeln", -23, 0.2, D("kick", "x...x...x...x...", 0, 36, 0.8), D("snare", "..x...x...x...xx", 0, 36, 0.55), D("tamb", "x.x.x.x.x.x.x.x.", 8, 36, 0.5), D("crash", "x" + new string('.', 127), 0, 36, 0.9), D("taiko", "x.....x...x.....", 8, 36, 0.65), D("clap", "....x.......x...", 24, 32, 0.6));
		return s;
	}
}
