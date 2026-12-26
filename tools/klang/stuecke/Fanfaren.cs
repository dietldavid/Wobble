namespace Klang;

public static partial class Lieder
{
	static Stueck Kurz(double bpm, double tail, string chords, double target = -17) => new() { Bpm = bpm, Loop = false, Tail = tail, Target = target, Satz = new Satz(chords, 4) };

	/// Rückkehrpunkt: der Anlauf des Wal-Themas und ein warmer Akkord.
	static Stueck Rast()
	{
		var s = Kurz(120, 1.6, "Dadd9", -19);
		var o = s.Spur("alles", Hall.Stage);
		o.Add("celesta", Stab.Celesta(), M("A5/1 B5/1 F#6/6"), -21, 0.35);
		o.Add("harfe", Saite.Harfe(), M("D4/1 A4/1 D5/6").And(M("r/1 F#4/1 A4/6")), -22, 0.3);
		o.Add("horn", Blas.Horn(2), M("r/2 D4/6").And(M("r/2 A3/6")).Vel(0.6), -27, 0.4);
		return s;
	}
	/// Versteck gefunden: Klecks-Thema, einmal hoch und mit Schwung.
	static Stueck Fund()
	{
		var s = Kurz(150, 1.6, "D | A7:2 D:2");
		var o = s.Spur("alles", Hall.Stage);
		var mel = M("A5/1s D6/1s D6/1s F#6/1s A6/2a F#6/2 | G6/1 F#6/1 E6/1 C#6/1 D6/4a");
		o.Add("glocken", Stab.Glockenspiel(), mel, -23, 0.3);
		o.Add("trompete", Blas.Trompete(2), mel.Up(-12), -21, 0.25);
		o.Add("horn", Blas.Horn(3), s.Satz.Comp("x.x.x.x.x.......|x.x.x.x.x.......", 3, 54, 70, 0, 2, 0.75, 0.3), -24, 0.3);
		o.Add("pizz", Saite.Pizz(), s.Satz.Comp("x.x.x.x.x.......", 3, 50, 66, 0, 2, 0.75, 0.3), -25, 0.2);
		o.Drum("trommel", -26, 0.25, D("snare", "x.xxx.x.x...xxxx|x...x...x.......", 0, 2, 0.6), D("tri", "........x.......|........x.......", 0, 2, 0.8));
		return s;
	}
	/// Rätsel gelöst: genau drei Töne, 5-6-3.
	static Stueck Raetsel()
	{
		var s = Kurz(132, 1.5, "Dadd9:2 D:2", -19);
		var o = s.Spur("alles", Hall.Glass);
		o.Add("perle", Stab.Perle(), M("A5/1 B5/1 F#6/6a"), -20, 0.35);
		o.Add("marimba", Stab.Marimba(), M("A4/1 B4/1 F#5/6a"), -23, 0.25);
		o.Add("harfe", Saite.Harfe(), M("r/2 D4/0.25 A4/0.25 D5/0.25 F#5/0.25 A5/0.25 D6/4.75"), -26, 0.3);
		return s;
	}
	/// Staunen: sechs Sekunden Aufblühen von D nach B-Dur-Glanz und zurück.
	static Stueck Staunen()
	{
		var s = Kurz(80, 1.6, "Dadd9:2 Bbmaj7:2 | Dmaj9", -18.5);
		var o = s.Spur("alles", Hall.Big);
		o.Add("streicher", Streicher.Flaeche(8), s.Satz.Pad(5, 50, 78, 0, 2, 0.7, 1).Fade(0, 6, 0.6, 1.3), -22, 0.4);
		o.Add("chor", new Chor { Vowel = "ua", Players = 7 }, s.Satz.Pad(4, 57, 78, 0, 2, 0.7, 1).Fade(0, 6, 0.6, 1.3), -23, 0.5);
		o.Add("harfe", Saite.Harfe(), s.Satz.Arp(new[] { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 }, 1 / 6.0, 45, 0, 1.5, 0.6, 2).Fade(0, 6, 0.6, 1.2), -23, 0.35);
		o.Add("horn", Blas.Horn(3), M("A3/3l B3/1l F4/4l | F#4/8"), -24, 0.4);
		o.Drum("becken", -28, 0.4, D("tri", "x.......x.......|x...............", 0, 2, 0.6), D("crash", "................|x...............", 0, 2, 0.6));
		return s;
	}
	/// Boss besiegt.
	static Stueck Sieg()
	{
		var s = Kurz(144, 2.4, "Bb C | D | Gm6 A7 | D");
		var o = s.Spur("alles", Hall.Stage);
		var mel = M("F5/1s F5/1s Bb5/2a G5/1s G5/1s C6/2a | A5/3a B5/1 F#5/4 | Bb5/2 G5/2 A5/2 C#6/2 | D6/8a");
		o.Add("trompeten", Blas.Trompete(3), mel, -20.5, 0.3);
		o.Add("hoerner", Blas.Horn(4), s.Satz.Pad(3, 53, 69, 0, 4, 0.85, 0.95, "a"), -23, 0.35);
		o.Add("tuba", Blas.Tuba(), s.Satz.Bass("R/4 R/4", 31, 0, 4), -23, 0.15);
		o.Add("streicher", Streicher.Kurz(8), s.Satz.Comp("x.xxx.xxx.xxx.xx|x.xxx.xxx.xxx.xx|x.xxx.xxx.xxx.xx|x...............", 3, 60, 76, 0, 4, 0.7, 0.2, 0, "s"), -26, 0.25);
		o.Add("glocken", Stab.Glockenspiel(), mel.Up(12), -27, 0.3);
		o.Drum("trommeln", -23, 0.25, D("snare", "x.xxx...x.xxx...|x.xxx.xxx.xxx.xx|xoxoxoxoxoxoxoxx|x...............", 0, 4, 0.6), D("boom", "x.......x.......", 0, 4, 0.8), D("crash", "................|x...............|................|x...............", 0, 4, 0.9), D("timp", "x.......x.......|x.......x.......|x.......xxxxxxxx|x...............", 0, 4, 0.7, 45));
		return s;
	}
	/// Level geschafft: letzter Bogen des Wal-Themas mit allen.
	static Stueck Ziel()
	{
		var s = Kurz(116, 3, "G | Gm6 | D/A A7 | D", -17.5);
		var o = s.Spur("alles", Hall.Big);
		var mel = M("A4/3l B4/1l A5/4l | G5/3l F#5/1l D5/4l | E5/2l F#5/2l E5/2l C#5/2l | D5/2 F#5/2 A5/2 D6/4".Replace("D6/4", "D6/2"));
		o.Add("geigen", Streicher.Legato(9), mel, -21, 0.35);
		o.Add("trompete", Blas.Trompete(2), mel, -23, 0.3);
		o.Add("pfeifen", Blas.Pfeifen(), mel.Up(12), -26, 0.3);
		o.Add("hoerner", Blas.Horn(4), s.Satz.Pad(3, 52, 68, 0, 4, 0.75, 1), -24, 0.4);
		o.Add("chor", new Chor { Vowel = "ua", Players = 7 }, s.Satz.Pad(4, 55, 76, 0, 4, 0.8, 1), -25, 0.45);
		o.Add("harfe", Saite.Harfe(), s.Satz.Arp(new[] { 0, 2, 3, 4, 5, 6, 7, 6, 5, 4, 3, 2, 1, 2, 3, 4 }, 0.25, 43, 0, 3, 0.6, 1).And(s.Satz.Arp(new[] { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 }, 1 / 6.0, 50, 3, 3.5, 0.7, 3)), -25, 0.3);
		o.Add("bass", new Layer((Saite.Kontrabass(), 1, 0), (Blas.Tuba(), 0.6, 0)), s.Satz.Bass("R/4 R/4 | R/8 | R/4 R/4 | R/8", 31, 0, 4), -24, 0.2);
		o.Drum("trommeln", -26, 0.3, D("timp", "x.......x.......|x.......x.......|x.......xxxxxxxx|x...............", 0, 4, 0.7, 45), D("crash", "x...............|................|................|x...............", 0, 4, 0.9), D("tri", "x.......x.......", 0, 4, 0.6));
		return s;
	}
}
