// Abschnitt 7, im Bauch des Gummiwals (scripts/becken/a07_im_wal.gd): weiche Bewohner der Magenwand. Alle stehen auf y = 0.
static class Bauch
{
	static readonly Look Fleisch = new("#E8367C", Stoff.Gummi), Hell = new("#FF9CC2", Stoff.Gummi);

	/// <summary>Leuchtpolyp: drei gebogene Stiele mit glimmenden Kugeln, unten ein gemeinsamer Wulst.</summary>
	[Model("bauch_polyp")]
	static Model Polyp()
	{
		Form Stiel(float lang, float neig, float dreh, float kopf)
		{
			var c = Curve.Through(V(0, 0, 0), V(neig * 0.2f, lang * 0.4f, 0), V(neig * 0.65f, lang * 0.78f, 0), V(neig, lang, 0));
			var stiel = Tube(c, t => Keys(t, 0, 0.2f, 0.35f, 0.095f, 0.85f, 0.08f, 1, 0.13f)).Bump(p => 0.012f * Sin(p.Y * 26)).Paint(h => Fleisch.Mix("#B51F86", Smooth(0.3f, 0, h.P.Y)).Mix("#FFA7CB", 0.7f * Smooth(lang * 0.6f, lang, h.P.Y)));
			var kelch = Cone(0.13f, kopf * 0.98f, kopf * 0.8f, 0.04f).Move(neig, lang + kopf * 0.3f, 0).Paint(Hell);
			var kugel = Ball(kopf).Move(neig, lang + kopf * 0.95f, 0).Paint(h => new Look("#7DF6EA", Stoff.Licht).Mix("#E6FFF8", Smooth(lang + kopf * 0.8f, lang + kopf * 2, h.P.Y)));
			return stiel.Add(kelch, 0.06f).Add(kugel, 0.02f).Turn(0, dreh, 0);
		}
		var fuss = Lathe(true, V(0, 0), V(0.62f, 0), V(0.58f, 0.12f), V(0.3f, 0.26f), V(0, 0.3f)).Bump(p => 0.03f * Cos(Atan2(p.Z, p.X) * 7)).Paint(Fleisch.Mix("#8A1878", 0.5f));
		var form = fuss.Add(Stiel(1.7f, 0.42f, 15, 0.27f), 0.1f).Add(Stiel(1.15f, 0.55f, 140, 0.21f), 0.1f).Add(Stiel(0.8f, 0.5f, 255, 0.17f), 0.1f);
		return new Model(form) { Tris = 2600, Cell = 0.024f, Thick = 0.8f, Collide = Collide.None };
	}

	/// <summary>Klangperle der Ketten, 1,9 m: rund auch aus der Nähe, mit zartem Bonbonwirbel.</summary>
	[Model("bauch_perle")]
	static Model Perle() => new(Ball(0.95f).Paint(h => new Look("#FFF1F6", Stoff.Porzellan).Mix("#FFB4D6", 0.7f * Smooth(0.15f, 0.6f, Sin(Atan2(h.P.Z, h.P.X) * 4 + h.P.Y * 3.2f)) * Smooth(0.93f, 0.7f, Abs(h.P.Y))))) { Tris = 3000, Cell = 0.028f, Ground = false, Collide = Collide.None };

	/// <summary>Büschel Zotten: weiche Fingerchen, die sich im Kreis neigen.</summary>
	[Model("bauch_zotten")]
	static Model Zotten()
	{
		var form = Join(0.09f, Lathe(true, V(0, -0.1f), V(0.75f, -0.1f), V(0.7f, 0.07f), V(0, 0.16f)),
			Each(13, i =>
			{
				float r = 0.17f * Sqrt(i) * 0.98f, a = i * 2.4f, h = 0.78f - 0.13f * r + 0.16f * Sin(i * 1.7f), aus = 0.35f * r;
				return Tube(Curve.Through(V(Cos(a) * r, 0, Sin(a) * r), V(Cos(a) * (r + aus * 0.3f), h * 0.55f, Sin(a) * (r + aus * 0.3f)), V(Cos(a) * (r + aus), h, Sin(a) * (r + aus))), t => 0.1f - 0.015f * t + 0.022f * Smooth(0.75f, 1, t));
			}));
		return new Model(form.Paint(h => Look.Tint(Stoff.Gummi, 0.55f + 0.45f * Smooth(0, 0.6f, h.P.Y)).Mix("#FFD9E8", 0.65f * Smooth(0.6f, 0.95f, h.P.Y)))) { Tris = 1900, Cell = 0.027f, Tint = "#FF4F93", Thick = 0.7f, Collide = Collide.None };
	}

	/// <summary>Hängender Gummitropfen für die Decke: y = 0 ist oben an der Wand, die Spitze zeigt nach +Y und wird im Spiel umgedreht.</summary>
	[Model("bauch_tropfen")]
	static Model Tropfen()
	{
		var haut = Lathe(true, V(0, 0), V(0.7f, 0), V(0.42f, 0.2f), V(0.2f, 0.6f), V(0.15f, 1.15f), V(0.24f, 1.55f), V(0.34f, 1.85f), V(0.27f, 2.13f), V(0, 2.25f))
			.Bump(p => 0.02f * Cos(Atan2(p.Z, p.X) * 6) * Smooth(0.7f, 0, p.Y));
		var perlen = Join(0, Each(5, i => Ball(0.055f + 0.012f * i).Move(0.16f * Sin(i * 2.1f), 1.68f + 0.09f * i, 0.24f * Cos(i * 2.1f)))).Paint(new Look("#C8FFF6", Stoff.Licht));
		return new Model(haut.Paint(h => Look.Tint(Stoff.Gummi, 0.6f + 0.4f * Smooth(0.2f, 1.6f, h.P.Y)).Mix("#FFE1B0", 0.5f * Smooth(1.5f, 2.2f, h.P.Y))).Add(perlen, 0.01f)) { Tris = 1300, Cell = 0.03f, Tint = "#FF6AA6", Thick = 0.7f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Das Herz des Wals: prall, mit leuchtenden Adern, schlummerndem Gesicht nach +Z und Schläuchen zur Decke.</summary>
	[Model("bauch_herz")]
	static Model Herz()
	{
		Curve[] adern =
		{
			Curve.Through(V(-0.5f, 3.0f, 0), V(-1.7f, 3.1f, 0), V(-3.1f, 2.4f, 0), V(-4.3f, 1.7f, 0), V(-4.9f, 0.6f, 0)),
			Curve.Through(V(-3.1f, 2.4f, 0), V(-3.4f, 1.3f, 0), V(-4.0f, 0.2f, 0), V(-3.7f, -0.9f, 0)),
			Curve.Through(V(0.6f, 2.9f, 0), V(1.9f, 3.3f, 0), V(3.0f, 2.7f, 0), V(4.2f, 2.3f, 0), V(5.0f, 1.2f, 0)),
			Curve.Through(V(3.0f, 2.7f, 0), V(3.7f, 1.5f, 0), V(3.6f, 0.3f, 0), V(4.1f, -0.8f, 0)),
			Curve.Through(V(-2.9f, -2.0f, 0), V(-1.7f, -2.3f, 0), V(-1.0f, -3.3f, 0), V(-0.1f, -4.2f, 0)),
			Curve.Through(V(2.9f, -1.7f, 0), V(1.9f, -2.7f, 0), V(0.7f, -3.0f, 0), V(0.3f, -4.0f, 0)),
		};
		float Ader(System.Numerics.Vector3 p)
		{
			float best = 9;
			foreach (var c in adern) { var f = c.Find(V(p.X, p.Y, 0)); best = MathF.Min(best, f.Dist - 0.17f + 0.1f * f.T); }
			return best;
		}
		var rot = new Look("#F5203F", Stoff.Gummi);
		var leib = Join(0.55f, Cap(V(-2.35f, 1.25f, 0), V(0.05f, -4.5f, 0), 2.75f, 0.55f), Cap(V(2.35f, 1.25f, 0), V(0, -4.5f, 0), 2.75f, 0.55f)).Add(Egg(2.9f, 2.7f, 2.95f).Move(0, -1.0f, 0), 0.9f).Stretch(1, 1, 0.86f)
			.Bump(p => 0.1f * Smooth(0.16f, -0.12f, Ader(p)) + 0.05f * Fbm(p * 0.7f))
			.Paint(h =>
			{
				var a = Ader(h.P);
				if (a < 0.02f) return new Look("#52F4E6", Stoff.Licht);
				var backe = Smooth(0.75f, 0.25f, V(MathF.Abs(h.P.X) - 2.35f, (h.P.Y + 0.75f) * 1.35f).Length()) * (h.P.Z > 0 ? 1 : 0);
				return rot.Mix("#B3103F", 0.75f * Smooth(0.5f, -4.6f, h.P.Y)).Mix("#FF7A6E", 0.45f * Smooth(1.6f, 3.8f, h.P.Y)).Mix("#FF9DB6", 0.85f * backe);
			});
		// Gesicht: zwei zufriedene Bögen und ein Lächeln, halb eingelassen
		var dunkel = new Look("#4A0A24", Stoff.Schoko);
		float Vorn(float x, float y) { float z = 4; for (int i = 0; i < 60; i++) z -= leib.D(V(x, y, z)) * 0.7f; return z; }
		Form Bogen(float x, float y, float breit, float hoch, float dick) => Tube(Curve.Of(24, t =>
		{
			float px = x + breit * (2 * t - 1), py = y + hoch * Sin(t * 3.1416f);
			return V(px, py, Vorn(px, py) + 0.02f);
		}), t => dick * (0.7f + 0.3f * Sin(t * 3.1416f))).Paint(dunkel);
		var gesicht = Bogen(-1.3f, 0.0f, 0.55f, 0.46f, 0.14f) | Bogen(1.3f, 0.0f, 0.55f, 0.46f, 0.14f) | Bogen(0, -0.75f, 0.45f, -0.36f, 0.11f);
		// Schläuche: gerillt, zwei zur Decke, einer mit offenem Ende
		Form Schlauch(Curve c, float r, Look look) => Tube(c, r).Bump(p => 0.07f * Sin(c.Find(p).S * 7.5f)).Paint(look);
		var schlaeuche = Schlauch(Curve.Through(V(1.0f, 1.8f, -0.4f), V(1.5f, 4.6f, -0.3f), V(0.7f, 7.6f, 0.5f), V(1.7f, 12.5f, 0)), 0.78f, new Look("#8E3BD8", Stoff.Gummi))
			.Add(Schlauch(Curve.Through(V(-1.0f, 1.8f, -0.3f), V(-1.9f, 4.9f, 0), V(-1.0f, 8.2f, -0.4f), V(-1.8f, 12.5f, 0)), 0.72f, new Look("#FF5C9E", Stoff.Gummi)), 0.1f);
		var stumpf = Curve.Through(V(2.6f, 2.8f, -0.3f), V(3.3f, 4.6f, 0), V(4.3f, 5.5f, 0.3f));
		schlaeuche = schlaeuche.Add(Schlauch(stumpf, 0.55f, new Look("#FF8AB8", Stoff.Gummi)).Cut(Ball(0.42f).Move(4.45f, 5.62f, 0.34f), 0.08f), 0.1f);
		return new Model(leib.Add(schlaeuche, 0.35f) | gesicht) { Tris = 15000, Cell = 0.075f, Thick = 0.9f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Zäpfchen am Eingang: Spitze bei y = 0, oben verschwindet es in der Decke.</summary>
	[Model("bauch_zapfen")]
	static Model Zapfen()
	{
		var form = Lathe(true, V(0, 0), V(0.5f, 0.06f), V(0.92f, 0.5f), V(1.02f, 1.1f), V(0.8f, 1.9f), V(0.52f, 2.9f), V(0.42f, 4.6f), V(0.48f, 7), V(0.8f, 10), V(1.5f, 12), V(0, 12))
			.Bump(p => 0.05f * Cos(Atan2(p.Z, p.X) * 5 + p.Y * 0.8f) * Smooth(1.2f, 3, p.Y) + 0.035f * Sin(p.Y * 5) * Smooth(2.5f, 4, p.Y));
		var ader = Curve.Of(60, t => V((0.82f - 0.36f * Smooth(0, 0.18f, t) + 0.35f * Smooth(0.6f, 1, t)) * Cos(t * 9), 1.7f + 8.5f * t, (0.82f - 0.36f * Smooth(0, 0.18f, t) + 0.35f * Smooth(0.6f, 1, t)) * Sin(t * 9)));
		return new Model(form.Paint(h => ader.Find(h.P).Dist < 0.16f && h.P.Y > 1.7f ? new Look("#7DF6EA", Stoff.Licht) : new Look("#FF4F86", Stoff.Gummi).Mix("#FFB3CC", 0.7f * Smooth(1.6f, 0.1f, h.P.Y)).Mix("#B51F86", 0.8f * Smooth(3, 9, h.P.Y))))
		{ Tris = 5200, Cell = 0.06f, Thick = 0.9f, Ground = false, Collide = Collide.None };
	}
}
