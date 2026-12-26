using System;
using System.Collections.Generic;
using System.Numerics;
using static Baecker.M;
using static Baecker.Shapes;

namespace Baecker;

/// <summary>Fertige Bauteile, die an vielen Stellen vorkommen: Sahne, Kandis, Streusel. Ohne Vorsatz benutzbar.</summary>
public static class Bits
{
	/// <summary>Gespritzter Sahnestrang entlang einer Kurve, Rippen drehen sich mit.</summary>
	public static Form CreamRope(Curve c, float r, int lobes = 7, float twist = 5) =>
		Tube(c, t => r * (0.94f + 0.06f * Sin(t * c.Length / r * 1.9f)), lobes, 0.3f, twist / r).Paint(Farbe.Sahne);

	/// <summary>Sahnetupfen aus der Sterntülle: gestapelte Windungen mit gezogener Spitze. Steht auf y = 0.</summary>
	public static Form Dollop(float r, float h, float turns = 2.3f, int lobes = 6)
	{
		float thick = h * 0.24f * 2.3f / turns * (0.4f + 0.6f * r / h * 2);
		var c = Curve.Of((int)(turns * 34) + 14, t =>
		{
			float a = t * turns * Tau, s = Pow(1 - t, 0.72f), y = thick * 0.8f + (h * 0.7f - thick * 0.8f) * Pow(t, 1.05f);
			return new Vector3(Cos(a) * (r - thick) * s, y, Sin(a) * (r - thick) * s);
		});
		var rope = Tube(c, t => thick * Mix(1, 0.5f, t), lobes, 0.26f, 3.6f / thick);
		var core = Lathe(true, V(0, 0), V(r * 0.8f, 0), V(r * 0.78f, thick), V(r * 0.5f, h * 0.4f), V(r * 0.22f, h * 0.68f), V(0, h * 0.8f));
		var tip = Tube(Curve.Through(V(0, h * 0.66f, 0), V(r * 0.01f, h * 0.82f, 0), V(r * 0.07f, h * 0.95f, r * 0.02f), V(r * 0.2f, h * 1.0f, r * 0.05f)), t => thick * 0.66f * Pow(1 - t, 0.75f) + r * 0.014f);
		return core.Add(rope, thick * 0.1f).Add(tip, thick * 0.8f).Keep(Above(0, 50), 0.01f).Paint(Farbe.Sahne);
	}

	/// <summary>Büschel aus Kandiskristallen, die von der Mitte nach außen wachsen. Steht auf y = 0.</summary>
	public static Form CrystalCluster(int n, float r, float h, int seed, Look look, float spread = 38)
	{
		var rng = new Rng(seed);
		return Each(n, i =>
		{
			float k = n == 1 ? 0 : (float)i / (n - 1), a = i * 2.4f + rng.F(-0.3f, 0.3f), tilt = Rad(spread) * Pow(k, 0.75f) * rng.F(0.8f, 1.15f);
			float size = Mix(1, 0.42f, Pow(k, 0.7f)) * rng.F(0.86f, 1.12f), fat = r * Mix(1, 0.62f, k) * rng.F(0.85f, 1.15f);
			var dir = V(Cos(a) * Sin(tilt), Cos(tilt), Sin(a) * Sin(tilt));
			return Crystal(fat, h * size + fat, seed * 13 + i, 6, fat * 0.07f).Aim(dir).Move(V(Cos(a), 0, Sin(a)) * r * 0.85f * Pow(k, 0.6f) - dir * fat * 0.8f).Paint(look.Lit(rng.F(0.93f, 1.05f)));
		}).Keep(Above(0, 50).Paint(look));
	}

	/// <summary>Längliches Streuselkorn entlang X, l = Länge.</summary>
	public static Form Sprinkle(float l) => Cap(V(-l * 0.36f, 0, 0), V(l * 0.36f, 0, 0), l * 0.15f);

	/// <summary>Bunte Streusel auf einer Form; where grenzt ein.</summary>
	public static Form Sprinkles(Form on, int n, float l, int seed, Func<Hit, bool> where = null) =>
		on.Strew(n, l * 0.95f, seed, (h, r) => where != null && !where(h) ? null : Sprinkle(l * r.F(0.85f, 1.1f)).Up(l * 0.07f).Paint(Farbe.Streusel(r.I(6))));
}
