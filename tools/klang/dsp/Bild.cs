using System.Buffers.Binary;
using System.IO.Compression;

namespace Klang;

/// Kleine Zeichenfläche mit PNG-Ausgabe: Spektrogramme, Wellenformen, Kurven.
public sealed class Bild
{
	public readonly int W, H;
	readonly byte[] _p;
	public Bild(int w, int h, uint back = 0x14141c)
	{
		W = w; H = h;
		_p = new byte[w * h * 3];
		Rect(0, 0, w, h, back);
	}

	public void Dot(int x, int y, uint c, double a = 1)
	{
		if (x < 0 || y < 0 || x >= W || y >= H) return;
		var i = (y * W + x) * 3;
		for (var k = 0; k < 3; k++)
		{
			var v = (byte)(c >> (16 - 8 * k));
			_p[i + k] = (byte)(_p[i + k] + (v - _p[i + k]) * a);
		}
	}

	public void Rect(int x, int y, int w, int h, uint c, double a = 1)
	{
		for (var j = y; j < y + h; j++)
			for (var i = x; i < x + w; i++) Dot(i, j, c, a);
	}

	public void Line(double x0, double y0, double x1, double y1, uint c, double a = 1)
	{
		var n = (int)Math.Max(1, Math.Max(Math.Abs(x1 - x0), Math.Abs(y1 - y0)));
		for (var i = 0; i <= n; i++) Dot((int)Math.Round(x0 + (x1 - x0) * i / n), (int)Math.Round(y0 + (y1 - y0) * i / n), c, a);
	}

	// 3x5-Schrift, Zeile für Zeile je 3 Bit
	const string GLYPHS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ .:-_+/%#=";
	static readonly int[] BITS = {
		0b111101101101111, 0b010110010010111, 0b111001111100111, 0b111001111001111, 0b101101111001001, 0b111100111001111, 0b111100111101111, 0b111001001001001, 0b111101111101111, 0b111101111001111,
		0b010101111101101, 0b110101110101110, 0b011100100100011, 0b110101101101110, 0b111100110100111, 0b111100110100100, 0b011100101101011, 0b101101111101101, 0b111010010010111, 0b001001001101010,
		0b101101110101101, 0b100100100100111, 0b101111111101101, 0b110101101101101, 0b010101101101010, 0b110101110100100, 0b010101101110011, 0b110101110101101, 0b011100010001110, 0b111010010010010,
		0b101101101101111, 0b101101101101010, 0b101101111111101, 0b101101010101101, 0b101101010010010, 0b111001010100111,
		0, 0b000000000000010, 0b000010000010000, 0b000000111000000, 0b000000000000111, 0b000010111010000, 0b001001010100100, 0b101001010100101, 0b101111101111101, 0b000111000111000 };

	public void Text(int x, int y, string text, uint c = 0xffffff, int size = 2)
	{
		foreach (var ch in text.ToUpperInvariant().Replace("Ä", "AE").Replace("Ö", "OE").Replace("Ü", "UE"))
		{
			var g = GLYPHS.IndexOf(ch);
			if (g >= 0)
				for (var b = 0; b < 15; b++)
					if ((BITS[g] >> (14 - b) & 1) != 0) Rect(x + b % 3 * size, y + b / 3 * size, size, size, c);
			x += 4 * size;
		}
	}

	static uint Heat(double v)
	{
		v = Clamp(v);
		(double p, int r, int g, int b)[] s = { (0, 12, 10, 30), (0.25, 60, 20, 110), (0.5, 180, 45, 110), (0.75, 250, 140, 50), (1, 255, 250, 200) };
		for (var i = 1; i < s.Length; i++)
			if (v <= s[i].p)
			{
				var k = (v - s[i - 1].p) / (s[i].p - s[i - 1].p);
				return ((uint)Lerp(s[i - 1].r, s[i].r, k) << 16) | ((uint)Lerp(s[i - 1].g, s[i].g, k) << 8) | (uint)Lerp(s[i - 1].b, s[i].b, k);
			}
		return 0xfffac8;
	}

	/// Spektrogramm mit logarithmischer Tonhöhe, dazu Wellenform und Lautheit.
	public void Klang(Buf b, int x, int y, int w, int h, string title, double lo = 40, double hi = 18000, double range = 78)
	{
		int wave = Math.Max(18, h / 6), spec = h - wave - 14;
		var size = b.Seconds < 0.6 ? 1024 : b.Seconds < 8 ? 2048 : 4096;
		var mono = new float[b.N];
		for (var i = 0; i < b.N; i++) mono[i] = (b.L[i] + b.R[i]) * 0.5f;
		var cols = new double[w][];
		Parallel.For(0, w, c => cols[c] = Fft.Power(mono, (int)((c + 0.5) * b.N / w), size));
		var top = 1e-12;
		foreach (var c in cols) foreach (var v in c) top = Math.Max(top, v);
		var hz = SR / 2.0 / (size / 2);
		for (var c = 0; c < w; c++)
			for (var j = 0; j < spec; j++)
			{
				double f0 = lo * Math.Pow(hi / lo, 1 - (j + 1.0) / spec), f1 = lo * Math.Pow(hi / lo, 1 - (double)j / spec);
				int a = Math.Clamp((int)(f0 / hz), 1, size / 2 - 1), e = Math.Clamp((int)(f1 / hz), a, size / 2 - 1);
				var m = 0.0;
				for (var k = a; k <= e; k++) m = Math.Max(m, cols[c][k]);
				Dot(x + c, y + 14 + j, Heat(1 + 10 * Math.Log10(m / top + 1e-12) / range));
			}
		foreach (var f in new[] { 100, 200, 500, 1000, 2000, 5000, 10000 })
		{
			if (f < lo || f > hi) continue;
			var j = y + 14 + (int)(spec * (1 - Math.Log(f / lo) / Math.Log(hi / lo)));
			for (var c = 0; c < w; c += 6) Dot(x + c, j, 0xffffff, 0.35);
			Text(x + 2, j - 6, f >= 1000 ? f / 1000 + "K" : f.ToString(), 0xc0d0ff, 1);
		}
		var peak = Math.Max(b.Peak(), 1e-6);
		for (var c = 0; c < w; c++)
		{
			int i0 = (int)((long)c * b.N / w), i1 = Math.Max(i0 + 1, (int)((long)(c + 1) * b.N / w));
			float a = 0, e = 0;
			for (var i = i0; i < i1 && i < b.N; i++) { a = Math.Min(a, Math.Min(b.L[i], b.R[i])); e = Math.Max(e, Math.Max(b.L[i], b.R[i])); }
			var mid = y + h - wave / 2;
			Line(x + c, mid - e / peak * wave / 2, x + c, mid - a / peak * wave / 2, 0x7fd0ff);
		}
		Text(x + 2, y + 2, title, 0xffe08a, 2);
	}

	/// Mehrere Klänge auf einem Blatt.
	public static void Bogen(string path, IReadOnlyList<(string name, Buf b)> list, int columns = 4, int w = 380, int h = 210)
	{
		var rows = (list.Count + columns - 1) / columns;
		var p = new Bild(columns * (w + 8) + 8, rows * (h + 8) + 8);
		for (var i = 0; i < list.Count; i++)
			p.Klang(list[i].b, 8 + i % columns * (w + 8), 8 + i / columns * (h + 8), w, h, list[i].name);
		p.Save(path);
	}

	public void Save(string path)
	{
		using var f = File.Create(path);
		f.Write(new byte[] { 137, 80, 78, 71, 13, 10, 26, 10 });
		var head = new byte[13];
		BinaryPrimitives.WriteInt32BigEndian(head, W);
		BinaryPrimitives.WriteInt32BigEndian(head.AsSpan(4), H);
		head[8] = 8; head[9] = 2;
		Chunk(f, "IHDR", head);
		using var m = new MemoryStream();
		using (var z = new ZLibStream(m, CompressionLevel.Fastest, true))
			for (var y = 0; y < H; y++) { z.WriteByte(0); z.Write(_p, y * W * 3, W * 3); }
		Chunk(f, "IDAT", m.ToArray());
		Chunk(f, "IEND", Array.Empty<byte>());
	}

	static void Chunk(Stream f, string type, byte[] data)
	{
		var buf = new byte[4 + data.Length];
		System.Text.Encoding.ASCII.GetBytes(type, buf);
		data.CopyTo(buf, 4);
		var n = new byte[4];
		BinaryPrimitives.WriteInt32BigEndian(n, data.Length);
		f.Write(n);
		f.Write(buf);
		var c = 0xffffffffu;
		foreach (var b in buf)
		{
			c ^= b;
			for (var k = 0; k < 8; k++) c = (c & 1) != 0 ? 0xedb88320u ^ (c >> 1) : c >> 1;
		}
		BinaryPrimitives.WriteUInt32BigEndian(n, c ^ 0xffffffffu);
		f.Write(n);
	}
}
