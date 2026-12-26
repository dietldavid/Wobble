using System.Globalization;
using System.Text;

namespace Klang;

/// Rechnet Stücke und Töne, misst sie, schreibt QOA nach build/klang (klang_einlesen.gd macht .res daraus).
public static class Backen
{
	public static int Liste()
	{
		Console.WriteLine("musik: " + string.Join(" ", Lieder.Alle.Keys));
		Console.WriteLine("toene: " + string.Join(" ", Toene_.Alle.Keys));
		return 0;
	}

	static void Out(string temp, string group, string name, Buf[] variants, bool loop, bool mono)
	{
		for (var i = 0; i < variants.Length; i++)
		{
			var b = variants[i];
			var ch = mono ? new[] { b.L.Zip(b.R, (a, c) => (a + c) * 0.5f).ToArray() } : new[] { b.L, b.R };
			File.WriteAllBytes(Path.Combine(temp, $"{group}~{name}~{i}~{(loop ? 1 : 0)}.qoa"), Qoa.Encode(ch, SR, loop));
		}
	}

	static string F(double v, string f = "0.###") => v.ToString(f, CultureInfo.InvariantCulture);

	/// Größter Sprung an der Schleifennaht, verglichen mit dem üblichen Sprung davor.
	static (double seam, double usual) Seam(Buf b)
	{
		double u = 0;
		var n = b.N;
		for (var i = n - 2000; i < n; i++) u = Math.Max(u, Math.Abs(b.L[i] - b.L[i - 1]));
		for (var i = 1; i < 2000; i++) u = Math.Max(u, Math.Abs(b.L[i] - b.L[i - 1]));
		return (Math.Abs(b.L[0] - b.L[n - 1]), u);
	}

	public static int Musik(string root, string temp, string[] names)
	{
		var bad = 0;
		foreach (var id in names.Length > 0 ? names : Lieder.Alle.Keys.ToArray())
		{
			if (!Lieder.Alle.TryGetValue(id, out var make)) { Console.WriteLine("Stück unbekannt: " + id); bad++; continue; }
			var clock = System.Diagnostics.Stopwatch.StartNew();
			var s = make();
			s.Id = id;
			Console.WriteLine($"{id}: {s.Bpm:0.##} BPM, {s.Satz.Bars:0} Takte zu {s.Beats}, {s.Seconds:0.00} s");
			Console.Write(s.Harmonie());
			var stems = s.Render(Console.Out);
			var sum = new Buf(stems.First().Value.N);
			var pics = new List<(string, Buf)>();
			foreach (var (name, b) in stems)
			{
				sum.Add(b);
				var bands = Fft.Bands(Fft.Mean(b), new[] { 20.0, 120, 400, 1500, 5000, 20000 });
				var (seam, usual) = Seam(b);
				var dc = Math.Abs(b.L.Average(v => (double)v));
				var ok = b.Peak() < 0.99 && dc < 0.003 && (!s.Loop || seam <= usual * 1.05 + 0.002);
				if (!ok) bad++;
				Console.WriteLine($"  {(ok ? "ok  " : "FEHL")} {name,-10} {Loud.Integrated(b),6:0.0} LUFS  Spitze {b.Peak():0.00}  Naht {seam:0.0000}/{usual:0.0000}  Bänder <120 {bands[0]:0} | <400 {bands[1]:0} | <1k5 {bands[2]:0} | <5k {bands[3]:0} | >5k {bands[4]:0} dB");
				Out(temp, "becken", s.Spuren.Count == 1 ? id : $"{id}_{name}", new[] { b }, s.Loop, false);
				pics.Add(($"{id} {name}", b));
			}
			Console.WriteLine($"  alle Spuren zusammen: Spitze {sum.Peak():0.00}, {Loud.Integrated(sum):0.0} LUFS; Rechenzeit {clock.Elapsed.TotalSeconds:0.0} s");
			Bild.Bogen(Path.Combine(root, "shots", $"klang_{id}.png"), pics, 1, 1500, 300);
			File.WriteAllText(Path.Combine(root, "audio", "becken", id + ".json"), Daten(s));
		}
		return bad;
	}

	/// Takt, Länge, Akkorde und (wenn vorhanden) die Notenliste fürs Spiel.
	static string Daten(Stueck s)
	{
		var o = new StringBuilder();
		o.Append($"{{\n\"bpm\": {F(s.Bpm, "0.######")}, \"beats\": {s.Beats}, \"bars\": {F(s.Satz.Bars)}, \"length\": {F((double)S(s.Seconds) / SR, "0.########")}, \"loop\": {(s.Loop ? "true" : "false")},\n");
		o.Append($"\"tracks\": [{string.Join(", ", s.Spuren.Select(t => $"\"{t.Name}\""))}],\n\"chords\": [");
		o.Append(string.Join(", ", s.Satz.Chords.Select(c => $"[{F(c.At * 60 / s.Bpm, "0.####")}, \"{c.Name}\", [{string.Join(", ", c.Tones)}]]")));
		o.Append("]");
		if (s.Notenliste != null)
			o.Append(",\n\"notes\": [\n" + string.Join(",\n", s.Notenliste.OrderBy(n => n.At).Select(n => $"[{F(s.Time(n.At), "0.####")}, {F(n.Midi)}, {F(s.Time(n.At + n.Len) - s.Time(n.At), "0.####")}]")) + "\n]");
		return o.Append("\n}\n").ToString();
	}

	public static int Toene(string root, string temp, string[] names)
	{
		var bad = 0;
		var all = names.Length > 0 ? names : Toene_.Alle.Keys.ToArray();
		var done = new (string name, Klangart a, Buf[] v)[all.Length];
		Parallel.For(0, all.Length, i =>
		{
			if (!Toene_.Alle.TryGetValue(all[i], out var a)) { Console.WriteLine("Ton unbekannt: " + all[i]); return; }
			var v = Enumerable.Range(0, a.Count).Select(k => a.Make(new Rng(all[i] + k), k)).ToArray();
			foreach (var b in v)
			{
				// alle Töne gleich laut wie die vorhandenen, a.Loud schiebt nach oben oder unten
				b.Gain(Db(Toene_.LAUT + a.Loud - (a.Loop ? Loud.Integrated(b) : Loud.Max(b, 0.12))));
				Limiter.Apply(b, 0.9, a.Loop, 0.002);
			}
			done[i] = (all[i], a, v);
		});
		foreach (var (name, a, v) in done)
		{
			if (v == null) { bad++; continue; }
			var line = new StringBuilder();
			foreach (var b in v)
			{
				var (seam, usual) = a.Loop ? Seam(b) : (0, 1);
				var ok = b.Peak() is < 0.95 and > 0.02 && (!a.Loop || seam <= usual * 1.05 + 0.002) && (a.Loop || Math.Abs(b.L[0]) < 0.05 && Math.Abs(b.L[^1]) < 0.01);
				var tuned = "";
				if (a.Midi > 0)
				{
					var hz = Fft.Pitch(b.L, S(0.06), 60, 3000);
					var off = hz > 0 ? (Midi(hz) - a.Midi) * 100 : 999;
					tuned = $" {off:+0;-0} Cent";
					ok &= Math.Abs(off) < 12;
				}
				if (!ok) bad++;
				line.Append($" [{(ok ? "" : "FEHL ")}{b.Seconds:0.00}s {Loud.Max(b, 0.12):0}LUFS Sp{b.Peak():0.00} {Fft.Centroid(Fft.Mean(b, 1024)) / 1000:0.0}kHz{tuned}]");
			}
			Console.WriteLine($"{name,-14}{line}");
			Out(temp, "klang", name, v, a.Loop, !a.Stereo);
		}
		var good = done.Where(d => d.v != null).SelectMany(d => d.v.Take(1).Select(b => (d.name, b))).ToList();
		for (var p = 0; p * 24 < good.Count; p++) Bild.Bogen(Path.Combine(root, "shots", $"klang_toene_{p}.png"), good.Skip(p * 24).Take(24).ToList(), 6, 300, 180);
		return bad;
	}

	/// Stimmung aller Instrumente in drei Lagen prüfen.
	public static int Stimmen()
	{
		var bad = 0;
		var all = new (string n, Instrument i, int[] m)[] {
			("pizz", Saite.Pizz(1), new[] { 45, 62, 79 }), ("harfe", Saite.Harfe(), new[] { 41, 62, 88 }), ("ukulele", Saite.Ukulele(), new[] { 60, 69, 79 }), ("banjo", Saite.Banjo(), new[] { 50, 62, 76 }), ("kontrabass", Saite.Kontrabass(), new[] { 31, 38, 48 }),
			("marimba", Stab.Marimba(), new[] { 57, 69, 83 }), ("xylophon", Stab.Xylophon(), new[] { 69, 81, 93 }), ("celesta", Stab.Celesta(), new[] { 66, 81, 95 }), ("spieluhr", Stab.Spieluhr(), new[] { 69, 81, 93 }), ("glockenspiel", Stab.Glockenspiel(), new[] { 79, 86, 95 }), ("perle", Stab.Perle(), new[] { 65, 77, 89 }), ("glas", Stab.Glas(), new[] { 66, 77, 89 }), ("vibraphon", Stab.Vibraphon(), new[] { 60, 72, 84 }),
			("klarinette", Blas.Klarinette(), new[] { 57, 69, 84 }), ("floete", Blas.Floete(), new[] { 67, 79, 93 }), ("pfeifen", Blas.Pfeifen(), new[] { 74, 81, 93 }), ("fagott", Blas.Fagott(), new[] { 36, 48, 60 }), ("horn", Blas.Horn(), new[] { 50, 62, 72 }), ("trompete", Blas.Trompete(), new[] { 60, 72, 84 }), ("gestopft", Blas.Gestopft(), new[] { 67, 72, 79 }), ("posaune", Blas.Posaune(), new[] { 45, 53, 62 }), ("tuba", Blas.Tuba(), new[] { 31, 38, 48 }),
			("geige", Streicher.Solo(), new[] { 55, 69, 84 }), ("chor", new Chor { Players = 1 }, new[] { 50, 62, 74 }), ("drehorgel", Pfeife.Drehorgel(), new[] { 60, 72, 84 }), ("glasharfe", Pfeife.Glasharfe(), new[] { 62, 74, 84 }), ("klavier", new Filzklavier(), new[] { 45, 60, 76 }), ("analog", new Analog { Sub = 0 }, new[] { 33, 40, 48 }) };
		foreach (var (n, i, ms) in all)
		{
			var o = $"{n,-13}";
			foreach (var m in ms)
			{
				var b = new Buf(S(2.5));
				i.Play(new[] { new Ton(0.02, 1.2, m, 0.7, "") }, b, false, new Rng(5));
				var c = new List<double>();
				for (var k = 0; k < 7; k++) { var hz = Fft.Pitch(b.L, S(0.12 + k * 0.05), Hz(m) * 0.7, Hz(m) * 1.45); if (hz > 0) c.Add((Midi(hz) - m) * 100); }
				var cents = c.Count > 0 ? c.OrderBy(x => x).ElementAt(c.Count / 2) : 999;
				if (Math.Abs(cents) > 12) bad++;
				o += $"  {m}: {cents,4:+0;-0} Cent{(Math.Abs(cents) > 12 ? " !" : "")}";
			}
			Console.WriteLine(o);
		}
		return bad;
	}

	/// Fremde WAV-Dateien messen, z. B. die alten Töne als Maßstab.
	public static int Messe(string[] files)
	{
		foreach (var f in files)
		{
			var b = Wav.Read(f);
			var bands = Fft.Bands(Fft.Mean(b, 1024), new[] { 20.0, 120, 400, 1500, 5000, 20000 });
			Console.WriteLine($"{Path.GetFileNameWithoutExtension(f),-18} {b.Seconds,6:0.00} s  int {Loud.Integrated(b),6:0.0}  max {Loud.Max(b, 0.12),6:0.0}  Spitze {b.Peak():0.00}  {string.Join(" ", bands.Select(v => $"{v,4:0}"))}");
		}
		return 0;
	}
}
