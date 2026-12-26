namespace Klang;

public static partial class Lieder
{
	/// Abschnitt 7: im Wal. 72 BPM im Herzschlag, D-dorisch und warm. Der Wal singt sein eigenes Thema von innen,
	/// Perlen antworten. Spuren: Grund (Herz, Bass, Chor), Perlen, Gesang.
	static Stueck Bauch()
	{
		var s = new Stueck { Bpm = 72, Normal = new[] { "grund", "perlen", "gesang" }, Target = -20 };
		var sa = s.Satz = new Satz("Dm9 | Bbmaj7 | Fmaj7 | C6 | Dm9 | Bbmaj7 | Gm9 | A7sus4 A7 | F | Bb | C | Am7 | Bb | Bbm6 | Gm7 C7 | F A7 | Dm9 | Gmaj7 | Bbmaj7 | A7sus4", 4);
		const string sang = "A3/3l D4/1l F4/4 | D4/3l C4/1l A3/4 | A3/3l C4/1l E4/4 | G4/3l E4/1l C4/4 | A3/3l D4/1l A4/4 | F4/3l D4/1l Bb3/4 | D4/3l F4/1l Bb4/4 | A4/4l C#4/4";
		// Wal-Thema in F, eine Sexte tiefer als am Himmel
		const string walF = "C4/3l D4/1l A4/4 | G4/3l F4/1l D4/4 | C4/3l D4/1l G4/4 | G4/3l E4/1l C4/4 | F4/3l D4/1l C5/4l | Bb4/3l G4/1l F4/4 | G4/2l A4/2l G4/2l E4/2l | F4/4 E4/4";
		const string aus = "F4/3l E4/1l D4/4 | D4/3l B3/1l G4/4 | F4/3l D4/1l A4/4 | D4/4l E4/4";

		var g = s.Spur("grund", Hall.Belly);
		g.Drum("herz", -22.5, 0.12, D("lub", "x...............", 0, 20, 0.9), D("dub", "....o...........", 0, 20, 0.9), D("lub", "........x.......", 0, 20, 0.75), D("dub", "............o...", 0, 20, 0.75));
		g.Add("bass", new Analog { Cut = 200, EnvCut = 260, Attack = 0.06, Release = 0.5, Square = 0, Sub = 0.7 }, sa.Bass("R/5 5/3 | R/8", 33, 0, 20), -25, 0.15);
		g.Add("chor", new Chor { Vowel = "u", Players = 6, Attack = 0.5, Release = 0.9 }, sa.Pad(4, 50, 69, 0, 20, 0.55, 0.98), -25, 0.5);
		g.Add("flaeche", Pfeife.Weich(), sa.Pad(3, 57, 74, 0, 20, 0.5, 0.98), -28, 0.4);
		g.Add("harmonium", Pfeife.Harmonium(), sa.Pad(3, 45, 60, 8, 16, 0.5, 0.98), -30, 0.3);

		var p = s.Spur("perlen", Hall.Glass);
		p.Bass = false;
		p.Add("perlen", Stab.Perle(), sa.Arp(new[] { 0, 2, 4, 6, 5, 3, -1, 4 }, 0.5, 65, 0, 8, 0.55, 1.5).And(sa.Arp(new[] { 1, 3, 5, 7, 8, 7, 5, 3 }, 0.5, 65, 8, 16, 0.6, 1.5), sa.Arp(new[] { 0, -1, 4, -1, 6, -1, 3, -1 }, 0.5, 65, 16, 20, 0.5, 2)), -25, 0.45, false, new Echo { Time = 60 / 72.0 * 0.75, Feedback = 0.35, Mix = 0.3 });
		p.Add("harfe", Saite.Harfe(), sa.Arp(new[] { 0, 1, 2, 3, 4, 5, 6, 7, -1, -1, -1, -1, -1, -1, -1, -1 }, 0.25, 50, 0, 20, 0.5, 1.5), -28, 0.35);
		p.Drum("tropfen", -34, 0.6, Blasen(sa, "....o.....-...o.|..-.....o.......", 0, 20, 74, 0.7, 4).Select(n => n with { Art = "drop" }).ToList());

		var w = s.Spur("gesang", Hall.Belly);
		w.Bass = false;
		w.Add("wal", Blas.Wal(), M(sang, 0).And(M(walF, 8), M(aus, 16)), -22.5, 0.6, true);
		var cello = Streicher.Solo();
		cello.Pan = -0.2;
		w.Add("cello", cello, M(walF, 8, -12, 0.6), -27, 0.4);
		w.Add("chor_auf", new Chor { Vowel = "ua", Players = 6 }, sa.Pad(3, 60, 77, 8, 16, 0.6, 0.97), -28, 0.5);
		return s;
	}
}
