// Der Gummiwal aus Schaumgummi: oben blauer Fruchtgummi, unten weißer Schaumzucker mit Furchen. Nase = -Z, 28 m lang.
// Der Körper wird im Spiel von scripts/becken/wal.gd gebogen. Kiefergelenk, Lippenlinie und Öffnung stehen auch
// dort und in shaders/becken/konfekt.gdshaderinc: hier Geändertes dort nachziehen.
static class Wal
{
	const float Gelenk = -5.4f; // z des Kiefergelenks, y = 0
	const float Offen = 16; // so weit steht das Maul im gebackenen Netz offen (Grad)

	static readonly Look Blau = new("#3480FF", Stoff.Gummi), Schaum = new("#FFF3EA", Stoff.Baiser), Rosa = new("#FF7FA6", Stoff.Gummi), Kruste = new("#FFF1F4", Stoff.Zucker);
	static readonly Vector3 Auge = V(2.72f, 1.0f, -9.2f);

	/// <summary>Höhe der Lippen bei geschlossenem Maul: vorne tief, am Winkel hoch, also ein Lächeln.</summary>
	static float Lippe(float z) { float t = Max(Gelenk - z, 0); return -(1 - Exp(-t * 0.75f)) - 0.02f * t; }

	/// <summary>Grenze zwischen Gummi und Schaum.</summary>
	static float Bauch(Vector3 p) => p.Z < Gelenk ? Lippe(p.Z) : -1.0f * Smooth(Gelenk, Gelenk + 3, p.Z) + 1.15f * Smooth(0, 11, p.Z) + 0.12f * Sin(p.Z * 1.3f) * Smooth(Gelenk, Gelenk + 3, p.Z);

	static float Furche(Vector3 p)
	{
		float a = Atan2(p.X, -p.Y - 0.2f), k = Smooth(1.25f, 1.0f, Abs(a)) * Smooth(3.5f, 0.5f, p.Z) * Smooth(-12.2f, -11.2f, p.Z) * Smooth(-0.5f, -1.0f, p.Y);
		return k * Pow(1 - Abs(Sin(a * 6.5f)), 3);
	}

	static Look Haut(Hit h)
	{
		var p = h.P;
		if (p.Y < Bauch(p)) return Schaum.Mix("#F2A9C4", 0.75f * Furche(p)).Mix("#FFD9E2", Smooth(-1.5f, -3.6f, p.Y) * 0.4f);
		var c = Cells(p * 0.62f, 0.8f);
		float k = Hash((int)(c.Id * 9999), 3);
		if (p.Y > Bauch(p) + 0.5f && p.Y < 2.4f && p.Z > -7.5f && p.Z < 9 && k > 0.45f && c.F1 < 0.1f + 0.1f * k) return new Look("#8FD0FF", Stoff.Gummi); // Sommersprossen
		return Blau.Mix("#59B4FF", Smooth(1.6f, -1.0f, p.Y) * 0.7f).Mix("#1E4FD8", Smooth(1.5f, 3.3f, p.Y) * 0.5f)
			.Mix("#FF8FB8", 0.55f * Smooth(1.15f, 0.2f, (V(Abs(p.X), p.Y, p.Z) - V(3.95f, -0.1f, -7.0f)).Length())); // rote Bäckchen
	}

	[Model("wal_koerper")]
	static Model Koerper()
	{
		var kopf = Egg(4.15f, 3.45f, 6.3f).Move(0, -0.1f, -6.2f);
		var rumpf = Egg(3.75f, 3.1f, 8).Move(0, 0.05f, 0.2f);
		var stiel = Cap(V(0, 0.2f, 4), V(0, 0.75f, 11.6f), 2.3f, 0.6f);
		var umriss = Blob(V(-0.75f, 10.4f), V(-2.2f, 11.6f), V(-4.1f, 12.7f), V(-5.6f, 14.6f), V(-5.2f, 15.2f), V(-3.2f, 14.8f), V(-1.2f, 14.5f), V(0, 13.7f), V(1.2f, 14.5f), V(3.2f, 14.8f), V(5.2f, 15.2f), V(5.6f, 14.6f), V(4.1f, 12.7f), V(2.2f, 11.6f), V(0.75f, 10.4f));
		var fluke = Extrude(umriss, 0.62f, 0.29f).Up(0.8f).Warp(p => V(p.X, p.Y - 0.028f * p.X * p.X, p.Z), 1);
		var finne = Egg(0.25f, 1.1f, 1.3f).Turn(-35, 0, 0).Move(0, 2.45f, 7.0f);
		var blick = Unit(V(0.8f, 0.06f, -0.6f)); // wie _eye_rest() in wal.gd
		var brauen = Ball(1.5f).Move(Auge - blick * 0.35f).Add(Ring(1.5f, 0.24f).Aim(blick).Move(Auge + blick * 0.28f), 0.25f).MirrorX();
		var form = kopf.Add(rumpf, 1.5f).Add(stiel, 2.2f).Add(fluke, 0.9f).Add(finne, 0.5f).Add(brauen, 0.7f)
			.Bump(p => -0.16f * Furche(p)).Paint(Haut);

		var hoehle = Egg(3.35f, 2.25f, 4.1f).Move(0, -0.7f, -7.6f).Paint(h => new Look("#D6337C", Stoff.Gummi).Mix("#3E0A2C", Smooth(-9.5f, -5, h.P.Z)));
		var unten = Fn(p => Max(p.Y - Lippe(p.Z), p.Z - Gelenk) * 0.75f, V(-6, -6, -14), V(6, 1, Gelenk + 1));
		var hohl = form.Cut(hoehle, 0.12f);
		var oberteil = hohl.Cut(unten.Paint(h => Rosa), 0.22f);
		// Barten: eine Reihe Sahnestränge innen an der Oberlippe
		var barten = Each(23, i =>
		{
			float a = Map(i, 0, 22, -1.22f, 1.22f), x = Sin(a) * 3.02f, z = -7.6f - Cos(a) * 3.75f, y = Lippe(z);
			return Cap(V(x, y + 0.9f, z), V(x * 0.98f, y - 0.05f, z + 0.05f), 0.27f, 0.17f).Paint(Farbe.Sahne);
		}, 0.04f);
		var zunge = Egg(2.1f, 0.6f, 3.0f).Move(0, -2.2f, -7.9f).Keep(kopf.Grow(-0.3f), 0.1f).Bump(p => -0.12f * Smooth(0.35f, 0, Abs(p.X))).Paint(Rosa);
		var kiefer = hohl.Keep(unten.Paint(h => Rosa), 0.22f).Add(zunge, 0.2f).Move(0, 0, -Gelenk).Turn(-Offen, 0, 0).Move(0, 0, Gelenk);
		var wal = oberteil.Add(barten, 0.08f).Add(kiefer, 0.35f, 0.2f);

		// Zuckerkruste auf dem Rücken, läuft in Zungen über die Flanken
		var kruste = form.Grow(0.15f).Bump(p => 0.07f * Fbm(p * 1.3f)).Keep(Fn(p =>
		{
			float t = (p.Z - 1.3f) / 5.2f, zunge2 = 0.5f * Sin(p.Z * 1.7f + Sin(p.Z * 0.7f) * 1.2f + (p.X > 0 ? 1.3f : 0)) + 0.14f * Sin(p.Z * 3.7f);
			return (1.95f + zunge2 + 1.5f * t * t * t * t - p.Y) * 0.6f;
		}, V(-6, 0, -7), V(6, 5, 9)), 0.32f).Paint(h => Kruste.Mix("#FFC4DA", 0.6f * Smooth(2.6f, 1.6f, h.P.Y)));
		wal = wal.Add(kruste, 0.03f);
		var korn = kruste.Strew(34, 0.8f, 5, (h, r) => h.P.Y < 1.6f || h.N.Y < 0.2f || Abs(h.P.X) < 1.5f ? null
			: Crystal(r.F(0.16f, 0.3f), r.F(0.4f, 0.8f), r.I(99)).Up(-0.12f).Paint(r.Pick(Farbe.KandisRosa, Farbe.KandisEis, Farbe.KandisWeiss)));
		wal = wal | korn;

		// Blasloch und Augenhöhlen
		var loch = V(0, 3.16f, -4.9f);
		wal = wal.Add(Ring(0.62f, 0.24f).Stretch(1, 0.8f, 1.15f).Move(loch).Paint(Blau.Mix("#8FD0FF", 0.5f)), 0.12f)
			.Cut(Cyl(0.44f, 1.6f, 0.1f).Move(loch).Paint(new Look("#123A9C", Stoff.Gummi)), 0.1f);
		wal = wal.Cut(Ball(1.52f).Move(Auge).MirrorX().Paint(new Look("#1B45B8", Stoff.Gummi)), 0.2f);

		var m = new Model(wal) { Tris = 21000, Cell = 0.115f, Walk = 2600, Ground = false, Thick = 5, Crease = 45 };
		m.Points["loch"] = Place.At(loch + V(0, 0.2f, 0));
		m.Points["auge"] = Place.At(Auge);
		return m;
	}

	/// <summary>Brustflosse: Wurzel im Ursprung, Spitze bei z = 6.4, Vorderkante bei side * X.</summary>
	static Model Flosse(float side)
	{
		Vector2 P(float x, float z) => V(x * side, z);
		var pts = new[] { P(0.75f, -0.6f), P(1.15f, 1.2f), P(1.15f, 3.0f), P(0.6f, 5.0f), P(-0.35f, 6.4f), P(-0.95f, 6.3f), P(-1.15f, 5.0f), P(-1.0f, 3.2f), P(-0.85f, 1.2f), P(-0.7f, -0.6f) };
		if (side < 0) Array.Reverse(pts);
		var form = Extrude(Blob(pts), 0.66f, 0.31f).Bump(p => 0.05f * Sin(p.X * 4.2f) * Smooth(1.5f, 4.5f, p.Z))
			.Paint(h => h.P.Y < -0.06f ? Schaum : Blau.Mix("#59B4FF", Smooth(1, 6, h.P.Z) * 0.8f));
		return new(form) { Tris = 1500, Ground = false, Walk = 300 };
	}

	[Model("wal_flosse_rechts")] static Model Rechts() => Flosse(1);
	[Model("wal_flosse_links")] static Model Links() => Flosse(-1);

	/// <summary>Auge, blickt nach -Z.</summary>
	[Model("wal_auge")]
	static Model Augapfel()
	{
		var glanz = V(-0.3f, 0.42f, -1); var glanz2 = V(0.3f, -0.26f, -1);
		return new(Ball(1.33f).Paint(h =>
		{
			float Winkel(Vector3 zu) => Atan2(Vector3.Cross(h.P, zu).Length(), Vector3.Dot(h.P, zu));
			if (Winkel(glanz) < 0.19f || Winkel(glanz2) < 0.085f) return new Look("#FFFFFF", Stoff.Licht);
			float a = Winkel(V(0, 0, -1));
			if (a < 0.46f) return new Look("#0D0716", Stoff.Porzellan);
			if (a < 0.8f) return new Look("#8A3E14", Stoff.Porzellan).Mix("#FFB03A", Smooth(0.35f, -0.65f, h.P.Y));
			if (a < 0.86f) return new Look("#3A1608", Stoff.Porzellan);
			return new Look("#FFFBF4", Stoff.Porzellan);
		})) { Tris = 1700, Ground = false, Collide = Collide.None };
	}

	/// <summary>Lid: obere Halbschale mit Wimpernrand, dreht um X. Um Z gewendet dient es als Unterlid.</summary>
	[Model("wal_lid")]
	static Model Lid()
	{
		var schale = Ball(1.46f).Cut(Ball(1.365f)).Keep(Above(0, 3), 0.03f).Paint(Blau.Mix("#59B4FF", 0.35f));
		return new(schale.Add(Ring(1.43f, 0.09f).Up(0.02f).Paint(Blau.Mix("#1E3FB0", 0.7f)), 0.02f)) { Tris = 900, Ground = false, Collide = Collide.None };
	}

	/// <summary>Stufe aus Zuckerkruste, wächst dem erstarrten Wal aus dem Rücken. Trittfläche y = 0, Rückseite bei +Z im Wal.</summary>
	[Model("wal_stufe")]
	static Model Stufe()
	{
		var platte = Extrude(Radial(a => 1.5f + 0.14f * Sin(a * 3 + 1) + 0.08f * Sin(a * 7), 100), 0.6f, 0.2f).Stretch(1.12f, 1, 1).Up(-0.3f).Bump(p => p.Y < -0.12f ? 0.12f * Fbm(p * 1.6f) : 0.015f * Noise(p * 3)).Paint(h => Kruste.Mix("#FFC4DA", Smooth(-0.1f, -0.6f, h.P.Y) * 0.8f));
		// Guss läuft vorn in runden Nasen herunter, oben liegt ein Kranz aus grobem Zucker
		var nasen = Each(9, i => { float a = -0.35f + i * (Pi + 0.7f) / 8, l = 0.35f + 0.75f * Hash(i, 2), r = 0.2f + 0.07f * Hash(i, 1); var p = V(Cos(a) * 1.5f, -0.32f, -Sin(a) * 1.34f); return Cap(p, p + V(0, -l, 0), r * 0.85f, r); }).Paint(h => Kruste.Mix("#FFC4DA", Smooth(-0.3f, -1.1f, h.P.Y) * 0.8f));
		var korn = Each(26, i => { float a = i * 2.4f, r = 1.28f + 0.16f * Hash(i, 3); return Box(0.13f, 0.13f, 0.13f, 0.02f).Turn(90 * Hash(i, 4), 90 * Hash(i, 5), 0).Move(Cos(a) * r * 1.1f, -0.015f, Sin(a) * r); }).Paint(Farbe.KandisWeiss);
		return new(platte.Add(nasen, 0.18f) | korn) { Tris = 2600, Ground = false, Collide = Collide.None };
	}

	/// <summary>Wasserpilz über dem Blasloch, Höhe 6 m.</summary>
	[Model("wal_fontaene")]
	static Model Fontaene()
	{
		var wasser = new Look("#5FD6FF", Stoff.Guss);
		var saeule = Lathe(true, V(0, 0), V(0.5f, 0), V(0.34f, 1.4f), V(0.36f, 3.2f), V(0.7f, 4.6f), V(0.9f, 5.4f), V(0, 5.9f)).Bump(p => 0.05f * Sin(Atan2(p.Z, p.X) * 6 + p.Y * 2));
		var schirm = Each(13, i => Tube(Curve.Through(V(0.2f, 5.1f, 0), V(0.95f, 5.75f + 0.25f * Hash(i, 4), 0), V(1.9f, 5.2f, 0), V(2.35f + 0.4f * Hash(i, 5), 3.9f - 0.8f * Hash(i, 6), 0)), t => 0.5f - 0.2f * t + 0.16f * t * t).Turn(0, i * 360 / 13f, 0), 0.4f);
		var tropfen = Each(14, i => Ball(0.13f + 0.12f * Hash(i, 7)).Move(Sin(i * 2.4f) * (1.6f + 1.6f * Hash(i, 8)), 2.6f + 3.6f * Hash(i, 9), Cos(i * 2.4f) * (1.6f + 1.6f * Hash(i, 8))));
		return new((saeule.Add(schirm, 0.4f) | tropfen).Paint(h => wasser.Mix("#FFFFFF", Smooth(3.5f, 6, h.P.Y)))) { Tris = 3600, Ground = false, Collide = Collide.None };
	}
}
