// Baron Blubber, der aufgeblasene Kugelfisch: Fruchtgummi unter Zuckerguss, Halbmesser 3 m. Blick = -Z.
// Der Körper wird im Spiel von shaders/becken/konfekt_baron.gdshader verformt (Aufblasen, Falten, Maul, Flossen).
// Lage und Maße von Maul und Flossen stehen auch dort und in scripts/becken/baron.gd: hier Geändertes dort nachziehen.
static class Baron
{
	const float R = 3;
	const float MaulY = -0.6f, MaulR = 0.85f, Lippe = 0.32f; // Lippenring im Netz: offen, kreisrund, in der Ebene z = -2.88

	static readonly Look Haut0 = Look.Tint(Stoff.Gummi), Schaum = new("#FFF0D8", Stoff.Baiser), Rosa = new("#FF4F8E", Stoff.Gummi),
		Lakritz = new("#1D1026", Stoff.Gummi), Gold = new("#FFC24E", Stoff.Metall), Rot = new("#E0203C", Stoff.Guss), Guss = new("#FFF6EE", Stoff.Guss);

	/// <summary>Unterkante des Zuckergusses: vorn auf Höhe der Mundwinkel, ringsum läuft er in Zungen über den Bauch.</summary>
	static float Rand(Vector3 p)
	{
		float w = Atan2(p.X, -p.Z), a = Abs(w), k = Smooth(0.45f, 0.75f, a);
		float zunge = Pow(Abs(Sin(w * 4.5f + 0.5f * Sin(w * 2))), 0.7f) * (0.42f + 0.2f * Sin(w * 3 + 1));
		return Mix(MaulY, -0.62f - 0.25f * Smooth(0.7f, 1.5f, a) + 0.2f * Smooth(1.9f, 3, a) - zunge, k);
	}

	static Look Haut(Hit h)
	{
		var p = h.P;
		if (p.Z < 0 && V(p.X, p.Y - MaulY).Length() < MaulR) return new Look("#C42A6A", Stoff.Gummi); // hinter den Lippen
		var backe = 0.6f * Smooth(1.0f, 0.15f, (V(Abs(p.X), p.Y, p.Z) - V(1.85f, -0.35f, -2.33f)).Length());
		if (p.Y < Rand(p)) return Schaum.Mix("#FFC9A8", 0.45f * Smooth(-1.6f, -2.9f, p.Y)).Mix("#FF9DB4", backe);
		return Haut0.Mix("#FFA878", 0.7f * Smooth(0.7f, 2.8f, p.Y)).Mix("#FFEBC8", 0.4f * Smooth(0.6f, -0.6f, p.Y)).Mix("#FF9C9C", backe);
	}

	/// <summary>Fächerflosse in der XY-Ebene: Wurzel im Ursprung, zeigt nach +X.</summary>
	static Form Faecher(float lang, float weit, int lappen, float wurzel, float dick)
	{
		var pts = new List<Vector2> { V(-0.45f, -wurzel * 0.8f), V(0.05f, -wurzel) };
		int n = lappen * 4;
		for (int i = 0; i <= n; i++)
		{
			float a = Mix(-weit, weit, (float)i / n), r = lang * (0.9f + 0.1f * Cos(a / weit * 1.2f)) * (1 - 0.13f * Pow(Abs(Cos(Pi * lappen * i / n)), 3));
			pts.Add(V(Cos(a), Sin(a)) * r);
		}
		pts.Add(V(0.05f, wurzel)); pts.Add(V(-0.45f, wurzel * 0.8f));
		return Extrude(Blob(pts.ToArray()), dick, dick * 0.48f).Turn(-90, 0, 0)
			.Bump(p => { float l = V(p.X, p.Y).Length(); return -0.3f * dick * Smooth(0.35f, 0.8f, l) * Pow(Abs(Cos(Atan2(p.Y, p.X) / weit * Pi * 0.5f * lappen + (lappen % 2 == 0 ? Pi / 2 : 0))), 0.5f) + 0.1f * dick; })
			.Paint(h => Haut0.Mix("#FF7C5C", Smooth(0.1f, 0.5f, h.P.X / lang)).Mix("#FF4668", Smooth(0.5f, 0.95f, V(h.P.X, h.P.Y).Length() / lang)));
	}

	[Model("baron_koerper")]
	static Model Koerper()
	{
		var haut = Ball(R).Bump(p => 0.06f * Smooth(-0.03f, 0.05f, p.Y - Rand(p))).Paint(Haut);
		var seite = Faecher(1.45f, 0.72f, 4, 0.42f, 0.3f).Turn(0, -24, -10).Move(2.92f, -0.35f, 0.45f).MirrorX();
		var schwanz = Faecher(2.1f, 0.66f, 4, 0.5f, 0.42f).Turn(0, -90, 0).Turn(-8, 0, 0).Move(0, 0.1f, 2.95f);
		var ruecken = Faecher(1.35f, 0.75f, 3, 0.62f, 0.34f).Turn(0, -90, 0).Turn(-52, 0, 0).Move(0, 2.1f, 2.1f);
		var form = haut.Add(seite, 0.25f, 0.5f).Add(schwanz, 0.35f, 0.5f).Add(ruecken, 0.3f, 0.5f);
		// ein einziges Haar unter dem Hut
		var haar = Tube(Curve.Through(V(0, 2.9f, 0), V(0.04f, 3.3f, 0), V(0.22f, 3.62f, 0), V(0.5f, 3.6f, 0), V(0.5f, 3.36f, 0), V(0.34f, 3.4f, 0)), t => 0.085f - 0.045f * t).Paint(Lakritz);
		form = form.Add(haar, 0.05f);

		var ring = Curve.Of(72, t => V(Cos(t * Tau) * MaulR, MaulY + Sin(t * Tau) * MaulR, -2.88f), true);
		var lippen = Tube(ring, t =>
		{
			float s = Sin(t * Tau), oben = Smooth(-0.2f, 0.5f, s), mitte = Cos(t * Tau);
			return Lippe * (1 - 0.14f * oben + 0.16f * Smooth(0.3f, -0.8f, s) - 0.2f * oben * Exp(-mitte * mitte * 60) - 0.1f * Smooth(0.9f, 1, Abs(mitte)));
		}).Bump(p => { float a = Atan2(p.Y - MaulY, p.X); return -0.014f * Pow(Abs(Cos(a * 17)), 4); }).Paint(h => Rosa.Mix("#FF86B0", 0.6f * Smooth(-3.0f, -3.25f, h.P.Z)));
		var hoehle = Egg(0.74f, 0.74f, 1.25f).Move(0, MaulY, -1.95f).Add(Cyl(0.53f, 1.4f).Turn(90, 0, 0).Move(0, MaulY, -2.9f), 0.12f).Paint(h => new Look("#B3215F", Stoff.Gummi).Mix("#1C0415", Smooth(-2.85f, -2.2f, h.P.Z)));
		var zunge = Egg(0.44f, 0.24f, 0.75f).Move(0, MaulY - 0.52f, -2.25f).Bump(p => -0.06f * Smooth(0.14f, 0, Abs(p.X))).Paint(new Look("#FF5F93", Stoff.Gummi).Lit(0.8f));
		var zahn = Box(0.34f, 0.42f, 0.15f, 0.06f).Turn(8, 0, 4).Move(0.18f, MaulY + 0.46f, -2.88f).MirrorX().Paint(new Look("#FFF8E6", Stoff.Porzellan)); // Schnabelzähne
		form = form.Add(lippen, 0.12f).Cut(hoehle, 0.06f).Add(zunge, 0.06f);
		form |= zahn;

		var streusel = Sprinkles(Ball(R + 0.05f), 84, 0.4f, 11, h => h.P.Y > -0.25f && -h.P.Z < 1.35f && V(h.P.X, h.P.Z).Length() > 1.55f && Abs(h.P.X) > 0.4f && (V(Abs(h.P.X), h.P.Y, h.P.Z) - V(2.92f, -0.35f, 0.45f)).Length() > 0.95f && (h.P - V(0, 2.1f, 2.1f)).Length() > 0.95f && (h.P - V(0, 0.1f, 2.95f)).Length() > 0.95f);
		return new Model(form | streusel) { Tris = 34000, Cell = 0.055f, Error = 0.0016f, Tint = "#FFBC24", Ground = false, Thick = 4, Crease = 45, Collide = Collide.None };
	}

	/// <summary>Auge, blickt nach -Z, Halbmesser 0.95.</summary>
	[Model("baron_auge")]
	static Model Auge()
	{
		var glanz = V(-0.32f, 0.42f, -1); var glanz2 = V(0.3f, -0.26f, -1);
		return new(Ball(0.95f).Paint(h =>
		{
			float Winkel(Vector3 zu) => Atan2(Vector3.Cross(h.P, zu).Length(), Vector3.Dot(h.P, zu));
			if (Winkel(glanz) < 0.17f || Winkel(glanz2) < 0.08f) return new Look("#FFFFFF", Stoff.Licht);
			float a = Winkel(V(0, 0, -1));
			if (a < 0.33f) return new Look("#0D0716", Stoff.Porzellan);
			if (a < 0.66f) return new Look("#0B5A78", Stoff.Porzellan).Mix("#3FF0D2", Smooth(0.25f, -0.5f, h.P.Y));
			if (a < 0.73f) return new Look("#062B40", Stoff.Porzellan);
			return new Look("#FFFBF2", Stoff.Porzellan);
		})) { Tris = 1800, Ground = false, Collide = Collide.None };
	}

	/// <summary>Schweres Lid mit Wulst, dreht um X. Um Z gewendet dient es als Unterlid.</summary>
	[Model("baron_lid")]
	static Model Lid()
	{
		var schale = Ball(1.1f).Cut(Ball(0.985f)).Keep(Above(0, 3), 0.04f).Bump(p => -0.035f * Exp(-Pow(Abs(Atan2(p.Y, -p.Z) - 0.62f) / 0.07f, 2)) * Smooth(0.9f, 0.5f, Abs(p.X))).Paint(h => Haut0.Mix("#FF9468", 0.55f + 0.3f * Smooth(0.5f, 0, h.P.Y)));
		return new(schale.Add(Ring(1.055f, 0.1f).Up(0.03f).Paint(Haut0.Mix("#B4543F", 1)), 0.03f, 0.03f)) { Tris = 1000, Tint = "#FFBC24", Ground = false, Collide = Collide.None };
	}

	/// <summary>Braue des Auges bei +X, Innenseite bei -X; liegt auf einer Kugel um (0, 0, 1.25).</summary>
	[Model("baron_braue")]
	static Model Braue()
	{
		Vector3 P(float x, float y) => V(x, y, 0.42f * x * x);
		var form = Tube(Curve.Through(P(-0.78f, -0.1f), P(-0.4f, 0.06f), P(0.05f, 0.13f), P(0.5f, 0.06f), P(0.92f, -0.2f)), t => Keys(t, 0, 0.2f, 0.25f, 0.255f, 0.6f, 0.2f, 1, 0.06f), 4, 0.24f, 3.2f);
		return new(form.Paint(h => Lakritz.Mix("#4A2A66", 0.5f * Smooth(0, 0.3f, h.P.Y)))) { Tris = 800, Cell = 0.024f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Rechte Hälfte (+X) des Schnurrbarts, gedrehte Lakritzstange. Drehpunkt im Ursprung.</summary>
	[Model("baron_bart")]
	static Model Bart()
	{
		Vector3 P(float x, float y) => V(x, y, 0.07f * x * x);
		var form = Tube(Curve.Through(P(-0.02f, 0.03f), P(0.35f, -0.08f), P(0.88f, -0.26f), P(1.45f, -0.24f), P(1.95f, 0.04f), P(2.14f, 0.45f), P(1.94f, 0.78f), P(1.62f, 0.74f), P(1.55f, 0.47f), P(1.74f, 0.38f)),
			t => Keys(t, 0, 0.13f, 0.12f, 0.24f, 0.3f, 0.25f, 0.55f, 0.17f, 0.8f, 0.1f, 1, 0.065f), 4, 0.22f, 4);
		return new(form.Paint(h => Lakritz.Mix("#4A2A66", 0.5f * Smooth(-0.1f, 0.25f, h.P.Y)))) { Tris = 1700, Cell = 0.026f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Goldrand des Monokels, Achse Z, sitzt um das Auge; Öse für das Kettchen bei (1.1, -0.45).</summary>
	[Model("baron_monokel")]
	static Model Monokel()
	{
		var rand = Ring(1.12f, 0.1f).Add(Ring(1.12f, 0.055f).Up(0.11f), 0.03f).Turn(-90, 0, 0);
		var oese = Ring(0.1f, 0.04f).Turn(-90, 0, 0).Move(1.19f, -0.48f, 0);
		return new((rand | oese).Paint(Gold)) { Tris = 1300, Ground = false, Collide = Collide.None };
	}

	/// <summary>Kleines Kettenglied für das Kettchen, 0.2 m, Längsachse Y.</summary>
	[Model("baron_glied")]
	static Model Glied() => new(Tube(Curve.Of(12, t => V(Cos(t * Tau) * 0.052f, Sin(t * Tau) * 0.085f, 0), true), 0.026f).Paint(Gold)) { Tris = 90, Cell = 0.009f, Ground = false, Collide = Collide.None };

	/// <summary>Fliege: Knoten im Ursprung, Schauseite -Z.</summary>
	[Model("baron_fliege")]
	static Model Fliege()
	{
		var fluegel = Extrude(Blob(V(0, -0.12f), V(0.4f, -0.3f), V(0.78f, -0.42f), V(0.9f, -0.36f), V(0.86f, 0), V(0.9f, 0.36f), V(0.78f, 0.42f), V(0.4f, 0.3f), V(0, 0.12f)), 0.34f, 0.16f).Turn(-90, 0, 0)
			.Bump(p => -0.045f * Smooth(0.62f, 0.2f, p.X) * Pow(Abs(Cos(Atan2(p.Y, p.X + 0.1f) * 5)), 2)).Paint(h =>
			{
				var q = V(h.P.X - 0.1f, h.P.Y) * 4.4f; float reihe = Floor(q.Y + 0.5f);
				var d = V(Frac(q.X + 0.5f * Abs(reihe) + 0.5f) - 0.5f, q.Y - reihe);
				return h.P.X > 0.3f && d.Length() < 0.24f ? Guss : Rot;
			}).MirrorX(0.05f);
		return new(fluegel | Egg(0.19f, 0.23f, 0.26f).Paint(Rot.Lit(0.85f))) { Tris = 1900, Cell = 0.02f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Fünfzackiger Stern mit geraden Kanten: unter 0 innen.</summary>
	static float Stern(Vector2 p, float aussen, float innen)
	{
		float a = Abs(Frac(Atan2(p.X, p.Y) / Tau * 5 + 0.5f) - 0.5f) * Tau / 5, r = p.Length();
		Vector2 A = V(aussen, 0), B = V(Cos(Pi / 5), Sin(Pi / 5)) * innen, q = V(Cos(a), Sin(a)) * r;
		var e = B - A;
		return ((q.X - A.X) * -e.Y + (q.Y - A.Y) * e.X) / e.Length() * -1;
	}

	/// <summary>Zylinder aus Schokolade, unten offen: Krempe bei y = 0, Oberseite bei y = 2.2 (Punkt "oben"), dort eine Zielscheibe aus Zuckerguss.</summary>
	[Model("baron_hut")]
	static Model Hut()
	{
		var rohr = Lathe(true, V(0, 0), V(0, 0), V(1.04f, 0), V(1.04f, 0), V(0.98f, 0.7f), V(1.05f, 1.5f), V(1.22f, 2.1f), V(1.22f, 2.1f), V(0, 2.1f), V(0, 2.1f)).Grow(0.06f);
		var schoko = Farbe.Schoko.Mix("#8A4524", 0.35f);
		var krempe = Lathe(false, V(0, -0.06f), V(1.68f, -0.06f), V(1.68f, 0.06f), V(0, 0.06f)).Grow(0.07f).Add(Ring(1.74f, 0.13f), 0.06f).Warp(p => V(p.X, p.Y - 0.13f * p.X * p.X + 0.05f * p.Z * p.Z, p.Z), 0.5f);
		var form = rohr.Add(krempe, 0.12f).Paint(schoko);
		form = form.Add(Lathe(true, V(0, 0.1f), V(0, 0.1f), V(1.13f, 0.1f), V(1.13f, 0.1f), V(1.09f, 0.35f), V(1.1f, 0.66f), V(1.1f, 0.66f), V(0, 0.66f)).Grow(0.03f).Paint(h => Rot.Lit(1 - 0.1f * Abs(Sin(h.P.Y * 28)))), 0.01f);
		form |= Extrude(Rect(0.62f, 0.52f, 0.08f), 0.14f, 0.05f).Cut(Extrude(Rect(0.36f, 0.26f, 0.04f), 1)).Turn(-90, 0, 0).Move(0, 0.38f, -1.13f).Paint(Gold);
		// Oberseite: Wulst außen, darin die Zielscheibe
		form = form.Add(Ring(1.16f, 0.12f).Up(2.13f).Paint(schoko.Lit(1.15f)), 0.04f);
		var scheibe = Cyl(1.06f, 0.16f, 0.06f).Up(2.12f).Paint(h =>
		{
			var q = V(h.P.X, -h.P.Z);
			return q.Length() > 0.88f ? Guss : Stern(q, 0.78f, 0.36f) < 0 ? Guss.Mix("#FFE9A8", 0.5f) : Rot;
		});
		form = (form | scheibe).Cut(Lathe(false, V(0, -1), V(0.86f, -1), V(0.8f, 1.5f), V(0, 1.6f)).Paint(schoko.Lit(0.5f)), 0.05f);
		var m = new Model(form) { Tris = 5200, Cell = 0.032f, Ground = false, Collide = Collide.Hull };
		m.Points["oben"] = Place.At(0, 2.2f, 0);
		return m;
	}

	static Form Kegel() => Lathe(true, V(0, -0.12f), V(0, -0.12f), V(0.36f, -0.12f), V(0.36f, -0.12f), V(0.32f, 0.12f), V(0.18f, 0.55f), V(0.045f, 1.12f), V(0, 1.2f), V(0, 1.2f));
	static Look Spitze(Hit h) => Guss.Mix("#FF8468", 0.95f * Smooth(0.5f, 1.05f, h.P.Y)).Mix("#FFD9B8", 0.5f * Smooth(0.2f, -0.05f, h.P.Y));

	/// <summary>Stachel als Geschoss: Fuß bei y = 0, Spitze bei y = 1.2, mit Zuckerrille.</summary>
	[Model("baron_stachel")]
	static Model Stachel()
	{
		var form = Kegel().Bump(p => 0.028f * Sin(Atan2(p.Z, p.X) * 2 + p.Y * 15) * Smooth(1.1f, 0.7f, p.Y) * Smooth(-0.1f, 0.05f, p.Y)).Paint(Spitze);
		return new(form) { Tris = 900, Cell = 0.018f, Ground = false, Collide = Collide.Hull };
	}

	/// <summary>Derselbe Stachel schlicht, für die vielen auf der Haut.</summary>
	[Model("baron_dorn")]
	static Model Dorn() => new(Kegel().Paint(Spitze)) { Tris = 150, Cell = 0.024f, Error = 0.002f, Ground = false, Collide = Collide.None };

	/// <summary>Abflussstöpsel: Goldplatte liegt auf y = 0 auf, Gummi steckt darunter, obendrauf der Ring (Punkt "ring").</summary>
	[Model("baron_stoepsel")]
	static Model Stoepsel()
	{
		var gummi = new Look("#B3202E", Stoff.Gummi);
		var platte = Lathe(false, V(0, 0), V(2.85f, 0), V(3.0f, 0.14f), V(2.9f, 0.34f), V(2.35f, 0.42f), V(2.25f, 0.56f), V(1.2f, 0.66f), V(0, 0.68f)).Grow(0.05f);
		var perlen = Ball(0.11f).Move(2.62f, 0.45f, 0).Around(28);
		var kerben = Each(8, i => Cap(V(1.35f, 0.72f, 0), V(1.95f, 0.66f, 0), 0.07f, 0.1f).Turn(0, i * 45, 0));
		var knauf = Lathe(true, V(0, 0.6f), V(0, 0.6f), V(0.62f, 0.6f), V(0.62f, 0.6f), V(0.4f, 0.85f), V(0.36f, 1.0f), V(0.3f, 1.15f), V(0, 1.2f)).Grow(0.03f);
		var ring = Ring(0.72f, 0.15f).Turn(90, 0, 0).Move(0, 1.72f, 0);
		var gold = platte.Add(perlen, 0.04f).Add(kerben, 0.05f).Add(knauf, 0.12f).Add(ring, 0.05f).Paint(Gold);
		var unten = Lathe(true, V(0, -1.3f), V(0, -1.3f), V(1.95f, -1.3f), V(1.95f, -1.3f), V(2.1f, -1.0f), V(2.4f, -0.3f), V(2.55f, 0), V(2.55f, 0), V(0, 0.02f)).Bump(p => 0.07f * Sin(p.Y * 11)).Paint(h => gummi.Mix("#5E0C1C", Smooth(-0.3f, -1.3f, h.P.Y)));
		var m = new Model(unten | gold) { Tris = 9000, Cell = 0.055f, Ground = false, Walk = 900 };
		m.Points["ring"] = Place.At(0, 2.44f, 0);
		return m;
	}

	/// <summary>Kettenglied zum Stöpsel, 0.9 m lang, Längsachse Y, flach in der XY-Ebene. Das nächste sitzt 0.43 m weiter und ist um 90° gedreht.</summary>
	[Model("baron_kette")]
	static Model Kette()
	{
		var bahn = Curve.Of(48, t => { float a = t * Tau; return V(Cos(a) * 0.19f, Sin(a) * 0.19f + 0.14f * Clamp(Sin(a) * 5, -1, 1), 0); }, true);
		return new(Tube(bahn, 0.115f).Paint(Gold)) { Tris = 700, Cell = 0.022f, Ground = false, Walk = 120 };
	}
}
