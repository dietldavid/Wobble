static class Muster
{
	[Model("muffin")]
	static Model Muffin()
	{
		// Papierförmchen: Profil um die Y-Achse gedreht, außen gefältelt
		var form = Lathe(false, V(0, 0), V(0.42f, 0), V(0.58f, 0.5f), V(0, 0.5f))
			.Bump(p => 0.025f * Cos(Atan2(p.Z, p.X) * 24) * Smooth(0.3f, 0.45f, V(p.X, p.Z).Length()))
			.Paint(Look.Tint(Stoff.Guss)); // einfärbbar im Spiel
		// Teig quillt über den Rand; Verlauf mit Mix, nicht mit new Look je Stelle
		var teig = Egg(0.66f, 0.42f, 0.66f).Up(0.6f).Bump(p => 0.03f * Fbm(p * 4))
			.Paint(h => Farbe.Biskuit.Mix(Farbe.BiskuitDunkel, Smooth(0.7f, 0.5f, h.P.Y)));
		var haube = Dollop(0.5f, 0.7f, 2.2f).Up(0.86f);
		var fest = form | teig.Add(haube, 0.04f); // | = harte Kante, Add(…, k) = weich verschmolzen
		var streusel = Sprinkles(haube, 24, 0.1f, 3, h => h.P.Y < 1.4f); // auf die Oberfläche gestreut
		var m = new Model(fest | streusel) { Tris = 4500, Tint = "#6FC8F0", Collide = Collide.Hull };
		m.Points["oben"] = Place.At(0, 1.55f, 0);
		return m;
	}
}
