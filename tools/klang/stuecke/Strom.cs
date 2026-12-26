namespace Klang;

public static partial class Lieder
{
	/// Abschnitt 4, Rutschpartie. 156 BPM, D-mixolydisch mit Ausflug nach F und B: Banjo rollt, Trommeln treiben,
	/// Blech ruft. „oben“ = Bobbahn auf festem Pudding, „unten“ = Strom unter Wasser, „jagd“ = Kugel im Nacken.
	static Stueck Strom()
	{
		var s = new Stueck { Bpm = 156, Normal = new[] { "oben" }, Target = -18 };
		var sa = s.Satz = new Satz(string.Join("|",
			"D | D | C | G | D | D | C:2 G:2 | A",            // A: Ruf
			"D | G | A | F#m | G | Gm6 | Em7 A7 | D",           // B: Klecks-Thema im Galopp
			"F | F | Bb | Bb | C | C | A7 | A7",                // C: Wal-Thema im Blech, eine Terz höher
			"Dm | Dm | Bb | Bb | Gm | Gm | A7sus4 | A7",         // D: Schlucht wird eng
			"D | G | A | F#m | Bb | C | D | A7"), 4);           // E: Schluss über B und C
		const string ruf = "D4/3a A4/1s D5/2a C5/1 A4/1 | D5/4a r/4 | E4/3a G4/1s C5/2a B4/1 G4/1 | B4/4a r/4 | D4/3a A4/1s D5/2a E5/1 F#5/1 | A5/4a r/4 | G5/2a E5/2 D5/2 B4/2 | C#5/2a E5/2s A4/2s r/2";
		const string walF = "C5/6l D5/2l | A5/8 | G5/6l F5/2l | D5/8 | C5/6l D5/2l | G5/8 | A5/3 G5/1 E5/2 C#5/2 | E5/6 r/2";
		const string eng = "D5/1s D5/1s r/1 F5/1s D5/1s r/1 A4/2 | D5/1s D5/1s r/1 F5/1s E5/1s r/1 D5/2 | F5/1s F5/1s r/1 D5/1s Bb4/1s r/1 F4/2 | Bb4/1 D5/1 F5/2a D5/2s r/2 | G5/1s G5/1s r/1 Bb5/1s G5/1s r/1 D5/2 | G5/1 F5/1 D5/2a Bb4/2s r/2 | A4/1 D5/1 E5/2a D5/1 E5/1 G5/2 | E5/2a C#5/2a A4/2a r/2";
		const string schluss = "D5/2 A5/2a F#5/2 D5/2 | G5/2a F#5/1 D5/1 B4/2 r/2 | C#5/2 E5/2a A5/2 E5/2 | F#5/2a E5/1 C#5/1 A4/2 r/2 | D5/2 F5/2a Bb5/2 F5/2 | E5/2 G5/2a C6/2 G5/2 | F#5/3a E5/1 D5/4 | C#5/2a E5/2a A4/2 r/2";

		var o = s.Spur("oben", Hall.Room);
		var banjo = Saite.Banjo();
		banjo.Pan = -0.3;
		o.Add("banjo", banjo, sa.Arp(new[] { 0, 2, 4, 1, 3, 4, 2, 4 }, 0.25, 50, 0, 40, 0.62, 0.3), -25, 0.15);
		var tr = Blas.Trompete(2);
		tr.Pan = 0.15;
		o.Add("trompeten", tr, M(ruf, 0).And(M(eng, 24, 0, 0.65), M(schluss, 32, 0, 0.8)), -23, 0.3, true);
		var kl = Blas.Klarinette();
		o.Add("klarinette", kl, M(Thema.WACKEL, 8, 12, 0.7), -25, 0.25, true);
		o.Add("xylophon", Stab.Xylophon(), M(Thema.WACKEL, 8, 12, 0.7).And(sa.Arp(new[] { 0, 1, 2, 3 }, 0.5, 74, 32, 40, 0.5, 0.2)), -25.5, 0.2);
		o.Add("hoerner", Blas.Horn(3), M(walF, 16, 0, 0.85).And(sa.Comp("x.....x.x.......", 3, 53, 69, 0, 8, 0.6, 0.35), sa.Comp("x.....x.....x...", 3, 53, 69, 32, 40, 0.65, 0.4)), -23.5, 0.4, true);
		o.Add("tuba", Blas.Tuba(), sa.Bass("R/2s R/2s 5/2s R/2s | R/2s R/2s 5/2s a/2s", 33, 0, 40), -24, 0.12);
		o.Add("streicher", Streicher.Kurz(), sa.Comp("x.xxx.xxx.xxx.xx", 2, 57, 72, 16, 32, 0.6, 0.2, 0, "s"), -27, 0.25);
		o.Drum("trommeln", -23, 0.18, D("kick", "x...x...x...x...", 0, 40, 0.8), D("snare", "..x...x...x...x-", 0, 24, 0.5), D("snare", "..x...x...x...x-|..x...x...x.xxxx", 24, 40, 0.55), D("taiko", "x.....x...x.....", 16, 40, 0.7));
		o.Drum("becken", -31, 0.2, D("tamb", "..x...x...x...x.", 0, 40, 0.6), D("crash", "x" + new string('.', 127), 0, 40, 0.8), D("hat", "o-o-o-o-o-o-o-o-", 16, 40, 0.6));

		var u = s.Spur("unten", Hall.Under);
		u.Gain = 1.1;
		var cel = Stab.Kalimba();
		u.Add("kalimba", cel, sa.Arp(new[] { 0, 2, 4, 1, 3, 4, 2, 4 }, 0.25, 62, 0, 40, 0.55, 0.3), -26, 0.35);
		u.Add("wal", Blas.Wal(), M("D4/6l A4/2l | D5/8 | C5/6l G4/2l | B4/8 | D4/6l A4/2l | F#5/8 | E5/4l D5/4 | C#5/8", 0).And(M(walF, 16), M("D5/8 | F5/8 | F5/6l D5/2l | Bb4/8 | G5/8 | Bb4/8 | D5/4l E5/4l | C#5/8", 24)), -24.5, 0.55, true);
		u.Add("vibraphon", Stab.Vibraphon(), M(Thema.KLECKS, 8).And(M(schluss, 32)), -24, 0.4, true);
		u.Add("chor", new Chor { Vowel = "o" }, sa.Pad(4, 55, 74, 0, 40, 0.6, 0.96), -28, 0.5);
		u.Add("bass", new Analog { Cut = 340, EnvCut = 700, EnvT = 0.12, Release = 0.08 }, sa.Bass("R/1s R/1s 8/1s R/1s R/1s R/1s 5/1s 8/1s", 33, 0, 40), -24, 0.08);
		u.Drum("tiefe", -25, 0.3, D("kick", "x.......x.......", 0, 40, 0.8), D("tom", "..x...x..x..x.x.", 0, 40, 0.6, 50), Blasen(sa, "x..x..x.x..x..xx", 0, 40, 70, 0.7, 8));

		var j = s.Spur("jagd", Hall.Stage);
		j.Gain = 0.9;
		j.Add("posaunen", Blas.Posaune(3), sa.Comp("x.....x.....x.x.", 2, 45, 60, 0, 40, 0.8, 0.3, 0, "sa"), -25, 0.25);
		j.Add("streicher", Streicher.Kurz(), sa.Arp(new[] { 0, 1, 2, 1, 3, 2, 1, 2 }, 0.25, 62, 0, 40, 0.7, 0.2, "s"), -26, 0.3);
		j.Drum("donner", -23, 0.3, D("boom", "x.......x.....x.", 0, 40, 0.85), D("taiko", "x.xx..xxx.xx.xxx", 0, 40, 0.7), D("snare", "xoxoxoxoxoxoxoxx", 0, 40, 0.35));
		return s;
	}
}
