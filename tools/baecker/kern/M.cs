using System;
using System.Collections.Generic;
using System.Numerics;
using System.Runtime.CompilerServices;

namespace Baecker;

/// <summary>Rechenhilfen und Rauschen. In Modelldateien ohne Vorsatz benutzbar.</summary>
public static class M
{
	public const float Pi = MathF.PI, Tau = MathF.PI * 2;

	public static Vector3 V(float x, float y, float z) => new(x, y, z);
	public static Vector2 V(float x, float y) => new(x, y);
	public static float Sin(float x) => MathF.Sin(x);
	public static float Cos(float x) => MathF.Cos(x);
	public static float Atan2(float y, float x) => MathF.Atan2(y, x);
	public static float Sqrt(float x) => MathF.Sqrt(MathF.Max(x, 0));
	public static float Pow(float x, float y) => MathF.Pow(MathF.Max(x, 0), y);
	public static float Exp(float x) => MathF.Exp(x);
	public static float Abs(float x) => MathF.Abs(x);
	public static float Min(float a, float b) => MathF.Min(a, b);
	public static float Max(float a, float b) => MathF.Max(a, b);
	public static float Floor(float x) => MathF.Floor(x);
	public static float Round(float x) => MathF.Round(x);
	public static float Frac(float x) => x - MathF.Floor(x);
	public static float Sign(float x) => x < 0 ? -1 : 1;
	public static float Rad(float degrees) => degrees * (MathF.PI / 180);
	public static float Clamp(float x, float a = 0, float b = 1) => x < a ? a : x > b ? b : x;
	public static float Mix(float a, float b, float t) => a + (b - a) * t;
	public static Vector3 Mix(Vector3 a, Vector3 b, float t) => a + (b - a) * t;
	public static Vector2 Mix(Vector2 a, Vector2 b, float t) => a + (b - a) * t;

	/// <summary>Weicher Übergang von 0 (x = a) nach 1 (x = b); a darf größer als b sein.</summary>
	public static float Smooth(float a, float b, float x)
	{
		float t = Clamp((x - a) / (b - a));
		return t * t * (3 - 2 * t);
	}

	/// <summary>Bildet x aus a..b linear auf c..d ab, mit Begrenzung.</summary>
	public static float Map(float x, float a, float b, float c, float d) => c + (d - c) * Clamp((x - a) / (b - a));

	/// <summary>Weiches Minimum; k = Breite der Verschmelzung in Metern.</summary>
	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	public static float SMin(float a, float b, float k)
	{
		if (k <= 0) return a < b ? a : b;
		float h = k - MathF.Abs(a - b);
		if (h <= 0) return a < b ? a : b;
		return (a < b ? a : b) - h * h * 0.25f / k;
	}

	public static float SMax(float a, float b, float k) => -SMin(-a, -b, k);

	/// <summary>Dreieckswelle 0..1..0 mit Periode 1.</summary>
	public static float Tri(float x) => 1 - MathF.Abs(Frac(x) * 2 - 1);

	/// <summary>Kurve durch Stützwerte: Curve(t, 0, 0.2f, 0.5f, 1, 1, 0) = Paare aus Ort und Wert, weich verbunden.</summary>
	public static float Keys(float t, params float[] kv)
	{
		if (t <= kv[0]) return kv[1];
		for (int i = 2; i < kv.Length; i += 2)
			if (t <= kv[i])
			{
				float s = (t - kv[i - 2]) / (kv[i] - kv[i - 2]);
				return Mix(kv[i - 1], kv[i + 1], s * s * (3 - 2 * s));
			}
		return kv[^1];
	}

	// --- Rauschen ---

	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	static uint H(int x, int y, int z)
	{
		uint h = (uint)x * 0x8da6b343u ^ (uint)y * 0xd8163841u ^ (uint)z * 0xcb1ab31fu;
		h ^= h >> 15; h *= 0x2c1b3c6du; h ^= h >> 12; h *= 0x297a2d39u; h ^= h >> 15;
		return h;
	}

	/// <summary>Zufallszahl 0..1 zu einer ganzen Zahl.</summary>
	public static float Hash(int i, int salt = 0) => H(i, salt, 71) * (1f / 4294967296f);
	public static float Hash(int x, int y, int z) => H(x, y, z) * (1f / 4294967296f);

	[MethodImpl(MethodImplOptions.AggressiveInlining)]
	static float Grad(uint h, float x, float y, float z)
	{
		h &= 15;
		float u = h < 8 ? x : y, v = h < 4 ? y : h == 12 || h == 14 ? x : z;
		return ((h & 1) == 0 ? u : -u) + ((h & 2) == 0 ? v : -v);
	}

	/// <summary>Weiches Rauschen, etwa -1..1, Wellenlänge rund 1 m (p vorher skalieren).</summary>
	public static float Noise(Vector3 p)
	{
		float fx = MathF.Floor(p.X), fy = MathF.Floor(p.Y), fz = MathF.Floor(p.Z);
		int ix = (int)fx, iy = (int)fy, iz = (int)fz;
		float x = p.X - fx, y = p.Y - fy, z = p.Z - fz;
		float u = x * x * x * (x * (x * 6 - 15) + 10), v = y * y * y * (y * (y * 6 - 15) + 10), w = z * z * z * (z * (z * 6 - 15) + 10);
		float a = Mix(Grad(H(ix, iy, iz), x, y, z), Grad(H(ix + 1, iy, iz), x - 1, y, z), u);
		float b = Mix(Grad(H(ix, iy + 1, iz), x, y - 1, z), Grad(H(ix + 1, iy + 1, iz), x - 1, y - 1, z), u);
		float c = Mix(Grad(H(ix, iy, iz + 1), x, y, z - 1), Grad(H(ix + 1, iy, iz + 1), x - 1, y, z - 1), u);
		float d = Mix(Grad(H(ix, iy + 1, iz + 1), x, y - 1, z - 1), Grad(H(ix + 1, iy + 1, iz + 1), x - 1, y - 1, z - 1), u);
		return Mix(Mix(a, b, v), Mix(c, d, v), w) * 1.05f;
	}

	public static float Noise(float x, float y) => Noise(new Vector3(x, 0.37f, y));

	/// <summary>Mehrere Lagen Rauschen übereinander, etwa -1..1.</summary>
	public static float Fbm(Vector3 p, int octaves = 4, float gain = 0.5f)
	{
		float sum = 0, a = 1, norm = 0;
		for (int i = 0; i < octaves; i++)
		{
			sum += a * Noise(p);
			norm += a;
			a *= gain;
			p = p * 2.03f + new Vector3(17.1f, 5.3f, 11.7f);
		}
		return sum / norm * 1.4f;
	}

	/// <summary>Grate und Adern: 1 auf dem Grat, 0 im Tal.</summary>
	public static float Ridge(Vector3 p, int octaves = 3)
	{
		float sum = 0, a = 1, norm = 0;
		for (int i = 0; i < octaves; i++)
		{
			float n = 1 - MathF.Abs(Noise(p));
			sum += a * n * n;
			norm += a;
			a *= 0.5f;
			p = p * 2.07f + new Vector3(3.1f, 15.3f, 7.7f);
		}
		return sum / norm;
	}

	public struct Cell
	{
		public float F1, F2; // Abstand zum nächsten und übernächsten Zellkern
		public float Id; // Zufallszahl 0..1 der Zelle
		public Vector3 Core; // Ort des Kerns
		/// <summary>0 an der Zellgrenze, wächst nach innen.</summary>
		public readonly float Edge => F2 - F1;
	}

	/// <summary>Zellmuster (Voronoi) mit Kernabstand rund 1 m.</summary>
	public static Cell Cells(Vector3 p, float jitter = 0.9f)
	{
		int ix = (int)MathF.Floor(p.X), iy = (int)MathF.Floor(p.Y), iz = (int)MathF.Floor(p.Z);
		var best = new Cell { F1 = 9, F2 = 9 };
		for (int z = iz - 1; z <= iz + 1; z++)
			for (int y = iy - 1; y <= iy + 1; y++)
				for (int x = ix - 1; x <= ix + 1; x++)
				{
					uint h = H(x, y, z);
					var c = new Vector3(x + 0.5f + ((h & 1023) / 1023f - 0.5f) * jitter, y + 0.5f + ((h >> 10 & 1023) / 1023f - 0.5f) * jitter,
						z + 0.5f + ((h >> 20 & 1023) / 1023f - 0.5f) * jitter);
					float d = Vector3.DistanceSquared(p, c);
					if (d < best.F1) { best.F2 = best.F1; best.F1 = d; best.Core = c; best.Id = H(z, x, y) * (1f / 4294967296f); }
					else if (d < best.F2) best.F2 = d;
				}
		best.F1 = MathF.Sqrt(best.F1);
		best.F2 = MathF.Sqrt(best.F2);
		return best;
	}

	/// <summary>Drehung, die die Y-Achse auf die Richtung up legt.</summary>
	public static Quaternion Upright(Vector3 up)
	{
		up = Vector3.Normalize(up);
		float c = up.Y;
		if (c < -0.9999f) return Quaternion.CreateFromAxisAngle(Vector3.UnitX, Pi);
		var axis = Vector3.Cross(Vector3.UnitY, up);
		return Quaternion.Normalize(new Quaternion(axis, 1 + c));
	}

	/// <summary>Zwei Achsen quer zu n.</summary>
	public static void Across(Vector3 n, out Vector3 a, out Vector3 b)
	{
		a = Vector3.Normalize(Vector3.Cross(MathF.Abs(n.Y) < 0.9f ? Vector3.UnitY : Vector3.UnitX, n));
		b = Vector3.Cross(n, a);
	}

	public static Vector3 Unit(Vector3 v)
	{
		float l = v.Length();
		return l > 1e-12f ? v / l : Vector3.UnitY;
	}
}

/// <summary>Zufall mit festem Startwert: gleiche Zahl, gleiches Modell.</summary>
public sealed class Rng
{
	uint _s;
	public Rng(int seed) { _s = (uint)seed * 2654435761u + 0x9e3779b9u; Next(); Next(); }

	uint Next() { _s ^= _s << 13; _s ^= _s >> 17; _s ^= _s << 5; return _s; }

	/// <summary>0..1</summary>
	public float F() => (Next() >> 8) * (1f / 16777216f);
	public float F(float a, float b) => a + (b - a) * F();
	/// <summary>0..n-1</summary>
	public int I(int n) => (int)(F() * n) % n;
	public T Pick<T>(params T[] list) => list[I(list.Length)];
	public bool Chance(float p) => F() < p;

	/// <summary>Zufällige Richtung.</summary>
	public Vector3 Dir()
	{
		float y = F(-1, 1), a = F(0, M.Tau), r = MathF.Sqrt(MathF.Max(1 - y * y, 0));
		return new Vector3(MathF.Cos(a) * r, y, MathF.Sin(a) * r);
	}

	/// <summary>Zufälliger Ort im Quader von -v bis v.</summary>
	public Vector3 In(Vector3 v) => new(F(-v.X, v.X), F(-v.Y, v.Y), F(-v.Z, v.Z));
}
