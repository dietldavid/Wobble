using System.Text;

namespace Klang;

/// Eine Stimme: Instrument, Noten, Platz in der Mischung. Loud ist die Ziellautheit in LUFS; der
/// Mischer misst jede Stimme und stellt sie danach ein.
public sealed class Stimme
{
	public string Name;
	public Instrument Spiel;
	public List<Note> Noten;
	public double Loud = -26, Send = 0.25;
	public bool Melodie;            ///< wird auf Harmonie geprüft
	public Effect[] Wirkung = Array.Empty<Effect>();
	public Func<double, double> Verlauf; ///< Lautstärke über die Zeit in Schlägen
}

public sealed class Spur
{
	public Satz Satz;               ///< eigene Harmonie, sonst die des Stücks
	public string Name;
	public Hall Raum = Hall.Stage;
	public readonly List<Stimme> Stimmen = new();
	public double Gain = 1;
	public bool Bass = true;        ///< Sammelschiene: leichte Bearbeitung
	public Effect[] Ende = Array.Empty<Effect>();

	public Stimme Add(string name, Instrument spiel, List<Note> noten, double loud, double send = 0.25, bool melodie = false, params Effect[] wirkung)
	{
		var s = new Stimme { Name = name, Spiel = spiel, Noten = noten, Loud = loud, Send = send, Melodie = melodie, Wirkung = wirkung };
		Stimmen.Add(s);
		return s;
	}
	public void Drum(string name, double loud, double send, params List<Note>[] noten) =>
		Add(name, new Schlagzeug { Human = 0.003 }, noten.SelectMany(n => n).ToList(), loud, send);
}

public sealed class Stueck
{
	public string Id;
	public double Bpm;
	public int Beats = 4;
	public bool Loop = true;
	public double Swing = 0.5;      ///< Platz des zweiten Achtels im Schlag, 0.5 = gerade
	public double Tail = 0;         ///< Ausklang bei einmaligen Stücken in s
	public Satz Satz;
	public string[] Normal;         ///< diese Spuren zusammen ergeben die übliche Lautheit
	public double Target = -19;
	public readonly List<Spur> Spuren = new();
	public List<Note> Notenliste;   ///< kommt als Zeiten ins Spiel

	public double Seconds => Satz.Bars * Beats * 60 / Bpm + Tail;
	public Spur Spur(string name, Hall raum) { var s = new Spur { Name = name, Raum = raum }; Spuren.Add(s); return s; }

	public double Time(double beat)
	{
		var b = Math.Floor(beat);
		var f = beat - b;
		f = f < 0.5 ? f * 2 * Swing : Swing + (f - 0.5) * 2 * (1 - Swing);
		return (b + f) * 60 / Bpm;
	}

	List<Ton> Toene(List<Note> n) => n.Select(x => new Ton(Time(x.At), Math.Max(0.02, Time(x.At + x.Len) - Time(x.At)), x.Midi, x.Vel, x.Art)).ToList();

	/// Alles rechnen. Ergebnis: Spurname → fertiger Klang, schon auf Zielpegel.
	public Dictionary<string, Buf> Render(TextWriter log)
	{
		var n = S(Seconds);
		var parts = Spuren.SelectMany(s => s.Stimmen.Select(v => (s, v))).ToArray();
		var dry = new Buf[parts.Length];
		var gains = new double[parts.Length];
		var crest = new (double db, double at)[parts.Length];
		Parallel.For(0, parts.Length, new ParallelOptions { MaxDegreeOfParallelism = 6 }, i =>
		{
			var (s, v) = parts[i];
			var b = new Buf(n);
			v.Spiel.Play(Toene(v.Noten), b, Loop, new Rng(Id + s.Name + v.Name));
			foreach (var e in v.Wirkung) e.Apply(b, Loop);
			if (v.Verlauf != null)
				for (var k = 0; k < n; k++) { var g = (float)v.Verlauf((double)k / SR * Bpm / 60); b.L[k] *= g; b.R[k] *= g; }
			gains[i] = Db(v.Loud - Loud.Integrated(b));
			dry[i] = b;
			var (pk, pi) = (0f, 0);
			for (var k = 0; k < n; k++) if (Math.Abs(b.L[k]) > pk) (pk, pi) = (Math.Abs(b.L[k]), k);
			crest[i] = (ToDb(pk * gains[i]) - v.Loud, (double)pi / SR);
		});
		var done = new Dictionary<string, Buf>();
		var wets = new Buf[Spuren.Count];
		Parallel.For(0, Spuren.Count, k =>
		{
			var s = Spuren[k];
			var mix = new Buf(n);
			var send = new Buf(n);
			for (var i = 0; i < parts.Length; i++)
				if (parts[i].s == s) { mix.Add(dry[i], gains[i]); send.Add(dry[i], gains[i] * parts[i].v.Send); }
			mix.Add(s.Raum.Wet(send, Loop));
			new Eq(() => Biquad.High(32, 0.6), () => Biquad.Peak(290, 0.9, -1.2)).Apply(mix, Loop);
			if (s.Bass) new Glue { Threshold = -17, Ratio = 1.8, Attack = 0.02, Release = 0.2 }.Apply(mix, Loop);
			foreach (var e in s.Ende) e.Apply(mix, Loop);
			wets[k] = mix;
		});
		for (var k = 0; k < Spuren.Count; k++) done[Spuren[k].Name] = wets[k];
		// gemeinsamer Pegel: die übliche Mischung auf Ziel, jede Spur unter Vollaussteuerung
		var norm = new Buf(n);
		foreach (var name in Normal ?? Spuren.Select(s => s.Name).ToArray()) norm.Add(done[name]);
		var up = Db(Target - Loud.Integrated(norm));
		foreach (var s in Spuren)
		{
			done[s.Name].Gain(up * s.Gain);
			Limiter.Apply(done[s.Name], 0.94, Loop);
			if (!Loop) done[s.Name].FadeOut(0.6);
		}
		log.WriteLine("    " + string.Join("  ", parts.Select((p, i) => $"{p.s.Name}.{p.v.Name} {p.v.Loud:0.#}{(crest[i].db > 17 ? $" [Spitze +{crest[i].db:0} dB bei {crest[i].at:0.00} s]" : "")}")));
		return done;
	}

	/// Harmonie prüfen: Melodietöne auf schweren Zeiten im Akkord, keine Halbtonreibung zwischen Stimmen.
	public string Harmonie()
	{
		var o = new StringBuilder();
		foreach (var s in Spuren)
		{
			var mel = s.Stimmen.Where(v => v.Melodie).ToArray();
			foreach (var v in mel)
			{
				int strong = 0, fit = 0;
				var odd = new List<string>();
				var list = v.Noten.OrderBy(x => x.At).ToList();
				for (var i = 0; i < list.Count; i++)
				{
					var x = list[i];
					var pos = x.At % Beats;
					if (pos > 1e-6 && !(Beats == 4 && Math.Abs(pos - 2) < 1e-6)) continue;
					strong++;
					var c = (s.Satz ?? Satz).At(x.At);
					if (c.Has(x.Midi)) { fit++; continue; }
					var next = i + 1 < list.Count ? Math.Abs(list[i + 1].Midi - x.Midi) : 99;
					if (next > 2.01) odd.Add($"T{(int)(x.At / Beats) + 1}:{Name(x.Midi)}/{c.Name}");
				}
				o.AppendLine($"    {s.Name,-9} {v.Name,-12} schwere Töne im Akkord {fit}/{strong}, Vorhalte ohne Auflösung: {(odd.Count == 0 ? "keine" : string.Join(" ", odd.Take(12)))}");
			}
			// Reibungen zwischen allen gestimmten Stimmen auf den Schlägen
			var all = s.Stimmen.Where(v => v.Spiel is not Schlagzeug).ToArray();
			var rub = new List<string>();
			for (var beat = 0; beat < Satz.Bars * Beats; beat++)
			{
				var on = all.SelectMany(v => v.Noten.Where(x => x.At <= beat + 1e-6 && x.At + Math.Min(x.Len, 4) > beat + 0.06).Select(x => (v.Name, m: (int)Math.Round(x.Midi), x.At))).ToArray();
				foreach (var a in on)
					foreach (var b in on)
						if (b.m > a.m && (b.m - a.m) % 12 is 1 && !((s.Satz ?? Satz).At(beat).Has(a.m) && (s.Satz ?? Satz).At(beat).Has(b.m)) && b.m - a.m < 26)
							rub.Add($"T{beat / Beats + 1}.{beat % Beats + 1}:{a.Name} {Name(a.m)}–{b.Name} {Name(b.m)}");
			}
			o.AppendLine($"    {s.Name,-9} Halbtonreibungen auf Schlägen: {rub.Count}{(rub.Count > 0 ? "  " + string.Join(", ", rub.Take(8)) : "")}");
		}
		return o.ToString();
	}

	static string Name(double m) => new[] { "C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B" }[((int)m % 12 + 12) % 12] + ((int)m / 12 - 1);
}
