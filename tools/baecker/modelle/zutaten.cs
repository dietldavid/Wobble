// Der Zutatenkasten: Modelle, die überall im Level vorkommen. Maße so, dass scale = 1 im Spiel passt (Klecks ist rund 1,8 m groß).
static class Zutaten
{
	// --- Sahne ---

	[Model("sahne_tupfen")]
	static Model Tupfen() => new(Dollop(0.62f, 1.25f)) { Tris = 3600 };

	[Model("sahne_zipfel")]
	static Model Zipfel()
	{
		var bauch = Lathe(true, V(0, 0), V(0.42f, 0), V(0.6f, 0.13f), V(0.5f, 0.34f), V(0.4f, 0.42f), V(0.4f, 0.5f), V(0.33f, 0.66f), V(0.18f, 0.84f), V(0.08f, 1.02f), V(0.02f, 1.13f), V(0, 1.14f));
		var form = bauch.Warp(p => // Spitze kippt zur Seite, der Bauch hat Falten vom Absetzen
		{
			float k = Smooth(0.6f, 1.2f, p.Y);
			return V(p.X - 0.2f * k * k, p.Y + 0.05f * k, p.Z);
		}, 0.25f).Bump(p => 0.028f * Sin(Atan2(p.Z, p.X) * 3 + p.Y * 11) * Smooth(1, 0.3f, p.Y));
		return new(form.Paint(Farbe.Sahne)) { Tris = 1400 };
	}

	/// <summary>Strang von 2 m entlang X, setzt sich nahtlos fort.</summary>
	[Model("sahne_wulst")]
	static Model Wulst()
	{
		var strang = Fn(p =>
		{
			float a = Atan2(p.Z, p.Y - 0.36f), x = p.X * Pi, r = 0.42f + 0.03f * Cos(x * 2);
			float w = Cos(3.5f * a + x * 3.5f); // Rippen, je Meter eine halbe Drehung
			return (new Vector2(p.Z, p.Y - 0.36f).Length() - r * (0.74f + 0.26f * Sqrt(w * w + 0.02f))) * 0.8f;
		}, V(-1.2f, -0.1f, -0.5f), V(1.2f, 0.9f, 0.5f));
		return new((strang & Box(2, 4, 4)).Keep(Above(0, 5)).Paint(Farbe.Sahne)) { Tris = 1800 };
	}

	// --- Früchte ---

	static Form KirschForm()
	{
		var frucht = Lathe(true, V(0, -0.46f), V(0.2f, -0.45f), V(0.42f, -0.28f), V(0.5f, 0.02f), V(0.42f, 0.3f), V(0.25f, 0.42f), V(0.12f, 0.4f), V(0, 0.33f))
			.Warp(p => { float k = Smooth(0.45f, 0, Abs(p.X)) * Smooth(-0.1f, 0.4f, p.Z); return p * (1 + 0.05f * k); }, 0.02f)
			.Paint((h, _) => Farbe.Kirsche.Mix("#8E0A22", Smooth(0.25f, 0.05f, V(h.P.X, h.P.Z).Length()) * Smooth(0.2f, 0.4f, h.P.Y)).Mix("#F0344A", Smooth(0.1f, -0.5f, h.P.Y) * 0.35f));
		var stiel = Tube(Curve.Through(V(0, 0.32f, 0), V(0.03f, 0.6f, 0), V(0.14f, 0.9f, 0.03f), V(0.36f, 1.2f, 0.06f)), t => 0.034f + 0.05f * Pow(t, 9) + 0.02f * Pow(1 - t, 6))
			.Paint(h => new Look("#86A83A", Stoff.Haut).Mix("#7A4A22", Smooth(0.95f, 1.18f, h.P.Y)));
		return frucht.Add(stiel, 0.02f);
	}

	[Model("kirsche")]
	static Model Kirsche() => new(KirschForm().Turn(0, 0, 8).Sit()) { Tris = 1300, Collide = Collide.Hull };

	// --- Gebäck ---

	[Model("loeffelbiskuit")]
	static Model Loeffelbiskuit()
	{
		var umriss = Blob(V(-1.2f, 0), V(-1.1f, 0.26f), V(-0.8f, 0.36f), V(-0.3f, 0.3f), V(0.3f, 0.3f), V(0.8f, 0.36f), V(1.1f, 0.26f), V(1.2f, 0), V(1.1f, -0.26f), V(0.8f, -0.36f), V(0.3f, -0.3f), V(-0.3f, -0.3f), V(-0.8f, -0.36f), V(-1.1f, -0.26f));
		var teig = Extrude(umriss, 0.46f, 0.2f).Bump(p => 0.02f * Fbm(p * 3.2f) - 0.03f * Smooth(0.06f, 0, Abs(Noise(p * V(5, 2, 1.5f)))) * Smooth(0.05f, 0.2f, p.Y));
		var kruste = new Look("#FFE9BE", Stoff.Zucker);
		var bemalt = teig.Paint(h =>
		{
			var l = Farbe.Biskuit.Mix(Farbe.BiskuitDunkel, Smooth(0.0f, -0.24f, h.P.Y) * 0.8f + Smooth(0.9f, 1.2f, Abs(h.P.X)) * 0.35f);
			return h.P.Y + 0.05f * Fbm(h.P * 6) > 0.1f ? kruste.Mix("#FFD28A", Smooth(0.2f, 0.05f, h.P.Y) * 0.6f) : l;
		});
		var korn = bemalt.Strew(60, 0.13f, 4, (h, r) => h.P.Y < 0.1f ? null : Box(0.05f, 0.05f, 0.05f, 0.006f).Turn(r.F(0, 90), r.F(0, 90), 0).Scale(r.F(0.7f, 1.3f)).Paint(new Look("#FFFBF0", Stoff.Zucker)));
		return new((bemalt | korn).Sit()) { Tris = 2600, Cell = 0.016f };
	}

	[Model("waffelroellchen")]
	static Model Roellchen()
	{
		const float dick = 0.034f, gang = 0.062f;
		var aussen = new List<Vector2>(); var innen = new List<Vector2>();
		for (int i = 0; i <= 90; i++) // aufgerolltes Blatt: zweieinviertel Windungen
		{
			float a = i / 90f * Tau * 2.25f, r = 0.1f + gang * a / Tau;
			aussen.Add(V(Cos(a), Sin(a)) * (r + dick * 0.5f)); innen.Add(V(Cos(a), Sin(a)) * (r - dick * 0.5f));
		}
		innen.Reverse();
		aussen.AddRange(innen);
		var rolle = Extrude(Outline(aussen.ToArray()), 2.2f, 0.012f)
			.Bump(p => { float a = Atan2(p.Z, p.X), r = V(p.X, p.Z).Length(); return 0.014f * Smooth(0.2f, 0.23f, r) * (Pow(Tri(a * 14 / Tau + p.Y * 1.6f), 3) + Pow(Tri(a * 14 / Tau - p.Y * 1.6f), 3)); })
			.Paint(h => Farbe.Waffel.Mix(Farbe.WaffelDunkel, 0.45f * Smooth(-0.1f, 0.5f, Fbm(h.P * 2.5f)) + 0.5f * Smooth(-0.95f, -1.1f, h.P.Y)));
		float Rand(Vector3 p) => 0.52f + 0.07f * Sin(Atan2(p.Z, p.X) * 3 + 1) + 0.045f * Sin(Atan2(p.Z, p.X) * 5);
		var guss = rolle.Grow(0.02f).Keep(Fn(p => Rand(p) - p.Y, V(-1, 0.3f, -1), V(1, 1.3f, 1)), 0.05f).Paint(Farbe.Schoko);
		var ganz = rolle.Add(guss, 0.012f);
		return new((ganz | Sprinkles(ganz, 34, 0.1f, 5, h => h.P.Y > 0.62f && h.P.Y < 1.05f && V(h.P.X, h.P.Z).Length() > 0.2f)).Sit()) { Tris = 5200, Cell = 0.0125f, Collide = Collide.Hull };
	}

	[Model("donut")]
	static Model Donut()
	{
		var teig = Ring(0.6f, 0.31f).Stretch(1, 0.86f, 1).Bump(p => 0.012f * Fbm(p * 3));
		var gebaeck = teig.Paint(h => Farbe.Biskuit.Mix("#C9782C", Smooth(0.05f, 0.14f, Abs(h.P.Y + 0.04f)) * 0.85f)); // heller Gürtel
		float Saum(Vector3 p) { float a = Atan2(p.Z, p.X), r = V(p.X, p.Z).Length(); return r > 0.6f ? 0.02f + 0.075f * Sin(a * 7 + 1.3f * Sin(a * 2)) + 0.03f * Sin(a * 3 + 1) : 0.05f + 0.04f * Sin(a * 4); }
		var guss = teig.Grow(0.042f).Keep(Fn(p => (Saum(p) - p.Y) * 0.75f, V(-1.1f, -0.2f, -1.1f), V(1.1f, 0.5f, 1.1f)), 0.06f).Paint(Look.Tint(Stoff.Guss));
		var ganz = gebaeck.Add(guss, 0.015f);
		return new((ganz | Sprinkles(ganz, 46, 0.13f, 8, h => h.P.Y > 0.18f)).Sit()) { Tris = 5200, Tint = "#FF6F9C" };
	}

	[Model("macaron")]
	static Model Macaron()
	{
		Form Schale(int salz)
		{
			var kuppel = Lathe(true, V(0, 0), V(0.56f, 0), V(0.56f, 0), V(0.6f, 0.06f), V(0.59f, 0.13f), V(0.5f, 0.22f), V(0.3f, 0.285f), V(0, 0.3f));
			var fuss = Ring(0.57f, 0.06f).Stretch(1, 0.95f, 1).Up(0.035f).Bump(p => 0.03f * Smooth(0.6f, 0.1f, Cells(p * 9 + V(salz, 0, 0)).F1));
			return kuppel.Paint(Look.Tint(Stoff.Sahne)).Add(fuss.Paint(h => Look.Tint(Stoff.Baiser, 0.93f)), 0.012f);
		}
		var creme = Cyl(0.55f, 0.22f, 0.09f).Bump(p => 0.02f * Sin(Atan2(p.Z, p.X) * 11) + 0.012f * Fbm(p * 5)).Paint(Farbe.Sahne);
		var form = Schale(3).Turn(180, 0, 0).Up(-0.075f) | creme | Schale(9).Turn(4, 60, -3).Move(0.02f, 0.085f, 0.01f);
		return new(form.Sit()) { Tris = 6500, Tint = "#7FD9C0" };
	}

	static Form Muerbteig(float r, float h) => Lathe(false, V(0, 0), V(r * 0.7f, 0), V(r, h), V(r * 0.86f, h), V(r * 0.8f, h * 0.72f), V(0, h * 0.72f)).Grow(0.025f)
		.Bump(p => 0.045f * r * (Abs(Cos(Atan2(p.Z, p.X) * 9)) - 0.5f) * Smooth(r * 0.55f, r * 0.75f, V(p.X, p.Z).Length()))
		.Paint(h => Farbe.Keks.Mix(Farbe.KeksDunkel, 0.75f * Smooth(0.25f, 0.55f, h.P.Y)));

	[Model("toertchen")]
	static Model Toertchen()
	{
		const float r = 0.72f, h = 0.5f;
		var schale = Muerbteig(r, h);
		var gelee = Cyl(r * 0.86f, 0.12f, 0.05f).Up(h * 0.83f).Bump(p => 0.012f * Noise(p * 3)).Paint(Farbe.Himbeere);
		var sahne = Dollop(0.44f, 0.72f, 2.3f, 6).Up(h * 0.92f);
		var kirsche = KirschForm().Scale(0.42f).Turn(0, 40, -14).Move(0.03f, h * 0.92f + 0.72f, 0);
		var kranz = Each(9, i => Ball(0.095f).Stretch(1, 0.85f, 1).Paint(i % 3 == 0 ? new Look("#4C5FC4", Stoff.Gummi) : Farbe.Himbeere.Lit(0.95f)).Move(Cos(i * Tau / 9) * 0.54f, h * 0.92f + 0.05f, Sin(i * Tau / 9) * 0.54f));
		return new(schale | gelee | sahne.Add(kirsche, 0.02f) | kranz) { Tris = 6000, Cell = 0.0125f, Collide = Collide.Hull };
	}

	// --- Kandis ---

	static readonly Look Zuckerstein = Look.Tint(Stoff.Kandis);
	[Model("kandis_klein")]
	static Model KandisKlein() => new(CrystalCluster(5, 0.13f, 0.5f, 11, Zuckerstein, 46)) { Tris = 700, Tint = "#FFB04A", Collide = Collide.Hull };
	[Model("kandis_mittel")]
	static Model KandisMittel() => new(CrystalCluster(8, 0.24f, 1.25f, 5, Zuckerstein, 42)) { Tris = 1300, Tint = "#FF8CB8" };
	[Model("kandis_gross")]
	static Model KandisGross() => new(CrystalCluster(13, 0.38f, 2.5f, 8, Zuckerstein, 48)) { Tris = 2400, Tint = "#FFB04A" };

	// --- Unter Wasser, aus Fruchtgummi ---

	static void Zweig(List<Form> to, Rng r, Vector3 a, Vector3 dir, float len, float dick, int tief, float flach)
	{
		var b = a + dir * len;
		float ende = dick * 0.78f;
		to.Add(Cap(a, b, dick, tief == 0 ? dick * 1.12f : ende));
		if (tief == 0) return;
		int n = r.Chance(0.3f) ? 3 : 2;
		for (int i = 0; i < n; i++)
		{
			float w = Rad(Mix(-34, 34, n == 1 ? 0.5f : (float)i / (n - 1)) + r.F(-9, 9));
			var quer = V(Cos(w) * dir.X + Sin(w) * dir.Y, Cos(w) * dir.Y - Sin(w) * dir.X, dir.Z + r.F(-1, 1) * flach);
			if (flach > 0.3f) quer = dir + r.Dir() * 0.75f;
			Zweig(to, r, b, Unit(quer + V(0, 0.16f, 0)), len * r.F(0.72f, 0.92f), ende, tief - 1, flach);
		}
	}

	[Model("koralle_faecher")]
	static Model Faecher()
	{
		var teile = new List<Form>(); var r = new Rng(21);
		for (int i = -1; i <= 1; i++) Zweig(teile, r, V(i * 0.08f, 0.1f, 0), Unit(V(i * 0.55f, 1, 0)), 0.34f, 0.07f, 4, 0.12f);
		var fuss = Egg(0.26f, 0.13f, 0.2f).Up(0.04f);
		var form = fuss.Add(Join(teile, 0.03f), 0.12f).Keep(Above(0, 9));
		return new(form.Paint(h => Look.Tint(Stoff.Gummi, Map(h.P.Y, 0, 1.5f, 0.72f, 1)))) { Tris = 4200, Tint = "#FF5F8A", Cell = 0.0135f, Collide = Collide.Hull };
	}

	[Model("koralle_ast")]
	static Model Ast()
	{
		var teile = new List<Form>(); var r = new Rng(9);
		for (int i = 0; i < 5; i++) { float a = i * Tau / 5 + 0.4f; Zweig(teile, r, V(0, 0.05f, 0), Unit(V(Cos(a) * 0.6f, 1, Sin(a) * 0.6f)), 0.42f, 0.1f, 3, 0.9f); }
		var form = Egg(0.34f, 0.17f, 0.34f).Up(0.04f).Add(Join(teile, 0.05f), 0.16f).Keep(Above(0, 9));
		return new(form.Paint(h => Look.Tint(Stoff.Gummi, Map(h.P.Length(), 0.1f, 0.9f, 0.62f, 1)).Mix(new Look("#FFF1C9", Stoff.Gummi), 0.75f * Smooth(1.0f, 1.45f, h.P.Length()))))
		{ Tris = 4800, Tint = "#FF8A3C", Collide = Collide.Hull };
	}

	[Model("koralle_roehre")]
	static Model Roehre()
	{
		var r = new Rng(14);
		var form = Each(8, i =>
		{
			float a = i * 2.4f, k = i / 7f, h = Mix(1.35f, 0.45f, k) * r.F(0.9f, 1.1f), d = Mix(0.19f, 0.12f, k), weg = 0.34f * Sqrt(k);
			var profil = Profile(true, V(0, 0), V(d * 0.8f, 0), V(d * 0.72f, h * 0.35f), V(d * 0.86f, h * 0.75f), V(d * 1.22f, h * 0.97f), V(d * 1.2f, h), V(d * 0.98f, h * 0.985f), V(d * 0.6f, h * 0.8f), V(d * 0.5f, h * 0.5f), V(0, h * 0.42f));
			return Lathe(profil).Bump(p => 0.012f * Cos(Atan2(p.Z, p.X) * 8) * Smooth(0.1f, 0.4f, p.Y)).Paint(g =>
			{
				bool drin = V(g.P.X, g.P.Z).Length() < d * 0.86f && g.P.Y > h * 0.4f && g.N.Y > -0.4f && V(g.N.X, g.N.Z).X * g.P.X + g.N.Z * g.P.Z < 0.01f;
				return drin ? Look.Tint(Stoff.Gummi, 0.5f).Own(1) : Look.Tint(Stoff.Gummi, Mix(0.72f, 1.0f, Smooth(0, h, g.P.Y)));
			}).Turn(Sin(a) * 24 * k, 0, -Cos(a) * 24 * k).Move(Cos(a) * weg, -0.04f, Sin(a) * weg);
		}, 0.07f).Keep(Above(0, 9));
		return new(form) { Tris = 5600, Tint = "#9B6BFF", Cell = 0.0125f, Collide = Collide.Hull };
	}

	[Model("saitentang")]
	static Model Tang()
	{
		var r = new Rng(33);
		var form = Each(7, i =>
		{
			float a = i * 2.4f, h = r.F(1.3f, 2.5f), s = r.F(0.12f, 0.26f), ph = r.F(0, 6);
			var weg = Curve.Of(40, t => V(Cos(a) * (0.05f + 0.3f * t * Sqrt(i / 6f)) + s * Sin(t * 5 + ph) * t, h * t, Sin(a) * (0.05f + 0.3f * t * Sqrt(i / 6f)) + s * Cos(t * 4.3f + ph) * t));
			return Tube(weg, t => 0.062f * (1 - 0.5f * t * t), 4, 0.36f, 26).Paint(g => Look.Tint(Stoff.Zucker, Mix(0.62f, 1, Smooth(0, 1.6f, g.P.Y))).Own(i % 2));
		}, 0.02f).Add(Egg(0.24f, 0.09f, 0.24f).Up(0.02f).Paint(Look.Tint(Stoff.Zucker, 0.6f)), 0.06f).Keep(Above(0, 9));
		return new(form) { Tris = 4200, Tint = "#7ED83E", Cell = 0.0145f, Collide = Collide.None };
	}

	// --- Muschel: zwei Teile um dasselbe Scharnier (Ursprung), öffnet sich nach vorne (+Z) ---

	static Form Schale()
	{
		// Fächer mit Rippen, die am Scharnier zusammenlaufen
		float Welle(Vector3 p) => Abs(Cos(Atan2(p.X, p.Z + 0.12f) * 10.5f));
		var umriss = Radial(a =>
		{
			float f = Atan2(Cos(a), Sin(a)); // 0 = nach vorne
			return Mix(0.3f, 0.66f, Smooth(2.75f, 1.2f, Abs(f))) * (1 + 0.05f * (Abs(Cos(f * 8.5f)) - 0.5f) * Smooth(2.4f, 1.4f, Abs(f)));
		}, 200);
		var voll = Fn(p =>
		{
			float rand = -umriss.D(V(p.X, p.Z - 0.52f)); // innen positiv
			float k = Clamp(rand / 0.62f), oben = 0.36f * Sqrt(k * (2 - k)) + 0.05f * (Welle(p) - 0.5f) * Smooth(0, 0.12f, rand);
			return Max(p.Y - oben, -rand) * 0.6f;
		}, V(-0.75f, -0.1f, -0.2f), V(0.75f, 0.5f, 1.25f));
		var aussen = Look.Tint(Stoff.Guss);
		return voll.Paint(h => aussen.Mix(new Look("#FFF4EC", Stoff.Guss), 0.7f * Smooth(0.45f, 0.95f, Welle(h.P)))).Cut(voll.Grow(-0.035f).Up(-0.05f).Paint(new Look("#FFE3EC", Stoff.Porzellan)), 0.02f).Keep(Above(0, 5));
	}

	[Model("muschel_unten")]
	static Model MuschelUnten()
	{
		var m = new Model(Schale().Turn(0, 0, 180)) { Tris = 2600, Tint = "#FF8FA8", Ground = false };
		m.Points["perle"] = Place.At(0, -0.12f, 0.55f);
		return m;
	}
	[Model("muschel_oben")]
	static Model MuschelOben() => new(Schale()) { Tris = 2600, Tint = "#FF8FA8", Ground = false };
	[Model("perle")]
	static Model Perle() => new(Ball(0.2f).Paint(new Look("#FFF1F6", Stoff.Porzellan))) { Tris = 400, Collide = Collide.Hull, Ground = false };

	// --- Zubehör ---

	/// <summary>Zuckerpavillon mit Kerze. Die Flamme ist ein eigenes Modell, damit man sie anzünden kann.</summary>
	[Model("windlicht")]
	static Model Windlicht()
	{
		var fuss = Extrude(Star(12, 0.5f, 0.58f, 0.7f), 0.16f, 0.06f).Up(0.08f).Paint(h => Farbe.Keks.Mix(Farbe.KeksDunkel, Smooth(0.46f, 0.57f, V(h.P.X, h.P.Z).Length()) * 0.8f));
		var guss = Extrude(Star(9, 0.36f, 0.44f, 0.8f), 0.07f, 0.033f).Up(0.175f).Paint(Farbe.Sahne.In(Stoff.Guss));
		var saeule = Curve.Line(V(0.35f, 0.18f, 0), V(0.35f, 1.08f, 0));
		var stangen = Tube(saeule, 0.045f).Paint(h => { var q = saeule.Find(h.P); return Sin(q.S * 26 + q.Angle) > 0 ? new Look("#F0345C", Stoff.Guss) : Farbe.Sahne.In(Stoff.Guss); }).Around(5);
		var dach = Lathe(true, V(0, 1.02f), V(0.42f, 1.02f), V(0.42f, 1.02f), V(0.52f, 1.06f), V(0.5f, 1.14f), V(0.36f, 1.26f), V(0.2f, 1.42f), V(0.1f, 1.5f), V(0, 1.52f))
			.Paint(Farbe.Schoko);
		var tropfen = Each(10, i => { float a = i * Tau / 10; return Cap(V(Cos(a) * 0.47f, 1.09f, Sin(a) * 0.47f), V(Cos(a) * 0.51f, 1.02f - 0.05f * (i % 3), Sin(a) * 0.51f), 0.06f, 0.05f); }).Paint(Farbe.Schoko);
		var knauf = KirschForm().Scale(0.27f).Turn(0, 0, 10).Up(1.6f);
		var kerze = Cyl(0.13f, 0.42f, 0.03f).Up(0.4f).Add(Each(5, i => Cap(V(Cos(i * 1.9f) * 0.12f, 0.6f, Sin(i * 1.9f) * 0.12f), V(Cos(i * 1.9f) * 0.135f, 0.5f - 0.06f * (i % 3), Sin(i * 1.9f) * 0.135f), 0.022f, 0.03f)), 0.03f).Paint(Farbe.Vanille);
		var docht = Cap(V(0, 0.58f, 0), V(0.01f, 0.68f, 0), 0.012f).Paint(Farbe.Tinte);
		var perlen = Each(5, i => Ball(0.045f).Paint(Farbe.Messing).Move(Cos((i + 0.5f) * Tau / 5) * 0.4f, 0.21f, Sin((i + 0.5f) * Tau / 5) * 0.4f));
		var m = new Model(fuss.Add(guss, 0.01f) | stangen | dach.Add(tropfen, 0.04f).Add(knauf, 0.02f) | kerze | docht | perlen) { Tris = 6000, Cell = 0.0125f, Collide = Collide.Hull };
		m.Points["flamme"] = Place.At(0.01f, 0.66f, 0);
		return m;
	}

	[Model("windlicht_flamme")]
	static Model Flamme() => new(Lathe(true, V(0, 0), V(0.05f, 0.03f), V(0.075f, 0.1f), V(0.05f, 0.2f), V(0.015f, 0.29f), V(0, 0.31f))
		.Paint(h => new Look("#FFB52E", Stoff.Licht).Mix("#FFF3B0", Smooth(0.16f, 0.04f, h.P.Y)))) { Tris = 260, Collide = Collide.None, Ground = false };

	/// <summary>Steht senkrecht, die Laffe unten. Oben auf dem Stielende ist Platz zum Stehen (Punkt "oben").</summary>
	[Model("riesenloeffel")]
	static Model Loeffel()
	{
		var laffe = Egg(1.05f, 1.5f, 0.5f).Cut(Egg(0.96f, 1.4f, 0.46f).Move(0, 0.02f, 0.13f), 0.04f).Keep(Fn(p => p.Z - 0.1f, V(-2, -2, -1), V(2, 2, 0.1f)), 0.06f).Up(1.5f);
		var weg = Curve.Through(V(0, 2.75f, -0.1f), V(0, 3.3f, -0.02f), V(0, 4.6f, 0.05f), V(0, 6.4f, 0.0f), V(0, 7.6f, -0.12f));
		var stiel = Sweep(Rect(0.2f, 0.34f, 0.09f), weg, 0, t => Keys(t, 0, 1.15f, 0.3f, 0.85f, 0.75f, 1.15f, 1, 1.7f));
		var ende = Extrude(Radial(a => 0.5f + 0.06f * Cos(a * 3), 90), 0.3f, 0.12f).Turn(90, 0, 0).Move(0, 7.95f, -0.12f);
		var kante = Extrude(Radial(a => 0.42f + 0.05f * Cos(a * 3), 90).Rim(0.06f), 0.36f, 0.025f).Turn(90, 0, 0).Move(0, 7.95f, -0.12f);
		var herz = Extrude(Heart(0.21f), 0.4f, 0.05f).Turn(-90, 0, 0).Move(0, 7.95f, -0.12f).Paint(Farbe.Himbeere);
		var form = laffe.Add(stiel, 0.3f).Add(ende, 0.16f).Add(kante, 0.03f).Paint(Farbe.Messing) | herz;
		var m = new Model(form) { Tris = 5200, Cell = 0.04f, Ground = false };
		m.Points["oben"] = Place.At(0, 8.48f, -0.12f);
		return m;
	}

	[Model("zuckerstange")]
	static Model Stange()
	{
		var weg = Curve.Through(V(0, 0, 0), V(0, 0.7f, 0), V(0, 1.4f, 0), V(0, 2.05f, 0), V(0.1f, 2.42f, 0), V(0.42f, 2.62f, 0), V(0.76f, 2.42f, 0), V(0.84f, 2.1f, 0));
		var weiss = Farbe.Sahne.In(Stoff.Guss); var rot = Look.Tint(Stoff.Guss);
		var form = Tube(weg, t => 0.155f).Bump(p => { var q = weg.Find(p); return 0.008f * Cos(q.S * 6.5f + q.Angle * 1); }).Paint(h =>
		{
			var q = weg.Find(h.P);
			float s = Frac((q.S * 6.5f + q.Angle) / Tau);
			return s < 0.42f || s > 0.56f && s < 0.62f ? rot : weiss;
		});
		return new(form.Sit()) { Tris = 4200, Tint = "#E8203F" };
	}

	[Model("streusel")]
	static Model Streusel() => new(Sprinkle(0.3f).Paint(Look.Tint(Stoff.Guss)).Sit()) { Tris = 90, Tint = "#FF4F7B", Collide = Collide.Hull };
}
