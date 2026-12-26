namespace Klang;

/// Lautheit nach ITU-R BS.1770 (LUFS) und Spektren.
public static class Loud
{
	/// Gehörbewertung: hebt die Höhen etwas an, nimmt ganz tiefe Töne heraus.
	static double[] Weighted(float[] x)
	{
		double k = Math.Tan(Math.PI * 1681.974450955533 / SR), q = 0.7071752369554196;
		double vh = Math.Pow(10, 3.999843853973347 / 20), vb = Math.Pow(vh, 0.4996667741545416), a0 = 1 + k / q + k * k;
		double b0 = (vh + vb * k / q + k * k) / a0, b1 = 2 * (k * k - vh) / a0, b2 = (vh - vb * k / q + k * k) / a0;
		double a1 = 2 * (k * k - 1) / a0, a2 = (1 - k / q + k * k) / a0;
		double k2 = Math.Tan(Math.PI * 38.13547087602444 / SR), q2 = 0.5003270373238773, c0 = 1 + k2 / q2 + k2 * k2;
		double c1 = 2 * (k2 * k2 - 1) / c0, c2 = (1 - k2 / q2 + k2 * k2) / c0;
		var y = new double[x.Length];
		double z1 = 0, z2 = 0, w1 = 0, w2 = 0;
		for (var i = 0; i < x.Length; i++)
		{
			double v = x[i];
			var u = b0 * v + z1;
			z1 = b1 * v - a1 * u + z2;
			z2 = b2 * v - a2 * u;
			var s = u + w1;
			w1 = -2 * u - c1 * s + w2;
			w2 = u - c2 * s;
			y[i] = s * s;
		}
		return y;
	}

	static double[] Blocks(Buf b, double window, double step)
	{
		var l = Weighted(b.L);
		var r = Weighted(b.R);
		var sum = new double[b.N + 1];
		for (var i = 0; i < b.N; i++) sum[i + 1] = sum[i] + l[i] + r[i];
		int w = S(window), h = Math.Max(1, S(step));
		var list = new List<double>();
		for (var at = 0; at == 0 || at + w <= b.N; at += h) list.Add((sum[Math.Min(at + w, b.N)] - sum[at]) / w);
		return list.ToArray();
	}

	static double Lufs(double power) => -0.691 + 10 * Math.Log10(Math.Max(power, 1e-12));

	/// Lautheit des ganzen Stücks; leise Stellen zählen nicht mit.
	public static double Integrated(Buf b)
	{
		var z = Blocks(b, 0.4, 0.1);
		var loud = z.Where(p => Lufs(p) > -70).ToArray();
		if (loud.Length == 0) return -100;
		var gate = Lufs(loud.Average()) - 10;
		return Lufs(loud.Where(p => Lufs(p) > gate).DefaultIfEmpty(1e-12).Average());
	}

	/// Lauteste Stelle, gemittelt über window Sekunden: gut für kurze Töne.
	public static double Max(Buf b, double window = 0.2) => Lufs(Blocks(b, window, 0.01).Max());

	/// Verlauf der Lautheit über die Zeit.
	public static double[] Curve(Buf b, double window, double step) => Blocks(b, window, step).Select(Lufs).ToArray();
}

public static class Fft
{
	public static void Run(double[] re, double[] im)
	{
		var n = re.Length;
		for (int i = 1, j = 0; i < n; i++)
		{
			var bit = n >> 1;
			for (; (j & bit) != 0; bit >>= 1) j ^= bit;
			j ^= bit;
			if (i < j) { (re[i], re[j]) = (re[j], re[i]); (im[i], im[j]) = (im[j], im[i]); }
		}
		for (var len = 2; len <= n; len <<= 1)
		{
			var a = -TAU / len;
			double wr = Math.Cos(a), wi = Math.Sin(a);
			for (var i = 0; i < n; i += len)
			{
				double cr = 1, ci = 0;
				for (var k = 0; k < len / 2; k++)
				{
					int p = i + k, q = p + len / 2;
					double xr = re[q] * cr - im[q] * ci, xi = re[q] * ci + im[q] * cr;
					re[q] = re[p] - xr; im[q] = im[p] - xi;
					re[p] += xr; im[p] += xi;
					(cr, ci) = (cr * wr - ci * wi, cr * wi + ci * wr);
				}
			}
		}
	}

	/// Leistung je Frequenzfach, Hann-Fenster, um die Mitte at.
	public static double[] Power(float[] x, int at, int size)
	{
		var re = new double[size];
		var im = new double[size];
		for (var i = 0; i < size; i++)
		{
			var j = at - size / 2 + i;
			if (j >= 0 && j < x.Length) re[i] = x[j] * (0.5 - 0.5 * Math.Cos(TAU * i / size));
		}
		Run(re, im);
		var p = new double[size / 2];
		var norm = 16.0 / 3 / size / size * 2; // Sinus mit Spitze 1 ergibt 0 dB in seinem Fach (ungefähr)
		for (var i = 0; i < p.Length; i++) p[i] = (re[i] * re[i] + im[i] * im[i]) * norm;
		return p;
	}

	/// Gemitteltes Spektrum des ganzen Klangs.
	public static double[] Mean(Buf b, int size = 4096)
	{
		var sum = new double[size / 2];
		var n = 0;
		for (var at = size / 2; at == size / 2 || at < b.N - size / 2; at += size / 2, n++)
		{
			var p = Power(b.L, at, size);
			var q = Power(b.R, at, size);
			for (var i = 0; i < sum.Length; i++) sum[i] += p[i] + q[i];
		}
		for (var i = 0; i < sum.Length; i++) sum[i] /= 2.0 * n;
		return sum;
	}

	/// Schwerpunkt des Spektrums in Hz.
	public static double Centroid(double[] p)
	{
		double a = 0, b = 0;
		for (var i = 1; i < p.Length; i++) { a += p[i] * i; b += p[i]; }
		return b > 0 ? a / b * SR / 2 / p.Length : 0;
	}

	/// Anteil je Band in dB, Bänder nach Grenzen in Hz.
	public static double[] Bands(double[] p, double[] edges)
	{
		var o = new double[edges.Length - 1];
		var hz = SR / 2.0 / p.Length;
		for (var i = 1; i < p.Length; i++)
			for (var k = 0; k < o.Length; k++)
				if (i * hz >= edges[k] && i * hz < edges[k + 1]) o[k] += p[i];
		var all = o.Sum() + 1e-20;
		return o.Select(v => 10 * Math.Log10(v / all + 1e-12)).ToArray();
	}

	/// Grundton durch Autokorrelation (YIN), 0 wenn keiner erkennbar ist.
	public static double Pitch(float[] x, int at, double lo = 40, double hi = 4500)
	{
		int max = (int)(SR / lo), w = Math.Max(1024, max);
		if (at + w + max >= x.Length) at = Math.Max(0, x.Length - w - max - 1);
		var len = Math.Min(w, x.Length - at - max);
		if (len < 256) return 0;
		var d = new double[max + 2];
		double run = 0;
		var min = Math.Max(2, (int)(SR / hi));
		for (var t = 1; t <= max; t++)
		{
			double s = 0;
			for (var i = 0; i < len; i++) { double e = x[at + i] - x[at + i + t]; s += e * e; }
			run += s;
			d[t] = run > 0 ? s * t / run : 1;
		}
		for (var t = min; t < max; t++)
			if (d[t] < 0.15 && d[t] <= d[t + 1])
			{
				while (t + 1 < max && d[t + 1] < d[t]) t++;
				double a = d[t - 1], b = d[t], c = d[t + 1], den = a - 2 * b + c;
				return SR / (t + (Math.Abs(den) > 1e-12 ? 0.5 * (a - c) / den : 0));
			}
		return 0;
	}
}
