using System.Collections.Concurrent;

namespace Klang;

/// Schlagzeug und Küchengeräte. Der Name des Schlags steht in Ton.Art, Midi zählt nur bei gestimmten.
public sealed class Schlagzeug : Instrument
{
	readonly ConcurrentDictionary<string, double> _even = new();
	static readonly Dictionary<string, double> PAN = new()
	{
		["hat"] = 0.3, ["shaker"] = -0.35, ["tamb"] = 0.4, ["wood"] = 0.35, ["spoon"] = -0.3, ["tri"] = 0.45, ["lid"] = -0.4, ["rim"] = 0.12,
		["ride"] = 0.35, ["tick"] = -0.25, ["tock"] = 0.25, ["tom"] = -0.1, ["swish"] = 0.15, ["bubble"] = 0,
	};
	static readonly HashSet<string> TUNED = new() { "timp", "tom", "bubble", "wood", "bottle", "drop" };

	public override void Play(IReadOnlyList<Ton> tones, Buf to, bool loop, Rng rng)
	{
		var jobs = tones.Select(t => (t, r: rng.Fork(), at: S(t.T + Late + rng.Gauss() * Human), v: Clamp(t.Vel * (1 + rng.Gauss() * VelHuman), 0.05, 1.2))).ToArray();
		var done = new float[jobs.Length][];
		Parallel.For(0, jobs.Length, i => done[i] = Hit(jobs[i].t.Art, jobs[i].v, jobs[i].t.Midi, jobs[i].t.Dur, jobs[i].r));
		for (var i = 0; i < jobs.Length; i++)
		{
			var (t, r, at, v) = jobs[i];
			var pan = Pan + PAN.GetValueOrDefault(t.Art);
			if (t.Art is "bubble" or "drop" or "bottle") pan += r.Bi() * 0.6;
			var even = _even.GetOrAdd(t.Art, a => Db(-20 - Loud.Max(Buf.Mono(Hit(a, 0.8, TUNED.Contains(a) ? 60 : 0, 0.4, new Rng(5))), 0.12)));
			to.AddPan(done[i], even * Math.Pow(v / 0.8, 1.4), pan, loop ? at : Math.Max(0, at), loop);
		}
	}

	static float[] Tone(double len) => new float[S(len)];

	/// Rauschen durch einen Bandpass mit abklingender Hüllkurve dazugeben.
	public static void Hiss(float[] y, Rng r, double f, double q, double gain, double t60, double at = 0, double rise = 0.0005, double f2 = 0)
	{
		var n = new Noise(r);
		var s = new Svf();
		s.Set(f, q);
		double e = gain, d = Decay(t60);
		var a = S(at);
		var up = Math.Max(1, S(rise));
		var stop = Math.Min(y.Length, a + up + S(t60 * 1.3));
		for (var i = Math.Max(0, a); i < stop; i++)
		{
			if (f2 > 0 && (i & 31) == 0) s.Set(Lerp(f, f2, Clamp((double)(i - a) / S(t60))), q);
			s.Run(n.White());
			y[i] += (float)(s.Bp * e * Math.Min(1, (double)(i - a) / up));
			if (i - a > up) e *= d;
		}
	}

	/// Sinus mit fallender oder steigender Tonhöhe.
	public static void Sweep(float[] y, double from, double to, double bend, double gain, double t60, double at = 0, double rise = 0.001)
	{
		double p = 0, e = gain, d = Decay(t60);
		var a = S(at);
		var up = Math.Max(1, S(rise));
		var stop = Math.Min(y.Length, a + S(t60 * 1.3));
		for (var i = Math.Max(0, a); i < stop; i++)
		{
			var t = (double)(i - a) / SR;
			p += (to + (from - to) * Math.Exp(-t / bend)) / SR;
			y[i] += (float)(SinT(p) * e * Math.Min(1, (double)(i - a) / up));
			e *= d;
		}
	}

	public static float[] Hit(string kind, double v, double midi, double dur, Rng r)
	{
		float[] y;
		double j(double w) => 1 + r.Bi() * w;
		switch (kind)
		{
			case "kick":
				y = Tone(0.4);
				Sweep(y, 150 * j(0.05), 52, 0.022, 1, 0.3);
				Hiss(y, r, 1700, 0.7, 0.5 * v, 0.018);
				break;
			case "boom": // große Trommel
				y = Tone(1.3);
				Sweep(y, 85 * j(0.03), 47, 0.05, 1, 1.0, 0, 0.004);
				Sweep(y, 140, 88, 0.05, 0.3, 0.5, 0, 0.003);
				Hiss(y, r, 260, 0.8, 0.9 * v, 0.09, 0, 0.003);
				break;
			case "taiko":
				y = Tone(1.0);
				Sweep(y, 165 * j(0.04), 78, 0.035, 1, 0.7, 0, 0.002);
				Sweep(y, 300, 150, 0.03, 0.35, 0.3, 0, 0.002);
				Hiss(y, r, 900, 0.6, 0.8 * v, 0.05);
				break;
			case "tom":
				y = Tone(0.6);
				Sweep(y, Hz(midi) * 1.5, Hz(midi), 0.03, 1, 0.45, 0, 0.0015);
				Hiss(y, r, 1100, 0.7, 0.4 * v, 0.03);
				break;
			case "timp":
				y = Tone(2.4);
				foreach (var (k, a, t) in new[] { (1.0, 1.0, 1.9), (1.5, 0.55, 1.4), (1.98, 0.4, 1.1), (2.44, 0.22, 0.8), (2.9, 0.14, 0.6), (0.85, 0.3, 0.35) })
					Stab.Add(y, Hz(midi) * k * j(0.002), a * (k > 1 ? 0.5 + 0.6 * v : 1), t, 0.004, 0);
				Hiss(y, r, 420, 0.7, 1.1 * v, 0.05, 0, 0.002);
				break;
			case "snare":
				y = Tone(0.35);
				Sweep(y, 260 * j(0.03), 190, 0.02, 0.5, 0.12);
				Sweep(y, 390, 330, 0.02, 0.25, 0.08);
				Hiss(y, r, 2600 * j(0.05), 0.45, 1.3, 0.2);
				Hiss(y, r, 6500, 0.6, 0.6 * v, 0.13);
				break;
			case "rim":
				y = Tone(0.12);
				Stab.Add(y, 480 * j(0.02), 0.6, 0.05, 0.0004, 0);
				Stab.Add(y, 1720 * j(0.02), 0.9, 0.04, 0.0003, 0);
				Stab.Add(y, 2650, 0.35, 0.025, 0.0003, 0);
				Hiss(y, r, 3500, 0.8, 0.5, 0.01);
				break;
			case "brush": // Besen, getippt
				y = Tone(0.25);
				Hiss(y, r, 3300 * j(0.08), 0.4, 1, 0.1, 0, 0.004);
				Hiss(y, r, 420, 0.8, 0.5, 0.05, 0, 0.003);
				break;
			case "swish": // Besen, gewischt
				y = Tone(Math.Max(0.15, dur) * 1.5);
				Hiss(y, r, 2300, 0.4, 0.8, dur * 0.9, 0, dur * 0.55, 4200);
				break;
			case "hat":
				y = Tone(0.12);
				Hiss(y, r, 8200 * j(0.05), 0.8, 1, 0.045);
				Hiss(y, r, 5200, 1.5, 0.35, 0.03);
				break;
			case "ride":
				y = Tone(1.2);
				foreach (var f in new[] { 2930.0, 3710, 4480, 5390, 6320, 7440, 8650 }) Stab.Add(y, f * j(0.004), 0.13, 0.9 * j(0.3), 0.0002, r.Unit());
				Hiss(y, r, 7500, 0.6, 0.35, 0.5);
				break;
			case "crash":
				y = Tone(2.6);
				for (var k = 0; k < 42; k++) Stab.Add(y, 700 * Math.Pow(14, r.Unit()), 0.05, 1.8 * j(0.4), 0.0003, r.Unit());
				Hiss(y, r, 5200, 0.35, 1, 1.5, 0, 0.004);
				break;
			case "shaker":
				y = Tone(0.14);
				Hiss(y, r, 6400 * j(0.06), 0.9, 1, 0.055, 0, 0.018);
				break;
			case "tamb":
				y = Tone(0.4);
				foreach (var f in new[] { 4300.0, 5650, 7100, 8300, 9600 }) { Stab.Add(y, f * j(0.02), 0.3, 0.2 * j(0.4), 0.0002, r.Unit()); Stab.Add(y, f * j(0.03), 0.2, 0.16, 0.0002, r.Unit(), S(0.012 * r.Unit())); }
				Hiss(y, r, 7000, 0.6, 0.6, 0.09);
				break;
			case "clap": // mehrere Hände
				y = Tone(0.35);
				for (var k = 0; k < 7; k++) Hiss(y, r, 1150 * j(0.25), 1.3, 0.5 * j(0.4), 0.05 * j(0.3), Math.Abs(r.Gauss()) * 0.011);
				Hiss(y, r, 1500, 0.7, 0.3, 0.16, 0.012);
				break;
			case "wood":
				y = Tone(0.16);
				var wf = midi > 0 ? Hz(midi + 24) : 1050;
				Stab.Add(y, wf * j(0.01), 1, 0.07, 0.0004, 0);
				Stab.Add(y, wf * 2.42, 0.4, 0.035, 0.0003, 0);
				Hiss(y, r, wf * 1.2, 1, 0.5, 0.012);
				break;
			case "tri":
				y = Tone(1.6);
				foreach (var (f, a) in new[] { (1180.0, 0.1), (2510, 0.35), (4120, 0.5), (5480, 0.4), (6950, 0.35), (9120, 0.22), (11300, 0.12) })
					Stab.Add(y, f * j(0.003), a, 1.2 * j(0.25), 0.0002, r.Unit());
				break;
			case "spoon": // zwei Löffel klappern
				y = Tone(0.12);
				var sp = j(0.12);
				foreach (var (f, a) in new[] { (1480.0, 0.6), (2870, 0.9), (4630, 0.7), (7020, 0.4) }) { Stab.Add(y, f * sp, a, 0.045 * j(0.3), 0.0002, 0); Stab.Add(y, f * sp * 1.07, a * 0.7, 0.035, 0.0002, 0, S(0.007)); }
				break;
			case "lid": // Topfdeckel
				y = Tone(1.1);
				var ld = j(0.05);
				foreach (var (f, a, t) in new[] { (415.0, 0.5, 0.7), (690, 0.6, 0.8), (1120, 0.7, 0.6), (1610, 0.55, 0.6), (2230, 0.5, 0.45), (3140, 0.4, 0.4), (4420, 0.3, 0.3), (6100, 0.2, 0.22) })
					{ Stab.Add(y, f * ld, a, t, 0.0003, 0); Stab.Add(y, f * ld * 1.013, a * 0.6, t * 0.8, 0.0003, 0.2); }
				break;
			case "tick": case "tock":
				y = Tone(0.12);
				var tk = kind == "tick" ? 1 : 0.74;
				Stab.Add(y, 2350 * tk * j(0.01), 0.7, 0.03, 0.0002, 0);
				Stab.Add(y, 940 * tk, 0.8, 0.045, 0.0003, 0);
				Stab.Add(y, 4100 * tk, 0.35, 0.02, 0.0002, 0);
				Hiss(y, r, 3000, 1, 0.4, 0.006);
				break;
			case "bubble": // Blase: Ton steigt beim Platzen
				y = Tone(0.3);
				var bf = Hz(midi > 0 ? midi : 72);
				Sweep(y, bf * 0.72, bf * 1.12, 0.05, 1, 0.13 * j(0.2), 0, 0.004);
				break;
			case "drop": // Tropfen, gestimmt
				y = Tone(0.45);
				Sweep(y, Hz(midi) * 0.8, Hz(midi), 0.012, 1, 0.3, 0, 0.002);
				Sweep(y, Hz(midi) * 2.1, Hz(midi) * 2, 0.012, 0.2, 0.1, 0, 0.002);
				break;
			case "bottle":
				y = Tone(0.4);
				Stab.Add(y, Hz(midi), 1, 0.25, 0.0008, 0);
				Stab.Add(y, Hz(midi) * 2.7, 0.2, 0.08, 0.0005, 0);
				Hiss(y, r, 900, 0.8, 0.5, 0.02);
				break;
			case "lub": case "dub": // Herzschlag
				y = Tone(0.6);
				var hz = kind == "lub" ? 46 : 58;
				Sweep(y, hz * 1.9, hz, 0.035, 1, kind == "lub" ? 0.42 : 0.3, 0, 0.007);
				Sweep(y, hz * 4.2, hz * 2.1, 0.03, 0.42, 0.16, 0, 0.006);
				Hiss(y, r, 190, 0.8, 0.5, 0.06, 0, 0.006);
				break;
			case "stomp": // Füße auf Holz
				y = Tone(0.4);
				for (var k = 0; k < 5; k++) { var a = Math.Abs(r.Gauss()) * 0.012; Sweep(y, 170 * j(0.2), 85 * j(0.15), 0.02, 0.4, 0.15, a, 0.002); Hiss(y, r, 700 * j(0.3), 0.8, 0.4, 0.03, a); }
				break;
			default: throw new Exception("unbekannter Schlag: " + kind);
		}
		return y;
	}
}
