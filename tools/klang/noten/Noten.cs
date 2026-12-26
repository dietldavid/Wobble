using System.Globalization;
using System.Text.RegularExpressions;

namespace Klang;

/// Eine Note in Schlägen (Viertel) ab Beginn des Stücks.
public readonly record struct Note(double At, double Len, double Midi, double Vel = 0.7, string Art = "");

public sealed record Akkord(double At, double Len, string Name, int Root, int Bass, int[] Tones)
{
	public bool Has(double midi) => Tones.Contains(((int)Math.Round(midi) % 12 + 12) % 12);
}

/// Notenschrift: Melodien, Akkorde, Schlagmuster.
public static class Schrift
{
	static readonly Dictionary<char, int> STEP = new() { ['C'] = 0, ['D'] = 2, ['E'] = 4, ['F'] = 5, ['G'] = 7, ['A'] = 9, ['B'] = 11 };
	static readonly (string name, int[] tones)[] KINDS = {
		("maj9", new[] { 0, 4, 7, 11, 2 }), ("maj7", new[] { 0, 4, 7, 11 }), ("m7b5", new[] { 0, 3, 6, 10 }), ("dim7", new[] { 0, 3, 6, 9 }), ("mmaj7", new[] { 0, 3, 7, 11 }),
		("7sus4", new[] { 0, 5, 7, 10 }), ("7b9", new[] { 0, 4, 7, 10, 1 }), ("add9", new[] { 0, 4, 7, 2 }), ("sus2", new[] { 0, 2, 7 }), ("sus4", new[] { 0, 5, 7 }), ("lyd", new[] { 0, 4, 7, 6 }), ("69", new[] { 0, 4, 7, 9, 2 }),
		("m9", new[] { 0, 3, 7, 10, 2 }), ("m7", new[] { 0, 3, 7, 10 }), ("m6", new[] { 0, 3, 7, 9 }), ("dim", new[] { 0, 3, 6 }), ("aug", new[] { 0, 4, 8 }),
		("9", new[] { 0, 4, 7, 10, 2 }), ("7", new[] { 0, 4, 7, 10 }), ("6", new[] { 0, 4, 7, 9 }), ("m", new[] { 0, 3, 7 }), ("5", new[] { 0, 7 }), ("", new[] { 0, 4, 7 }) };

	static double Num(string s) => double.Parse(s, CultureInfo.InvariantCulture);

	static (int pc, string rest) Pc(string s)
	{
		var p = STEP[s[0]];
		var i = 1;
		for (; i < s.Length && (s[i] == '#' || s[i] == 'b'); i++) p += s[i] == '#' ? 1 : -1;
		return ((p + 12) % 12, s[i..]);
	}

	/// "D | G | Em7 A7 | Bb/D": je Takt ein oder mehrere Akkorde, gleichmäßig verteilt oder mit :Schlägen.
	public static List<Akkord> Akkorde(string text, int beats)
	{
		var list = new List<Akkord>();
		var bars = text.Split('|', StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries);
		for (var b = 0; b < bars.Length; b++)
		{
			var names = bars[b].Split(' ', StringSplitOptions.RemoveEmptyEntries);
			var at = (double)b * beats;
			foreach (var raw in names)
			{
				var len = (double)beats / names.Length;
				var n = raw;
				if (n.Contains(':')) { len = Num(n.Split(':')[1]); n = n.Split(':')[0]; }
				var slash = n.Split('/');
				var (root, kind) = Pc(slash[0]);
				var k = KINDS.First(k => k.name == kind);
				var bass = slash.Length > 1 ? Pc(slash[1]).pc : root;
				list.Add(new Akkord(at, len, n, root, bass, k.tones.Select(t => (t + root) % 12).ToArray()));
				at += len;
			}
			if (Math.Abs(at - (b + 1) * beats) > 1e-6) throw new Exception($"Akkordtakt {b + 1} hat falsche Länge: {bars[b]}");
		}
		return list;
	}

	/// "A4/1 D5/2s r/1 | …": Tonname mit Oktave, Länge in Achteln (3t = Achteltriole usw. als Zahl), Zeichen für die Spielart
	/// (s kurz, l gebunden, a betont, t Tremolo, g gleiten, p leise, f laut).
	public static List<Note> Mel(string text, int beats, double firstBar = 0, double up = 0, double vel = 0.72)
	{
		var list = new List<Note>();
		var bar = firstBar * beats;
		foreach (var part in text.Split('|', StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries))
		{
			var at = bar;
			foreach (var tok in part.Split((char[])null, StringSplitOptions.RemoveEmptyEntries))
			{
				var m = Regex.Match(tok, @"^(r|[A-G][#b]*-?\d)/([\d.]+)([a-z]*)$");
				if (!m.Success) throw new Exception("Note unlesbar: " + tok);
				var len = Num(m.Groups[2].Value) / 2;
				if (m.Groups[1].Value != "r")
				{
					var (pc, oct) = Pc(m.Groups[1].Value);
					var art = m.Groups[3].Value;
					var midi = 12 * (int.Parse(oct) + 1) + pc;
					if (m.Groups[1].Value.StartsWith("Cb")) midi -= 12;
					if (m.Groups[1].Value.StartsWith("B#")) midi += 12;
					list.Add(new Note(at, len, midi + up, vel * (art.Contains('p') ? 0.7 : art.Contains('f') ? 1.2 : 1) * (art.Contains('a') ? 1.12 : 1), art.Replace("p", "").Replace("f", "")));
				}
				at += len;
			}
			if (Math.Abs(at - bar - beats) > 0.02) throw new Exception($"Takt {bar / beats + 1:0} hat {(at - bar) * 2:0.##} Achtel: {part}");
			bar += beats;
		}
		return list;
	}

	/// Schlagmuster in Sechzehnteln: X laut, x normal, o leise, - ganz leise, . Pause. Wiederholt sich von from bis to (Takte).
	public static List<Note> Schlag(string kind, string pattern, int beats, double from, double to, double vel = 0.75, double midi = 0, int perBeat = 4, double len = 0.25)
	{
		var p = pattern.Replace("|", "").Replace(" ", "");
		var list = new List<Note>();
		var step = 1.0 / perBeat;
		for (var i = 0; from * beats + i * step < to * beats - 1e-6; i++)
		{
			var v = p[i % p.Length] switch { 'X' => 1.15, 'x' => 0.9, 'o' => 0.62, '-' => 0.36, _ => 0.0 };
			if (v > 0) list.Add(new Note(from * beats + i * step, len, midi, vel * v, kind));
		}
		return list;
	}
}

/// Begleitung aus Akkorden: Stimmführung mit kleinen Schritten, Bassfiguren, Zerlegungen.
public sealed class Satz
{
	public readonly List<Akkord> Chords;
	public readonly int Beats;
	public Satz(string text, int beats) { Chords = Schrift.Akkorde(text, beats); Beats = beats; }
	public double Bars => (Chords[^1].At + Chords[^1].Len) / Beats;
	public Akkord At(double beat) => Chords.Last(c => c.At <= beat + 1e-6);

	/// Lage mit n Tönen zwischen lo und hi, möglichst nah an der vorigen.
	public static int[] Voice(Akkord c, int n, int lo, int hi, int[] prev)
	{
		var pool = Enumerable.Range(lo, hi - lo + 1).Where(m => c.Tones.Contains(m % 12)).ToArray();
		int[] best = null;
		var score = double.MaxValue;
		void Try(int[] pick, int k, int from)
		{
			if (k == n)
			{
				var s = 0.0;
				var pcs = pick.Select(p => p % 12).Distinct().Count();
				s += (Math.Min(n, c.Tones.Length) - pcs) * 9;
				if (c.Tones.Length > 2 && !pick.Any(p => p % 12 == c.Tones[1])) s += 8; // die Terz gehört dazu
				for (var i = 1; i < n; i++) { var d = pick[i] - pick[i - 1]; if (d < 3) s += (3 - d) * 2.5; if (d > 9) s += (d - 9) * 1.5; }
				s += prev == null ? Math.Abs(pick.Average() - (lo + hi) / 2.0) : pick.Zip(prev, (a, b) => Math.Abs(a - b)).Sum() + 0.15 * Math.Abs(pick.Average() - (lo + hi) / 2.0);
				if (s < score) { score = s; best = (int[])pick.Clone(); }
				return;
			}
			for (var i = from; i < pool.Length; i++) { pick[k] = pool[i]; Try(pick, k + 1, i + 1); }
		}
		Try(new int[n], 0, 0);
		return best ?? pool.Take(n).ToArray();
	}

	IEnumerable<(Akkord c, int[] v)> Voices(int n, int lo, int hi, double from, double to)
	{
		int[] prev = null;
		foreach (var c in Chords)
		{
			var v = Voice(c, n, lo, hi, prev);
			prev = v;
			if (c.At >= from * Beats - 1e-6 && c.At < to * Beats - 1e-6) yield return (c, v);
		}
	}

	/// Liegende Akkorde.
	public List<Note> Pad(int n, int lo, int hi, double from, double to, double vel = 0.6, double hold = 1, string art = "")
	{
		var list = new List<Note>();
		foreach (var (c, v) in Voices(n, lo, hi, from, to)) foreach (var m in v) list.Add(new Note(c.At, c.Len * hold, m, vel, art));
		return list;
	}

	/// Akkordschläge nach Muster in Sechzehnteln; strum = Sekundenbruchteil in Schlägen zwischen den Saiten.
	public List<Note> Comp(string pattern, int n, int lo, int hi, double from, double to, double vel = 0.6, double len = 0.4, double strum = 0, string art = "", int perBeat = 4)
	{
		var list = new List<Note>();
		var hits = Schrift.Schlag("", pattern, Beats, from, to, vel, 0, perBeat);
		var v = Voices(n, lo, hi, from, to).ToArray();
		var k = 0;
		foreach (var h in hits)
		{
			var (_, tones) = v.Last(x => x.c.At <= h.At + 1e-6);
			var up = k++ % 2 == 1;
			for (var i = 0; i < tones.Length; i++) list.Add(new Note(h.At + strum * (up ? tones.Length - 1 - i : i), len, tones[i], h.Vel * (up && strum > 0 ? 0.85 : 1), art));
		}
		return list;
	}

	/// Zerlegte Akkorde: Folge von Stufen (0 = tiefster Akkordton ab lo), step in Schlägen.
	public List<Note> Arp(int[] order, double step, int lo, double from, double to, double vel = 0.6, double len = 0, string art = "")
	{
		var list = new List<Note>();
		var i = 0;
		for (var t = from * Beats; t < to * Beats - 1e-6; t += step, i++)
		{
			var c = At(t);
			var idx = order[i % order.Length];
			if (idx < 0) continue;
			var pool = Enumerable.Range(lo, 60).Where(m => c.Tones.Contains(m % 12)).ToArray();
			list.Add(new Note(t, Math.Min(len > 0 ? len : step, Math.Max(step, c.At + c.Len - t)), pool[idx], vel * (i * step % 1 < 1e-6 ? 1.1 : 0.92), art));
		}
		return list;
	}

	/// Bass: je Takt "R/2 5/2 8/1 a/1": Grundton, Quinte, Oktave, Terz (3), Schritt zum nächsten Grundton (a), Pause (r). Längen in Achteln.
	public List<Note> Bass(string figure, int lo, double from, double to, double vel = 0.75, string art = "")
	{
		var list = new List<Note>();
		var bars = figure.Split('|', StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries);
		var prev = lo + 5.0;
		for (var b = 0; from + b < to - 1e-6; b++)
		{
			var at = (from + b) * Beats;
			foreach (var tok in bars[b % bars.Length].Split(' ', StringSplitOptions.RemoveEmptyEntries))
			{
				var m = Regex.Match(tok, @"^(r|R|5|8|3|a)/([\d.]+)([a-z]*)$");
				if (!m.Success) throw new Exception("Bass unlesbar: " + tok);
				var len = double.Parse(m.Groups[2].Value, CultureInfo.InvariantCulture) / 2;
				var c = At(at);
				var root = lo + ((c.Bass - lo % 12) % 12 + 12) % 12;
				if (root > lo + 9 && root - 12 >= lo - 3) root -= 12;
				var next = At(Math.Min(at + len, Chords[^1].At));
				var goal = lo + ((next.Bass - lo % 12) % 12 + 12) % 12;
				double? midi = m.Groups[1].Value switch
				{
					"R" => root,
					"8" => root + 12,
					"5" => c.Tones.Contains((c.Bass + 7) % 12) ? root + (root > lo + 5 ? -5 : 7) : c.Tones.Contains((c.Bass + 6) % 12) ? root + 6 : root + 12,
					"3" => root + (c.Tones.Contains((c.Bass + 4) % 12) ? 4 : c.Tones.Contains((c.Bass + 3) % 12) ? 3 : 5),
					"a" => goal + (prev > goal ? 2 : -1) switch { 2 when c.Tones.Contains((goal + 2) % 12) => 2, 2 => 1, var x => x },
					_ => null,
				};
				if (midi is { } v) { list.Add(new Note(at, len * 0.94, v, vel, art + m.Groups[3].Value)); prev = v; }
				at += len;
			}
		}
		return list;
	}
}

public static class NotenHilfe
{
	public static List<Note> Up(this IEnumerable<Note> n, double semis) => n.Select(x => x with { Midi = x.Midi + semis }).ToList();
	public static List<Note> Vel(this IEnumerable<Note> n, double k) => n.Select(x => x with { Vel = x.Vel * k }).ToList();
	public static List<Note> Shift(this IEnumerable<Note> n, double beats) => n.Select(x => x with { At = x.At + beats }).ToList();
	public static List<Note> With(this IEnumerable<Note> n, string art) => n.Select(x => x with { Art = x.Art + art }).ToList();
	public static List<Note> Cut(this IEnumerable<Note> n, double fromBeat, double toBeat) => n.Where(x => x.At >= fromBeat - 1e-6 && x.At < toBeat - 1e-6).ToList();
	/// Lautstärke steigt oder fällt über den Abschnitt.
	public static List<Note> Fade(this IEnumerable<Note> n, double fromBeat, double toBeat, double a, double b) => n.Select(x => x with { Vel = x.Vel * Lerp(a, b, Clamp((x.At - fromBeat) / (toBeat - fromBeat))) }).ToList();
	public static List<Note> And(this IEnumerable<Note> n, params IEnumerable<Note>[] more) => n.Concat(more.SelectMany(m => m)).ToList();
	public static List<Note> Rep(this IEnumerable<Note> n, int times, double beats) => Enumerable.Range(0, times).SelectMany(k => n.Select(x => x with { At = x.At + k * beats })).ToList();
}
