// Modelle der Strömung (Abschnitt 4): was groß und nah an der Kamera vorbeizieht.
static class Strom
{
	/// <summary>Beschleunigungsring: Donut von 5,2 m, steht aufrecht, Loch entlang Z. Innen ein leuchtender Zuckerring.</summary>
	[Model("strom_ring")]
	static Model Tor()
	{
		var teig = Ring(1.86f, 0.74f).Stretch(1, 0.86f, 1).Bump(p => 0.022f * Fbm(p * 1.3f));
		var gebaeck = teig.Paint(h => Farbe.Biskuit.Mix("#C9782C", Smooth(0.12f, 0.36f, Abs(h.P.Y + 0.1f)) * 0.8f));
		float Saum(Vector3 p) { float a = Atan2(p.Z, p.X), r = V(p.X, p.Z).Length(); return r > 1.86f ? 0.05f + 0.17f * Sin(a * 9 + 1.3f * Sin(a * 2)) + 0.07f * Sin(a * 4 + 1) : 0.12f; }
		var guss = teig.Grow(0.085f).Keep(Fn(p => (Saum(p) - p.Y) * 0.75f, V(-3, -0.6f, -3), V(3, 1.2f, 3)), 0.14f).Paint(h => Look.Tint(Stoff.Guss, 0.94f + 0.06f * Sin(Atan2(h.P.Z, h.P.X) * 6)));
		var ganz = gebaeck.Add(guss, 0.03f);
		var licht = Ring(1.2f, 0.12f).Paint(new Look("#FFF0A8", Stoff.Licht));
		var perlen = Each(18, i => Ball(0.13f).Move(1.86f * Cos(i * Tau / 18), 0.74f, 1.86f * Sin(i * Tau / 18))).Paint(new Look("#FFF3C4", Stoff.Licht));
		return new((ganz | Sprinkles(ganz, 90, 0.34f, 8, h => h.P.Y > 0.4f && Abs(V(h.P.X, h.P.Z).Length() - 1.86f) > 0.36f) | licht | perlen).Turn(90, 0, 0)) { Tris = 16000, Cell = 0.045f, Tint = "#FF6F9C", Ground = false, Collide = Collide.None };
	}

	/// <summary>Donut am Rand der Schlucht: wie der aus dem Zutatenkasten, aber fein genug für zwei Meter Abstand zur Kamera.</summary>
	[Model("strom_donut")]
	static Model Donut()
	{
		var teig = Ring(0.6f, 0.31f).Stretch(1, 0.86f, 1).Bump(p => 0.012f * Fbm(p * 3));
		var gebaeck = teig.Paint(h => Farbe.Biskuit.Mix("#C9782C", Smooth(0.05f, 0.14f, Abs(h.P.Y + 0.04f)) * 0.85f));
		float Saum(Vector3 p) { float a = Atan2(p.Z, p.X), r = V(p.X, p.Z).Length(); return r > 0.6f ? 0.02f + 0.075f * Sin(a * 7 + 1.3f * Sin(a * 2)) + 0.03f * Sin(a * 3 + 1) : 0.05f + 0.04f * Sin(a * 4); }
		var guss = teig.Grow(0.042f).Keep(Fn(p => (Saum(p) - p.Y) * 0.75f, V(-1.1f, -0.2f, -1.1f), V(1.1f, 0.5f, 1.1f)), 0.06f).Paint(Look.Tint(Stoff.Guss));
		var ganz = gebaeck.Add(guss, 0.015f);
		return new((ganz | Sprinkles(ganz, 50, 0.14f, 8, h => h.P.Y > 0.18f)).Sit()) { Tris = 14000, Cell = 0.014f, Tint = "#FF6F9C", Collide = Collide.None };
	}

	/// <summary>Riesige Kaugummikugel, Radius 4: gewundene Streifen, Streusel und zwei Bissspuren.</summary>
	[Model("strom_kugel")]
	static Model Kugel()
	{
		var kugel = Ball(4).Bump(p => 0.05f * Fbm(p * 0.7f));
		foreach (var (a, b) in new[] { (0.6f, 0.4f), (3.7f, -0.7f) })
		{
			var mitte = V(Cos(a) * Cos(b), Sin(b), Sin(a) * Cos(b)) * 4.35f;
			kugel = kugel.Cut(Each(5, i => Ball(0.62f).Move(mitte + V(Sin(i * 1.26f), Cos(i * 1.26f), Sin(i * 2.5f) * 0.4f) * 0.62f)), 0.12f);
		}
		Look rosa = new("#FF4F93", Stoff.Gummi), hell = new("#FFE3EC", Stoff.Gummi), rot = new("#E62A6B", Stoff.Gummi);
		var bemalt = kugel.Paint(h =>
		{
			if (h.P.Length() < 3.86f) return rot;
			float t = Frac(Atan2(h.P.Z, h.P.X) * 5 / Tau + 0.55f * Sin(h.P.Y * 0.42f) + h.P.Y * 0.11f);
			return Abs(h.P.Y) > 3.72f || t < 0.3f ? hell : rosa;
		});
		return new(bemalt | Sprinkles(bemalt, 80, 0.62f, 3)) { Tris = 14000, Cell = 0.085f, Ground = false, Collide = Collide.None };
	}

	/// <summary>Tellerkoralle: drei gewellte Teller übereinander, wächst aus einer Wand nach +Z. Einfärbbar.</summary>
	[Model("strom_teller")]
	static Model Teller()
	{
		Form Scheibe(float r, float y, float z, int salz)
		{
			float Rand(float a) => r * (1 + 0.1f * Sin(a * 5 + salz) + 0.05f * Sin(a * 9 + salz * 2));
			return Fn(p =>
			{
				float a = Atan2(p.Z - z, p.X), q = V(p.X, p.Z - z).Length(), k = q / r;
				float mitte = y + 0.36f * r * k * k + 0.07f * r * Sin(a * 7 + salz) * k * k; // Schale, am Rand gewellt
				return SMax(q - Rand(a), Abs(p.Y - mitte) - 0.055f - 0.05f * (1 - k), 0.07f) * 0.6f;
			}, V(-r * 1.4f, y - 0.4f, z - r * 1.4f), V(r * 1.4f, y + r * 0.7f, z + r * 1.4f)).Paint(h =>
			{
				float q = V(h.P.X, h.P.Z - z).Length() / r;
				return Look.Tint(Stoff.Zucker, 0.72f + 0.2f * Smooth(0.2f, 0.8f, q)).Mix("#FFF6E8", 0.85f * Smooth(0.9f, 1.02f, q));
			});
		}
		var stamm = Egg(0.5f, 0.8f, 0.45f).Move(0, 0.1f, 0.1f).Paint(Look.Tint(Stoff.Zucker, 0.7f));
		return new(stamm.Add(Scheibe(1.0f, -0.35f, 0.62f, 1), 0.15f).Add(Scheibe(0.78f, 0.2f, 0.42f, 4), 0.12f).Add(Scheibe(0.52f, 0.68f, 0.3f, 7), 0.1f)) { Tris = 5200, Cell = 0.028f, Tint = "#FF8FA8", Ground = false, Collide = Collide.None };
	}

	/// <summary>Zuckerperle, 1 m groß, einfärbbar.</summary>
	[Model("strom_perle")]
	static Model Perle() => new(Ball(0.5f).Paint(Look.Tint(Stoff.Guss))) { Tris = 420, Cell = 0.05f, Tint = "#FF6F9C", Ground = false, Collide = Collide.None };

	/// <summary>Wandlampe: Bonbon in einer Sahnemuschel, wächst aus einer Wand nach +Z.</summary>
	[Model("strom_lampe")]
	static Model Lampe()
	{
		var schale = Fn(p =>
		{
			float a = Atan2(p.Y, p.X), q = V(p.X, p.Y).Length(), r = 0.62f * (1 + 0.09f * Abs(Cos(a * 5)));
			return SMax(q - r, Abs(p.Z - 0.12f - 0.55f * q * q) - 0.07f - 0.03f * Abs(Cos(a * 5)), 0.06f) * 0.7f;
		}, V(-0.8f, -0.8f, -0.2f), V(0.8f, 0.8f, 0.7f)).Paint(Farbe.Sahne);
		return new(schale | Ball(0.36f).Move(0, 0, 0.36f).Paint(new Look("#FFD25A", Stoff.Gummi))) { Tris = 3000, Cell = 0.02f, Ground = false, Collide = Collide.None };
	}
}
