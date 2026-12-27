// Abschnitt 2, Einbruch (scripts/becken/a02_einbruch.gd). Gelände in Levelkoordinaten: die Haut liegt bei y = 90.
static class Lagune
{
	static readonly Look Guss = new("#FFF6E3", Stoff.Guss);
	const float Tor = -196; // Mitte der Waffelwand

	/// <summary>Gleiche Rechnung wie _floor() im Level, darauf schwimmt Klecks.</summary>
	static float Boden(float x, float z) => 69 + 1.6f * Sin(x * 0.17f + 1) * Cos(z * 0.13f) + 0.6f * Sin(x * 0.5f + z * 0.33f)
		+ 12 * Pow(Clamp((Abs(x) - 17) / 11, 0, 1), 2) + 9 * Smooth(-205, -222, z) - 3.5f * Smooth(-222.5f, -226, z); // taucht dort unter den Grund von Abschnitt 3
	/// <summary>Mitte des hellen Sandwegs zum Tor.</summary>
	static float Weg(float z) => 3.2f * Sin((z + 118) * 0.075f) * Smooth(Tor + 6, Tor + 30, z);
	static float Oben(float z, float s) => 92.6f + 0.7f * Sin(z * 0.21f + s) + 0.4f * Sin(z * 0.63f + s * 2);

	/// <summary>Meeresgarten: Sandweg, bunte Riffwände mit Guss darauf, Höhle unter der Törtcheninsel.</summary>
	[Land("lagune")]
	static Land Garten()
	{
		Look rosa = new("#FF7D8F", Stoff.Zucker), flieder = new("#A97BFF", Stoff.Zucker), mango = new("#FFB03A", Stoff.Zucker), hell = new("#FFE9D2", Stoff.Zucker);
		var min = V(-37, 60, -230); var max = V(37, 98, -96);
		float Riff(Vector3 p)
		{
			float s = p.X > 0 ? 1 : -1;
			float saeule = Abs(Sin(p.Z * 0.36f + 0.8f * Sin(p.Z * 0.11f + s))), sims = 0.5f + 0.5f * Sin(p.Y * 0.95f + 1.6f * Noise(V(p.Z * 0.08f, s * 3, 0)));
			float seite = 29.3f - 1.6f * Sqrt(saeule) - 0.7f * sims - Abs(p.X);
			float ende = -102.6f + 1.3f * Sqrt(Abs(Sin(p.X * 0.33f + 0.5f))) + 0.5f * sims - p.Z; // Stirnseite unter der Insel, bleibt unter der Haut
			float wand = Max(seite, p.Y - Oben(p.Z, s)), stirn = Max(ende, p.Y - 88.6f);
			return Min(wand, stirn) * 0.7f;
		}
		var riff = Fn(Riff, min, max).Bump(p => 0.16f * Fbm(p * 0.6f) + 0.05f * Noise(p * 3)).Paint(h =>
		{
			float t = Frac(h.P.Y * 0.13f + 0.3f * Fbm(h.P * V(0.05f, 0.1f, 0.05f), 2) + 0.1f);
			float Band(float m) => 0.85f * Exp(-(t - m) * (t - m) * 1100);
			// weiche Übergänge: harte Grenzen gäben hier gezackte Kanten
			return rosa.Mix(flieder, Smooth(0.38f, 0.44f, t)).Mix(mango, Smooth(0.76f, 0.82f, t)).Mix(rosa, Smooth(0.95f, 1, t)).Mix(hell, Band(0.41f) + Band(0.79f));
		});
		var guss = Fn(Riff, min, max).Grow(0.2f).Keep(Fn(p =>
		{
			float s = p.X > 0 ? 1 : -1, w = 0.5f + 0.5f * Sin(p.Z * 1.5f + s + 1.3f * Sin(p.Z * 0.5f));
			return Max((Oben(p.Z, s) - 0.5f - 1.3f * w * w - p.Y) * 0.6f, 27 - Abs(p.X));
		}, min, max), 0.2f).Paint(h => Guss.Mix("#FFD9E3", 0.35f * Smooth(0.1f, 0.6f, Fbm(h.P * 0.25f))));
		var sand = Hills((x, z) =>
		{
			float weg = Smooth(5.4f, 3.6f, Abs(x - Weg(z)));
			return Boden(x, z) + 0.05f * Sin(z * 2.6f + 1.5f * Sin(x * 0.5f)) * weg + (1 - weg) * 0.14f * Noise(x * 0.5f, z * 0.5f) - 0.12f * weg;
		}, V(-37, 60, -230), V(37, 84, -96)).Paint(h =>
		{
			float quer = Abs(h.P.X - Weg(h.P.Z)) + 0.8f * Fbm(h.P * 0.5f);
			return new Look("#F6B98C", Stoff.Zucker).Mix("#C78BE0", 0.8f * Smooth(8, 22, quer)).Mix("#FF9CB0", 0.5f * Smooth(0, 0.4f, Fbm(h.P * 0.12f))).Mix("#FFF0C8", Smooth(5.0f, 3.9f, quer));
		});
		// Sockel der Insel mit Höhle, passt auf die vier Kästen im Level
		var sockel = Box(19, 21, 12.4f, 2.4f).Move(0, 78.6f, -106).Bump(p => 0.45f * Fbm(p * 0.45f) + 0.55f * Sqrt(Abs(Sin(Atan2(p.X, -(p.Z + 106)) * 5))) - 0.35f)
			.Paint(h => { float t = Frac(h.P.Y * 0.16f + 0.25f * Fbm(h.P * 0.1f, 2)); return t < 0.45f ? rosa.Mix("#E85C9C", 0.4f) : t < 0.52f ? hell : mango; });
		var hoehle = Box(7.2f, 7.2f, 14, 2.2f).Move(0, 77.5f, -110).Bump(p => 0.18f * Noise(p * 0.8f)).Paint(h => new Look("#FFC9D8", Stoff.Baiser).Mix("#C78BFF", 0.5f + 0.5f * Noise(h.P * 0.3f)));
		var rahmen = Fn(p => { var q = V(Max(Abs(p.X) - 2.1f, 0), Max(Abs(p.Y - 77.5f) - 2.1f, 0)); return (V(q.Length() - 2.0f, p.Z + 112.3f).Length() - 0.46f - 0.1f * Sin(Atan2(p.Y - 77.5f, p.X) * 22)) * 0.75f; }, V(-6, 72, -114), V(6, 83.5f, -110)).Paint(Farbe.Sahne);
		var form = sand.Add(riff.Add(guss, 0.05f), 1.0f, 0.25f).Add(sockel, 0.8f).Cut(hoehle, 0.3f).Add(rahmen, 0.12f);
		var land = new Land(form, V(-33.5f, 66, -226), V(33.5f, 95, -100.5f)) { Cell = 0.26f, Error = 0.02f, Tris = 150000, Tile = 32, Reach = 2, Thick = 1.5f };

		bool Beet(Hit h) => h.N.Y > 0.6f && h.P.Y < 84 && Abs(h.P.X - Weg(h.P.Z)) > 5.6f && Abs(h.P.X) < 27.5f && h.P.Z < -114.5f && Abs(h.P.Z - Tor) > 3.4f;
		bool Wand(Hit h) => Abs(h.P.X) > 26 && h.P.Y > 76 && h.P.Y < 88.5f && h.N.Y > -0.4f && h.N.Y < 0.6f && Abs(h.P.Z - Tor) > 3;
		land.Spots["faecher"] = new() { Dist = 5.2f, Where = h => Beet(h) && Abs(h.P.X) > 11 && Noise(h.P * 0.11f) > -0.12f, Small = 2.2f, Big = 3.8f, Align = 0.25f, Free = 0.8f };
		land.Spots["aeste"] = new() { Dist = 5.0f, Where = h => Beet(h) && Noise(h.P * 0.11f + V(7, 0, 0)) > 0.0f, Small = 1.5f, Big = 2.6f, Align = 0.3f, Free = 0.8f };
		land.Spots["roehren"] = new() { Dist = 6.5f, Where = h => Beet(h) && Noise(h.P * 0.1f + V(0, 0, 21)) > 0.05f, Small = 1.6f, Big = 2.8f, Align = 0.2f, Free = 0.8f };
		land.Spots["tang"] = new() { Dist = 3.6f, Where = h => Beet(h) && Abs(h.P.X) > 13 && Noise(h.P * 0.13f + V(3, 0, 40)) > 0.0f, Small = 1.6f, Big = 2.9f, Align = 0.1f, Free = 0.5f };
		land.Spots["kristalle"] = new() { Dist = 4.6f, Where = h => Wand(h) && Noise(h.P * 0.13f) > 0.0f, Small = 0.9f, Big = 1.7f, Align = 0.75f, Sink = 0.2f };
		land.Spots["wandfaecher"] = new() { Dist = 4.2f, Where = h => Wand(h) && Noise(h.P * 0.13f) < 0.02f, Small = 1.4f, Big = 2.4f, Align = 0.7f, Sink = 0.12f };
		land.Spots["kiesel"] = new() { Dist = 2.2f, Where = h => h.N.Y > 0.7f && h.P.Y < 82 && h.P.Z < -114 && Abs(Abs(h.P.X - Weg(h.P.Z)) - 5.2f) < 1.1f, Small = 0.6f, Big = 1.2f, Sink = 0.15f };
		land.Spots["streusel"] = new() { Dist = 0.8f, Where = h => h.P.Y > 91.5f && h.N.Y > 0.8f && Noise(h.P * 0.3f) > 0, Sink = 0, Most = 900 };

		var perlen = land.Rows["perlen"] = new(); // Lichterkette am Weg entlang zum Tor
		for (float z = -118; z > -192; z -= 4.6f)
			for (int s = -1; s <= 1; s += 2) perlen.Add(land.Drop(V(Weg(z) + s * 4.7f, 84, z), z * 40));
		foreach (var name in new[] { "tupfen", "kirschen", "donuts", "macarons" }) land.Rows[name] = new();
		for (int s = -1; s <= 1; s += 2)
			for (int i = 0; i < 24; i++)
			{
				float z = -125.5f - i * 4.1f - (s > 0 ? 1.7f : 0);
				if (z < -223 || Abs(z - Tor) < 3.5f) continue;
				var platz = land.Drop(V(s * (30.6f + 0.4f * Sin(i * 1.7f)), 97, z), i * 47);
				if ((i + s) % 7 == 3) land.Rows["donuts"].Add(Place.At(platz.Pos + V(-s * 0.4f, 0.8f, 0), V(-s * 1.1f, 0.75f, 0.25f), i * 60, 1.6f));
				else if ((i + s) % 7 == 5) land.Rows["macarons"].Add(platz with { Scale = 1.9f });
				else
				{
					float gross = 2.2f + 0.5f * Sin(i * 2.1f);
					land.Rows["tupfen"].Add(Place.At(platz.Pos - V(0, 0.1f, 0), Vector3.UnitY, i * 47, gross));
					if (i % 3 != 1) land.Rows["kirschen"].Add(Place.At(platz.Pos + V(0, 1.06f * gross, 0), V(0.1f * Sin(i), 1, 0), i * 70, 0.62f * gross));
				}
			}
		return land;
	}

	/// <summary>Riesenwaffel mit Tor (x ±10, y 66 bis 82): Sirup steht in den Vertiefungen, oben eine Sahnekrone mit Butter,
	/// unten wächst sie ins Riff. Höchste Stellen bündig mit den Kästen im Level.</summary>
	[Land("waffelwand")]
	static Land Wand()
	{
		var min = V(-33, 60, Tor - 4); var max = V(33, 114, Tor + 4);
		float Raster(float v) => Abs(Frac(v / 4 + 0.5f) - 0.5f) * 4; // Abstand zum nächsten Steg
		float Flach(Vector3 p)
		{
			var q = V(Abs(p.X) - 29.3f, Abs(p.Y - 85) - 22.3f); // außen rund
			float rand = V(Max(q.X, 0), Max(q.Y, 0)).Length() + Min(Max(q.X, q.Y), 0) - 0.7f;
			var t = V(Abs(p.X) - 8.4f, p.Y - 80.4f); // Tor mit runden Ecken
			return Max(rand, -(V(Max(t.X, 0), Max(t.Y, 0)).Length() + Min(Max(t.X, t.Y), 0) - 1.6f));
		}
		float Form(Vector3 p)
		{
			float steg = Min(Raster(p.X - 2), Raster(p.Y - 108)), flach = Flach(p);
			float dick = 1.5f - 0.66f * Smooth(0.3f, 0.9f, steg) - 0.05f * (1 - Smooth(0, 0.4f, steg)) - 0.55f * Smooth(-0.9f, 0, flach);
			return Max(flach, Abs(p.Z - Tor) - dick) * 0.62f;
		}
		float Pfuetze(Vector3 p) // je Vertiefung ein Würfelwurf, oben öfter
		{
			int x = (int)Floor((p.X - 2) / 4), y = (int)Floor((p.Y - 108) / 4);
			bool voll = Hash(x + 40, y + 40, p.Z > Tor ? 5 : 6) < Map(108 + y * 4, 90, 104, 0.12f, 0.62f) && y > -5;
			return Max(Flach(p) + 0.3f, Abs(p.Z - Tor) - (voll ? 1.17f + 0.05f * Noise(p * 0.7f) : 0.5f)) * 0.7f;
		}
		Look hell = new("#FFD48C", Stoff.Biskuit), mittel = new("#FFB055", Stoff.Biskuit), dunkel = new("#D27A34", Stoff.Biskuit), honig = new("#FFB63A", Stoff.Karamell);
		var waffel = Fn(Form, min, max).Bump(p => 0.045f * Fbm(p * 0.7f)).Paint(h =>
		{
			float steg = Min(Raster(h.P.X - 2), Raster(h.P.Y - 108)), unten = Smooth(80, 69, h.P.Y + 3 * Fbm(h.P * 0.2f));
			var ton = hell.Mix(mittel, 0.55f * Smooth(0.25f, 0.8f, steg) + 0.3f * Fbm(h.P * 0.4f));
			ton = ton.Mix(dunkel, 0.45f * Smooth(0.15f, 0.5f, Fbm(h.P * 0.12f + V(4, 0, 0))) + 0.5f * Smooth(0.5f, 0.9f, steg) * Smooth(0.9f, 0.5f, Abs(h.N.Z)) + 0.5f * Smooth(27.5f, 30, Abs(h.P.X)));
			return ton.Mix("#C08BE8", 0.7f * unten);
		});
		var sirup = Fn(Form, min, max).Grow(0.17f).Keep(Fn(p =>
		{
			float w = 0.5f + 0.5f * Sin(p.X * 0.95f + 1.4f * Sin(p.X * 0.37f)); w *= w;
			return (107.2f - 1.0f - 7.5f * w * (0.45f + 0.55f * Abs(Sin(p.X * 0.41f + 0.6f))) - p.Y) * 0.35f;
		}, min, max), 0.25f).Paint(honig);
		var pfuetzen = Fn(Pfuetze, min, max).Paint(honig);
		var butter = Box(7.5f, 1.9f, 3.4f, 0.5f).Turn(0, 14, 5).Move(-4, 110.4f, Tor + 0.2f).Paint(new Look("#FFE27A", Stoff.Guss));
		var schmelz = Egg(6.0f, 0.8f, 2.4f).Move(-4, 109.5f, Tor).Paint(new Look("#FFD24F", Stoff.Guss));
		// Sahnekante ums Tor, sie leuchtet dem Schwimmer entgegen
		float Kante(Vector3 p, float z)
		{
			var t = V(Abs(p.X) - 8.4f, p.Y - 80.4f);
			float d = V(Max(t.X, 0), Max(t.Y, 0)).Length() + Min(Max(t.X, t.Y), 0) - 2.15f;
			float lauf = t.X > t.Y ? p.Y : p.X;
			return (V(d, p.Z - z).Length() - 0.5f - 0.13f * Sin(lauf * 3.4f + Atan2(p.Z - z, d) * 2)) * 0.7f;
		}
		var kante = Fn(p => Min(Kante(p, Tor + 1.45f), Kante(p, Tor - 1.45f)), V(-13, 64, Tor - 3), V(13, 85, Tor + 3)).Paint(Farbe.Sahne);
		var krone = CreamRope(Curve.Of(60, t => V(-29.2f + 58.4f * t, 108.2f + 0.25f * Sin(t * 23), Tor)), 1.45f, 6, 2.6f);
		var fuss = CreamRope(Curve.Of(60, t => V(-29.2f + 58.4f * t, 90.05f + 0.1f * Sin(t * 40), Tor + 1.75f + 0.12f * Sin(t * 31))), 0.72f, 6, 2.6f);
		var form = waffel.Add(pfuetzen, 0.04f).Add(sirup, 0.05f).Add(krone, 0.12f).Add(schmelz.Add(butter, 0.4f), 0.1f).Add(fuss, 0.06f).Add(fuss.Move(0, 0, -Tor).Turn(0, 180, 0).Move(0, 0, Tor), 0.06f).Add(kante, 0.08f);
		var land = new Land(form, V(-31, 66, Tor - 3), V(31, 112.5f, Tor + 3)) { Cell = 0.16f, Error = 0.022f, Tris = 90000, Tile = 32, Thick = 1.5f };
		var lichter = land.Rows["lichter"] = new(); // Lichterkranz um das Tor, vorne
		for (int i = 0; i < 7; i++) for (int s = -1; s <= 1; s += 2) lichter.Add(Place.At(V(s * 11.6f, 70.5f + i * 1.75f, Tor + 1.45f), Vector3.UnitZ, 0, 1.15f));
		for (int i = -5; i <= 5; i++) lichter.Add(Place.At(V(i * 1.9f, 83.6f - 0.02f * i * i, Tor + 1.45f), Vector3.UnitZ, 0, 1.15f));
		// Bewuchs unter Wasser und Früchte in der Sahnekrone binden die Wand ins Riff und ans Ufer
		bool Riff(Hit h) => h.P.Y > 67 && h.P.Y < 87.5f && Abs(h.N.Z) > 0.8f && (Abs(h.P.X) > 14.5f || h.P.Y > 86);
		land.Spots["faecher"] = new() { Dist = 3.4f, Where = h => Riff(h) && Noise(h.P * 0.16f) + 0.05f * (78 - h.P.Y) > 0.1f, Small = 1.0f, Big = 1.9f, Align = 0.7f, Sink = 0.12f, Free = 0.5f };
		land.Spots["aeste"] = new() { Dist = 3.0f, Where = h => Riff(h) && Noise(h.P * 0.16f + V(9, 0, 0)) + 0.05f * (77 - h.P.Y) > 0.15f, Small = 0.8f, Big = 1.5f, Align = 0.75f, Sink = 0.1f, Free = 0.4f };
		land.Spots["kristalle"] = new() { Dist = 4.2f, Where = h => Riff(h) && Noise(h.P * 0.15f + V(0, 9, 0)) > 0.18f, Small = 0.7f, Big = 1.3f, Align = 0.85f, Sink = 0.2f };
		var frucht = land.Rows["kirschen"] = new(); var tupfen = land.Rows["tupfen"] = new();
		for (int i = 0; i < 15; i++)
		{
			float x = -26.6f + i * 3.8f;
			if (Abs(x + 4) < 5) continue;
			if (i % 2 == 0) tupfen.Add(Place.At(V(x, 109.2f, Tor), Vector3.UnitY, i * 47, 2.0f));
			else frucht.Add(Place.At(V(x, 109.4f, Tor), V(0.1f * Sin(i), 1, 0), i * 70, 2.1f));
		}
		return land;
	}

	/// <summary>Turm aus Schichttorte an beiden Enden der Waffelwand. y = 0 ist die Haut, der Fuß steht 24 m tiefer.</summary>
	[Model("lagune_turm")]
	static Model Turm()
	{
		Look kakao = new("#6B3A24", Stoff.Biskuit), minze = new("#8CC9BD", Stoff.Biskuit), beere = new("#EE8199", Stoff.Biskuit), flieder = new("#B78FD8", Stoff.Biskuit);
		float[] fugen = { -12, -5, 3.6f, 11.2f };
		var kern = Cyl(4.9f, 44, 0.5f).Up(-2).Bump(p => 0.07f * Fbm(p * 0.8f) + 0.12f * Sin(p.Y * 0.42f + 1)).Paint(h =>
			h.P.Y < fugen[0] ? kakao : h.P.Y < fugen[1] ? minze : h.P.Y < fugen[2] ? beere : h.P.Y < fugen[3] ? Farbe.Biskuit : flieder);
		var sahne = Each(4, i => Ring(4.75f, 0.62f).Stretch(1, 0.85f, 1).Bump(p => 0.1f * Sin(Atan2(p.Z, p.X) * 24 + p.Y * 3)).Up(fugen[i])).Paint(Farbe.Sahne);
		var guss = Cyl(5.12f, 44, 0.7f).Up(-1.8f).Keep(Fn(p =>
		{
			float a = Atan2(p.Z, p.X), w = 0.5f + 0.5f * Sin(a * 9 + 1.3f * Sin(a * 3));
			return (18.6f - 4.2f * w * w * (0.6f + 0.4f * Sin(a * 5 + 1)) - p.Y) * 0.5f;
		}, V(-6, 10, -6), V(6, 21, 6)), 0.35f).Paint(h => new Look("#FFB4CB", Stoff.Guss).Mix("#FFD9E3", Smooth(18, 20.2f, h.P.Y)));
		// Fenster mit warmem Licht, vorn und hinten
		Form Loch(float gross) => Fn(p => { var q = V(Abs(p.X), p.Y - 8.2f); return Max(q.Y > 0 ? q.Length() - gross : Max(q.X - gross, -q.Y - 1.5f - gross), 4.4f - Abs(p.Z)); }, V(-3, 4, -6), V(3, 11, 6));
		var rahmen = Loch(1.35f).Cut(Loch(0.92f)).Keep(Cyl(5.25f, 44, 0.3f)).Paint(Farbe.Sahne);
		var scheibe = Loch(1.0f).Keep(Cyl(5.0f, 44, 0.1f)).Paint(new Look("#FFD98A", Stoff.Licht));
		var kranz = Each(11, i => Dollop(0.95f, 1.75f, 2.1f).Move(4.05f * Cos(i * Tau / 11), 20.1f, 4.05f * Sin(i * Tau / 11)));
		var haube = Dollop(2.7f, 3.8f, 2.2f, 7).Up(20.1f);
		var kirsche = Ball(1.5f).Paint(h => Farbe.Kirsche.Mix("#8E0420", 0.5f * Smooth(0.3f, 1.2f, -h.P.Y))).Add(Tube(Curve.Through(V(0, 1.2f, 0), V(0.15f, 2.3f, 0), V(0.8f, 3.4f, 0)), 0.13f).Paint(new Look("#6E9A32", Stoff.Haut)), 0.06f).Move(0.1f, 24.4f, 0);
		return new(kern.Add(sahne, 0.12f).Add(guss, 0.05f) | rahmen | scheibe | kranz | haube | kirsche | Sprinkles(guss, 70, 0.62f, 5, h => h.P.Y > 15.5f && h.N.Y < 0.7f)) { Tris = 26000, Cell = 0.11f, Thick = 1.5f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Waffelbogen über dem Gegenstrom. y = 0 ist die Haut, die Füße stehen 22 m tiefer.</summary>
	[Model("lagune_bogen")]
	static Model Bogen()
	{
		var pfeiler = Cyl(1.22f, 31, 0.3f).Up(-7).Bump(p => { float a = Atan2(p.Z, p.X) * 8 / Tau; return 0.17f * (Pow(Tri(a + p.Y * 0.42f), 4) + Pow(Tri(a - p.Y * 0.42f), 4)); })
			.Paint(h => { float t = Frac(h.P.Y * 0.16f + Atan2(h.P.Z, h.P.X) / Tau); return new Look("#FFC76A", Stoff.Keks).Mix("#C9752C", t < 0.3f ? 0.8f : 0.2f * Smooth(0, 0.5f, Fbm(h.P * 0.5f))); });
		var ringe = Ring(1.45f, 0.42f).Up(1.2f).Bump(p => 0.09f * Sin(Atan2(p.Z, p.X) * 9 + p.Y * 3)).Paint(Farbe.Sahne) | Ring(1.45f, 0.42f).Up(-20.2f).Paint(new Look("#FF7D8F", Stoff.Zucker));
		var seite = pfeiler.Add(ringe, 0.08f).Move(13, 0, 0);
		var bahn = Curve.Of(48, t => V(Cos(t * Pi) * 13, 7.5f + Sin(t * Pi) * 4.6f, 0));
		var bogen = Tube(bahn, 1.25f).Bump(p => { var q = bahn.Find(p); float a = q.Angle * 6 / Tau, l = q.S * 0.42f; return 0.1f * (Pow(Tri(a + l), 3) + Pow(Tri(a - l), 3)); }).Paint(h => new Look("#FFC76A", Stoff.Keks).Mix("#C9752C", 0.3f + 0.4f * Fbm(h.P * 0.5f)));
		var schoko = Tube(bahn, 1.38f).Keep(Fn(p => { float x = p.X, y = 7.5f + 4.6f * Sqrt(Max(0, 1 - x * x / 169)); return (y - 0.1f - 0.55f * Sin(x * 1.6f + p.Z) - p.Y) * 0.5f; }, V(-16, 4, -3), V(16, 16, 3)), 0.12f).Paint(Farbe.Schoko);
		var mitte = Ball(1.35f).Move(0, 14.2f, 0).Paint(Farbe.Kirsche).Add(Tube(Curve.Through(V(0, 15.4f, 0), V(0.1f, 16.4f, 0), V(0.8f, 17.4f, 0)), 0.12f).Paint(new Look("#6E9A32", Stoff.Haut)), 0.05f) | Ring(1.1f, 0.55f).Up(13.4f).Bump(p => 0.12f * Sin(Atan2(p.Z, p.X) * 8 + p.Y * 3)).Paint(Farbe.Sahne);
		var oben = bogen.Add(schoko, 0.03f);
		return new(seite.MirrorX() | oben | mitte | Sprinkles(schoko, 70, 0.55f, 9, h => h.N.Y > 0.3f)) { Tris = 40000, Cell = 0.07f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Törtcheninsel: Boden bei y = 1 (Halbmesser 7,2), Ursprung = Höhe der Haut.</summary>
	[Model("lagune_insel")]
	static Model Insel()
	{
		var teig = Lathe(false, V(0, -2.2f), V(5.9f, -2.2f), V(7.5f, 1.05f), V(7.45f, 1.3f), V(7.05f, 1.32f), V(6.9f, 0.8f), V(0, 0.8f)).Grow(0.12f)
			.Bump(p => 0.17f * Cos(Atan2(p.Z, p.X) * 40) * Smooth(5.6f, 6.6f, V(p.X, p.Z).Length()) * Smooth(1.5f, 0.9f, p.Y) + 0.03f * Fbm(p * 1.5f))
			.Paint(h => new Look("#EFB45C", Stoff.Keks).Mix("#B5682A", 0.75f * Smooth(0.7f, 1.35f, h.P.Y) + 0.3f * Smooth(0, 0.5f, Fbm(h.P * 0.6f))));
		var spiegel = Cyl(6.95f, 0.5f, 0.12f).Up(0.76f).Paint(h =>
		{
			float r = V(h.P.X, h.P.Z).Length(), a = Atan2(h.P.Z, h.P.X);
			if (r > 5.55f + 0.18f * Sin(a * 14)) return new Look("#F0386B", Stoff.Gummi);
			return Guss.Mix("#FFB7C9", 0.75f * Smooth(0.55f, 0.95f, Sin(r * 2.2f - a * 3 + 0.8f * Fbm(h.P * 0.5f))));
		});
		return new(teig | spiegel) { Tris = 14000, Cell = 0.07f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Butterkeks als Stufe zur Insel, Oberseite bei y = 0,45.</summary>
	[Model("lagune_keks")]
	static Model Keks()
	{
		var zacken = Fn(p => { var q = V(Abs(p.X) - 1.72f, Abs(p.Z) - 1.12f); float d = V(Max(q.X, 0), Max(q.Y, 0)).Length() + Min(Max(q.X, q.Y), 0) - 0.1f - 0.07f * Abs(Sin((q.X > q.Y ? p.Z : p.X) * 7.5f)); return Max(d, Abs(p.Y) - 0.3f) * 0.8f; }, V(-2.2f, -0.6f, -1.6f), V(2.2f, 0.6f, 1.6f));
		var form = zacken.Grow(0.05f).Bump(p => -0.05f * Smooth(0.1f, 0.05f, V(Abs(Frac(p.X / 0.7f) - 0.5f) * 0.7f, Abs(Frac(p.Z / 0.62f) - 0.5f) * 0.62f).Length()) * (Abs(p.X) < 1.5f && Abs(p.Z) < 0.95f ? 1 : 0) + 0.012f * Fbm(p * 3))
			.Paint(h => Farbe.Keks.Mix(Farbe.KeksDunkel, 0.7f * Smooth(1.35f, 1.8f, Max(Abs(h.P.X), Abs(h.P.Z) + 0.62f)) + 0.2f * Fbm(h.P)));
		return new(form.Up(0.1f)) { Tris = 3200, Cell = 0.03f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Saite der Harfe, 9 m: gedrehter Zuckerfaden mit Blättchen und Perle. Einfärbbar.</summary>
	[Model("lagune_saite")]
	static Model Saite()
	{
		var weg = Curve.Of(60, t => V(0.24f * Sin(t * 9) * t, t * 8.7f, 0.2f * Cos(t * 7) * t));
		var faden = Tube(weg, t => 0.19f - 0.07f * t, 3, 0.4f, 34).Paint(h => Look.Tint(Stoff.Zucker, Mix(0.65f, 1, Smooth(0, 6, h.P.Y))));
		var blatt = Each(9, i => { float t = 0.12f + i * 0.09f; var p = weg.At(t); return Egg(0.42f - 0.02f * i, 0.055f, 0.17f).Move(0.42f, 0, 0).Turn(0, 0, 38).Turn(0, i * 137, 0).Move(p); }).Paint(Look.Tint(Stoff.Gummi, 0.9f));
		var fuss = Egg(0.55f, 0.28f, 0.55f).Bump(p => 0.05f * Cos(Atan2(p.Z, p.X) * 7)).Paint(Look.Tint(Stoff.Zucker, 0.55f));
		var perle = Ball(0.3f).Move(weg.At(1)).Paint(new Look("#FFF1F6", Stoff.Porzellan));
		return new(fuss.Add(faden, 0.12f).Add(blatt, 0.04f).Add(perle, 0.04f)) { Tris = 4600, Cell = 0.03f, Tint = "#35C7A6", Collide = Collide.None };
	}

	[Model("lagune_anemone")]
	static Model Anemone() => new(Lathe(false, V(0, -0.2f), V(0.95f, -0.2f), V(0.72f, 0.25f), V(0.78f, 0.55f), V(0.62f, 0.7f), V(0.4f, 0.55f), V(0, 0.5f)).Grow(0.06f).Bump(p => 0.045f * Cos(Atan2(p.Z, p.X) * 12))
		.Paint(h => Look.Tint(Stoff.Gummi, Map(h.P.Y, 0, 0.7f, 0.5f, 0.85f)))) { Tris = 1800, Tint = "#FF6F9A", Ground = false, Collide = Collide.None };

	/// <summary>Fangarme der Anemone, eigener Teil, damit sie sich zurückziehen können.</summary>
	[Model("lagune_anemone_arme")]
	static Model Arme() => new(Each(19, i =>
	{
		float a = i * 2.4f, r = Sqrt((i + 0.6f) / 19), hoch = 1.75f - 0.55f * r;
		var dir = V(Cos(a), 0, Sin(a));
		var weg = Curve.Through(dir * 0.42f * r, dir * (0.5f * r) + V(0, hoch * 0.45f, 0), dir * (0.95f * r) + V(0, hoch * 0.85f, 0), dir * (1.45f * r) + V(0, hoch, 0));
		return Tube(weg, t => 0.115f - 0.035f * t).Paint(h => Look.Tint(Stoff.Gummi, Map(h.P.Y, 0, 1.4f, 0.6f, 1)))
			.Add(Ball(0.15f).Move(weg.At(1)).Paint(new Look("#FFF6DC", Stoff.Guss)), 0.04f);
	}, 0.05f)) { Tris = 5200, Cell = 0.024f, Tint = "#FF6F9A", Ground = false, Collide = Collide.None };

	/// <summary>Lichtperle für Weg und Tor: Karamellkugel in einem Sahnekranz, leuchtet über glow.</summary>
	[Model("lagune_licht")]
	static Model Licht() => new(Ball(0.4f).Up(0.3f).Paint(new Look("#FFD25A", Stoff.Gummi)) | Ring(0.36f, 0.16f).Up(0.02f).Bump(p => 0.045f * Cos(Atan2(p.Z, p.X) * 8)).Paint(Farbe.Sahne)) { Tris = 2800, Cell = 0.018f, Ground = false, Collide = Collide.None };
}
