namespace Klang;

public static partial class Lieder
{
	/// Abschnitte 1 bis 3. Form A A' B C A'': Klecks hüpft, der Wal singt in B-Dur, dann schleicht es auf
	/// chromatischem Bass weiter, am Ende beide Themen zusammen. „oben“ und „unten“ laufen taktgleich.
	static Stueck Becken()
	{
		var s = new Stueck { Bpm = 118, Swing = 0.56, Normal = new[] { "oben", "lauf" }, Target = -19 };
		var sa = s.Satz = new Satz(string.Join("|",
			"D | G | A | F#m | G | Gm6 | Em7 A7 | D | D | G | A | F#m | G | Gm6 | Em7 A7 | D:3 F7:1",
			"Bb | Eb | F | Bb/D:1.5 Dm:2.5 | Eb | Ebm6 | Cm7 F7 | Bb A7",
			"Bm | F#7/A# | D/A | E7/G# | G | Gm6 | D/F# Fdim7 | Em7 A7",
			"D | G | A | F#m | G | Gm6 | Em7 A7 | D:3 A7:1"), 4);
		const string schleich = "r/1 F#5/1s r/1 F#5/1s D5/1s B4/1s r/2 | r/1 E5/1s r/1 E5/1s C#5/1s A#4/1s r/2 | r/1 F#5/1s r/1 F#5/1s D5/1s A4/1s r/2 | r/1 E5/1s r/1 D5/1s B4/1s G#4/1s r/2";
		const string schleichEnde = "B4/2s D5/2s G5/3 F#5/1 | E5/2s D5/2s Bb4/4 | A4/1s D5/1s F#5/2 F5/1s D5/1s Ab4/2 | G4/1s B4/1s E5/2 C#5/1s E5/1s A5/2";
		const string schleichEcho = "r/8 | r/8 | r/8 | r/6 E4/1s G#4/1s";
		const string antwort = "r/8 | r/5 D3/1s G3/1s B3/1s | r/8 | r/5 C#3/1s F#3/1s A3/1s | r/8 | r/5 D3/1s G3/1s Bb3/1s | r/8 | r/4 r/1 A3/1s F#3/1s D3/1s";
		var wal = M(Thema.WAL, 16, -4).Where(n => n.At < 23 * 4).ToList().And(M("Bb4/4 A4/4", 23));

		var o = s.Spur("oben", Hall.Stage);
		// Melodie wandert: Marimba und Pizzicato, Klarinette, Wal-Thema mit Horn darunter, Schleichen, gepfiffen
		var mar = M(Thema.KLECKS, 0).And(M(schleich, 24), M(Thema.WACKEL, 32, 0, 0.6));
		o.Add("marimba", Stab.Marimba(), mar, -22.5, 0.22, true);
		o.Add("pizz", Saite.Pizz(), M(Thema.KLECKS, 0, -12, 0.6).And(sa.Comp("....x.......x...", 3, 55, 72, 8, 24, 0.5, 0.3), M(schleich, 24, -12, 0.6), M(Thema.KLECKS, 32, -12, 0.6)), -27, 0.25);
		var kl = Blas.Klarinette();
		kl.Pan = 0.18;
		o.Add("klarinette", kl, M(Thema.WACKEL, 8, 0).And(wal, M(schleichEcho, 24), M(schleichEnde, 28)), -22.5, 0.3, true);
		o.Add("pfeifen", new Blas[] { Blas.Pfeifen() }[0], M(Thema.KLECKS, 32, 12), -25, 0.35, true);
		var horn = Blas.Horn(2);
		horn.Pan = -0.25;
		o.Add("horn", horn, sa.Pad(3, 50, 67, 16, 24, 0.45, 0.96).And(M(Thema.WAL, 32, -12, 0.6)), -29, 0.4);
		var fag = Blas.Fagott();
		fag.Pan = -0.3;
		o.Add("fagott", fag, M(antwort, 0).And(M(antwort, 8), M(antwort, 32)), -28, 0.22);
		o.Add("ukulele", Saite.Ukulele(), sa.Comp("..o...x...o...x.", 4, 60, 77, 0, 16, 0.55, 0.32, 0.022).And(sa.Comp("x...o.x.x...o.x.", 4, 60, 77, 16, 24, 0.5, 0.4, 0.022), sa.Comp("..o.....--..o...", 3, 60, 77, 24, 28, 0.5, 0.2, 0.015), sa.Comp("..o...x...o...x.", 4, 60, 77, 28, 40, 0.58, 0.32, 0.022)), -28, 0.18);
		o.Add("bass", Saite.Kontrabass(), sa.Bass("R/3 r/1 5/2s r/2 | R/3 r/1 5/2 a/2", 31, 0, 16).And(sa.Bass("R/4 5/3 a/1", 31, 16, 24), sa.Bass("R/2s r/2 R/2s r/2", 33, 24, 32), sa.Bass("R/3 R/1s 5/2s a/2", 31, 32, 40)), -24.5, 0.1);

		var u = s.Spur("unten", Hall.Under);
		var cel = Stab.Celesta();
		u.Add("celesta", cel, M(Thema.KLECKS, 0, 12).And(M(schleich, 24, 12), M(schleichEnde, 28, 12, 0.6), M(Thema.WACKEL, 32, 12)), -23, 0.4, true, new Echo { Time = 60 / 118.0 * 0.75, Feedback = 0.3, Mix = 0.2 });
		u.Add("harfe", Saite.Harfe(), sa.Arp(new[] { 0, 2, 4, 5, 7, 5, 4, 2 }, 0.5, 45, 0, 8, 0.5, 1.2).And(M(Thema.WACKEL, 8, 0, 0.75), sa.Arp(new[] { 0, 2, 3, -1, -1, -1, 4, 2 }, 0.5, 45, 8, 16, 0.4, 1.2), sa.Arp(new[] { 0, 2, 4, 5, 6, 7, 8, 7, 6, 5, 4, 5, 4, 3, 2, 1 }, 0.25, 48, 16, 24, 0.42, 1), sa.Arp(new[] { 0, -1, 3, -1, 4, -1, 3, -1 }, 0.5, 45, 24, 32, 0.45, 1), sa.Arp(new[] { 0, 2, 4, 5, 7, 5, 4, 2 }, 0.5, 45, 32, 40, 0.5, 1.2)), -24, 0.35);
		u.Add("wal", Blas.Wal(), wal, -23.5, 0.6, true);
		u.Add("chor", new Chor { Vowel = "u" }, sa.Pad(4, 55, 76, 0, 16, 0.55, 0.97).And(sa.Pad(4, 55, 76, 24, 40, 0.55, 0.97)), -28.5, 0.5);
		u.Add("chor_auf", new Chor { Vowel = "ua" }, sa.Pad(4, 58, 79, 16, 24, 0.7, 0.97), -26.5, 0.5);
		u.Add("bass", new Analog { Cut = 260, EnvCut = 380, Attack = 0.02, Release = 0.16, Square = 0, Sub = 0.8 }, sa.Bass("R/4 r/1 5/3 | R/4 5/2 a/2", 33, 0, 40), -26, 0.12);
		u.Drum("blasen", -30, 0.5, Blasen(sa, "o..-..x.o...-.x.|..o..-x...o.x-..", 0, 40, 72, 0.7, 3), D("tom", "x.........o.....", 0, 40, 0.5, 45));

		var l = s.Spur("lauf", Hall.Room);
		l.Drum("besen", -30, 0.2, D("brush", "..x...x...x...x-", 0, 40, 0.7), D("swish", "x.......x.......", 0, 40, 0.5, 0, 4, 4, 0.9));
		l.Drum("shaker", -34, 0.15, D("shaker", "o-x-o-x-o-x-o-x-", 0, 24, 0.7), D("shaker", "..x...x...x...x.", 24, 28, 0.6), D("shaker", "o-x-o-x-o-x-o-x-", 28, 40, 0.75));
		l.Drum("trommel", -28, 0.1, D("kick", "x.....o.x.......", 0, 24, 0.7), D("kick", "x.......x.......", 24, 32, 0.6), D("kick", "x.....o.x.....o.", 32, 40, 0.75), D("rim", "....x.......x..-", 0, 24, 0.55));
		l.Drum("kueche", -31, 0.25, D("spoon", "..o.x.o...o.x.oo", 24, 32, 0.7), D("wood", "x..x..x...o.o...", 24, 32, 0.6, 72), D("spoon", "................|..............xx", 0, 24, 0.7), D("lid", "................|................|................|............x...", 24, 32, 0.6), D("clap", "....x.......x...", 32, 40, 0.6));

		var g = s.Spur("gefahr", Hall.Stage);
		g.Gain = 0.85;
		g.Add("streicher", Streicher.Kurz(), sa.Arp(new[] { 0, 0, 2, 0, 1, 0, 2, 1 }, 0.5, 50, 0, 40, 0.7, 0.3, "s"), -26, 0.25);
		g.Drum("trommeln", -24, 0.25, D("taiko", "x..x..x.x..x..o.", 0, 40, 0.75), D("tom", "..........o.o.xx", 0, 40, 0.6, 52));
		g.Drum("schellen", -31, 0.2, D("tamb", "..x...x...x...x.", 0, 40, 0.7), D("snare", "--o---o---o---x-", 0, 40, 0.5));

		var z = s.Spur("glanz", Hall.Glass);
		z.Bass = false;
		z.Gain = 0.75;
		z.Add("glocken", Stab.Glockenspiel(), sa.Arp(new[] { 0, 1, 2, 3, 4, 3, 2, 1, 2, 3, 4, 5, 6, 5, 4, 2 }, 0.25, 79, 0, 40, 0.6, 0.3), -27, 0.4);
		z.Add("harfe", Saite.Harfe(), sa.Arp(new[] { 3, 5, 7, 8, 9, 8, 7, 5 }, 0.5, 62, 0, 40, 0.5, 0.6), -30, 0.35);
		z.Drum("triangel", -34, 0.3, D("tri", "x.......o.......", 0, 40, 0.6));
		return s;
	}
}
