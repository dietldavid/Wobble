using System.Collections.Concurrent;

namespace Klang;

/// Ein gespielter Ton. Art: s kurz, l an den nächsten gebunden, a betont, t Tremolo, g gleitet zum nächsten.
public readonly record struct Ton(double T, double Dur, double Midi, double Vel, string Art)
{
	public bool Has(char c) => Art != null && Art.Contains(c);
}

public abstract class Instrument
{
	public double Pan;            ///< Platz im Stereobild, -1 links bis 1 rechts
	public double Human = 0.005;  ///< Streuung der Einsätze in s
	public double VelHuman = 0.05;///< Streuung der Anschlagstärke
	public double Late;           ///< ganze Stimme etwas später (+) oder früher (-)
	public abstract void Play(IReadOnlyList<Ton> tones, Buf to, bool loop, Rng rng);

	/// Betrag des Gehörfilters bei f; damit klingen hohe und tiefe Töne gleich laut.
	public static double Ear(double f)
	{
		var hi = f * f / (f * f + 60 * 60);
		var shelf = 1 + 0.58 * (f * f) / (f * f + 1700 * 1700);
		return hi * shelf;
	}
}

/// Instrument, bei dem jede Note für sich klingt (gezupft, geschlagen, Orgelpfeifen).
public abstract class Struck : Instrument
{
	public int Players = 1;       ///< mehrere Spieler je Note
	public double Loose = 0.006;  ///< wie ungenau die Spieler zusammen sind, in s
	public double Tune = 0;       ///< Verstimmung der Spieler in Cent
	public double Wide = 0.25;    ///< Verteilung der Spieler
	public double KeyPan = 0;     ///< tiefe Töne links, hohe rechts (Harfe, Marimba)
	public double KeyMid = 67;
	public bool Even = true;      ///< Töne über den ganzen Umfang gleich laut
	readonly ConcurrentDictionary<int, double> _even = new();

	protected abstract float[] Make(double midi, double dur, double vel, string art, Rng r);

	double Balance(double midi)
	{
		if (!Even) return 1;
		return _even.GetOrAdd((int)Math.Round(midi), m =>
		{
			var probe = Make(m, 0.5, 0.75, "", new Rng(99));
			return Db(-20 - Loud.Max(Buf.Mono(probe), 0.15));
		});
	}

	/// Ein einzelner Ton, für Prüfbilder und Effekte.
	public Buf One(double midi, double dur, double vel, Rng r, string art = "")
	{
		var b = new Buf(S(dur + 8));
		Play(new[] { new Ton(0, dur, midi, vel, art) }, b, false, r);
		return b.Trim();
	}

	public override void Play(IReadOnlyList<Ton> tones, Buf to, bool loop, Rng rng)
	{
		const int BATCH = 96;
		var jobs = new List<(Ton t, Rng r, double at, double pan, double gain, double cents)>();
		foreach (var t in tones)
		{
			var push = rng.Gauss() * Human;
			var vel = Clamp(t.Vel * (1 + rng.Gauss() * VelHuman), 0.05, 1.2);
			for (var p = 0; p < Players; p++)
			{
				var off = Players > 1 ? Math.Abs(rng.Gauss()) * Loose : 0;
				var side = Players > 1 ? ((p + 0.5) / Players * 2 - 1) * Wide : 0;
				jobs.Add((t with { Vel = vel }, rng.Fork(), t.T + Late + push + off, Pan + side + (t.Midi - KeyMid) / 24 * KeyPan,
					1 / Math.Sqrt(Players), Tune * rng.Bi()));
			}
		}
		for (var from = 0; from < jobs.Count; from += BATCH)
		{
			var n = Math.Min(BATCH, jobs.Count - from);
			var done = new float[n][];
			Parallel.For(0, n, i =>
			{
				var j = jobs[from + i];
				var x = Make(j.t.Midi + j.cents / 100, j.t.Dur, j.t.Vel, j.t.Art ?? "", j.r);
				done[i] = x;
			});
			for (var i = 0; i < n; i++)
			{
				var j = jobs[from + i];
				var at = S(j.at);
				if (!loop && at < 0) at = 0;
				to.AddPan(done[i], j.gain * Balance(j.t.Midi) * Math.Pow(j.t.Vel / 0.75, 1.15), j.pan, at, loop);
			}
		}
	}
}

/// Mehrere Instrumente spielen dasselbe.
public sealed class Layer : Instrument
{
	readonly (Instrument i, double gain, double up)[] _all;
	public Layer(params (Instrument, double, double)[] all) => _all = all;
	public override void Play(IReadOnlyList<Ton> tones, Buf to, bool loop, Rng rng)
	{
		foreach (var (i, gain, up) in _all)
		{
			var b = new Buf(to.N);
			i.Play(up == 0 ? tones : tones.Select(t => t with { Midi = t.Midi + up }).ToList(), b, loop, rng);
			to.Add(b, gain);
		}
	}
}
