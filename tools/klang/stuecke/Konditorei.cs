namespace Klang;

public static partial class Lieder
{
	/// Abschnitt 5: ein leicht schiefer Walzer in h-Moll. Die Spieluhr ist verstimmt, die Uhr tickt im Takt, die
	/// Harmonie rutscht halbtonweise weg (C statt F#). „glas“ kommt beim Rätseln dazu, „turm“ in der steigenden Flut.
	static Stueck Konditorei()
	{
		var s = new Stueck { Bpm = 132, Beats = 3, Normal = new[] { "grund", "glas" }, Target = -20 };
		var sa = s.Satz = new Satz(string.Join("|",
			"Bm | Bm | G | G | C | C | F#7 | F#7", "Bm | Bm | G | G | C | F#7 | Bm | Bm",
			"D | D | A/C# | A | Am/C | B7 | Em | Em", "Em | A7 | D | G | C#m7b5 | F#7 | Bm | F#7",
			"Bm | Bm | G | G | C | C | F#7 | F#7", "G | Gm6 | D/F# | Fdim7 | Em7 | F#7 | Bm | Bm"), 3);
		// Klecks-Thema in Moll und im Dreier: Gerüst 5-1-3-2 bleibt
		const string a1 = "F#4/2 B4/2 B4/1 C#5/1 | D5/4 C#5/2 | B4/2 G4/2 D4/2 | G4/6 | E4/2 G4/2 C5/1 D5/1 | E5/4 D5/2 | C#5/2 A#4/2 F#4/2 | E5/4 r/2";
		const string a2 = "F#4/2 B4/2 B4/1 C#5/1 | D5/4 F#5/2 | D5/2 B4/2 G4/2 | D5/6 | E5/2 G5/2 E5/2 | C#5/2 A#4/2 E5/2 | D5/2 B4/2 F#4/2 | B4/4 r/2";
		const string b1 = "F#5/3 E5/1 D5/2 | A5/6 | E5/3 D5/1 C#5/2 | A4/6 | C5/2 E5/2 A5/2 | A5/2 F#5/2 D#5/2 | G5/6 | E5/2 B4/2 G4/2";
		const string b2 = "G5/3 F#5/1 E5/2 | C#5/4 E5/2 | F#5/3 E5/1 D5/2 | B4/6 | E5/2 G5/2 E5/2 | C#5/2 F#5/2 A#4/2 | B4/4 D5/2 | C#5/2 A#4/2 F#4/2";
		const string c2 = "B4/2 D5/2 G5/2 | E5/2 D5/2 Bb4/2 | A4/2 D5/2 F#5/2 | F5/2 D5/2 Ab4/2 | G4/2 B4/2 E5/2 | C#5/2 E5/2 F#5/2 | B4/2 F#5/2 D5/2 | B4/4 r/2";
		var mel = M(a1, 0, 12, 0.7, 3).And(M(a2, 8, 12, 0.7, 3), M(b1, 16, 12, 0.7, 3), M(b2, 24, 12, 0.7, 3), M(a1, 32, 12, 0.7, 3), M(c2, 40, 12, 0.7, 3));

		var g = s.Spur("grund", Hall.Stage);
		var uhr = Stab.Spieluhr();
		uhr.Off = 7; // verstimmt
		uhr.Human = 0.009;
		g.Add("spieluhr", uhr, mel, -23, 0.35, true);
		var begl = Stab.Spieluhr();
		begl.Off = 6;
		begl.Pan = -0.2;
		g.Add("spieluhr_2", begl, sa.Comp("..xx", 2, 71, 85, 0, 48, 0.45, 0.8, 0.03, "", 1).Where(n => n.At % 3 >= 1).ToList().And(sa.Comp(".xx", 2, 71, 85, 16, 32, 0.3, 0.8, 0.03, "", 1)), -31, 0.35);
		g.Add("bass", Saite.Kontrabass(), sa.Bass("R/5 r/1", 31, 0, 48), -24.5, 0.15);
		g.Add("pizz", Saite.Pizz(2), sa.Comp(".xx", 3, 54, 71, 0, 48, 0.5, 0.35, 0, "", 1), -29, 0.25);
		g.Drum("uhr", -34, 0.2, D("tick", "x.x...", 0, 48, 0.7, 0, 3, 2).Where(n => (int)Math.Round(n.At) % 2 == 0).ToList(), D("tock", "..x", 0, 48, 0.6, 0, 3, 1).Where(n => (int)Math.Round(n.At) % 2 == 1).ToList(), D("tock", ".x.", 0, 48, 0.55, 0, 3, 1).Where(n => (int)Math.Round(n.At) % 2 == 1).ToList());
		var kl = Blas.Klarinette();
		kl.Pan = 0.25;
		g.Add("klarinette", kl, M(b1, 16, 0, 0.6, 3).And(M(b2, 24, 0, 0.6, 3)), -28, 0.35);

		var f = s.Spur("glas", Hall.Glass);
		f.Bass = false;
		f.Gain = 0.9;
		f.Add("glasharfe", Pfeife.Glasharfe(), sa.Pad(3, 62, 79, 0, 48, 0.55, 0.98), -27, 0.45);
		var glas = Stab.Glas();
		glas.Off = 5;
		f.Add("glaeser", glas, sa.Arp(new[] { 3, 5, 6, 7, 6, 5 }, 0.5, 66, 0, 48, 0.5, 0.6), -29, 0.4, false, new Echo { Time = 60 / 132.0, Feedback = 0.3, Mix = 0.25 });
		f.Add("chor", new Chor { Vowel = "m", Players = 5 }, sa.Pad(3, 54, 71, 16, 48, 0.5, 0.97), -30, 0.5);

		var t = s.Spur("turm", Hall.Stage);
		t.Add("streicher", Streicher.Kurz(), sa.Arp(new[] { 0, 2, 1, 3, 2, 1 }, 0.5, 54, 0, 48, 0.75, 0.3, "s").Fade(0, 144, 0.8, 1.15), -24.5, 0.25);
		t.Add("tief", Streicher.Legato(5), sa.Pad(2, 40, 55, 0, 48, 0.6, 0.95, "t"), -27, 0.3);
		t.Drum("raeder", -26, 0.2, D("wood", "xox-xo", 0, 48, 0.7, 64, 3, 2), D("lid", "x.....", 0, 48, 0.35, 0, 3, 2), D("boom", "x..", 0, 48, 0.7, 0, 3, 1), D("taiko", "x.xx.x", 24, 48, 0.55, 0, 3, 2), D("tick", "xxxxxxxxxxxx", 0, 48, 0.5, 0, 3, 4));
		return s;
	}
}
