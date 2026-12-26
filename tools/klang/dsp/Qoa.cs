using System.Buffers.Binary;

namespace Klang;

/// QOA, das Format, das Godot in AudioStreamWAV abspielt (3,2 Bit je Abtastwert).
/// Eigener Kodierer, weil Schleifen so ihren Anfangszustand vom Ende bekommen: kein Knacken am Übergang.
public static class Qoa
{
	const int SLICE = 20, SLICES = 256, FRAME = SLICE * SLICES;
	static readonly int[] QUANT = { 7, 7, 7, 5, 5, 3, 3, 1, 0, 0, 2, 2, 4, 4, 6, 6, 6 };
	static readonly int[] SCALE = Enumerable.Range(1, 16).Select(s => (int)Math.Round(Math.Pow(s, 2.75))).ToArray();
	static readonly int[] RECIP = SCALE.Select(s => (int)Math.Round(65536.0 / s, MidpointRounding.AwayFromZero)).ToArray();
	static readonly int[,] DEQUANT = MakeDequant();

	static int[,] MakeDequant()
	{
		double[] d = { 0.75, -0.75, 2.5, -2.5, 4.5, -4.5, 7, -7 };
		var t = new int[16, 8];
		for (var s = 0; s < 16; s++)
			for (var q = 0; q < 8; q++) t[s, q] = (int)Math.Round(SCALE[s] * d[q], MidpointRounding.AwayFromZero);
		return t;
	}

	struct Lms
	{
		public int h0, h1, h2, h3, w0, w1, w2, w3;
		public readonly int Predict() => (w0 * h0 + w1 * h1 + w2 * h2 + w3 * h3) >> 13;
		public void Update(int sample, int residual)
		{
			var d = residual >> 4;
			w0 += h0 < 0 ? -d : d; w1 += h1 < 0 ? -d : d; w2 += h2 < 0 ? -d : d; w3 += h3 < 0 ? -d : d;
			h0 = h1; h1 = h2; h2 = h3; h3 = sample;
		}
		public readonly long Penalty()
		{
			var p = (((long)w0 * w0 + (long)w1 * w1 + (long)w2 * w2 + (long)w3 * w3) >> 18) - 0x8ff;
			return p < 0 ? 0 : p * p;
		}
	}

	static int Clamp16(int v) => v < -32768 ? -32768 : v > 32767 ? 32767 : v;

	static int Div(int v, int s)
	{
		var n = (int)((v * (long)RECIP[s] + (1 << 15)) >> 16);
		return n + Math.Sign(v) - Math.Sign(n);
	}

	/// channels: je Kanal die Abtastwerte (-1..1).
	public static byte[] Encode(float[][] channels, int rate, bool loop)
	{
		int cn = channels.Length, n = channels[0].Length;
		var pcm = channels.Select(c => c.Select(v => (short)Math.Round(Math.Clamp(v, -1f, 1f) * 32767)).ToArray()).ToArray();
		var start = new Lms[cn];
		for (var c = 0; c < cn; c++) start[c] = new Lms { w2 = -(1 << 13), w3 = 1 << 14 };
		if (loop) // die letzten Rahmen einmal vorweg, damit der Anfang den Zustand des Endes kennt
		{
			var tail = Math.Min(n, FRAME * 4);
			var pre = pcm.Select(c => c.AsSpan(n - tail).ToArray()).ToArray();
			Run(pre, rate, start);
			// Godot liest die Stelle loop_end noch mit, bevor es vorne weitergeht: dort muss der erste Wert noch einmal stehen
			pcm = pcm.Select(c => c.Append(c[0]).ToArray()).ToArray();
		}
		return Run(pcm, rate, start);
	}

	static byte[] Run(short[][] pcm, int rate, Lms[] lms)
	{
		int cn = pcm.Length, n = pcm[0].Length;
		var frames = (n + FRAME - 1) / FRAME;
		var slices = (n + SLICE - 1) / SLICE;
		var data = new byte[8 + frames * (8 + 16 * cn) + slices * 8 * cn];
		var o = 0;
		void U64(ulong v) { BinaryPrimitives.WriteUInt64BigEndian(data.AsSpan(o), v); o += 8; }
		U64(((ulong)0x716f6166 << 32) | (uint)n);
		var prev = new int[cn];
		var best = new int[SLICE];
		var cur = new int[SLICE];
		for (var at = 0; at < n; at += FRAME)
		{
			var len = Math.Min(FRAME, n - at);
			var fs = (len + SLICE - 1) / SLICE;
			var size = 8 + 16 * cn + fs * 8 * cn;
			U64(((ulong)cn << 56) | ((ulong)rate << 32) | ((ulong)len << 16) | (uint)size);
			for (var c = 0; c < cn; c++)
			{
				// Gewichte müssen in 16 Bit passen
				ref var m = ref lms[c];
				m.w0 = Clamp16(m.w0); m.w1 = Clamp16(m.w1); m.w2 = Clamp16(m.w2); m.w3 = Clamp16(m.w3);
				U64(Pack(m.h0, m.h1, m.h2, m.h3));
				U64(Pack(m.w0, m.w1, m.w2, m.w3));
			}
			for (var s = 0; s < len; s += SLICE)
				for (var c = 0; c < cn; c++)
				{
					var count = Math.Min(SLICE, len - s);
					var rank = long.MaxValue;
					var pick = 0;
					Lms keep = default;
					var x = pcm[c];
					for (var k = 0; k < 16; k++)
					{
						var sf = (k + prev[c]) & 15;
						var m = lms[c];
						long r = 0;
						for (var i = 0; i < count; i++)
						{
							int v = x[at + s + i], p = m.Predict();
							var q = QUANT[Math.Clamp(Div(v - p, sf), -8, 8) + 8];
							var d = DEQUANT[sf, q];
							var y = Clamp16(p + d);
							long e = v - y;
							r += e * e + m.Penalty();
							if (r > rank) break;
							m.Update(y, d);
							cur[i] = q;
						}
						if (r < rank)
						{
							rank = r;
							pick = sf;
							keep = m;
							Array.Copy(cur, best, count);
						}
					}
					prev[c] = pick;
					lms[c] = keep;
					var bits = (ulong)pick;
					for (var i = 0; i < SLICE; i++) bits = (bits << 3) | (uint)(i < count ? best[i] : 0);
					U64(bits);
				}
		}
		return data;
	}

	static ulong Pack(int a, int b, int c, int d) => ((ulong)(ushort)a << 48) | ((ulong)(ushort)b << 32) | ((ulong)(ushort)c << 16) | (ushort)d;

	/// Zurückrechnen, um den Fehler zu messen.
	public static float[][] Decode(byte[] data)
	{
		var o = 0;
		ulong U64() { var v = BinaryPrimitives.ReadUInt64BigEndian(data.AsSpan(o)); o += 8; return v; }
		var n = (int)(uint)U64();
		float[][] outp = null;
		for (var at = 0; at < n;)
		{
			var head = U64();
			int cn = (int)(head >> 56), len = (int)((head >> 16) & 0xffff);
			outp ??= Enumerable.Range(0, cn).Select(_ => new float[n]).ToArray();
			var lms = new Lms[cn];
			for (var c = 0; c < cn; c++)
			{
				ulong h = U64(), w = U64();
				lms[c] = new Lms { h0 = (short)(h >> 48), h1 = (short)(h >> 32), h2 = (short)(h >> 16), h3 = (short)h,
					w0 = (short)(w >> 48), w1 = (short)(w >> 32), w2 = (short)(w >> 16), w3 = (short)w };
			}
			for (var s = 0; s < len; s += SLICE)
				for (var c = 0; c < cn; c++)
				{
					var bits = U64();
					var sf = (int)(bits >> 60);
					for (var i = 0; i < SLICE; i++)
					{
						var q = (int)((bits >> (57 - 3 * i)) & 7);
						var p = lms[c].Predict();
						var d = DEQUANT[sf, q];
						var y = Clamp16(p + d);
						lms[c].Update(y, d);
						if (s + i < len) outp[c][at + s + i] = y / 32767f;
					}
				}
			at += len;
		}
		return outp;
	}
}

/// WAV lesen und schreiben (16 Bit), nur zum Prüfen.
public static class Wav
{
	public static void Write(string path, Buf b, int rate = SR)
	{
		using var w = new BinaryWriter(File.Create(path));
		var bytes = b.N * 4;
		w.Write("RIFF"u8); w.Write(36 + bytes); w.Write("WAVEfmt "u8);
		w.Write(16); w.Write((short)1); w.Write((short)2); w.Write(rate); w.Write(rate * 4); w.Write((short)4); w.Write((short)16);
		w.Write("data"u8); w.Write(bytes);
		for (var i = 0; i < b.N; i++)
		{
			w.Write((short)Math.Round(Math.Clamp(b.L[i], -1f, 1f) * 32767));
			w.Write((short)Math.Round(Math.Clamp(b.R[i], -1f, 1f) * 32767));
		}
	}

	/// Liest 16-Bit-WAV und rechnet einfach auf 44,1 kHz um.
	public static Buf Read(string path)
	{
		var d = File.ReadAllBytes(path);
		int o = 12, ch = 1, rate = SR;
		while (o + 8 <= d.Length)
		{
			var id = System.Text.Encoding.ASCII.GetString(d, o, 4);
			var size = BitConverter.ToInt32(d, o + 4);
			if (id == "fmt ") { ch = BitConverter.ToInt16(d, o + 10); rate = BitConverter.ToInt32(d, o + 12); }
			if (id == "data")
			{
				var n = Math.Min(size, d.Length - o - 8) / 2 / ch;
				var m = (int)((long)n * SR / rate);
				var b = new Buf(m);
				for (var i = 0; i < m; i++)
				{
					var x = (double)i * rate / SR;
					var j = (int)x;
					var f = (float)(x - j);
					for (var c = 0; c < 2; c++)
					{
						float At(int k) => BitConverter.ToInt16(d, o + 8 + (Math.Min(k, n - 1) * ch + Math.Min(c, ch - 1)) * 2) / 32768f;
						(c == 0 ? b.L : b.R)[i] = At(j) + (At(j + 1) - At(j)) * f;
					}
				}
				return b;
			}
			o += 8 + size + (size & 1);
		}
		throw new Exception("kein WAV: " + path);
	}
}
