// Abschnitte 5 bis 10: Einrichtung der versunkenen Konditorei, Publikum, Schmuck der Tortenwände, Wasserkrone und Floß.
// Was an der Wand steht oder hängt, hat seine Rückseite bei z = 0 und schaut nach +Z.
static class Stadt
{
	static readonly Look Kupfer = new("#F08A50", Stoff.Metall), Lebkuchen = new("#A8602C", Stoff.Keks), Guss = new("#FFF6EC", Stoff.Guss), Rosa = new("#FF8FB0", Stoff.Guss);

	static Form Vorn(float groesse = 50) => Fn(p => -p.Z, V(-groesse, -groesse, 0), V(groesse, groesse, groesse));

	// --- Publikum ---

	/// <summary>Sitzendes Gummibärchen, schaut nach +Z, 1,5 m hoch, einfärbbar.</summary>
	[Model("stadt_baer")]
	static Model Baer()
	{
		var bauch = Egg(0.43f, 0.47f, 0.38f).Move(0, 0.47f, 0);
		var kopf = Egg(0.37f, 0.33f, 0.33f).Move(0, 1.08f, 0.03f);
		var schnauze = Egg(0.17f, 0.125f, 0.14f).Move(0, 1.0f, 0.32f);
		var ohren = Ball(0.135f).Stretch(1, 1, 0.75f).Move(0.27f, 1.36f, 0).MirrorX().Cut(Ball(0.075f).Move(0.27f, 1.375f, 0.115f).MirrorX(), 0.03f);
		var arme = Cap(V(0.36f, 0.78f, 0.05f), V(0.3f, 0.6f, 0.36f), 0.14f, 0.125f).MirrorX();
		var beine = Cap(V(0.24f, 0.17f, 0.12f), V(0.31f, 0.17f, 0.42f), 0.17f, 0.16f).MirrorX();
		var form = bauch.Add(kopf, 0.1f).Add(schnauze, 0.05f).Add(ohren, 0.04f).Add(arme, 0.045f).Add(beine, 0.05f)
			.Paint(h => Look.Tint(Stoff.Gummi, 0.86f + 0.14f * Smooth(0.1f, 1.2f, h.P.Y)).Mix("#FFFFFF", 0.22f * Smooth(0.3f, 0.05f, V(h.P.X, (h.P.Y - 0.45f) * 0.8f).Length()) * Smooth(0.2f, 0.35f, h.P.Z)));
		var dunkel = new Look("#2A0F1C", Stoff.Schoko);
		var gesicht = Ball(0.05f).Move(0.14f, 1.14f, 0.325f).MirrorX().Paint(dunkel) | Egg(0.055f, 0.04f, 0.035f).Move(0, 1.045f, 0.445f).Paint(dunkel);
		return new Model((form | gesicht).Keep(Above(0, 5), 0.02f)) { Tris = 1500, Cell = 0.022f, Tint = "#FF4050", Thick = 0.9f, Collide = Collide.None };
	}

	// --- Schmuck für Tortenwände: flach, damit nichts in den Weg ragt ---

	/// <summary>Halbe Erdbeere, Schnittfläche nach +Z, 1 m hoch.</summary>
	[Model("stadt_erdbeere")]
	static Model Erdbeere()
	{
		var umriss = Blob(V(0, -0.5f), V(0.2f, -0.32f), V(0.38f, 0.02f), V(0.4f, 0.27f), V(0.24f, 0.42f), V(0, 0.38f), V(-0.24f, 0.42f), V(-0.4f, 0.27f), V(-0.38f, 0.02f), V(-0.2f, -0.32f));
		var form = Extrude(umriss, 0.34f, 0.08f).Turn(-90, 0, 0).Paint(h =>
		{
			float d = umriss.D(V(h.P.X, h.P.Y)), kern = Smooth(-0.1f, -0.2f, d);
			float strahl = 0.5f + 0.5f * Sin(Atan2(h.P.X, h.P.Y + 0.1f) * 13);
			return new Look("#F0243C", Stoff.Gummi).Mix("#FF7A72", kern * 0.8f).Mix("#FFE6D8", Smooth(-0.16f, -0.3f, d) * (0.5f + 0.4f * strahl));
		});
		var samen = Each(16, i => { float a = i * Tau / 16, r = 1; var p = V(Sin(a), Cos(a)); while (r > 0 && umriss.D(p * r) > -0.055f) r -= 0.005f; return Egg(0.018f, 0.03f, 0.02f).Move(p.X * r, p.Y * r, 0.165f); }).Paint(new Look("#FFD36B", Stoff.Keks));
		var blatt = Each(3, i => Egg(0.08f, 0.2f, 0.05f).Move(0, 0.12f, 0).Turn(0, 0, (i - 1) * -58).Move(0, 0.4f, 0.08f), 0.02f).Paint(new Look("#6CC24A", Stoff.Gummi));
		return new Model((form | samen | blatt).Keep(Fn(p => -0.05f - p.Z, V(-2, -2, -0.05f), V(2, 2, 2)))) { Tris = 1400, Cell = 0.016f, Ground = false, Collide = Collide.None, Thick = 0.8f };
	}

	/// <summary>Runder Butterkeks mit Zackenrand, Durchmesser 2 m, liegt auf y = 0. Auch als Trittplatte im Sand.</summary>
	[Model("stadt_keks")]
	static Model Keks()
	{
		var rund = Extrude(Radial(a => 0.95f + 0.05f * Cos(a * 22), 220), 0.24f, 0.07f).Up(0.12f);
		var form = rund.Bump(p =>
		{
			if (p.Y < 0.1f) return 0;
			float r = V(p.X, p.Z).Length(), a = Atan2(p.Z, p.X);
			float ring = -0.035f * Smooth(0.035f, 0, Abs(r - 0.76f));
			float stern = -0.03f * Smooth(0.03f, 0, Abs(r - 0.42f - 0.1f * Cos(a * 6)));
			return ring + stern + 0.012f * Fbm(p * 4);
		}).Cut(Each(12, i => Cyl(0.035f, 0.4f).Move(Cos(i * Tau / 12) * 0.62f, 0.24f, Sin(i * Tau / 12) * 0.62f)), 0.02f);
		return new Model(form.Paint(h => Farbe.Keks.Mix("#FFD690", 0.5f * Smooth(0.7f, 0.2f, V(h.P.X, h.P.Z).Length())).Mix("#B4672A", 0.7f * Smooth(0.82f, 0.99f, V(h.P.X, h.P.Z).Length())))) { Tris = 1500, Cell = 0.02f, Collide = Collide.None };
	}

	/// <summary>Bruchstück Biskuittorte mit Sahneschicht, etwa 1,4 m.</summary>
	[Model("stadt_brocken")]
	static Model Brocken()
	{
		var klotz = Box(1.3f, 1.0f, 1.2f, 0.16f).Cut(Fn(p => 0.55f - (p.X * 0.6f + p.Y * 0.5f + p.Z * 0.62f), V(-2, -2, -2), V(2, 2, 2)), 0.1f).Cut(Fn(p => 0.58f - (-p.X * 0.7f + p.Y * 0.4f - p.Z * 0.59f), V(-2, -2, -2), V(2, 2, 2)), 0.1f)
			.Bump(p => 0.07f * Fbm(p * 2.6f) + 0.05f * Fbm(p * 6.5f));
		return new Model(klotz.Paint(h => Abs(h.P.Y + 0.04f * Sin(h.P.X * 4) - 0.06f) < 0.1f ? Farbe.Sahne : h.P.Y > 0.06f ? Farbe.Biskuit.Mix("#FFE3A8", 0.4f) : new Look("#F08CA0", Stoff.Biskuit))) { Tris = 900, Cell = 0.03f, Ground = false, Collide = Collide.None };
	}

	// --- Laden und Backstube ---

	/// <summary>Bonbonglas mit Deckel, 1,5 m hoch; die Bonbons sind einfärbbar.</summary>
	[Model("stadt_glas")]
	static Model Glas()
	{
		var fuell = Lathe(true, V(0, 0.06f), V(0.42f, 0.06f), V(0.5f, 0.16f), V(0.5f, 0.86f), V(0.4f, 0.94f), V(0, 0.97f));
		var bonbons = fuell.Strew(130, 0.15f, 3, (h, r) => Ball(r.F(0.085f, 0.105f)).Up(-0.03f).Paint(r.F(0, 1) < 0.55f ? Look.Tint(Stoff.Gummi, r.F(0.8f, 1)) : Farbe.Streusel(r.I(6), Stoff.Gummi)));
		var glas = Lathe(true, V(0, 0), V(0.5f, 0), V(0.57f, 0.05f), V(0.5f, 0.1f), V(0, 0.1f)).Paint(new Look("#C9F0F4", Stoff.Porzellan));
		var hals = Lathe(true, V(0, 0.9f), V(0.5f, 0.9f), V(0.52f, 0.99f), V(0.4f, 1.1f), V(0.38f, 1.16f), V(0, 1.16f)).Paint(new Look("#C9F0F4", Stoff.Porzellan));
		var deckel = Lathe(true, V(0, 1.12f), V(0.45f, 1.12f), V(0.47f, 1.18f), V(0.3f, 1.29f), V(0.1f, 1.33f), V(0.15f, 1.43f), V(0.08f, 1.51f), V(0, 1.52f)).Paint(Farbe.Messing);
		return new Model(fuell.Paint(Look.Tint(Stoff.Gummi, 0.6f)) | bonbons | glas | hals | deckel) { Tris = 3400, Cell = 0.022f, Tint = "#FF6A9A", Collide = Collide.None };
	}

	/// <summary>Brotlaib, 1,5 m lang, mit Schnitten und Mehl.</summary>
	[Model("stadt_brot")]
	static Model Brot()
	{
		var laib = Egg(0.75f, 0.42f, 0.4f).Up(0.24f).Keep(Above(0, 3), 0.08f);
		float Schnitt(Vector3 p) { float x = p.X + p.Z * 0.45f; return Smooth(0.085f, 0, Abs(x - 0.4f * MathF.Round(Clamp(x / 0.4f, -1, 1)))) * Smooth(0.3f, 0.45f, p.Y); }
		var form = laib.Bump(p => 0.02f * Fbm(p * 5) - 0.06f * Schnitt(p));
		return new Model(form.Paint(h => new Look("#C97A34", Stoff.Keks).Mix("#8A4A1E", 0.6f * Smooth(0.3f, 0.05f, h.P.Y)).Mix("#FFDFA0", Schnitt(h.P)).Mix("#FFF4DC", 0.55f * Smooth(0.05f, 0.35f, Fbm(h.P * 4)) * Smooth(0.35f, 0.6f, h.P.Y)))) { Tris = 1100, Cell = 0.02f, Collide = Collide.None };
	}

	/// <summary>Brezel, 1,4 m breit, steht aufrecht auf y = 0 und schaut nach +Z.</summary>
	[Model("stadt_brezel")]
	static Model Brezel()
	{
		var c = Curve.Through(V(0.32f, 0.12f, 0.1f), V(0.05f, 0.5f, 0.12f), V(-0.2f, 0.72f, 0.02f), V(-0.55f, 0.95f, 0), V(-0.66f, 0.6f, 0), V(-0.42f, 0.2f, 0), V(0, 0.09f, 0), V(0.42f, 0.2f, 0), V(0.66f, 0.6f, 0), V(0.55f, 0.95f, 0), V(0.2f, 0.72f, 0.02f), V(-0.05f, 0.5f, -0.02f), V(-0.32f, 0.12f, 0.1f));
		var teig = Tube(c, t => 0.085f + 0.055f * Sin(t * Pi)).Paint(h => new Look("#C0702C", Stoff.Keks).Mix("#7C3E16", 0.4f * Smooth(0.5f, 0, h.P.Y)));
		var salz = teig.Strew(46, 0.12f, 7, (h, r) => h.N.Z < 0.35f ? null : Box(0.045f, 0.045f, 0.045f, 0.008f).Turn(r.F(0, 90), r.F(0, 90), 0).Paint(new Look("#FFFBF0", Stoff.Zucker)));
		return new Model((teig | salz).Sit()) { Tris = 2600, Cell = 0.018f, Collide = Collide.None };
	}

	/// <summary>Zuckersack, oben zugebunden, 1,9 m hoch, mit einem Herz als Aufdruck.</summary>
	[Model("stadt_sack")]
	static Model Sack()
	{
		var bauch = Lathe(true, V(0, 0), V(0.7f, 0), V(0.92f, 0.22f), V(0.9f, 0.75f), V(0.68f, 1.2f), V(0.24f, 1.46f), V(0.2f, 1.54f), V(0.36f, 1.76f), V(0.46f, 1.9f), V(0.3f, 1.84f), V(0, 1.7f))
			.Stretch(1, 1, 0.86f).Bump(p => { float a = Atan2(p.Z, p.X); return 0.05f * Cos(a * 9 + p.Y) * Smooth(0.85f, 1.4f, p.Y) + 0.045f * Fbm(p * 1.7f) + 0.02f * Sin(p.Y * 9 + a * 2) * Smooth(0.6f, 0, p.Y); });
		var herz = Heart(0.3f);
		var form = bauch.Paint(h => h.P.Z > 0.3f && herz.D(V(h.P.X, h.P.Y - 0.62f)) < 0 ? new Look("#F0546E", Stoff.Baiser) : new Look("#F4DDB4", Stoff.Baiser).Mix("#C99A62", 0.45f * Smooth(0.4f, 0, h.P.Y)));
		var band = Ring(0.235f, 0.06f).Up(1.5f).Paint(Farbe.Himbeere) | Cap(V(0.05f, 1.48f, 0.24f), V(0.22f, 1.2f, 0.52f), 0.05f).Paint(Farbe.Himbeere) | Cap(V(-0.05f, 1.48f, 0.24f), V(-0.16f, 1.25f, 0.5f), 0.05f).Paint(Farbe.Himbeere);
		return new Model(form | band) { Tris = 1900, Cell = 0.03f, Collide = Collide.None };
	}

	/// <summary>Kiste aus Waffelbrettern, 2,2 m breit, voll mit Früchten.</summary>
	[Model("stadt_kiste")]
	static Model Kiste()
	{
		Form Brett(float x, float y, float z, float b, float h, float t) => Box(b, h, t, 0.04f).Move(x, y, z);
		var holz = Join(0, Each(3, i => Brett(0, 0.2f + i * 0.38f, 0.7f, 2.2f, 0.31f, 0.1f).MirrorZ()), Each(3, i => Brett(1.05f, 0.2f + i * 0.38f, 0, 0.1f, 0.31f, 1.4f).MirrorX()),
			Brett(0.92f, 0.62f, 0.62f, 0.16f, 1.24f, 0.16f).MirrorX().MirrorZ(), Brett(0, 0.1f, 0, 2.1f, 0.12f, 1.4f)).Paint(h => Farbe.Waffel.Mix(Farbe.WaffelDunkel, 0.35f + 0.35f * Noise(h.P * V(1.2f, 9, 1.2f))));
		var naegel = Each(3, i => Ball(0.05f).Move(0.92f, 0.2f + i * 0.38f, 0.75f)).MirrorX().Paint(Farbe.Messing);
		var frucht = Each(24, i =>
		{
			float x = -0.8f + (i % 6) * 0.32f + 0.06f * Hash(i, 1), z = -0.42f + (i / 6) * 0.28f, y = 1.04f + 0.2f * Hash(i, 2) + 0.14f * (1 - Abs(x)) ;
			return Ball(0.19f + 0.03f * Hash(i, 3)).Move(x, y, z).Paint(new[] { Farbe.Himbeere, Farbe.Mango, Farbe.Apfel, Farbe.Zitrone, Farbe.Flieder }[(int)(Hash(i, 4) * 4.99f)]);
		});
		return new Model(holz | naegel | frucht | Box(2.0f, 0.4f, 1.3f).Move(0, 0.85f, 0).Paint(new Look("#7A3A20", Stoff.Schoko))) { Tris = 4400, Cell = 0.026f, Collide = Collide.None };
	}

	/// <summary>Kupferpfanne, hängt am Griff: Loch im Ursprung, Boden zeigt nach +Z.</summary>
	[Model("stadt_pfanne")]
	static Model Pfanne()
	{
		var schale = Lathe(true, V(0, 0.22f), V(0.52f, 0.22f), V(0.62f, 0.12f), V(0.68f, -0.02f), V(0.62f, 0.0f), V(0.5f, 0.12f), V(0, 0.14f)).Turn(90, 0, 0).Move(0, -1.65f, 0.1f).Paint(h => Kupfer.Mix("#FFD0A0", 0.4f * Smooth(0.55f, 0.1f, V(h.P.X, h.P.Y + 1.65f).Length())));
		var griff = Tube(Curve.Through(V(0, -1.05f, 0.12f), V(0, -0.6f, 0.09f), V(0, -0.16f, 0.08f)), t => 0.085f - 0.015f * Sin(t * Pi)).Add(Ring(0.11f, 0.045f).Turn(90, 0, 0).Move(0, 0, 0.08f), 0.05f).Paint(new Look("#5A2C18", Stoff.Schoko));
		return new Model(schale.Add(griff, 0.03f)) { Tris = 900, Cell = 0.022f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Teigrolle, 2,2 m lang entlang X, liegt auf y = 0.</summary>
	[Model("stadt_rolle")]
	static Model Rolle()
	{
		var walze = Cyl(0.26f, 1.4f, 0.06f).Turn(0, 0, 90).Bump(p => 0.008f * Sin(p.X * 30)).Paint(h => Farbe.Waffel.In(Stoff.Keks).Mix("#FFE0A8", 0.4f));
		var griffe = Lathe(true, V(0, 0.7f), V(0.1f, 0.7f), V(0.075f, 0.8f), V(0.12f, 0.94f), V(0.115f, 1.05f), V(0, 1.12f)).Turn(0, 0, -90).MirrorX().Paint(Farbe.Himbeere);
		return new Model((walze | griffe).Sit()) { Tris = 1500, Cell = 0.022f, Collide = Collide.None };
	}

	/// <summary>Backofen aus Lebkuchenziegeln: 5,6 m breit, 5,2 m hoch, 2,6 m tief, dahinter ein Ofenrohr bis 12 m.</summary>
	[Model("stadt_ofen")]
	static Model Ofen()
	{
		var umriss = Blob(V(-2.8f, 0), V(-2.85f, 1.4f), V(-2.7f, 2.9f), V(-1.9f, 4.4f), V(0, 5.1f), V(1.9f, 4.4f), V(2.7f, 2.9f), V(2.85f, 1.4f), V(2.8f, 0), V(0, -0.2f));
		var tor = Blob(V(-1.55f, 1.15f), V(-1.6f, 2.0f), V(-1.1f, 2.95f), V(0, 3.35f), V(1.1f, 2.95f), V(1.6f, 2.0f), V(1.55f, 1.15f), V(0, 1.1f));
		float Fuge(Vector3 p)
		{
			if (p.Z < 2.2f) { float zeile0 = p.Y / 0.62f; return Smooth(0.07f, 0.02f, Abs(zeile0 - MathF.Round(zeile0)) * 0.62f); }
			float zeile = p.Y / 0.62f, r = MathF.Floor(zeile), x = (p.X + (r % 2) * 0.55f) / 1.1f;
			return MathF.Max(Smooth(0.07f, 0.02f, Abs(zeile - MathF.Round(zeile)) * 0.62f), Smooth(0.07f, 0.02f, Abs(x - MathF.Round(x)) * 1.1f));
		}
		var mauer = Extrude(umriss, 2.6f, 0.25f).Turn(-90, 0, 0).Move(0, 0, 1.3f).Bump(p => -0.05f * Fuge(p) + 0.02f * Fbm(p * 2.5f))
			.Paint(h => { float k = Fuge(h.P), t = Hash((int)MathF.Floor(h.P.Y / 0.62f) * 31 + (int)MathF.Floor(h.P.X / 1.1f + 9), 5); return k > 0.5f ? Guss : Lebkuchen.Mix(t > 0.5f ? "#C97C3C" : "#8E4A22", 0.55f * Hash((int)(t * 999), 2)); });
		var hoehle = Extrude(tor, 1.8f, 0.05f).Turn(-90, 0, 0).Move(0, 0, 2.3f);
		var glut = Look.Tint(Stoff.Licht, 1);
		mauer = mauer.Cut(hoehle.Paint(h => new Look("#FF9A3A", Stoff.Licht).Mix("#FFE08A", Smooth(2.6f, 1.2f, h.P.Y)).Mix("#D2401E", 0.6f * Smooth(2.4f, 3.3f, h.P.Y))), 0.05f);
		var kranz = Tube(Curve.Of(40, t => { float a = Pi * (1 - t); return V(Cos(a) * 1.68f, 1.95f + Sin(a) * 1.5f, 2.62f); }), 0.24f, 7, 0.25f, 5).Paint(Farbe.Sahne);
		var bank = Box(4.4f, 0.4f, 1.0f, 0.14f).Move(0, 1.0f, 2.75f).Paint(Farbe.SchokoMilch);
		var blech = Box(2.7f, 0.1f, 1.0f, 0.04f).Move(0, 1.32f, 2.3f).Paint(Farbe.Silber);
		var brote = Each(3, i => Egg(0.42f, 0.3f, 0.36f).Move(-0.9f + i * 0.9f, 1.58f, 2.35f).Paint(new Look("#B0622A", Stoff.Keks)));
		var knoepfe = Each(4, i => Ball(0.19f).Stretch(1, 1, 0.7f).Move(-1.2f + i * 0.8f, 0.5f, 2.62f).Paint(new[] { Farbe.Himbeere, Farbe.Mango, Farbe.Minze, Farbe.Flieder }[i]));
		var guss = Extrude(umriss, 2.9f, 0.2f).Turn(-90, 0, 0).Move(0, 0, 1.35f).Grow(0.14f).Keep(Fn(p => 4.15f - 0.55f * Abs(Sin(p.X * 1.9f + (p.Z > 2 ? 0 : p.Z))) - p.Y - 0.001f, V(-4, 3, -1), V(4, 6, 4)), 0.16f).Paint(Rosa);
		var rohr = Cyl(0.55f, 8, 0.05f).Move(1.4f, 8, 1.1f).Paint(Kupfer) | Each(4, i => Ring(0.56f, 0.12f).Move(1.4f, 5.2f + i * 2.0f, 1.1f)).Paint(Farbe.Messing);
		var kirschen = Each(5, i => Ball(0.26f).Move(-1.6f + i * 0.72f, 5.05f - 0.16f * (i - 2.2f) * (i - 2.2f), 2.2f)).Paint(Farbe.Kirsche);
		return new Model((mauer | guss | kranz | bank | blech | brote | knoepfe | rohr | kirschen).Keep(Fn(p => MathF.Max(-p.Z, -p.Y), V(-5, 0, 0), V(5, 13, 5)))) { Tris = 9000, Cell = 0.055f, Collide = Collide.None };
	}

	/// <summary>Kuckucksuhr als Lebkuchenhaus, 4 m hoch, Ursprung in der Hausmitte, Luke bei y = 1,1.</summary>
	[Model("stadt_uhr")]
	static Model Uhr()
	{
		var haus = Extrude(Outline(V(-1.4f, -1.6f), V(1.4f, -1.6f), V(1.4f, 0.7f), V(0, 2.1f), V(-1.4f, 0.7f)), 1.1f, 0.08f).Turn(-90, 0, 0).Move(0, 0, 0.55f).Bump(p => 0.015f * Fbm(p * 5)).Paint(Lebkuchen)
			.Cut(Cyl(0.5f, 1.2f).Turn(90, 0, 0).Move(0, 1.1f, 1.0f).Paint(new Look("#4A1F12", Stoff.Schoko)), 0.04f);
		var dach = Join(0, new[] { 1f, -1f }.Select(s => Box(2.5f, 0.3f, 1.55f, 0.12f).Turn(0, 0, -45 * s).Move(s * 0.78f, 1.62f, 0.68f)).ToArray()).Bump(p => 0.05f * Sin(p.X * 9) * Smooth(1.2f, 1.45f, p.Z)).Paint(Rosa);
		var nasen = Each(7, i => { float x = -1.5f + i * 0.5f; return Cap(V(x, 2.2f - Abs(x) - 0.12f, 1.38f), V(x, 1.92f - Abs(x) - 0.14f * (i % 3), 1.4f), 0.13f, 0.16f); }, 0.06f).Paint(Rosa);
		var blatt = Cyl(0.92f, 0.16f, 0.06f).Turn(90, 0, 0).Move(0, -0.45f, 1.12f).Paint(Guss) | Ring(0.95f, 0.13f).Turn(90, 0, 0).Move(0, -0.45f, 1.14f).Paint(Farbe.Himbeere);
		var ziffern = Each(12, i => Ball(i % 3 == 0 ? 0.1f : 0.06f).Move(Sin(i * Tau / 12) * 0.7f, -0.45f + Cos(i * Tau / 12) * 0.7f, 1.2f)).Paint(Farbe.SchokoDunkel);
		var zeiger = Cap(V(0, -0.45f, 1.26f), V(0.3f, -0.15f, 1.26f), 0.06f, 0.035f).Paint(Farbe.SchokoDunkel) | Cap(V(0, -0.45f, 1.27f), V(-0.2f, 0.08f, 1.27f), 0.05f, 0.03f).Paint(Farbe.SchokoDunkel);
		var luke = Ring(0.52f, 0.09f).Turn(90, 0, 0).Move(0, 1.1f, 1.1f).Paint(Guss);
		var fuss = Box(3.1f, 0.24f, 1.4f, 0.1f).Move(0, -1.62f, 0.66f).Paint(Guss);
		var ketten = Each(2, i => Each(8, k => Ball(0.07f).Move(-0.5f + i, -1.8f - k * 0.15f, 0.6f)) | Egg(0.17f, 0.3f, 0.17f).Move(-0.5f + i, -3.1f, 0.6f)).Paint(Farbe.Messing);
		return new Model((haus | dach | nasen | blatt | ziffern | zeiger | luke | fuss | ketten).Keep(Vorn())) { Tris = 5000, Cell = 0.034f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Bild im Sahnerahmen, 2 m breit: ein Törtchen im Halbrelief, der Grund ist einfärbbar.</summary>
	[Model("stadt_bild")]
	static Model Bild()
	{
		var rahmen = Tube(Curve.Loop(Enumerable.Range(0, 24).Select(i => V(Cos(i * Tau / 24) * 0.9f, Sin(i * Tau / 24) * 1.1f, 0.12f)).ToArray()), 0.15f).Paint(new Look("#FFC870", Stoff.Metall));
		var grund = Cyl(1, 0.14f).Turn(90, 0, 0).Stretch(0.92f, 1.12f, 1).Move(0, 0, 0.05f).Paint(Look.Tint(Stoff.Guss, 1));
		var form = Cone(0.32f, 0.46f, 0.5f, 0.05f).Up(-0.42f).Bump(p => 0.02f * Cos(Atan2(p.Z, p.X) * 16)).Paint(Farbe.SchokoMilch) | Dollop(0.5f, 0.8f).Up(-0.18f) | Ball(0.17f).Up(0.66f).Paint(Farbe.Kirsche);
		return new Model((rahmen | grund | form.Stretch(1, 1, 0.5f).Move(0, 0, 0.1f)).Keep(Vorn())) { Tris = 3400, Cell = 0.024f, Ground = false, Tint = "#8FD8D0", Collide = Collide.None };
	}

	/// <summary>Truhe aus Schokolade mit goldenen Bändern, 2,4 m breit.</summary>
	[Model("stadt_truhe")]
	static Model Truhe()
	{
		var kasten = Box(2.4f, 1.0f, 1.4f, 0.1f).Up(0.5f);
		var deckel = Cyl(0.72f, 2.44f, 0.08f).Turn(0, 0, 90).Stretch(1, 0.8f, 1).Up(1.02f).Keep(Above(1.0f, 4), 0.03f);
		var form = (kasten | deckel).Bump(p => -0.03f * Smooth(0.04f, 0, Abs(Frac(p.X / 0.4f) - 0.5f) * 0.4f)).Paint(h => Farbe.SchokoMilch.Mix("#5A2C18", 0.5f * Noise(h.P * V(3, 1, 3))));
		var baender = (kasten | deckel).Grow(0.05f).Keep(Join(0, Box(0.24f, 4, 4).Move(0.8f, 0, 0).MirrorX()), 0.03f).Paint(Farbe.Messing) | Box(2.52f, 0.14f, 1.52f, 0.05f).Up(1.0f).Paint(Farbe.Messing);
		var schloss = Box(0.42f, 0.5f, 0.14f, 0.07f).Move(0, 0.95f, 0.78f).Paint(Farbe.Messing) - Ball(0.08f).Move(0, 0.97f, 0.87f).Paint(Farbe.SchokoDunkel);
		return new Model((form | baender | schloss).Keep(Above(0, 4))) { Tris = 1900, Cell = 0.03f, Collide = Collide.None };
	}

	/// <summary>Zahnrad aus Keks mit Gussrand, Halbmesser 1 über alles, Achse Z, 0,3 dick.</summary>
	[Model("stadt_zahnrad")]
	static Model Zahnrad()
	{
		var umriss = Radial(a => 0.84f + 0.13f * Smooth(-0.25f, 0.35f, Cos(a * 12)), 360);
		var form = Extrude(umriss, 0.26f, 0.05f).Turn(90, 0, 0).Cut(Each(5, i => Cyl(0.17f, 1, 0.03f).Turn(90, 0, 0).Move(Cos(i * Tau / 5) * 0.48f, Sin(i * Tau / 5) * 0.48f, 0)), 0.04f).Bump(p => 0.008f * Fbm(p * 9)).Paint(h => Farbe.Keks.Mix("#B4672A", 0.6f * Smooth(0.75f, 0.95f, V(h.P.X, h.P.Y).Length())));
		var guss = Ring(0.72f, 0.045f).Turn(90, 0, 0).Move(0, 0, 0.13f).MirrorZ().Paint(Guss) | Cyl(0.2f, 0.42f, 0.08f).Turn(90, 0, 0).Paint(Farbe.Himbeere);
		return new Model(form | guss) { Tris = 2600, Cell = 0.018f, Ground = false, Collide = Collide.None };
	}

	// --- Walritt ---

	/// <summary>Großer Kandisfels: dicke Kristalle in drei Größen auf einer Zuckerkruste, 3 m hoch, einfärbbar.</summary>
	[Model("ritt_kandis")]
	static Model Kandis()
	{
		var rng = new Rng(17);
		Form Stein(float dick, float lang, float neig, float dreh, float weit, int seed)
		{
			var dir = V(Cos(dreh) * Sin(neig), Cos(neig), Sin(dreh) * Sin(neig));
			float ton = rng.F(0.8f, 1.05f);
			return Crystal(dick, lang + dick, seed, 6, dick * 0.06f).Aim(dir).Move(V(Cos(dreh), 0, Sin(dreh)) * weit - dir * dick * 0.6f)
				.Paint(h => Look.Tint(Stoff.Kandis, Clamp(ton * Mix(0.72f, 1.05f, Smooth(0, lang, h.P.Y)), 0, 1)).Mix("#FFFFFF", 0.35f * Smooth(lang * 0.6f, lang, h.P.Y)));
		}
		var gross = Each(5, i => Stein(0.52f - 0.05f * i, 2.7f - 0.34f * i, i == 0 ? 0.1f : 0.36f + 0.07f * i, i * 2.4f, i == 0 ? 0 : 0.55f, i + 3));
		var mittel = Each(10, i => Stein(0.25f + 0.05f * Hash(i, 1), 1.25f + 0.4f * Hash(i, 2), 0.55f + 0.25f * Hash(i, 3), i * 2.4f + 0.7f, 0.9f, i + 20));
		var klein = Each(18, i => Stein(0.13f + 0.04f * Hash(i, 4), 0.5f + 0.25f * Hash(i, 5), 0.75f + 0.35f * Hash(i, 6), i * 2.4f + 0.2f, 1.2f, i + 50));
		var sockel = Lathe(true, V(0, -0.1f), V(1.55f, -0.1f), V(1.45f, 0.12f), V(0.9f, 0.34f), V(0, 0.42f)).Bump(p => 0.14f * Fbm(p * 1.4f) + 0.03f * Fbm(p * 7)).Paint(h => Look.Tint(Stoff.Zucker, 0.9f).Mix("#FFFFFF", 0.65f));
		return new Model((gross | mittel | klein).Add(sockel, 0.05f).Keep(Above(0, 9))) { Tris = 4600, Cell = 0.036f, Crease = 24, Tint = "#FFB04A", Thick = 1.6f, Collide = Collide.None };
	}

	// --- Der eingefrorene Sprung ---

	static readonly Look Karamell = new("#FFA14D", Stoff.Karamell);

	/// <summary>Riesentropfen, oben bei y = 0 flach begehbar, Halbmesser 1.</summary>
	[Model("sprung_tropfen")]
	static Model Tropfen() => new(Lathe(true, V(0, 0), V(0.7f, 0), V(0.94f, -0.09f), V(1.04f, -0.36f), V(0.96f, -0.72f), V(0.7f, -1.0f), V(0.35f, -1.16f), V(0, -1.2f)).Paint(Karamell)) { Tris = 700, Cell = 0.03f, Ground = false, Collide = Collide.None };

	/// <summary>Wasserkrone; Ursprung auf dem Meer. Die Tritte müssen zu STAIR in a09_sprung.gd passen: Winkel, Abstand, Höhe über dem Meer.</summary>
	[Model("sprung_krone")]
	static Model Krone()
	{
		(float a, float r, float h)[] tritte = { (172, 10.0f, 1.6f), (148, 10.0f, 2.9f), (125, 9.6f, 4.2f), (101, 9.2f, 5.5f), (77, 8.6f, 6.8f), (51, 7.8f, 8.1f), (24, 6.8f, 9.4f), (-8, 5.2f, 10.6f) };
		float Hoch(float a) => 1.75f + 0.55f * Sin(a * 11) + 0.35f * Sin(a * 5 + 1);
		// Schale: dünn auslaufende Wand, oben ein runder Wulst wie bei einem echten Tropfenaufschlag
		var schale = Fn(p =>
		{
			float r = V(p.X, p.Z).Length(), a = Atan2(p.Z, p.X), v = Clamp((p.Y + 0.8f) / 3, 0, 1), top = Hoch(a);
			float wand = Abs(r - (7.0f + 2.3f * v * v)) - Mix(0.62f, 0.26f, v);
			float d = SMax(wand, p.Y - top, 0.3f);
			float vt = Clamp((top + 0.8f) / 3, 0, 1);
			return SMin(d, V(r - (7.0f + 2.3f * vt * vt), p.Y - top).Length() - 0.36f, 0.25f) * 0.7f;
		}, V(-11.5f, -1, -11.5f), V(11.5f, 4, 11.5f));
		Form Finger(float grad, float weit, float hoch, float unten, float oben)
		{
			float a = Rad(grad);
			Vector3 P(float v) { float rr = Mix(8.0f, weit, Smooth(0, 0.85f, v)); return V(Cos(a) * rr, Mix(-0.4f, hoch, v), Sin(a) * rr); }
			return Tube(Curve.Of(16, P), t => Mix(unten, oben, Smooth(0, 0.7f, t)));
		}
		var stufen = Each(tritte.Length, i =>
		{
			var (g, r, h) = tritte[i];
			var teller = Lathe(true, V(0, 0), V(1.2f, 0), V(1.55f, -0.1f), V(1.72f, -0.42f), V(1.6f, -0.84f), V(1.15f, -1.2f), V(0.62f, -1.5f), V(0, -1.62f));
			return Finger(g, r, h - 1.3f, 1.5f, 0.56f).Add(teller.Move(Cos(Rad(g)) * r, h, Sin(Rad(g)) * r), 0.45f);
		});
		var zier = Each(11, i =>
		{
			float g = -30 - i * 13.6f, weit = 10.1f + 0.9f * Sin(i * 2.4f), h = 2.7f + 1.5f * Abs(Sin(i * 1.7f)), k = 0.42f + 0.2f * Hash(i, 1);
			var kopf = V(Cos(Rad(g)) * weit, h, Sin(Rad(g)) * weit);
			var form = Finger(g, weit, h - k, 0.8f, 0.24f).Add(Ball(k).Move(kopf), 0.3f);
			return i % 3 == 1 ? form | Ball(k * 0.6f).Move(kopf * 1.05f + V(0, k * 2.4f, 0)) : form;
		});
		return new Model(schale.Add(stufen, 0.9f).Add(zier, 0.6f).Keep(Above(-0.7f, 30)).Paint(h => Karamell.Mix("#FFD08A", 0.5f * Smooth(1, 9, h.P.Y)))) { Tris = 15000, Cell = 0.13f, Ground = false, Collide = Collide.None, Thick = 1.6f };
	}

	/// <summary>Floß: dicke Waffel 11,4 m im Quadrat mit echten Mulden, Oberkante y = 0, am Rand läuft Zuckerguss herab.</summary>
	[Model("sprung_floss")]
	static Model Floss()
	{
		const float feld = 1.25f;
		var platte = Box(11.3f, 1.3f, 11.3f, 0.4f).Up(-0.65f);
		var mulde = Fn(p =>
		{
			float x = Abs(p.X / feld - MathF.Round(p.X / feld)) * feld, z = Abs(p.Z / feld - MathF.Round(p.Z / feld)) * feld, m = MathF.Max(x, z);
			return MathF.Max(MathF.Max((m - 0.42f - (p.Y + 0.16f) * 0.5f) * 0.85f, -0.16f - p.Y), MathF.Max(Abs(p.X), Abs(p.Z)) - 4.9f);
		}, V(-5, -0.2f, -5), V(5, 0.6f, 5));
		var waffel = platte.Cut(mulde, 0.06f).Bump(p => 0.012f * Fbm(p * 3)).Paint(h => Farbe.Waffel.In(Stoff.Keks).Mix("#FFD28A", 0.55f * Smooth(-0.1f, 0, h.P.Y)).Mix("#B8641E", 0.55f * Smooth(-0.06f, -0.16f, h.P.Y) + 0.3f * Fbm(h.P * 0.8f)));
		// Zuckerguss läuft an den Seiten herab
		var guss = Box(11.75f, 1.0f, 11.75f, 0.45f).Up(-0.42f).Cut(Box(9.9f, 3, 9.9f, 0.3f), 0.1f).Cut(Fn(p =>
		{
			float s = Abs(p.X) > Abs(p.Z) ? p.Z : p.X;
			return p.Y + 0.42f + 0.32f * Sin(s * 2.6f) + 0.14f * Sin(s * 5.9f + 1);
		}, V(-7, -3, -7), V(7, 0.4f, 7)), 0.12f).Keep(Below(-0.005f), 0.05f).Paint(new Look("#FF7F9C", Stoff.Guss));
		return new Model(waffel | guss) { Tris = 16000, Cell = 0.055f, Ground = false, Collide = Collide.None, Thick = 1.2f };
	}

	/// <summary>Möwe aus Schaumzucker, Schnabel nach -Z, 2,4 m lang. Die Flügel sitzen einzeln bei (±0,3 / 0,15 / 0).</summary>
	[Model("ritt_moewe")]
	static Model Moewe()
	{
		var rumpf = Egg(0.52f, 0.47f, 0.92f).Add(Tube(Curve.Through(V(0, 0.1f, -0.45f), V(0, 0.32f, -0.72f), V(0, 0.45f, -0.88f)), t => Mix(0.4f, 0.33f, t)), 0.2f).Add(Egg(0.4f, 0.38f, 0.41f).Move(0, 0.47f, -0.92f), 0.12f);
		var schwanz = Each(3, i => Egg(0.17f, 0.06f, 0.42f).Move(0, 0, 0.4f).Turn(-8, (i - 1) * 24, 0).Move(0, 0.05f, 0.72f));
		var form = rumpf.Add(schwanz, 0.12f).Paint(h => new Look("#FFF8F2", Stoff.Baiser).Mix("#A98BD6", 0.8f * Smooth(0.95f, 1.3f, h.P.Z)).Mix("#FFB9CC", 0.6f * Smooth(0.17f, 0.08f, V(Abs(h.P.X) - 0.33f, h.P.Y - 0.38f, h.P.Z + 1.1f).Length())));
		var schnabel = Egg(0.12f, 0.085f, 0.27f).Move(0, 0.43f, -1.33f).Paint(h => new Look("#FF9A2E", Stoff.Guss).Mix("#E8552B", Smooth(-1.48f, -1.56f, h.P.Z)));
		var augen = Egg(0.062f, 0.085f, 0.05f).Move(0.19f, 0.57f, -1.25f).MirrorX().Paint(new Look("#2A0F1C", Stoff.Guss)) | Ball(0.024f).Move(0.2f, 0.605f, -1.292f).MirrorX().Paint(new Look("#FFFFFF", Stoff.Guss));
		return new Model(form | schnabel | augen) { Tris = 1700, Cell = 0.025f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Flügel der Möwe nach +X, Wurzel im Ursprung, 2,5 m lang, hinten drei runde Schwungfedern mit lila Spitzen.</summary>
	[Model("ritt_fluegel")]
	static Model Fluegel()
	{
		var arm = Tube(Curve.Through(V(0, 0, 0), V(0.9f, 0.14f, -0.16f), V(1.7f, 0.1f, 0.02f), V(2.3f, 0, 0.32f)), t => Mix(0.2f, 0.09f, t)).Stretch(1, 0.75f, 1);
		var federn = Each(6, i => { float t = i / 5f; return Egg(0.24f, 0.055f, Mix(0.5f, 0.42f, t)).Move(0, 0, 0.32f).Turn(0, Mix(0, 62, t * t), 0).Move(0.28f + 1.72f * t, 0.05f, Mix(0.02f, 0.05f, t)); });
		return new Model(arm.Add(federn, 0.07f).Paint(h => new Look("#FFF8F2", Stoff.Baiser).Mix("#A98BD6", 0.9f * Smooth(1.75f, 2.3f, h.P.X + 0.35f * h.P.Z)))) { Tris = 1100, Cell = 0.025f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Leichtes Macaron für alles, was in Mengen vorkommt (Sitzkissen, eingebacken in Tortenwände).</summary>
	[Model("stadt_macaron")]
	static Model Macaron()
	{
		Form Schale(int salz) => Lathe(true, V(0, 0), V(0.56f, 0), V(0.6f, 0.06f), V(0.59f, 0.13f), V(0.5f, 0.22f), V(0.3f, 0.285f), V(0, 0.3f)).Paint(Look.Tint(Stoff.Sahne))
			.Add(Ring(0.57f, 0.065f).Up(0.035f).Bump(p => 0.022f * Sin(Atan2(p.Z, p.X) * 17 + salz)).Paint(Look.Tint(Stoff.Baiser, 0.92f)), 0.012f);
		var form = Schale(3).Turn(180, 0, 0).Up(-0.07f) | Cyl(0.56f, 0.2f, 0.08f).Paint(Farbe.Sahne) | Schale(1).Up(0.08f);
		return new(form.Sit()) { Tris = 1300, Cell = 0.024f, Tint = "#7FD9C0", Collide = Collide.None };
	}
}
