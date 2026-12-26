namespace Klang;

public static partial class Lieder
{
	/// Abschnitt 6: Zirkus und Ringkampf in F. Drei Stufen, die sich aufeinander türmen: Tuba und Drehorgel,
	/// dann Blech und Klatschen, zuletzt alles mit Piccolo und Wirbeln.
	static Stueck Krawall()
	{
		var s = new Stueck { Bpm = 138, Swing = 0.52, Normal = new[] { "stufe1", "stufe2" }, Target = -18 };
		var sa = s.Satz = new Satz(string.Join("|",
			"F | F | C7 | F | F | D7 | G7 | C7", "F | F | C7 | A7 | Dm | Bbm6 | F/C C7 | F",
			"Bb | Bbm6 | F | D7 | G7 | G7 | C7 | C7", "F | Ab | Db | C7 | F | D7 | Gm7 C7 | F"), 4);
		const string a1 = "C5/1s F5/2s F5/1s A5/2 G5/1 F5/1 | A5/1 Bb5/1 A5/1 G#5/1 A5/2s F5/2s | G5/1 A5/1 G5/1 F#5/1 G5/2s E5/2s | F5/2s A5/2s C6/2a r/2 | C5/1s F5/2s F5/1s A5/2 G5/1 F5/1 | A5/1 C6/1 A5/1 F#5/1 D5/2s F#5/2s | G5/1 B5/1 A5/1 G5/1 F5/1 E5/1 D5/1 F5/1 | E5/2a C5/2s Bb4/2s r/2";
		const string a2 = "C5/1s F5/2s F5/1s A5/2 G5/1 F5/1 | A5/1 Bb5/1 A5/1 G#5/1 A5/2s F5/2s | G5/1 A5/1 G5/1 F#5/1 G5/2s Bb5/2s | A5/2a C#6/2s E5/2s r/2 | D5/1 E5/1 F5/1 A5/1 D6/2a A5/2s | Db6/2a Bb5/2s G5/2s F5/2s | A5/1 C6/1 A5/1 F5/1 G5/1 E5/1 C5/1 E5/1 | F5/2a C5/2s F5/2a r/2";
		const string trio = "D5/3l C5/1l Bb4/2 F5/2 | Db5/3l C5/1l Bb4/2 G4/2 | A4/3l C5/1l F5/4 | F#5/3 E5/1 D5/2 C5/2 | B4/3l D5/1l G5/4 | F5/3l E5/1l D5/2 B4/2 | C5/2 E5/2 G5/2 Bb5/2 | Bb5/1s G5/1s E5/1s C5/1s Bb4/2a r/2";
		const string fin = "A5/2a F5/2s A5/1 Bb5/1 C6/2 | C6/2a Ab5/2s Eb5/1 F5/1 Ab5/2 | F5/2a Ab5/2s Db6/2 Ab5/2 | G5/1 A5/1 Bb5/1 G5/1 E5/2a C5/2s | A5/2a F5/2s A5/1 Bb5/1 C6/2 | A5/1 C6/1 A5/1 F#5/1 D5/2a C5/2s | Bb4/1 D5/1 G5/1 Bb5/1 G5/1 E5/1 C5/1 E5/1 | F5/2a A5/2a F5/2a r/2";
		var mel = M(a1, 0).And(M(a2, 8), M(trio, 16), M(fin, 24));

		var a = s.Spur("stufe1", Hall.Stage);
		a.Add("drehorgel", Pfeife.Drehorgel(), mel.Vel(0.9), -23.5, 0.22, true);
		a.Add("tuba", Blas.Tuba(), sa.Bass("R/2s r/2 5/2s r/2 | R/2s r/2 5/2s a/2s", 33, 0, 32), -23, 0.15);
		a.Add("akkordeon", Pfeife.Akkordeon(), sa.Comp("..x...x...x...x.", 3, 55, 70, 0, 32, 0.6, 0.25, 0, "s"), -28, 0.2);
		a.Drum("trommel", -25, 0.2, D("boom", "x.......x.......", 0, 32, 0.7), D("snare", "..o...o...o...oo", 0, 32, 0.4), D("lid", "x" + new string('.', 63), 0, 32, 0.6));

		var b = s.Spur("stufe2", Hall.Stage);
		b.Add("posaune", Blas.Posaune(), M("r/6 C4/1s D4/1s | F4/3ag C4/1 F4/2s r/2 | r/4 E4/2sa G4/2sa | F4/2sa C4/2sa A3/2sa r/2 | r/6 C4/1s D4/1s | F#4/3ag D4/1 F#4/2s r/2 | r/4 F4/2sa D4/2sa | E4/2sa G4/2sa Bb3/2sa r/2", 0, 0, 0.8).Rep(1, 0).And(M("r/6 C4/1s D4/1s | F4/3ag C4/1 F4/2s r/2 | r/4 E4/2sa G4/2sa | E4/2sa C#4/2sa A3/2sa r/2 | F4/3ag D4/1 A3/2s r/2 | F4/3ag Db4/1 Bb3/2s r/2 | F4/2sa A3/2sa G3/2sa C4/2sa | F3/2sa C4/2sa F4/2sa r/2", 8, 0, 0.8), sa.Pad(2, 48, 62, 16, 24, 0.6, 0.9), sa.Comp("x...x.x.x.......", 2, 48, 62, 24, 32, 0.8, 0.3, 0, "sa")), -25, 0.2);
		b.Add("trompeten", Blas.Trompete(3), sa.Comp("x.....x.x.......", 3, 62, 77, 0, 16, 0.75, 0.25, 0, "s").And(M(trio, 16, 0, 0.7), sa.Comp("x.....x.x...x...", 3, 62, 77, 24, 32, 0.8, 0.25, 0, "s")), -25.5, 0.25);
		b.Drum("klatschen", -26, 0.25, D("clap", "....x.......x...", 0, 32, 0.8), D("stomp", "x.......x.......", 0, 32, 0.8), D("clap", "................|..............xx", 0, 32, 0.7), D("snare", "x.xxx.x.x.xxx.xx", 16, 32, 0.45));

		var c = s.Spur("stufe3", Hall.Stage);
		var pic = Blas.Floete();
		pic.Pan = 0.35;
		c.Add("piccolo", pic, sa.Arp(new[] { 0, 1, 2, 3, 4, 3, 2, 1 }, 0.25, 84, 0, 16, 0.6, 0.24).And(M(trio, 16, 24, 0.7), sa.Arp(new[] { 4, 3, 2, 3, 2, 1, 0, 1 }, 0.25, 84, 24, 32, 0.6, 0.24)), -28, 0.3);
		c.Add("xylophon", Stab.Xylophon(), mel.Up(12), -26, 0.2);
		c.Add("hoerner", Blas.Horn(4), M("F4/8a | A4/8 | G4/8 | C5/8 | F4/8a | F#4/8 | B4/8 | Bb4/8", 0, 0, 0.9).And(M("F4/8a | A4/8 | G4/8 | A4/8 | D5/8a | Db5/8 | C5/8 | A4/8", 8, 0, 0.9), M("D5/8a | Db5/8 | C5/8 | C5/8 | B4/8a | D5/8 | C5/8 | Bb4/8", 16, 0, 0.9), M("C5/8a | C5/8 | Ab4/8 | Bb4/8 | A4/8a | A4/8 | Bb4/8 | A4/8", 24, 0, 0.9)), -25.5, 0.35);
		c.Drum("wirbel", -24, 0.25, D("snare", "xooxooxoxooxooxx", 0, 32, 0.55), D("crash", "x" + new string('.', 63), 0, 32, 0.7), D("tamb", "x.x.x.x.x.x.x.x.", 0, 32, 0.55), D("timp", "x.......x...x...", 0, 32, 0.6, 41));
		return s;
	}
}
