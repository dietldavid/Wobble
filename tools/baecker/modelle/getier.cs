// Kleine Meeresbewohner des Puddingbeckens (scripts/becken/getier.gd). Blick = -Z, Mitte wie im Spielcode.
static class Getier
{
	static readonly Look Schwarz = new("#1A0D22", Stoff.Porzellan), Weiss = new("#FFFDF6", Stoff.Porzellan), Blitz = new("#FFFFFF", Stoff.Licht),
		Backe = new("#FF7E9B", Stoff.Gummi);

	/// <summary>Knopfauge mit zwei Glanzpunkten, blickt nach -Z.</summary>
	static Form Auge(float r) => Ball(r).Paint(h =>
	{
		float W(Vector3 zu) => Atan2(Vector3.Cross(h.P, zu).Length(), Vector3.Dot(h.P, zu));
		return W(V(-0.4f, 0.55f, -1)) < 0.36f || W(V(0.45f, -0.35f, -1)) < 0.17f ? Blitz : Schwarz;
	});

	/// <summary>Großes Auge mit Weiß und bunter Iris, blickt nach -Z.</summary>
	static Form Glubsch(float r, string iris) => Ball(r).Paint(h =>
	{
		float W(Vector3 zu) => Atan2(Vector3.Cross(h.P, zu).Length(), Vector3.Dot(h.P, zu));
		if (W(V(-0.34f, 0.45f, -1)) < 0.2f || W(V(0.36f, -0.3f, -1)) < 0.1f) return Blitz;
		float a = W(V(0, 0, -1));
		return a < 0.42f ? Schwarz : a < 0.74f ? new Look(iris, Stoff.Porzellan) : Weiss;
	});

	/// <summary>Fächerflosse: Wurzel im Ursprung, zeigt nach +X, liegt in der XY-Ebene, mit Strahlen.</summary>
	static Form Flosse(float lang, float weit, int lappen, float dick)
	{
		var pts = new List<Vector2> { V(-lang * 0.25f, -lang * 0.16f) };
		int n = lappen * 6;
		for (int i = 0; i <= n; i++)
		{
			float t = (float)i / n, a = Mix(-weit, weit, t), r = lang * (0.86f + 0.14f * Abs(Sin(Pi * lappen * t)));
			pts.Add(V(Cos(a), Sin(a)) * r);
		}
		pts.Add(V(-lang * 0.25f, lang * 0.16f));
		return Extrude(Blob(pts.ToArray()), dick, dick * 0.48f).Turn(-90, 0, 0)
			.Bump(p => -0.3f * dick * Smooth(0.25f, 0.7f, V(p.X, p.Y).Length() / lang) * Pow(Abs(Cos(Atan2(p.Y, p.X) / weit * Pi * 0.5f * lappen)), 3));
	}

	// --- Marzipan-Ente: Sockel bei y = 0, Kopf vorn oben ---
	[Model("tier_ente")]
	static Model Ente()
	{
		Look gelb = new("#FFD23A", Stoff.Zucker), hell = new("#FFEFA0", Stoff.Zucker);
		Look Haut(Hit h) => gelb.Mix("#FFB01E", 0.55f * Smooth(0.35f, 0.0f, h.P.Y)).Mix("#FFF0A8", 0.4f * Smooth(1.0f, 1.8f, h.P.Y));
		// Bauch wie ein Schiffchen, hinten hoch gebogen
		var bauch = Egg(0.68f, 0.5f, 0.86f).Move(0, 0.5f, 0.05f).Warp(p => p + V(0, -0.35f * Pow(Max(p.Z - 0.1f, 0), 2), 0), 0.35f);
		var buerzel = Cone(0.26f, 0.05f, 0.5f, 0.05f).Turn(-128, 0, 0).Turn(180, 0, 0).Move(0, 0.8f, 0.86f);
		var hals = Cap(V(0, 0.75f, -0.3f), V(0, 1.2f, -0.42f), 0.36f, 0.33f);
		var kopf = Egg(0.47f, 0.45f, 0.45f).Move(0, 1.38f, -0.46f);
		var form = bauch.Add(buerzel, 0.22f).Add(hals, 0.2f).Add(kopf, 0.12f).Paint(Haut);
		// Flügel aus drei Federn
		var feder = Join(0.05f, Egg(0.13f, 0.27f, 0.46f).Move(0, 0, 0), Egg(0.12f, 0.2f, 0.36f).Move(0.01f, -0.16f, 0.16f), Egg(0.11f, 0.15f, 0.28f).Move(0.01f, -0.28f, 0.02f)).Turn(14, 0, 0);
		form = form.Add(feder.Turn(0, 8, -10).Move(0.63f, 0.68f, 0.12f).MirrorX().Paint(hell), 0.03f);
		// Schnabel aus Orangengelee, leicht geöffnet und frech
		Look orange = new("#FF7A1C", Stoff.Gummi);
		var oben = Egg(0.27f, 0.085f, 0.3f).Warp(p => p - V(0, 0.55f * p.Z * p.Z + 0.35f * p.X * p.X, 0), 0.12f).Turn(-6, 0, 0).Move(0, 1.31f, -0.93f);
		var unten = Egg(0.21f, 0.06f, 0.22f).Turn(10, 0, 0).Move(0, 1.2f, -0.86f);
		form = form.Add(oben.Paint(orange), 0.03f).Add(unten.Paint(orange.Lit(0.82f)), 0.02f);
		form |= Auge(0.1f).Turn(4, -20, 0).Move(0.2f, 1.51f, -0.82f).MirrorX();
		form = form.Add(Egg(0.1f, 0.065f, 0.03f).Turn(0, -38, 0).Move(0.35f, 1.34f, -0.79f).MirrorX().Paint(Backe), 0.02f);
		// Matrosenmütze aus Guss mit rotem Band und Tolle aus Streuseln
		Look guss = new("#FFFAF0", Stoff.Guss), rot = new("#F0305C", Stoff.Guss);
		var muetze = Lathe(true, V(0, 0), V(0.3f, 0), V(0.31f, 0.1f), V(0.43f, 0.2f), V(0.4f, 0.31f), V(0.2f, 0.36f), V(0, 0.36f)).Paint(h => h.P.Y < 0.105f ? rot : guss);
		var bommel = Ball(0.1f).Up(0.42f).Bump(p => 0.012f * Noise(p * 30)).Paint(rot);
		form |= muetze.Add(bommel, 0.02f).Turn(-9, 0, 13).Move(0.07f, 1.72f, -0.4f);
		var schleife = Join(0.02f, Ball(0.075f), Egg(0.17f, 0.11f, 0.06f).Turn(0, 0, 14).Move(0.17f, 0.03f, 0).MirrorX()).Paint(rot);
		form |= schleife.Turn(12, 0, 0).Move(0, 0.95f, -0.73f);
		return new Model(form) { Tris = 5200, Cell = 0.02f, Collide = Collide.None };
	}

	// --- Kugelfisch: Mitte im Ursprung, Halbmesser 0.55, wird im Spiel aufgeblasen ---
	[Model("tier_kugelfisch")]
	static Model Kugelfisch()
	{
		const float R = 0.55f;
		var bauch = new Look("#FFF3DC", Stoff.Gummi);
		Look Haut(Hit h)
		{
			var p = h.P;
			float w = Atan2(p.X, -p.Z), rand = -0.06f - 0.07f * Pow(Abs(Sin(w * 4)), 0.7f);
			if (p.Y < rand) return bauch.Mix("#FFD2B8", 0.5f * Smooth(-0.3f, -0.55f, p.Y));
			var t = Look.Tint(Stoff.Gummi, 1 - 0.22f * Smooth(0.1f, 0.5f, p.Y));
			float punkt = 9;
			for (int i = 0; i < 9; i++) punkt = Min(punkt, (Vector3.Normalize(p) - Vector3.Normalize(V(Sin(i * 2.4f) * 0.9f, 0.45f + 0.5f * Frac(i * 0.62f), 0.35f + Cos(i * 2.4f) * 0.55f))).Length() - 0.1f - 0.07f * Frac(i * 0.37f));
			return punkt < 0 ? Look.Tint(Stoff.Gummi, 0.62f).Own(3) : t;
		}
		var form = Ball(R).Bump(p => 0.02f * Smooth(-0.02f, 0.02f, p.Y + 0.06f + 0.07f * Pow(Abs(Sin(Atan2(p.X, -p.Z) * 4)), 0.7f))).Paint(Haut);
		// Zuckerstacheln in Reihen
		var rng = new Rng(5);
		var dorn = new List<Form>();
		for (int i = 0; i < 26; i++)
		{
			float y = 0.92f - 1.5f * i / 25, a = i * 2.4f, r = Sqrt(Max(1 - y * y, 0));
			var d = V(Cos(a) * r, y, Sin(a) * r);
			if (d.Z < -0.35f && d.Y > -0.45f && d.Y < 0.75f) continue; // das Gesicht bleibt frei
			if (d.Z > 0.85f || Abs(d.X) > 0.93f) continue; // Platz für Flossen
			dorn.Add(Cone(0.05f, 0.008f, 0.17f, 0.008f).Up(0.06f).Aim(d).Move(d * R));
		}
		form = form.Add(Join(dorn).Paint(h => new Look("#FFF6E0", Stoff.Zucker).Mix("#FF9D5C", 0.6f * Smooth(0.56f, 0.72f, h.P.Length()))), 0.015f);
		var seite = Flosse(0.34f, 0.7f, 3, 0.09f).Turn(0, -30, -8).Move(0.5f, -0.05f, 0.06f).MirrorX();
		var schwanz = Flosse(0.44f, 0.62f, 3, 0.1f).Turn(0, -90, 0).Move(0, 0.03f, 0.5f);
		var kamm = Flosse(0.3f, 0.7f, 3, 0.09f).Turn(0, -90, 0).Turn(-62, 0, 0).Move(0, 0.46f, 0.2f);
		form = form.Add(seite.Add(schwanz).Add(kamm).Paint(h => Look.Tint(Stoff.Gummi, 1).Mix("#FF5F8A", 0.75f * Smooth(0.55f, 0.95f, h.World.Length()))), 0.05f, 0.1f);
		// Gesicht: Glubschaugen, Kussmund, Bäckchen
		form |= Glubsch(0.155f, "#23B7C9").Turn(6, -17, 0).Move(0.215f, 0.17f, -0.44f).MirrorX();
		form = form.Add(Ring(0.062f, 0.034f).Turn(90, 0, 0).Stretch(1.15f, 0.95f, 1).Move(0, -0.055f, -0.545f).Paint(new Look("#FF5A86", Stoff.Gummi)), 0.015f);
		form = form.Add(Egg(0.085f, 0.055f, 0.03f).Turn(0, -40, 0).Move(0.37f, 0.0f, -0.415f).MirrorX().Paint(Backe), 0.02f);
		return new Model(form) { Tris = 4600, Cell = 0.0125f, Tint = "#FFC033", Ground = false, Collide = Collide.None };
	}

	// --- Goldkrabbe: Panzer wie eine Goldtaler-Praline, Mitte bei y = 0.35 ---
	static readonly Look Gold = new("#FFC23A", Stoff.Metall), Karamell = new("#F08A1E", Stoff.Karamell), Dunkel = new("#B4560E", Stoff.Karamell);

	[Model("tier_krabbe")]
	static Model Krabbe()
	{
		// Panzer: flach, vorn gerundet, mit geprägtem Stern und Riffelrand wie Goldfolie
		var panzer = Egg(1.02f, 0.52f, 0.78f).Move(0, 0.4f, 0).Bump(p =>
		{
			float w = Atan2(p.Z, p.X), r = V(p.X / 1.02f, p.Z / 0.78f).Length();
			float stern = r - 0.42f * (0.72f + 0.28f * Cos(w * 5 + Pi / 2));
			return 0.022f * Cos(w * 34) * Smooth(0.74f, 0.98f, r) + (p.Y > 0.4f ? 0.05f * Smooth(0.03f, -0.03f, stern) - 0.03f * Exp(-Pow((r - 0.62f) / 0.04f, 2)) : 0);
		}).Paint(h => h.P.Y > 0.3f ? Gold.Mix("#FFE58A", 0.6f * Smooth(0.6f, 0.95f, h.P.Y)) : Karamell.Mix("#FFD9A0", 0.6f * Smooth(0.2f, -0.1f, h.P.Y)));
		var rand = Tube(Curve.Of(64, t => V(Cos(t * Tau) * 1.0f, 0.31f, Sin(t * Tau) * 0.765f), true), 0.055f, 2, 0.3f, 24).Paint(Dunkel);
		var form = panzer.Add(rand, 0.03f);
		// Stielaugen
		form = form.Add(Cap(V(0.27f, 0.7f, -0.42f), V(0.32f, 1.12f, -0.5f), 0.085f, 0.065f).MirrorX().Paint(Karamell), 0.05f);
		form |= Glubsch(0.215f, "#2BC26A").Turn(2, -6, 0).Move(0.33f, 1.27f, -0.52f).MirrorX();
		// Lider: ein wenig frech
		form = form.Add(Ball(0.26f).Cut(Ball(0.222f)).Keep(Above(0.075f, 2)).Turn(-14, 0, -12).Move(0.33f, 1.27f, -0.52f).MirrorX().Paint(Karamell), 0.01f);
		// breites Grinsen mit Zähnchen
		var mund = Tube(Curve.Through(V(-0.3f, 0.36f, -0.74f), V(-0.16f, 0.27f, -0.79f), V(0, 0.24f, -0.8f), V(0.16f, 0.27f, -0.79f), V(0.3f, 0.36f, -0.74f)), t => 0.03f + 0.05f * Sin(t * Pi));
		form = form.Cut(mund, 0.02f).Dye(mund.Grow(0.02f), new Look("#5E1420", Stoff.Gummi));
		form |= Box(0.1f, 0.09f, 0.05f, 0.02f).Move(0.06f, 0.29f, -0.78f).MirrorX().Paint(Weiss);
		form = form.Add(Egg(0.1f, 0.06f, 0.03f).Turn(0, -34, 0).Move(0.48f, 0.44f, -0.67f).MirrorX().Paint(Backe), 0.02f);
		// kleine Krone aus Karamell mit Zuckerperlen
		var krone = Lathe(false, V(0.15f, 0), V(0.2f, 0), V(0.25f, 0.2f), V(0.2f, 0.2f)).Cut(Each(5, i => Prism(3, 0.12f, 0.8f).Turn(90, 0, 0).Turn(0, 0, 180).Move(0, 0.24f, 0.2f).Turn(0, i * 72 + 36, 0)), 0.01f).Paint(new Look("#FFE27A", Stoff.Metall));
		krone |= Each(5, i => Ball(0.042f).Move(0, 0.22f, 0.235f).Turn(0, i * 72, 0)).Paint(new Look("#FF3F74", Stoff.Kandis));
		form |= krone.Scale(1.15f).Turn(10, 0, -9).Move(0.02f, 0.87f, 0.14f);
		return new Model(form) { Tris = 7600, Cell = 0.02f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Rechte Schere (+X), Gelenk im Ursprung, Zange zeigt nach -Z.</summary>
	[Model("tier_krabbe_schere")]
	static Model Schere()
	{
		var arm = Cap(V(-0.2f, -0.05f, 0.18f), V(0.12f, 0.02f, -0.02f), 0.1f, 0.12f);
		var hand = Egg(0.27f, 0.23f, 0.34f).Move(0.16f, 0.08f, -0.24f);
		var gross = Tube(Curve.Through(V(0.28f, 0.1f, -0.36f), V(0.4f, 0.13f, -0.62f), V(0.3f, 0.13f, -0.86f), V(0.14f, 0.12f, -0.95f)), t => 0.17f - 0.145f * t);
		var klein = Tube(Curve.Through(V(0.02f, 0.07f, -0.4f), V(-0.06f, 0.08f, -0.6f), V(0.0f, 0.1f, -0.76f), V(0.09f, 0.11f, -0.84f)), t => 0.125f - 0.105f * t);
		var form = hand.Add(gross, 0.07f).Add(klein, 0.05f).Add(arm, 0.08f).Paint(h => Gold.Mix("#FF9A2E", 0.7f * Smooth(-0.35f, -0.8f, h.P.Z)));
		form |= Each(4, i => Ball(0.03f).Move(0.33f - 0.03f * i * i * 0.6f, 0.13f, -0.5f - 0.11f * i)).Paint(Weiss);
		return new Model(form) { Tris = 1500, Cell = 0.016f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Rechtes Bein (+X), Gelenk im Ursprung.</summary>
	[Model("tier_krabbe_bein")]
	static Model Bein()
	{
		var form = Tube(Curve.Through(V(-0.08f, 0, 0), V(0.22f, 0.12f, 0), V(0.46f, 0.06f, 0), V(0.62f, -0.22f, 0), V(0.68f, -0.44f, 0)), t => Keys(t, 0, 0.1f, 0.4f, 0.11f, 0.55f, 0.08f, 0.7f, 0.1f, 1, 0.022f));
		return new Model(form.Paint(h => Karamell.Mix("#FFD35A", Smooth(0.1f, -0.4f, h.P.Y)))) { Tris = 420, Cell = 0.02f, Ground = false, Collide = Collide.None };
	}

	// --- Brausequalle: Schirm aus Götterspeise, Rand bei y = 0, Blick zum Spieler ist egal, Gesicht nach +Z wie bisher ---
	[Model("tier_qualle")]
	static Model Qualle()
	{
		var schirm = Lathe(true, V(0, 0.2f), V(0.42f, 0.13f), V(0.72f, 0.0f), V(0.87f, 0.08f), V(0.82f, 0.34f), V(0.62f, 0.7f), V(0.32f, 0.92f), V(0, 0.98f))
			.Bump(p => { float w = Atan2(p.Z, p.X), u = Smooth(0.6f, 0.05f, p.Y); return 0.035f * Cos(w * 10) * u; })
			.Paint(h =>
			{
				float w = Atan2(h.P.Z, h.P.X), l = V(h.P.X, h.P.Z).Length();
				if (h.P.Y > 0.25f && Abs(Sin(w * 5)) < 0.16f * Smooth(0.95f, 0.4f, l) + 0.04f && h.P.Z < 0.45f) return new Look("#FFF7EA", Stoff.Gummi); // Zuckerstreifen
				return Look.Tint(Stoff.Gummi).Mix("#FF7BC4", 0.75f * Smooth(0.3f, 0.0f, h.P.Y));
			});
		var rand = Tube(Curve.Of(120, t => V(Cos(t * Tau) * (0.85f + 0.05f * Cos(t * Tau * 10)), 0.04f + 0.05f * Sin(t * Tau * 20), Sin(t * Tau) * (0.85f + 0.05f * Cos(t * Tau * 10))), true), 0.065f).Paint(new Look("#FF8FCB", Stoff.Gummi));
		var form = schirm.Add(rand, 0.05f);
		form |= Auge(0.135f).Turn(0, 180, 0).Turn(-14, 0, 0).Turn(0, 19, 0).Move(0.25f, 0.42f, 0.72f).MirrorX();
		form = form.Add(Egg(0.09f, 0.055f, 0.03f).Turn(-20, 34, 0).Move(0.44f, 0.27f, 0.72f).MirrorX().Paint(Backe), 0.02f);
		form |= Tube(Curve.Through(V(-0.09f, 0.29f, 0.83f), V(0, 0.24f, 0.855f), V(0.09f, 0.29f, 0.83f)), 0.022f).Paint(Schwarz);
		// Brauseperlen auf dem Kopf
		form |= Each(7, i => Ball(0.05f + 0.02f * Frac(i * 0.6f)).Move(0.16f * Sin(i * 2.4f) * Sqrt(i * 0.3f), 0.97f - 0.02f * i, 0.16f * Cos(i * 2.4f) * Sqrt(i * 0.3f) - 0.05f)).Paint(new Look("#FFFBE8", Stoff.Kandis));
		return new Model(form) { Tris = 5200, Cell = 0.019f, Tint = "#34DCC4", Ground = false, Thick = 1.6f, Collide = Collide.None };
	}

	/// <summary>Fangarm: gekräuseltes Gummiband, hängt vom Ursprung nach unten.</summary>
	[Model("tier_qualle_arm")]
	static Model Arm()
	{
		var form = Tube(Curve.Of(24, t => V(0.11f * Sin(t * 8.2f), -1.28f * t, 0.05f * Sin(t * 5 + 1))), t => 0.085f - 0.06f * t, 3, 0.3f, 260);
		return new Model(form.Paint(h => new Look("#FFB3DE", Stoff.Gummi).Mix("#7DF3E0", Smooth(-0.35f, -1.2f, h.P.Y)))) { Tris = 700, Cell = 0.017f, Ground = false, Collide = Collide.None };
	}
}
