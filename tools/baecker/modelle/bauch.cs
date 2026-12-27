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
}
