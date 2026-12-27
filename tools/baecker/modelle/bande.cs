// Die Gummibande: Gegner des Puddingbeckens (scripts/becken/rowdy.gd, kanonier.gd). Blick = +Z, Füße bei y = 0.
// Pupillen und Fäuste sind eigene Modelle, damit sie im Spiel leben.
static class Bande
{
	static readonly Look Schwarz = new("#1A0D22", Stoff.Porzellan), Weiss = new("#FFFDF6", Stoff.Porzellan), Blitz = new("#FFFFFF", Stoff.Licht),
		Schoko = new("#3B1A10", Stoff.Schoko), Zahn = new("#FFF8EA", Stoff.Guss), Schlund = new("#5A0F2C", Stoff.Gummi);

	/// <summary>Gummileib mit Tropfenfüßen: unten satt, oben heller, oben Zuckerkruste.</summary>
	static Form Leib(string unten, string mitte, string oben, int lappen)
	{
		var leib = Egg(0.66f, 0.46f, 0.62f).Move(0, 0.48f, 0).Add(Egg(0.47f, 0.44f, 0.45f).Move(0, 0.88f, 0), 0.24f);
		leib = leib.Add(Egg(0.2f, 0.13f, 0.21f).Move(0, 0.13f, 0.56f).Around(lappen), 0.07f);
		var gummi = new Look(mitte, Stoff.Gummi);
		var kruste = new Look(oben, Stoff.Zucker);
		return leib.Bump(p => 0.02f * Fbm(p * 2.2f) + 0.022f * Smooth(0.0f, 0.05f, p.Y - Kante(p)))
			.Paint(h => h.P.Y > Kante(h.P) ? kruste.Mix("#FFFFFF", 0.35f * Smooth(1.05f, 1.35f, h.P.Y)) : gummi.Mix(unten, 0.75f * Smooth(0.5f, 0.0f, h.P.Y)).Mix(oben, 0.35f * Smooth(0.7f, 1.0f, h.P.Y)));
	}

	/// <summary>Rand der Zuckerkruste, läuft in Nasen herunter; das Gesicht bleibt frei.</summary>
	static float Kante(Vector3 p)
	{
		float w = Atan2(p.X, p.Z);
		return 1.08f - 0.09f * Pow(Abs(Sin(w * 3.5f + 0.6f)), 0.8f) - 0.05f * Sin(w * 2 + 1) + 0.06f * Smooth(0.9f, 0.3f, Abs(w));
	}

	/// <summary>Geringelter Zipfel wie bei Softeis.</summary>
	static Form Zipfel(Look look) => Tube(Curve.Through(V(0, 1.2f, 0), V(0.02f, 1.38f, -0.02f), V(0.1f, 1.52f, -0.03f), V(0.24f, 1.53f, -0.03f), V(0.27f, 1.42f, -0.02f)), t => Mix(0.15f, 0.03f, t)).Paint(look);

	static Form Augen(float r, float weit, float hoch, float vorn) => Egg(r, r * 1.12f, r * 0.72f).Turn(-6, 12, 0).Move(weit, hoch, vorn).MirrorX().Paint(Weiss);

	/// <summary>Zornige Braue, innen tief.</summary>
	static Form Brauen(float hoch, float vorn, float neigung) => Cap(V(-0.12f, 0, 0), V(0.14f, 0, -0.03f), 0.052f, 0.036f).Turn(0, 14, neigung).Move(0.2f, hoch, vorn).MirrorX().Paint(Schoko);

	[Model("bande_rowdy")]
	static Model Rowdy()
	{
		var form = Leib("#2F16B0", "#5A32E6", "#B9A2FF", 7).Add(Zipfel(new Look("#B9A2FF", Stoff.Zucker)), 0.05f);
		// Maul: breites Grinsen mit Zahnlücke
		var maul = Egg(0.27f, 0.115f, 0.2f).Warp(p => p - V(0, 0.9f * p.X * p.X, 0), 0.08f).Move(0, 0.56f, 0.6f);
		form = form.Cut(maul, 0.025f).Dye(maul.Grow(0.012f), Schlund);
		var zaehne = Join(0.004f, Box(0.1f, 0.075f, 0.05f, 0.02f).Move(-0.12f, 0.605f, 0.585f), Box(0.085f, 0.06f, 0.05f, 0.02f).Move(0.13f, 0.605f, 0.58f), Box(0.075f, 0.06f, 0.05f, 0.02f).Move(0.05f, 0.5f, 0.6f)).Paint(Zahn);
		form |= zaehne;
		form |= Augen(0.155f, 0.19f, 0.86f, 0.4f);
		form |= Brauen(1.03f, 0.47f, 20);
		// Pflaster auf der Backe
		Look pflaster = new("#FFC98A", Stoff.Biskuit);
		form = form.Add(Join(0.01f, Box(0.2f, 0.07f, 0.03f, 0.015f).Turn(0, 0, 38), Box(0.2f, 0.07f, 0.03f, 0.015f).Turn(0, 0, -38)).Turn(4, 48, 0).Move(0.46f, 0.56f, 0.41f).Paint(pflaster), 0.012f);
		return new Model(form) { Tris = 6200, Cell = 0.017f, Collide = Collide.None };
	}

	[Model("bande_faust")]
	static Model Faust()
	{
		Look gummi = Look.Tint(Stoff.Gummi), band = new("#FFF3E2", Stoff.Guss);
		var hand = Egg(0.17f, 0.16f, 0.18f).Add(Join(0.02f, Ball(0.062f).Move(-0.09f, 0.04f, 0.13f), Ball(0.066f).Move(-0.03f, 0.05f, 0.155f), Ball(0.066f).Move(0.035f, 0.05f, 0.155f), Ball(0.06f).Move(0.095f, 0.04f, 0.13f)), 0.035f)
			.Add(Cap(V(0.12f, -0.05f, 0.04f), V(0.05f, -0.06f, 0.15f), 0.06f, 0.055f), 0.02f).Paint(gummi);
		var binde = Tube(Curve.Of(40, t => V(Cos(t * Tau) * 0.15f, Sin(t * Tau) * 0.145f, -0.07f), true), 0.05f).Paint(band);
		return new Model(hand | binde) { Tint = "#6A41F2", Tris = 1500, Collide = Collide.None };
	}

	/// <summary>Pupille mit Glanzpunkt, liegt auf dem Augapfel auf und wandert im Spiel.</summary>
	[Model("bande_pupille")]
	static Model Pupille() => new(Egg(0.07f, 0.082f, 0.03f).Paint(h => V(h.P.X + 0.024f, h.P.Y - 0.03f).Length() < 0.024f && h.P.Z > 0 ? Blitz : Schwarz)) { Tris = 700, Cell = 0.007f, Collide = Collide.None };

	/// <summary>Kanonier: Gummiklops mit Waffelrohr auf dem Kopf, spuckt Marmelade.</summary>
	[Model("bande_kanonier")]
	static Model Kanonier()
	{
		var form = Leib("#B3124A", "#F0326E", "#FFC2D4", 6);
		form |= Augen(0.14f, 0.18f, 0.8f, 0.43f);
		form |= Brauen(0.96f, 0.5f, 14);
		// Backen voll Marmelade
		form = form.Add(Egg(0.17f, 0.15f, 0.12f).Move(0.3f, 0.55f, 0.44f).MirrorX().Paint(new Look("#FF7DA3", Stoff.Gummi)), 0.05f);
		var mund = Egg(0.07f, 0.05f, 0.08f).Move(0, 0.55f, 0.62f);
		form = form.Cut(mund, 0.02f).Dye(mund.Grow(0.01f), Schlund);
		// Rohr aus gerollter Waffel mit Schokorand
		Look waffel = new("#E8A24C", Stoff.Waffel);
		var rohr = Lathe(false, V(0.15f, 0), V(0.23f, 0), V(0.3f, 0.52f), V(0.2f, 0.52f)).Bump(p => 0.014f * Abs(Sin(p.Y * 26 + Atan2(p.Z, p.X) * 2))).Paint(waffel);
		var rand = Ring(0.25f, 0.065f).Up(0.52f).Paint(new Look("#4A2214", Stoff.Schoko));
		form |= (rohr | rand).Turn(24, 0, 0).Move(0, 1.13f, -0.06f);
		var m = new Model(form) { Tris = 6800, Cell = 0.017f, Collide = Collide.None };
		m.Points["rohr"] = Place.At(0, 1.62f, 0.18f);
		return m;
	}
}
