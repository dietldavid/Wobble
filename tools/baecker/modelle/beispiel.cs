// Beispiel für ein begehbares Gelände: Riff aus Sinterterrassen mit Zuckerguss, Höhle, Bogen und Streupunkten.
static class Beispiel
{
	static readonly (float x, float z, float r, float y)[] Stufen = { (0, -15, 9.5f, 15), (-15, -13, 7.5f, 12), (13, -9, 7, 9.5f), (-8, -1, 7, 7.2f), (5, 4, 6.5f, 4.8f), (-18, 5, 5.5f, 4.2f), (17, 8, 5.5f, 3.2f), (-4, 13, 5, 2.4f) };

	/// <summary>Rand der Stufe i in Richtung a.</summary>
	static float Umriss(int i, float a)
	{
		float s = i * 1.7f;
		return Stufen[i].r * (1 + 0.1f * Sin(3 * a + s) + 0.05f * Sin(5 * a + s * 2.3f) + 0.02f * Sin(11 * a + s));
	}

	/// <summary>Eine Stufe: runder Beckenrand, darunter eine Hohlkehle, der Fuß läuft breit aus, oben ein flaches Becken.</summary>
	static Form Terrasse(int i)
	{
		var (x, z, r, y) = Stufen[i];
		return Fn(p =>
		{
			var q = V(p.X - x, p.Z - z);
			float a = Atan2(q.Y, q.X), tief = y - p.Y, aussen = Umriss(i, a);
			float rand = aussen + 0.45f * Exp(-(tief - 0.45f) * (tief - 0.45f) * 3) - 1.25f * Smooth(0.7f, 2.4f, tief) + 0.32f * Max(tief - 1.5f, 0);
			return SMax(q.Length() - rand, -(tief - 0.4f * Smooth(1.0f, 2.4f, aussen - q.Length())), 0.35f) * 0.75f;
		}, V(x - r - 7, -6, z - r - 7), V(x + r + 7, y + 0.3f, z + r + 7));
	}

	/// <summary>Zuckerguss auf der Stufe, läuft in Nasen über den Rand.</summary>
	static Form Guss(int i)
	{
		var (x, z, r, y) = Stufen[i];
		int nasen = (int)Round(Tau * r / 2.7f);
		var mitte = new[] { "#FFC4D6", "#FFDFA6", "#BFE9F5" }[i % 3];
		return Terrasse(i).Grow(0.16f).Keep(Fn(p =>
		{
			float a = Atan2(p.Z - z, p.X - x), welle = 0.5f + 0.5f * Sin(a * nasen + 1.4f * Sin(a * 3 + i));
			return (y - 0.75f - 1.0f * welle * welle * (0.65f + 0.35f * Sin(a * 5 + i)) - p.Y) * 0.6f;
		}, V(x - r - 4, y - 3, z - r - 4), V(x + r + 4, y + 2, z + r + 4)), 0.18f)
			.Paint(h => new Look("#FFF8EE", Stoff.Guss).Mix(mitte, Smooth(0.9f, 2.6f, Umriss(i, Atan2(h.P.Z - z, h.P.X - x)) - V(h.P.X - x, h.P.Z - z).Length())));
	}

	[Land("riff")]
	static Land Riff()
	{
		var bernstein = new Look("#FFAE3D", Stoff.Zucker); var rosa = new Look("#FF86AE", Stoff.Zucker); var weiss = new Look("#FFF4E4", Stoff.Zucker);
		var fels = Each(Stufen.Length, Terrasse, 0.7f)
			.Bump(p => 0.14f * Fbm(p * 0.7f) + 0.08f * Abs(Sin(p.Y * 3 + 2 * Noise(p * 0.4f))))
			.Paint(h => // scharfe Schichten: verschiedene Looks geben eine harte Kante
			{
				float t = Frac(h.P.Y * 0.21f + 0.22f * Fbm(h.P * V(0.12f, 0.2f, 0.12f), 2));
				return t < 0.42f ? bernstein : t < 0.52f ? weiss : t < 0.88f ? rosa : weiss;
			});
		var boden = Hills((x, z) => 0.6f + 1.1f * Noise(x * 0.09f, z * 0.09f) + 0.25f * Noise(x * 0.35f, z * 0.35f), V(-30, -5, -30), V(30, 4, 30)).Paint(Farbe.Sand);
		var gang = Curve.Through(V(4, 5.5f, 2), V(3, 6.8f, -6), V(-1, 7.6f, -14), V(-10, 8.6f, -16), V(-13, 9.4f, -7));
		var hoehle = Tube(gang, t => 2.1f + 0.3f * Sin(t * 9)).Bump(p => 0.25f * Noise(p * 0.8f)).Paint(h => new Look("#FFC9D8", Stoff.Baiser).Mix("#FF9CBC", 0.5f + 0.5f * Noise(h.P * 0.3f)));
		var stange = Curve.Through(V(12, 8, -4), V(13, 11.5f, 0.5f), V(15, 9.5f, 5), V(16.5f, 2, 8));
		var bogen = Tube(stange, 0.85f).Paint(h => { var q = stange.Find(h.P); return Frac((q.S * 2.2f + q.Angle) / Tau) < 0.45f ? new Look("#EE2F55", Stoff.Guss) : new Look("#FFF8EE", Stoff.Guss); });
		var form = boden.Add(fels, 1.2f, 0.4f).Add(Each(Stufen.Length, Guss), 0.05f).Cut(hoehle, 0.4f).Add(bogen, 0.25f);

		var land = new Land(form, V(-29.5f, -2.5f, -29.5f), V(29.5f, 22, 29.5f)) { Cell = 0.26f, Error = 0.03f, Tris = 70000, Tile = 30 };

		// Tupfen rund um die drei oberen Stufen wie der Rand einer Torte, mit Lücken für den Weg
		var luecken = new[] { V(-1.5f, -6), V(-8, -8), V(8, -5), V(11, -3) };
		var tupfen = land.Rows["tupfen"] = new(); var kirschen = land.Rows["kirschen"] = new();
		for (int i = 0; i < 3; i++)
		{
			var (x, z, r, y) = Stufen[i];
			int n = (int)Round(Tau * r / 2.0f);
			for (int k = 0; k < n; k++)
			{
				float a = k * Tau / n;
				var p = V(x + Cos(a) * (Umriss(i, a) - 0.8f), y + 2.5f, z + Sin(a) * (Umriss(i, a) - 0.8f));
				if (luecken.Any(l => (l - V(p.X, p.Z)).Length() < 2.8f) || form.D(p) < 0.6f) continue;
				var platz = land.Drop(p, k * 50) with { Scale = 1.45f };
				tupfen.Add(platz);
				if (k % 4 == 0) kirschen.Add(Place.At(platz.Pos + V(0, 1.62f, 0), Vector3.UnitY, k * 70, 0.75f));
			}
		}
		bool Boden(Hit h) => h.P.Y < 2.4f && h.N.Y > 0.8f;
		bool Wand(Hit h) => h.P.Y > 1.0f && h.N.Y is > -0.3f and < 0.6f && gang.Find(h.P).Dist > 3.4f && stange.Find(h.P).Dist > 1.6f && !Stufen.Any(s => h.P.Y < s.y + 0.3f && h.P.Y > s.y - 1.9f && Abs(V(h.P.X - s.x, h.P.Z - s.z).Length() - s.r) < 1.6f);
		land.Spots["kristalle"] = new() { Dist = 2.4f, Where = h => Wand(h) && Noise(h.P * 0.2f) > 0.06f, Align = 0.75f, Sink = 0.2f, Small = 0.5f, Big = 1.0f, Free = 0.7f };
		land.Spots["kandis"] = new() { Dist = 1.1f, Where = h => Wand(h) && Noise(h.P * 0.2f) > 0.0f, Align = 0.75f, Sink = 0.12f, Small = 0.5f, Big = 1.0f };
		land.Spots["korallen"] = new() { Dist = 2.4f, Where = h => Boden(h) && Noise(h.P * 0.16f) > 0.08f, Free = 0.8f, Small = 0.8f, Big = 1.5f, Align = 0.4f };
		land.Spots["tang"] = new() { Dist = 1.5f, Where = h => Boden(h) && Noise(h.P * 0.16f) < 0.02f && Noise(h.P * 0.3f + V(9, 0, 0)) > 0.05f, Small = 0.7f, Big = 1.4f, Align = 0.2f, Free = 0.4f };
		land.Spots["streusel"] = new() { Dist = 0.42f, Where = h => h.P.Y > 2 && h.N.Y > 0.9f && Noise(h.P * 0.35f) > 0.05f, Sink = 0, Most = 3000 };
		land.Points["start"] = land.Drop(V(5, 12, 4));
		land.Points["oben"] = land.Drop(V(0, 30, -15));
		return land;
	}
}
