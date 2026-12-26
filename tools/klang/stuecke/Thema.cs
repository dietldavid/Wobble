namespace Klang;

/// Das gemeinsame Thema des Levels, in D-Dur notiert.
/// Wal-Thema: Anlauf 5-6, dann ein immer größerer Sprung (zur 3, zur 2, zur hohen 5), der in Schritten zurücksinkt.
/// Klecks-Thema: dasselbe Gerüst 5-3-2-1-6, aber gehüpft. Beide passen auf dieselben Akkorde und lassen sich zusammen spielen.
public static class Thema
{
	public const string AKKORDE = "D | G | A | D/F#:1.5 F#m:2.5 | G | Gm6 | Em7 A7 | D";
	public const string WAL = "A4/3l B4/1l F#5/4 | E5/3l D5/1l B4/4 | A4/3l B4/1l E5/4 | D5/3l C#5/1l A4/4 | A4/3l B4/1l A5/4 | G5/3l F#5/1l D5/4 | E5/2l F#5/2l E5/2l C#5/2l | D5/8";
	public const string KLECKS = "A4/1s D5/2s D5/1s F#5/2 E5/2 | D5/2s B4/2s G4/2 r/2 | A4/1s C#5/2s C#5/1s E5/2 D5/2 | C#5/2s A4/2s F#4/2 r/2 | B4/1s D5/2s D5/1s B5/2 A5/2 | G5/2s D5/2s Bb4/2 r/2 | E5/1 G5/2 F#5/1 E5/2 C#5/2 | D5/2s A4/2s D5/2 r/2";
	/// Klecks verziert: das Wackeln (schneller Nebenton) auf der Eins.
	public const string WACKEL = "D5/0.5 E5/0.5 D5/1s A4/1s D5/1s F#5/2 E5/2 | D5/1s D5/1s B4/2s G4/1s A4/1s B4/2 | C#5/0.5 D5/0.5 C#5/1s A4/1s C#5/1s E5/2 D5/2 | C#5/1s C#5/1s A4/2s F#4/1s G4/1s A4/2 | D5/0.5 E5/0.5 D5/1s B4/1s D5/1s B5/2 A5/2 | G5/1s G5/1s D5/2s Bb4/1s D5/1s G5/2 | E5/1 G5/2 F#5/1 E5/2 C#5/2 | D5/2s A4/2s D5/2 r/2";
	/// Mittelteil des Wal-Themas, führt in weiten Bögen nach oben.
	public const string WAL_B = "F#5/3l E5/1l D5/2l F#5/2 | E5/3l D5/1l C#5/4 | D5/3l C#5/1l B4/2l D5/2 | A4/6l A4/1l B4/1l | G4/2l B4/2l D5/2l G5/2 | F#5/3l E5/1l C#5/2l E5/2";
	public const string WAL_B_AKKORDE = "Bm | F#m | G | D/F# | Em7 | A7";
}

public static partial class Lieder
{
	public static readonly Dictionary<string, Func<Stueck>> Alle = new()
	{
		["becken"] = Becken, ["becken_strom"] = Strom, ["becken_konditorei"] = Konditorei, ["becken_krawall"] = Krawall, ["becken_bauch"] = Bauch,
		["becken_walritt"] = Walritt, ["becken_sprung"] = Sprung, ["becken_boss"] = Boss, ["becken_strudel"] = Strudel,
		["becken_rast"] = Rast, ["becken_fund"] = Fund, ["becken_raetsel"] = Raetsel, ["becken_staunen"] = Staunen, ["becken_sieg"] = Sieg, ["becken_ziel"] = Ziel,
	};

	static List<Note> M(string text, double bar = 0, double up = 0, double vel = 0.72, int beats = 4) => Schrift.Mel(text, beats, bar, up, vel);
	static List<Note> D(string kind, string pattern, double from, double to, double vel = 0.75, double midi = 0, int beats = 4, int per = 4, double len = 0.25) => Schrift.Schlag(kind, pattern, beats, from, to, vel, midi, per, len);

	/// Blasen als Schlagzeug: gestimmt auf die Akkorde.
	static List<Note> Blasen(Satz s, string pattern, double from, double to, int lo, double vel, ulong seed)
	{
		var r = new Rng(seed);
		return Schrift.Schlag("bubble", pattern, s.Beats, from, to, vel).Select(n =>
		{
			var pool = Enumerable.Range(lo, 25).Where(m => s.At(n.At).Tones.Contains(m % 12)).ToArray();
			return n with { Midi = pool[r.Int(pool.Length)] };
		}).ToList();
	}
}
