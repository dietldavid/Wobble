# Modellier-Werkstatt

Formen werden in C# als Abstandsfunktionen beschrieben, zu Netzen gebacken und im Spiel über `Konfekt` eingesetzt.

```
bash tools/werk.sh backen                      Bereiche auflisten (jede Datei in modelle/ ist einer)
bash tools/werk.sh backen zutaten [donut …]    Bereich oder einzelne Modelle backen -> models/becken/<name>.res
bash tools/werk.sh backen stoffe               Stofftexturen, nur nach Änderung an kern/Textures.cs
bash tools/werk.sh schau donut macaron         Bild shots/schau.png; weitere Optionen oben in tools/schau.gd
```

Je Level eine eigene Datei `modelle/<bereich>.cs`, dann stört man sich nicht. Modellnamen gelten im ganzen Spiel, also eindeutig wählen. Einheit ist Meter, Y zeigt nach oben, Klecks ist rund 1,8 m groß.

## Vollständiges Beispiel

`tools/baecker/modelle/muster.cs`, gebacken mit `werk.sh backen muster`:

```csharp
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
```

```gdscript
Konfekt.model(self, "muffin", Vector3(0, 2, 0), {"tint": Color("#ff8fb0")})   # nur Bild
Konfekt.body(self, "muffin", Vector3(4, 2, 0), {"scale": 2.0, "hull": true})  # fest, zum Draufspringen
var top := Konfekt.point("muffin", "oben")                                    # Transform3D im Modell
```

## Formen (Mitte im Ursprung; r = Halbmesser, sonst volle Maße)

`Ball(r)` `Egg(rx,ry,rz)` (drei Halbmesser!) `Box(x,y,z,rund)` `Cyl(r,h,rund)` `Cone(unten,oben,h,rund)` `Cap(a,b,ra,rb)` `Ring(R,r)` `Prism(n,r,h,fase)`
`Tube(kurve, r | t=>r, lappen, tiefe, drall)` `Sweep(umriss,kurve,drall,größe)` `Lathe(glatt, punkte…)` (Punkt doppelt = Ecke) `Extrude(umriss,h,rund)`
`Crystal(r,h,seed)` `CrystalCluster(n,r,h,seed,look,spreizung)` (stehen auf y = 0) `Dollop(r,h,windungen)` `CreamRope(kurve,r)` `Sprinkle(l)` `Sprinkles(auf,n,l,seed,wo)`
`Hills((x,z)=>höhe,min,max)` `Fn(p=>abstand,min,max)` `Join(k, …)` `Each(n, i=>form, k)`
Umrisse: `Disk Rect Outline Blob Radial Star Heart Profile`. Kurven: `Curve.Through(…)` `.Loop` `.Line` `.Of(n,t=>punkt)` `.Circle(r)` `.Helix(r0,r1,h,windungen)`; `kurve.Find(p)` liefert `T S Dist Angle`.

- **Verbinden:** `a | b` harte Kante, `a - b` abziehen, `a & b` Schnitt; weich mit `a.Add(b,k)`, `a.Cut(b,k)`, `a.Keep(b,k)` (k in Metern).
- **Lage:** `Move Up Turn(x°,y°,z°) Aim(richtung) Scale Stretch Sit()` (`Sit` stellt auf den Boden).
- **Verformen:** `Grow(m) Hollow(wand) Bump(p=>m) Twist(°/m) Bend(radius) Warp(p=>p, reichweite)`.
- **Vervielfachen:** `MirrorX/Y/Z Around(n) Row(n,schritt) Strew(n,abstand,seed,(h,r)=>form)`; bei `Strew` zeigt Y der Form aus der Fläche heraus.
- **Rechnen:** `V Sin Cos Atan2 Mix Smooth(a,b,x) Clamp Map Keys Noise Fbm Ridge Cells Tri Frac`, Zufall mit `new Rng(seed)`.

## Farbe und Stoff

`.Paint(look)` oder `.Paint(h => look)`; `h.P` Ort, `h.N` Normale, `h.World`/`h.Up` nach allen Drehungen. `.Dye(maske,look)` färbt nur einen Bereich.
Stoffe: `Guss Gummi Zucker Sahne Biskuit Keks Waffel Schoko Kandis Karamell Metall Porzellan Sand Baiser Haut Licht`. Fertige Farben stehen unter `Farbe.…`.

- **Harte Farbgrenze:** zwei verschiedene Looks zurückgeben (`x > 0 ? rot : weiss`). Das Netz wird dort geschnitten.
- **Verlauf:** immer `look.Mix(farbe, t)` oder `.Lit(k)`. `new Look(...)` mit laufend anderer Farbe zerhackt das Netz, der Bäcker warnt dann.
- **Einfärbbar:** `Look.Tint(Stoff.Gummi)`, Grundfarbe über `Tint = "#…"` am Modell, im Spiel über `tint`.

## Modell

`new Model(form) { Tris, Cell, Tint, Collide = Mesh | Hull | None, Pivot, Points }`. `Cell` ist die Netzweite (ohne Angabe 1/110 der Länge); die kleinste Einzelheit sollte 3 Zellen breit sein.
**Bewegliche Teile** sind eigene Modelle um denselben Ursprung, das Scharnier liegt im Ursprung oder in `Pivot`. Vorlage: `muschel_unten`, `muschel_oben`, `perle`.
Die Meldung beim Backen zeigt die Güte: `Löcher` muss 0 sein, `Abweichung` unter etwa 1 % der Größe. Sonst `Tris` erhöhen.

## Gelände

Vorlage: `modelle/beispiel.cs`. `[Land("riff")]` liefert `new Land(form, min, max) { Cell, Error, Tris, Tile }`; außerhalb von min/max wird abgeschnitten.

- `land.Spots["name"] = new() { Dist, Where = h => …, Small, Big, Align, Sink, Tilt, Free, Most }` streut zufällig. `Free` hält Platz für spätere Listen frei.
- `land.Rows["name"] = new() { land.Drop(ort, drehung) with { Scale = 1.4f }, … }` setzt gezielt, etwa Tupfen am Rand.
- `land.Points["start"] = land.Drop(V(5, 12, 4))` legt eine benannte Stelle auf den Boden.

```gdscript
Konfekt.land(self, "riff")                                                       # Bild und Kollision
Konfekt.scatter(self, "saitentang", Konfekt.spots("riff", "tang"), {"sway": 0.15, "far": 90.0})
Konfekt.scatter(self, "streusel", Konfekt.spots("riff", "streusel"), {"tints": [Color("#ff4f7b"), Color("#4cc9f0")]})
for at in Konfekt.spots("riff", "kristalle"): Konfekt.body(self, "kandis_gross", Vector3.ZERO, {"xform": at})
```

`scatter` hat keine Kollision. Was so groß ist, dass Klecks dagegenläuft, einzeln mit `body` setzen.
Grobe Formen gehören ins Gelände (Zellen um 0,3 m), alles Feine und Scharfkantige als eigenes Modell darauf.

## Typische Fehler

- `Fn` und starkes `Warp`/`Bump` überschätzen den Abstand: Löcher oder Stufen. Ergebnis mit 0.6 bis 0.8 malnehmen.
- `Fn`-Kasten zu klein: Die Form wird gerade abgeschnitten.
- Löcher, die man nicht versteht: `BAECKER_SUCHE=1 bash tools/werk.sh backen …` nennt die Orte.
- Form steckt halb im Boden: `Sit()` vergessen.
