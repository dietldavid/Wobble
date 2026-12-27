class_name Terrasse
extends Walkable
## Rechteckiges Podest quer im Becken: oben begehbar (Gegner dürfen darauf stehen), an den Seiten fest.
## Vorn und hinten stehen Kandiskristalle, oben liegt marmorierter Zuckerguss, der über die Kante tropft.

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
	m.add(Teig.block(Vector3(area.x, area.y - 0.6, area.z - 1.0)), Transform3D(Basis.IDENTITY, Vector3(0, -area.y / 2.0 - 0.3, 0)), tones[0].darkened(0.35), Teig.GUSS)
	for side: float in [1.0, -1.0]:
		_crystals(m, side)
	Teig.show(self, m.mesh())
	var ice := Teig.Masse.new()
	_icing(ice, rim)
	Teig.show(self, ice.mesh())
	_sprinkle()


## Zwei Reihen: hinten hohe bis unter den Guss, davor kurze.
func _crystals(m: Teig.Masse, side: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position.z * 3.0 + side)
	var deep := maxf(-size.y, 73.0 - position.y)
	for row in 2:
		var x := -size.x / 2.0
		while x < size.x / 2.0:
			var r := rng.randf_range(0.85, 1.5) if row == 0 else rng.randf_range(0.5, 1.0)
			x += r * 0.85
			var low := rng.randf_range(0.5, 1.5) if row == 0 else rng.randf_range(1.9, 5.5)
			var tone := _tones[rng.randi() % _tones.size()].lerp(Color.WHITE, rng.randf_range(0.0, 0.25))
			var at := Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)) * Basis.from_scale(Vector3(1, 1, 0.62)), Vector3(x, deep, side * (size.z / 2.0 + 0.34 - r * 0.62 + row * 0.1)))
			m.add(Teig.kristall(r, -deep - low, tone, rng.randi(), 1.0), at, Color(0, 0, 0, 0), Teig.KANDIS, 0.75)
			x += r * (0.75 if row == 0 else rng.randf_range(0.8, 2.6))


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


func _sprinkle
() -> void:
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
