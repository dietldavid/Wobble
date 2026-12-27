class_name Terrasse
extends Walkable
## Rechteckiges Podest quer im Becken: oben begehbar (Gegner dürfen darauf stehen), an den Seiten fest.
## Vorn und hinten wächst Kandis aus der Schichttorte, oben liegt marmorierter Zuckerguss, der über die Kante tropft.

var size: Vector3 ## Breite, Höhe, Tiefe
var _tones: Array[Color]


## top = Mitte der Oberseite (Welt)
func _init(top: Vector3, area: Vector3, tones: Array[Color], rim := Color(1, 0.96, 0.9)) -> void:
	position = top
	size = area
	_tones = tones
	step_sound = "step"
	var box := BoxShape3D.new()
	box.size = Vector3(area.x, area.y - 0.12, area.z)
	add_body(box, Vector3(0, -area.y / 2.0 - 0.06, 0), LAYER_SOLID | LAYER_CAMERA)
	var m := Teig.Masse.new()
	m.add(Teig.block(Vector3(area.x, area.y - 0.6, area.z - 1.9)), Transform3D(Basis.IDENTITY, Vector3(0, -area.y / 2.0 - 0.3, 0)), tones[0].darkened(0.2), Teig.BISKUIT)
	for side: float in [1.0, -1.0]:
		_cake(m, side)
		_crystals(m, side)
	Riff.wet(Teig.show(self, m.mesh()))
	var ice := Teig.Masse.new()
	_icing(ice, rim)
	Teig.show(self, ice.mesh())
	_sprinkle()
	_growth()


## Schichttorte als Rückwand, einen halben Meter hinter der festen Form, damit der Kandis davor Platz hat. Die Böden tragen die Farben der Terrasse.
func _cake(m: Teig.Masse, side: float) -> void:
	var sea := Karte.HIGH - position.y
	var deep := maxf(-size.y, 73.0 - position.y)
	var marks: Array[float] = [-0.5, sea * 0.5 + 0.3, sea - 1.6, sea - 6.0, sea - 10.5, deep] # Fugen von oben nach unten, die Wasserlinie bleibt frei
	var nv := int(size.x / 0.6)
	for i in marks.size() - 1:
		var tone := ([Color(1.0, 0.8, 0.46), Color(0.97, 0.55, 0.6), Color(0.42, 0.92, 0.76), Color(0.8, 0.62, 0.95), Color(1.0, 0.7, 0.42)][i] as Color).lerp(_tones[i % 3], 0.2)
		var y0 := marks[i + 1]
		var y1 := marks[i]
		var bend := func(k: int, x: float) -> float: return 0.3 * sin(x * 0.21 + k * 1.9 + position.z) + 0.12 * sin(x * 0.7 + k) if k > 0 and k < marks.size() - 1 else 0.0
		m.sheet(4, nv, func(k: int, j: int) -> Vector3:
			var x := size.x * (float(j) / nv - 0.5)
			var f := k / 4.0
			var out := -0.5 - 0.22 * pow(absf(f * 2.0 - 1.0), 3.0) + 0.06 * sin(x * 1.9 + k * 2.1 + i) * sin(x * 0.8 - k + i)
			return Vector3(x, lerpf(y0 + bend.call(i + 1, x), y1 + bend.call(i, x), f), side * (size.z / 2.0 + out)), tone, Teig.BISKUIT, func(k: int, _j: int) -> float: return 0.55 + 0.45 * sin(clampf(k / 4.0, 0.12, 0.88) * PI), side > 0.0, func(k: int, j: int) -> Color:
				return tone.lerp(Color.WHITE, 0.1 + 0.1 * sin(j * 0.23 + i * 1.9 + k * 0.6)).darkened(maxf(0.0, 0.16 * sin(j * 0.15 + i * 2.7 - k * 0.8))))
		if i == 0:
			continue
		m.sheet(5, nv * 2, func(k: int, j: int) -> Vector3: # gespritzte Sahne in der Fuge
			var x := size.x * (j / (nv * 2.0) - 0.5)
			var a := PI * (k / 5.0 - 0.5)
			var r := 0.3 + 0.1 * sqrt(absf(sin(x * 2.6 + 0.5 * a)))
			return Vector3(x, y1 + bend.call(i, x) + sin(a) * r, side * (size.z / 2.0 - 0.8 + cos(a) * r * 1.35)), Teig.CREAM, Teig.SAHNE, func(_k: int, j: int) -> float: return 0.65 + 0.35 * sqrt(absf(sin(size.x * (j / (nv * 2.0) - 0.5) * 2.6))), side > 0.0)


## Kandis wächst in Drusen: über Wasser aus der Sahnefuge bis unter den Guss, unter Wasser vom Grund. Dazwischen bleibt die Torte zu sehen.
func _crystals(m: Teig.Masse, side: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position.z * 3.0 + side)
	var deep := maxf(-size.y, 73.0 - position.y)
	var sea := Karte.HIGH - position.y
	for low: bool in [false, true]:
		var x := -size.x / 2.0 + rng.randf_range(0.5, 2.0)
		while x < size.x / 2.0:
			var wide := rng.randf_range(2.2, 4.2)
			var from := deep if low else sea - rng.randf_range(1.6, 2.6)
			var tall := rng.randf_range(5.0, 11.5) if low else -from - rng.randf_range(0.3, 2.6)
			x += wide * 0.6
			for i in rng.randi_range(5, 7):
				var k := 0.0 if i == 0 else rng.randf_range(0.3, 1.0) * (1.0 if i % 2 == 0 else -1.0)
				var r := lerpf(1.4, 0.55, absf(k)) * rng.randf_range(0.85, 1.15)
				var high := tall * lerpf(1.0, 0.45, absf(k)) * rng.randf_range(0.85, 1.0)
				var tone := _tones[rng.randi() % _tones.size()].lerp(Color.WHITE, rng.randf_range(0.0, 0.3))
				var front := rng.randf_range(0.1, 0.5) # so weit steht die Spitze vor
				var back := -0.75 - 0.1 * r if not low else front - 0.3 # der Fuß steckt in der Torte
				var lean := atan2(front - back, high)
				var at := Vector3(x + k * wide * 0.6, from, side * (size.z / 2.0 + back - r * 0.8))
				m.add(Teig.kristall(r, high, tone, rng.randi(), 1.2), Transform3D(Basis(Vector3.BACK, -k * rng.randf_range(0.08, 0.26)) * Basis(Vector3.RIGHT, side * lean), at), Color(0, 0, 0, 0), Teig.KANDIS, 0.75)
			x += wide * 0.6 + rng.randf_range(1.0, 5.0)


## Eingebackenes überall, unter Wasser Korallen, Kandis und eine Lichterkette in der Sahnefuge.
func _growth() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position.z * 7.0)
	var sea := Karte.HIGH - position.y
	var deep := maxf(-size.y, 76.0 - position.y)
	var coral: Array = [Color("#ff7f9c"), Color("#ffa25e"), Color("#b58cff"), Color("#ffd36b"), Color("#5fd6d0")]
	var sorts := { # Modell: Anzahl je Seite, Größe, von, bis (Höhe), Neigung zur Wand, opt
		"koralle_faecher": [13, 1.5, deep, sea - 2.0, 0.75, {"tints": coral, "sway": 0.12, "far": 70.0}],
		"koralle_ast": [13, 1.25, deep, sea - 2.5, 0.8, {"tints": coral, "far": 70.0}],
		"koralle_roehre": [9, 1.2, deep, sea - 5.0, 0.6, {"tints": coral, "far": 70.0}],
		"kandis_mittel": [12, 1.2, deep, sea - 1.0, 0.8, {"tints": [Color("#ffb04a"), Color("#ff7fb0"), Color("#8fd8ff"), Color("#c9a8ff")], "far": 80.0}],
		"stadt_erdbeere": [9, 1.5, deep, -2.2, 0.0, {"far": 90.0}], "kirsche": [9, 1.3, deep, -2.2, 0.0, {"far": 90.0}],
		"stadt_keks": [7, 1.7, deep, -2.2, 0.0, {"far": 90.0}]}
	for kind: String in sorts:
		var w: Array = sorts[kind]
		var list: Array[Transform3D] = []
		for side: float in [1.0, -1.0]:
			for i: int in w[0]:
				var at := Vector3((i + rng.randf_range(0.1, 0.9)) / w[0] * size.x - size.x / 2.0, rng.randf_range(w[2], w[3]), side * (size.z / 2.0 - 0.45))
				var big: float = w[1] * rng.randf_range(0.75, 1.3)
				if w[4] > 0.0: # wächst heraus und biegt sich nach oben
					list.append(Transform3D(Basis(Vector3.RIGHT, side * PI / 2.0 * w[4]) * Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * big), at))
				else: # eingebacken, die Schauseite zeigt heraus
					var face := Basis(Vector3.UP, 0.0 if side > 0.0 else PI) * Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5))
					if kind == "stadt_keks":
						face *= Basis(Vector3.RIGHT, PI / 2.0)
					var flat := Vector3(1, 0.9, 1) if kind == "stadt_keks" else Vector3(1, 1, 0.75)
					at.y -= big * 0.5 if kind == "kirsche" else 0.0
					list.append(Transform3D(face * Basis.from_scale(flat * Teig.fit(kind, big)), at))
		Konfekt.scatter(self, kind, list, w[5])
	var lamps: Array[Transform3D] = []
	for side: float in [1.0, -1.0]:
		for i in 15:
			var x := (i - 7) * size.x / 15.5
			lamps.append(Transform3D(Basis(Vector3.RIGHT, side * PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.85), Vector3(x, sea - 6.0 + 0.3 * sin(x * 0.21 + 5.7 + position.z) + 0.12 * sin(x * 0.7 + 3.0), side * (size.z / 2.0 - 0.32))))
	Konfekt.scatter(self, "lagune_licht", lamps, {"glow": 2.4, "far": 90.0})


## Wie weit der Guss an dieser Stelle herunterläuft: runde Zungen, unregelmäßig verteilt.
func _drop(x: float, side: float) -> float:
	var q := (x + position.z * 3.1 + side * 71.0) / 1.15
	var out := 0.34 + 0.08 * sin(q * 1.7)
	for k: int in [-1, 0, 1]:
		var cell := floorf(q) + k
		var dice := absf(sin(cell * 12.9898) * 43758.5453)
		dice -= floorf(dice)
		var d := absf(q - cell - 0.25 - 0.5 * dice) / (0.3 + 0.22 * dice)
		if d < 1.0:
			out = maxf(out, 0.34 + (0.25 + 1.25 * dice * dice) * sqrt(1.0 - d * d))
	return out


func _icing(m: Teig.Masse, rim: Color) -> void:
	var half := size.z / 2.0
	var tint := _tones[1].lerp(Color.WHITE, 0.15)
	var tone := func(p: Vector3) -> Color:
		var q := Vector2(p.x, p.z + position.z)
		var bend := q.x * 0.34 + 1.5 * sin(q.y * 0.42 + q.x * 0.11) + 0.8 * sin(q.x * 0.23 - q.y * 0.3)
		var band := smoothstep(0.3, 0.75, sin(bend * 2.0) * 0.5 + 0.5)
		var by_edge := smoothstep(half - 1.1, half, absf(p.z))
		return rim.lerp(tint, clampf(band * 0.7 * (1.0 - by_edge) + by_edge * 0.35, 0.0, 0.92))
	var nu := maxi(6, int(size.z / 0.45))
	var nv := int(size.x / 0.45)
	var top := func(i: int, j: int) -> Vector3: return Vector3(size.x * (float(j) / nv - 0.5), 0.0, lerpf(half, -half, float(i) / nu))
	m.sheet(nu, nv, top, rim, Teig.GUSS, Callable(), true, func(i: int, j: int) -> Color: return tone.call(top.call(i, j)))
	var edge := [[0.0, 0.0], [0.2, -0.03], [0.36, -0.14], [0.44, -0.34], [0.46, -0.62], [0.42, -0.86], [0.3, -1.0], [0.1, -1.02]] # hinaus, hinab
	var fine := int(size.x / 0.13)
	for side: float in [1.0, -1.0]:
		var lip := func(i: int, j: int) -> Vector3:
			var x := size.x * (float(j) / fine - 0.5)
			var e: Array = edge[i]
			return Vector3(x, (e[1] as float) * (_drop(x, side) if i > 2 else 1.0), side * (half + e[0]))
		m.sheet(edge.size() - 1, fine, lip, rim, Teig.GUSS, Callable(), side < 0.0, func(i: int, j: int) -> Color: return (tone.call(lip.call(0, j)) as Color).lerp(rim, 0.2 + 0.08 * i))


func _sprinkle() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position.z)
	var list: Array[Transform3D] = []
	for i in int(size.x * size.z * 0.55):
		var x := rng.randf_range(-size.x, size.x) / 2.0
		if absf(x) < 5.0 and rng.randf() < 0.7: # die Laufbahn bleibt ruhig
			continue
		list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.9, 1.4)), Vector3(x, 0.0, rng.randf_range(-0.5, 0.5) * (size.z - 1.0))))
	Konfekt.scatter(self, "streusel", list, {"tints": [Color("#f0386b"), Color("#35c7a6"), Color("#ffd36b"), Color("#7a5cff"), Color("#ff9a4d")], "far": 60.0})


func edge_distance(pos: Vector3) -> float:
	var d := (pos - global_position).abs()
	return minf(size.x / 2.0 - d.x, size.z / 2.0 - d.z)


func height(_pos: Vector3) -> float:
	return global_position.y
