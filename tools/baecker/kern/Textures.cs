using System;
using System.IO;
using System.Threading.Tasks;

namespace Baecker;

/// <summary>Feine Struktur der 16 Stoffe, nahtlos kachelnd. Je Ebene RGBA: Steigung x, Steigung y, Höhe, Zusatz
/// (Zufallszahl je Korn, Blasen, Röstung). Steigung und Höhe sind je Ebene auf den vollen Bereich gestreckt.</summary>
static class Textures
{
	const int N = 512;

	static uint H(int x, int y, int s)
	{
		uint h = (uint)x * 0x8da6b343u ^ (uint)y * 0xd8163841u ^ (uint)s * 0xcb1ab31fu;
		h ^= h >> 15; h *= 0x2c1b3c6du; h ^= h >> 12; h *= 0x297a2d39u; h ^= h >> 15;
		return h;
	}
	static float R(int x, int y, int s) => H(x, y, s) * (1f / 4294967296f);
	static int Wrap(int i, int n) => (i % n + n) % n;

	/// <summary>Rauschen mit px × py Zellen je Kachel, -1..1.</summary>
	static float Nz(float u, float v, int px, int py, int s)
	{
		u *= px; v *= py;
		int x = (int)MathF.Floor(u), y = (int)MathF.Floor(v);
		float fx = u - x, fy = v - y, a = fx * fx * fx * (fx * (fx * 6 - 15) + 10), b = fy * fy * fy * (fy * (fy * 6 - 15) + 10);
		float G(int i, int j)
		{
			float w = R(Wrap(x + i, px), Wrap(y + j, py), s) * M.Tau;
			return MathF.Cos(w) * (fx - i) + MathF.Sin(w) * (fy - j);
		}
		return M.Mix(M.Mix(G(0, 0), G(1, 0), a), M.Mix(G(0, 1), G(1, 1), a), b) * 1.5f;
	}
	static float Nz(float u, float v, int p, int s) => Nz(u, v, p, p, s);
	static float Fbm(float u, float v, int p, int oct, int s)
	{
		float sum = 0, a = 1, n = 0;
		for (int i = 0; i < oct; i++) { sum += a * Nz(u, v, p << i, s + i * 7); n += a; a *= 0.5f; }
		return sum / n * 1.3f;
	}
	/// <summary>Zellen: Abstand F1, F2 (in Zellen), Zufallszahl, Versatz zum Kern.</summary>
	static (float f1, float f2, float id, float dx, float dy) Cell(float u, float v, int p, int s)
	{
		u *= p; v *= p;
		int x = (int)MathF.Floor(u), y = (int)MathF.Floor(v);
		(float f1, float f2, float id, float dx, float dy) b = (9, 9, 0, 0, 0);
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++)
			{
				int wx = Wrap(x + i, p), wy = Wrap(y + j, p);
				float dx = u - (x + i + 0.1f + 0.8f * R(wx, wy, s)), dy = v - (y + j + 0.1f + 0.8f * R(wx, wy, s + 1)), d = MathF.Sqrt(dx * dx + dy * dy);
				if (d < b.f1) b = (d, b.f1, R(wx, wy, s + 2), dx, dy); else if (d < b.f2) b.f2 = d;
			}
		return b;
	}
	/// <summary>Löcher: 0 im Loch, 1 außen. share = Anteil der Zellen mit Loch.</summary>
	static float Pits(float u, float v, int p, float share, int s)
	{
		float w = 1.0f / p * 0.25f;
		var c = Cell(u + Nz(u, v, p, s + 9) * w, v + Nz(u, v, p, s + 10) * w, p, s);
		if (c.id > share) return 1;
		float r = 0.16f + 0.3f * c.id / share;
		return M.Smooth(r * 0.55f, r, c.f1);
	}

	static (float h, float a) Layer(int k, float u, float v)
	{
		switch (k)
		{
			case 0: return (Fbm(u, v, 3, 2, 1) + 0.12f * Pits(u, v, 14, 0.12f, 5), 0.5f);
			case 1: { var b = Cell(u, v, 9, 11); return (Fbm(u, v, 4, 3, 3), b.id < 0.35f ? M.Smooth(0.05f + b.id * 0.4f, 0, MathF.Abs(b.f1 - 0.08f - b.id * 0.3f)) * 0.7f + M.Smooth(0.1f, 0, b.f1) : 0); }
			case 2:
				{
					var a = Cell(u, v, 34, 21); var b = Cell(u, v, 61, 27);
					float Tilt((float f1, float f2, float id, float dx, float dy) c) { float w = c.id * 40; return (c.dx * MathF.Cos(w) + c.dy * MathF.Sin(w)) * 0.7f + M.Smooth(0, 0.22f, c.f2 - c.f1) * 0.8f; }
					float ha = Tilt(a) + a.id * 0.5f, hb = (Tilt(b) + b.id * 0.4f) * 0.62f;
					return ha > hb ? (ha, a.id) : (hb, b.id);
				}
			case 3: return (Nz(u + 0.05f * Nz(u, v, 3, 2), v, 3, 13, 31) * 0.7f + Fbm(u, v, 6, 3, 33) * 0.6f + 0.25f * Pits(u, v, 26, 0.18f, 35), 0.5f);
			case 4:
				{
					float p = Pits(u, v, 9, 0.5f, 41) * Pits(u, v, 19, 0.55f, 44) * (0.35f + 0.65f * Pits(u, v, 41, 0.6f, 47));
					return (p + 0.35f * Fbm(u, v, 12, 4, 49), Fbm(u, v, 3, 3, 40) * 0.5f + 0.5f);
				}
			case 5:
				{
					float crack = M.Smooth(0.05f, 0.0f, MathF.Abs(Fbm(u, v, 5, 3, 51))) * M.Smooth(0.1f, 0.5f, Nz(u, v, 4, 57));
					var c = Cell(u, v, 22, 53);
					return (0.55f * Fbm(u, v, 9, 4, 52) + 0.45f * M.Smooth(0.75f, 0.1f, c.f1) * c.id - 0.8f * crack + 0.45f * Pits(u, v, 30, 0.35f, 55), Fbm(u, v, 4, 4, 58) * 0.5f + 0.5f);
				}
			case 6:
				{
					float g = MathF.Pow(M.Tri(u * 24), 4) + MathF.Pow(M.Tri(v * 24), 4);
					return (g * 0.45f + 0.6f * Pits(u, v, 32, 0.4f, 61) + 0.3f * Fbm(u, v, 10, 3, 63), Fbm(u, v, 3, 4, 65) * 0.5f + 0.5f);
				}
			case 7: return (Fbm(u, v, 3, 2, 71) + 0.18f * Nz(u, v, 5, 60, 73) + 0.1f * Pits(u, v, 20, 0.08f, 75), Fbm(u, v, 6, 3, 77) * 0.5f + 0.5f);
			case 8:
				{
					float f = Fbm(u, v, 3, 2, 81) * 3.2f, st = MathF.Floor(f), step = st + M.Smooth(0.0f, 0.16f, f - st);
					var c = Cell(u + 0.04f * Nz(u, v, 6, 85), v + 0.04f * Nz(u, v, 6, 86), 5, 83); var d = Cell(u, v, 11, 87);
					float inner = 0.62f * c.id + 0.38f * d.id;
					return (step + 0.1f * Nz(u, v, 2, 40, 88), inner);
				}
			case 9: { var b = Cell(u, v, 12, 91); return (Fbm(u, v, 2, 3, 93), b.id < 0.4f ? M.Smooth(0.14f + b.id * 0.4f, 0.04f, b.f1) : 0); }
			case 10: return (Nz(u, v, 3, 120, 101) * 0.6f + Nz(u, v, 6, 200, 103) * 0.4f + 0.7f * Fbm(u, v, 4, 2, 105), 0.5f);
			case 11: return (Fbm(u, v, 3, 2, 111), 0.5f);
			case 12: { var a = Cell(u, v, 52, 121); return (0.8f * M.Smooth(0.7f, 0.05f, a.f1) * (0.4f + 0.6f * a.id) + 1.2f * MathF.Sin((v * 5 + 0.12f * Nz(u, v, 3, 123)) * M.Tau) * 0.5f + 0.5f * Fbm(u, v, 5, 3, 125), a.id); }
			case 13:
				{
					var c = Cell(u, v, 17, 131);
					return (0.7f * M.Smooth(0.62f, 0.1f, c.f1) + 0.5f * Fbm(u, v, 8, 4, 133) - 0.4f * M.Smooth(0.12f, 0, c.f1), c.id);
				}
			case 14: { var c = Cell(u, v, 26, 141); return (0.6f * M.Smooth(0.7f, 0, c.f1) + 0.5f * Fbm(u, v, 5, 3, 143), c.id); }
			default: return (Fbm(u, v, 4, 2, 151), 0.5f);
		}
	}

	public static void Write(string file)
	{
		var all = new byte[16][];
		Parallel.For(0, 16, Contour.Cores, k =>
		{
			var h = new float[N * N]; var a = new float[N * N]; var gx = new float[N * N]; var gy = new float[N * N];
			for (int y = 0; y < N; y++) for (int x = 0; x < N; x++) (h[y * N + x], a[y * N + x]) = Layer(k, (x + 0.5f) / N, (y + 0.5f) / N);
			for (int y = 0; y < N; y++) for (int x = 0; x < N; x++)
				{
					gx[y * N + x] = h[y * N + (x + 1) % N] - h[y * N + (x + N - 1) % N];
					gy[y * N + x] = h[(y + 1) % N * N + x] - h[(y + N - 1) % N * N + x];
				}
			float top = 1e-6f;
			var s = new float[N * N];
			for (int i = 0; i < s.Length; i++) s[i] = MathF.Max(MathF.Abs(gx[i]), MathF.Abs(gy[i]));
			Array.Sort(s); top = MathF.Max(s[(int)(s.Length * 0.985f)], 1e-6f);
			var hs = (float[])h.Clone(); Array.Sort(hs);
			float lo = hs[(int)(hs.Length * 0.01f)], hi = hs[(int)(hs.Length * 0.99f)];
			var o = new byte[N * N * 4];
			for (int i = 0; i < s.Length; i++)
			{
				o[i * 4] = B(gx[i] / top * 0.5f + 0.5f); o[i * 4 + 1] = B(gy[i] / top * 0.5f + 0.5f);
				o[i * 4 + 2] = B((h[i] - lo) / (hi - lo)); o[i * 4 + 3] = B(a[i]);
			}
			all[k] = o;
		});
		using var f = File.Create(file);
		foreach (var o in all) f.Write(o);
		Console.WriteLine($"Stofftexturen: 16 Ebenen zu {N} × {N}");
	}
	static byte B(float x) => (byte)(M.Clamp(x) * 255 + 0.5f);
}
