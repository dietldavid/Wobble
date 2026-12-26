// Abschnitt 1, Auf der Haut (scripts/becken/a01_haut.gd). Ufer: y = 0 ist die Puddinghaut (im Spiel 90), x und z wie im Level.
static class Haut
{
	static readonly Look Guss = new("#FFF6E3", Stoff.Guss), Marmelade = new("#F0386B", Stoff.Gummi), Gold = Farbe.Messing;

	/// <summary>Halbe Breite des Wegs, gleiche Rechnung wie _wide() im Level.</summary>
	static float Breite(float z) => 19 + 3 * Sin(z * 0.07f) + 9 * Smooth(-84, -112, z);
	static float Hoch(float z, float s) => 2.35f + 0.5f * Sin(z * 0.23f + s) + 0.28f * Sin(z * 0.71f + s * 2);
	static float Dick(float z, float s) => 2.45f + 0.35f * Sin(z * 0.5f + s) + 0.2f * Sin(z * 1.37f);

	/// <summary>Uferwall: Biskuit mit Marmeladenschicht, darüber Zuckerguss, der in Nasen herunterläuft.</summary>
	[Land("ufer")]
	static Land Ufer()
	{
		float Wall(Vector3 p)
		{
			float s = p.X > 0 ? 1 : -1, u = Abs(p.X) - Breite(p.Z) - 2.2f, hoch = Hoch(p.Z, s), tief = hoch - p.Y;
			float fuge = Smooth(0.95f, 1.1f, tief) * Smooth(1.5f, 1.35f, tief); // die Füllung liegt etwas zurück
			var q = V(Abs(u) - Dick(p.Z, s) - 0.12f * Smooth(1.4f, 3, tief) + 0.17f * fuge + 0.9f, -tief + 0.9f);
			return (V(Max(q.X, 0), Max(q.Y, 0)).Length() + Min(Max(q.X, q.Y), 0) - 0.9f) * 0.85f;
		}
		var min = V(-36, -4, -124); var max = V(36, 5, 28);
		var teig = Fn(Wall, min, max).Bump(p => 0.09f * Fbm(p * 0.9f) + 0.03f * Noise(p * 4)).Paint(h =>
		{
			float tief = Hoch(h.P.Z, h.P.X > 0 ? 1 : -1) - h.P.Y + 0.05f * Fbm(h.P * 1.5f);
			if (tief > 1.0f && tief < 1.45f) return Marmelade;
			return Farbe.Biskuit.Mix(Farbe.BiskuitDunkel, 0.75f * Smooth(1.6f, 3.2f, tief) + 0.35f * Smooth(0, 0.5f, Fbm(h.P * 0.35f)));
		});
		var guss = Fn(Wall, min, max).Grow(0.17f).Bump(p => 0.05f * Noise(p * 0.8f)).Keep(Fn(p =>
		{
			float s = p.X > 0 ? 1 : -1, k = p.Z * 1.9f + (Abs(p.X) > Breite(p.Z) + 2.2f ? 2 : 0) + s, welle = 0.5f + 0.5f * Sin(k + 1.3f * Sin(p.Z * 0.6f));
			return (Hoch(p.Z, s) - 0.35f - 0.75f * welle * welle * (0.7f + 0.3f * Sin(p.Z * 0.9f)) - p.Y) * 0.55f;
		}, min, max), 0.2f).Paint(h => Guss.Mix("#FFD9E3", 0.35f * Smooth(0.1f, 0.6f, Fbm(h.P * 0.25f))));
		var land = new Land(teig.Add(guss, 0.04f), V(-35, -1.6f, -122), V(35, 5, 26)) { Cell = 0.2f, Error = 0.03f, Tris = 70000, Tile = 38, Reach = 2, Thick = 1.5f };

		foreach (var name in new[] { "tupfen", "kirschen", "donuts", "macarons", "toertchen", "stangen", "kandis" }) land.Rows[name] = new();
		for (int side = -1; side <= 1; side += 2)
			for (int i = 0; i < 38; i++)
			{
				float z = 24 - i * 3.8f - (side > 0 ? 1.6f : 0), x = side * (Breite(z) + 2.2f + 0.5f * Sin(i * 1.7f));
				if (z < -120) continue;
				var platz = land.Drop(V(x, 6, z), i * 47);
				string was = ((i + (side > 0 ? 4 : 0)) % 9) switch { 2 => "donuts", 5 => "macarons", 7 => i % 2 == 0 ? "toertchen" : "kandis", 8 => i % 2 == 0 ? "stangen" : "tupfen", _ => "tupfen" };
				if (was == "donuts") land.Rows[was].Add(Place.At(platz.Pos + V(-side * 0.5f, 0.75f, 0), V(-side * 1.1f, 0.75f, 0.25f), i * 60, 1.5f)); // lehnt, zeigt sich dem Weg
				else if (was == "macarons") { land.Rows[was].Add(platz with { Scale = 1.7f }); land.Rows[was].Add(Place.At(platz.Pos + V(-side * 0.25f, 1.15f, 0.2f), V(-side * 0.25f, 1, 0.1f), i * 30, 1.45f)); }
				else if (was == "tupfen")
				{
					float gross = 2.1f + 0.5f * Sin(i * 2.1f);
					land.Rows[was].Add(Place.At(platz.Pos - V(0, 0.1f, 0), Vector3.UnitY, i * 47, gross));
					if (i % 3 != 1) land.Rows["kirschen"].Add(Place.At(platz.Pos + V(0, 1.06f * gross, 0), V(0.1f * Sin(i), 1, 0), i * 70, 0.62f * gross));
				}
				else land.Rows[was].Add(platz with { Scale = was == "toertchen" ? 1.7f : was == "stangen" ? 1.6f : 1.2f });
			}
		land.Spots["streusel"] = new() { Dist = 0.5f, Where = h => h.P.Y > 1.6f && h.N.Y > 0.75f && Noise(h.P * 0.3f) > -0.1f, Sink = 0, Most = 2600 };
		return land;
	}

	/// <summary>Riesenlöffel als Rampe. Ursprung = Mitte der Laffe, Füllung bei y = 0; Stiel und Teller passen auf die Körper im Level.</summary>
	[Model("haut_loeffel")]
	static Model Loeffel()
	{
		Vector3 von = V(0, -0.45f, -2.4f), bis = V(5, 10.6f, -17), weg = bis - von;
		float lang = weg.Length();
		var laffe = Egg(3.35f, 1.5f, 4.0f).Keep(Below(0.12f), 0.05f).Cut(Egg(3.05f, 1.25f, 3.7f).Up(0.1f), 0.08f).Paint(Gold);
		var wulst = Fn(p => (V(V(p.X / 3.22f, p.Z / 3.87f).Length() * 3.5f - 3.5f, p.Y - 0.1f).Length() - 0.15f) * 0.75f, V(-3.8f, -0.3f, -4.4f), V(3.8f, 0.5f, 4.4f)).Paint(Gold);
		var pudding = Egg(3.1f, 1.3f, 3.75f).Keep(Fn(p => p.Y + 0.02f - 0.05f * Sin(V(p.X, p.Z).Length() * 3 - Atan2(p.Z, p.X)) * Smooth(3, 1, V(p.X, p.Z).Length()), V(-4, -2, -5), V(4, 0.2f, 5)), 0.03f)
			.Paint(h => new Look("#FFD36B", Stoff.Guss).Mix("#FFF6E3", 0.8f * Smooth(0.2f, 0.7f, Sin(V(h.P.X, h.P.Z).Length() * 3 - Atan2(h.P.Z, h.P.X)))));
		var dreh = Quaternion.CreateFromAxisAngle(Vector3.UnitY, -Atan2(weg.X, -weg.Z)) * Quaternion.CreateFromAxisAngle(Vector3.UnitX, Atan2(weg.Y, V(weg.X, weg.Z).Length()));
		var stab = Box(1.95f, 0.46f, lang + 1.6f, 0.16f).Bump(p => 0.07f * Smooth(0.72f, 0.82f, Abs(p.X)) - 0.05f * Smooth(0.62f, 0.55f, Abs(p.X)) * Smooth(0.42f, 0.3f, Abs(Tri(p.Z / 2.2f) - 0.5f)) * (p.Y > 0 ? 1 : 0))
			.Paint(h => Abs(h.P.X) < 0.58f && h.P.Y > 0.12f && Abs(Tri(h.P.Z / 2.2f) - 0.5f) < 0.36f ? new Look("#F0386B", Stoff.Guss) : Gold);
		var teller = Lathe(false, V(0, -0.55f), V(1.2f, -0.55f), V(1.95f, -0.2f), V(2.05f, 0.05f), V(1.9f, 0.3f), V(0, 0.3f)).Grow(0.03f).Bump(p => 0.05f * Cos(Atan2(p.Z, p.X) * 14) * Smooth(1.6f, 1.95f, V(p.X, p.Z).Length())).Paint(Gold);
		var herz = Extrude(Heart(0.95f), 0.2f, 0.06f).Up(0.26f).Paint(Marmelade.In(Stoff.Guss));
		var form = laffe.Add(wulst, 0.06f).Add(stab.Turn(dreh).Move((von + bis) * 0.5f), 0.35f).Add((teller | herz).Move(bis + V(0, -0.95f, -0.8f)), 0.12f) | pudding;
		var sockel = Fn(p => { float r = V(p.X / 2.5f, p.Z / 3.0f).Length() * 2.7f, a = Atan2(p.Z, p.X); return (V(Max(r - 1.7f, 0), p.Y + 2.1f).Length() - 1.0f - 0.16f * Sin(a * 9 + p.Y * 2.5f)) * 0.7f; }, V(-4, -3.6f, -4.6f), V(4, -0.6f, 4.6f)).Paint(Farbe.Sahne); // liegt auf einem Sahnebett
		return new(form.Add(sockel, 0.05f)) { Tris = 14000, Cell = 0.075f, Ground = false, Collide = Collide.None };
	}

	static Form Biskuit()
	{
		var umriss = Blob(V(-1.78f, 0), V(-1.66f, 0.42f), V(-1.25f, 0.57f), V(-0.45f, 0.5f), V(0.45f, 0.5f), V(1.25f, 0.57f), V(1.66f, 0.42f), V(1.78f, 0), V(1.66f, -0.42f), V(1.25f, -0.57f), V(0.45f, -0.5f), V(-0.45f, -0.5f), V(-1.25f, -0.57f), V(-1.66f, -0.42f));
		var teig = Extrude(umriss, 0.62f, 0.27f).Bump(p => 0.035f * Fbm(p * 1.8f) - 0.012f * Smooth(0.05f, 0, Abs(Noise(p * V(3.6f, 1.6f, 1.1f)))) * Smooth(0.06f, 0.24f, Abs(p.Y)));
		return teig.Paint(h => Abs(h.P.Y) + 0.12f * Fbm(h.P * 2.6f) > 0.24f ? new Look("#FFDF9E", Stoff.Zucker).Mix("#F5B65C", 0.8f * Smooth(0.34f, 0.18f, Abs(h.P.Y)) + 0.35f * Smooth(0, 0.5f, Fbm(h.P * 1.3f))) : Farbe.Biskuit.Mix(Farbe.BiskuitDunkel, 0.35f + 0.5f * Smooth(1.0f, 1.78f, Abs(h.P.X))))
			.Turn(0, 0, 90).Turn(0, 90, 0).Up(1.76f);
	}

	/// <summary>Zaunlatte: aufrechter Löffelbiskuit, 3,55 m hoch.</summary>
	[Model("haut_biskuit")] static Model Latte() => new(Biskuit()) { Tris = 2000, Collide = Collide.None };

	[Model("haut_biskuit_schoko")]
	static Model LatteSchoko()
	{
		var b = Biskuit();
		var guss = b.Grow(0.045f).Keep(Fn(p => (2.45f + 0.16f * Sin(p.X * 7 + 1) + 0.1f * Sin(p.X * 13 + p.Z * 5) - p.Y) * 0.6f, V(-1, 1.8f, -0.8f), V(1, 4, 0.8f)), 0.06f).Paint(Farbe.Schoko);
		var ganz = b.Add(guss, 0.015f);
		return new(ganz | Sprinkles(ganz, 16, 0.15f, 7, h => h.P.Y > 2.7f && Abs(h.N.Z) > 0.6f)) { Tris = 2600, Cell = 0.024f, Collide = Collide.None };
	}

	/// <summary>Kegel: Waffelröllchen mit Schokofuß und Sahnehaube, steht auf y = 0.</summary>
	[Model("haut_kegel")]
	static Model Kegel()
	{
		var rolle = Cyl(0.3f, 1.8f, 0.05f).Up(0.9f).Bump(p => { float a = Atan2(p.Z, p.X) * 10 / Tau; return 0.026f * (Pow(Tri(a + p.Y * 2.1f), 3) + Pow(Tri(a - p.Y * 2.1f), 3)); })
			.Paint(h => { float t = Frac(h.P.Y * 0.9f + Atan2(h.P.Z, h.P.X) / Tau); return t < 0.3f ? Farbe.WaffelDunkel : Farbe.Waffel; });
		var fuss = rolle.Grow(0.035f).Keep(Fn(p => (p.Y - 0.42f - 0.09f * Sin(Atan2(p.Z, p.X) * 5)) * 0.7f, V(-1, -0.2f, -1), V(1, 0.7f, 1)), 0.05f).Paint(Farbe.Schoko);
		return new(rolle.Add(fuss, 0.01f) | Dollop(0.43f, 0.72f, 2.1f, 6).Up(1.74f)) { Tris = 2600, Cell = 0.02f, Collide = Collide.None };
	}

	/// <summary>Cupcake, 2,6 m hoch. Einfärbbar: das Förmchen.</summary>
	[Model("haut_cupcake")]
	static Model Cupcake()
	{
		var form = Lathe(false, V(0, 0), V(0.72f, 0), V(1.08f, 0.98f), V(0, 0.98f)).Bump(p => 0.045f * Cos(Atan2(p.Z, p.X) * 22) * Smooth(0.4f, 0.65f, V(p.X, p.Z).Length())).Paint(h => Look.Tint(Stoff.Guss, h.P.Y > 0.82f ? 1.0f : 0.92f));
		var teig = Egg(1.2f, 0.42f, 1.2f).Up(1.04f).Bump(p => 0.05f * Fbm(p * 2.2f)).Paint(h => Farbe.BiskuitSchoko.Mix("#8A4A22", Smooth(1.0f, 1.4f, h.P.Y)));
		var haube = Dollop(1.0f, 1.35f, 2.4f, 7).Up(1.2f).Paint(h => new Look("#FFB3CC", Stoff.Sahne).Mix("#FFF0E6", Smooth(1.3f, 2.3f, h.P.Y)));
		var kirsche = Ball(0.3f).Paint(Farbe.Kirsche).Add(Tube(Curve.Through(V(0, 0.24f, 0), V(0.04f, 0.5f, 0), V(0.2f, 0.78f, 0)), 0.032f).Paint(new Look("#6E9A32", Stoff.Haut)), 0.01f).Move(0.1f, 2.62f, 0);
		return new(form | teig.Add(haube, 0.03f) | kirsche | Sprinkles(haube, 40, 0.17f, 4, h => h.P.Y < 2.1f)) { Tris = 5600, Cell = 0.024f, Tint = "#35C7A6", Collide = Collide.None };
	}

	/// <summary>Trommel aus einer Keksdose: Halbmesser 1,1, Rand bei y = 0,9. Einfärbbar: die Dose.</summary>
	[Model("haut_trommel")]
	static Model Trommel()
	{
		var dose = Cyl(1.08f, 0.84f, 0.05f).Up(0.42f).Paint(Look.Tint(Stoff.Guss));
		var schnur = Fn(p =>
		{
			float a = Atan2(p.Z, p.X) * 12 / Tau, y = 0.2f + 0.46f * Tri(a), r = V(p.X, p.Z).Length();
			return (V(r - 1.1f, (p.Y - y) * 0.53f).Length() - 0.04f) * 0.8f;
		}, V(-1.3f, 0, -1.3f), V(1.3f, 0.9f, 1.3f)).Paint(Farbe.Sahne.In(Stoff.Guss));
		var reifen = Ring(1.1f, 0.095f).Up(0.1f).Paint(Gold) | Ring(1.1f, 0.095f).Up(0.8f).Paint(Gold);
		var nieten = Each(12, i => Ball(0.075f).Move(Cos(i * Tau / 12) * 1.18f, 0.8f, Sin(i * Tau / 12) * 1.18f)).Paint(Farbe.Himbeere);
		return new(dose | schnur | reifen | nieten) { Tris = 3800, Cell = 0.02f, Collide = Collide.None, Tint = "#E63359" };
	}

	/// <summary>Trommelfell aus Oblate, Oberseite bei y = 0.</summary>
	[Model("haut_trommelfell")]
	static Model Fell() => new(Cyl(1.03f, 0.14f, 0.06f).Up(-0.07f).Bump(p => 0.012f * Sin(V(p.X, p.Z).Length() * 18)).Paint(h => Farbe.Sahne.In(Stoff.Baiser).Mix("#F6C98A", 0.5f * Smooth(0.75f, 1.0f, V(h.P.X, h.P.Z).Length())))) { Tris = 700, Collide = Collide.None, Ground = false };

	/// <summary>Lutscher, 4,2 m hoch. Einfärbbar: die Spirale.</summary>
	[Model("haut_lutscher")]
	static Model Lutscher()
	{
		float Spirale(Vector3 p) => Frac((Atan2(p.Y, p.X) * 2 / Tau) + V(p.X, p.Y).Length() * 1.55f);
		var scheibe = Lathe(true, V(0, -0.2f), V(0.6f, -0.19f), V(0.92f, -0.1f), V(1.0f, 0), V(0.92f, 0.1f), V(0.6f, 0.19f), V(0, 0.2f)).Turn(90, 0, 0)
			.Bump(p => 0.022f * Sin(Spirale(p) * Tau)).Paint(h => Spirale(h.P) < 0.5f ? Look.Tint(Stoff.Guss) : new Look("#FFF8EE", Stoff.Guss));
		var stiel = Cyl(0.105f, 2.5f, 0.03f).Up(1.25f).Paint(h => Frac(h.P.Y * 1.1f + Atan2(h.P.Z, h.P.X) / Tau) < 0.3f ? Look.Tint(Stoff.Guss) : new Look("#FFF8EE", Stoff.Guss));
		var schleife = Egg(0.36f, 0.2f, 0.12f).Turn(0, 0, 22).Move(0.34f, 2.12f, 0.06f).MirrorX(0.05f).Add(Ball(0.13f).Move(0, 2.08f, 0.09f), 0.05f)
			.Add(Cap(V(0.03f, 2.05f, 0.08f), V(0.22f, 1.62f, 0.12f), 0.05f, 0.1f).MirrorX(), 0.05f).Paint(Look.Tint(Stoff.Gummi));
		return new(scheibe.Up(3.2f) | stiel | schleife) { Tris = 4200, Cell = 0.024f, Collide = Collide.None, Tint = "#F0386B" };
	}

	/// <summary>Schöpfkelle des Auftakts, Rand bei y = 0, Halbmesser 2, Pudding tropft über.</summary>
	[Model("haut_kelle")]
	static Model Kelle()
	{
		var napf = Ball(2.0f).Stretch(1, 0.78f, 1).Cut(Ball(1.86f).Stretch(1, 0.77f, 1), 0.02f).Keep(Below(0), 0.05f);
		var stiel = Tube(Curve.Of(24, t => V(0, t * 11.7f - 0.2f, 1.92f + t * t * 3)), t => 0.22f + 0.05f * Sin(t * Pi)).Stretch(1.5f, 1, 1);
		var tropfen = Ball(2.0f).Stretch(1, 0.78f, 1).Cut(Ball(1.8f).Stretch(1, 0.77f, 1), 0.02f).Grow(0.09f).Keep(Fn(p => { float a = Atan2(p.X, -p.Z), w = 0.5f + 0.5f * Sin(a * 5 + 1.2f * Sin(a * 2)); return Max((-0.22f - 0.85f * w * w * (0.6f + 0.4f * Sin(a * 3 + 1)) - p.Y) * 0.6f, p.Y - 0.1f); }, V(-3, -2, -3), V(3, 1, 3)), 0.09f)
			.Paint(new Look("#FFD36B", Stoff.Guss));
		return new((napf.Add(stiel, 0.25f).Paint(Farbe.Silber)) | tropfen) { Tris = 5200, Cell = 0.05f, Collide = Collide.None, Ground = false };
	}

	/// <summary>Rollkirsche der Kegelbahn, Halbmesser 0,85 um den Ursprung.</summary>
	[Model("haut_kirsche")]
	static Model Kirsche()
	{
		var frucht = Ball(0.86f).Bump(p => -0.2f * Exp(-V(p.X, p.Z).LengthSquared() * 9) * (p.Y > 0 ? 1 : 0) - 0.035f * Exp(-p.X * p.X * 60) * Smooth(-0.3f, 0.5f, p.Z)).Paint(h => Farbe.Kirsche.Mix("#8E0420", 0.6f * Smooth(0.35f, 0.75f, -h.P.Y)));
		var stiel = Tube(Curve.Through(V(0, 0.6f, 0), V(0.05f, 1.05f, 0), V(0.22f, 1.5f, 0.03f), V(0.5f, 1.85f, 0.05f)), t => 0.055f + 0.05f * Smooth(0.85f, 1, t)).Paint(new Look("#7FA83A", Stoff.Haut));
		var blatt = Egg(0.42f, 0.045f, 0.2f).Bump(p => -0.03f * Exp(-p.Z * p.Z * 900)).Turn(0, 20, 28).Move(0.72f, 1.72f, 0.1f).Paint(new Look("#5DBB3F", Stoff.Gummi));
		return new(frucht.Add(stiel, 0.03f).Add(blatt, 0.03f)) { Tris = 2600, Cell = 0.028f, Ground = false, Collide = Collide.None };
	}
}
