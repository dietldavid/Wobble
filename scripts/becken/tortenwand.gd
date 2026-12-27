class_name Tortenwand
extends Node3D
## Hohe Wand aus Schichttorte entlang einer Linie: schließt Buchten und Schluchten der unteren Schüssel ein.
## Punkte sind (x, Oberkante, z). Der Weg liegt in Laufrichtung der Linie rechts, die Torte links davon.

const SEA := Karte.LOW
const STEP := 1.5
## Schichten von unten nach oben: Abstand nach außen, Höhe (−1 Fuß … 0 Meer … 1 Oberkante), Farbe, Stoff.
## Bis über Kopfhöhe steht die Wand senkrecht, damit die feste Form genau zum Bild passt.
const LAYERS := [
	[-1.3, -1.0, Teig.COCOA, Teig.BISKUIT], [-0.7, -0.62, Teig.CREAM, Teig.SAHNE], [-0.8, -0.56, Color(0.55, 0.78, 0.74), Teig.BISKUIT], [-0.1, -0.24, Teig.CREAM, Teig.SAHNE],
	[-0.2, -0.18, Color(0.93, 0.5, 0.6), Teig.BISKUIT], [0.1, 0.2, Teig.CREAM, Teig.SAHNE], [0.0, 0.27, Teig.SPONGE, Teig.BISKUIT], [0.7, 0.58, Teig.CREAM, Teig.SAHNE],
	[0.5, 0.65, Color(0.72, 0.56, 0.84), Teig.BISKUIT], [1.5, 0.93, Teig.CREAM, Teig.SAHNE], [1.3, 1.0]]
const DEEP := 20.0
## Schmuck auf der Torte: Modell, Größe von/bis, Abstand vom Rand von/bis, Gewicht
const TOPPING := [["sahne_tupfen", 2.2, 4.6, 2.6, 9.0, 7], ["kirsche", 1.6, 2.6, 2.4, 6.0, 4], ["muffin", 3.0, 5.0, 4.0, 9.0, 3], ["macaron", 2.4, 3.6, 3.0, 8.0, 3], ["donut", 3.4, 5.4, 4.5, 9.5, 2],
	["zuckerstange", 6.0, 9.0, 3.0, 9.0, 2], ["kandis_gross", 3.5, 6.0, 4.0, 10.0, 2], ["haut_lutscher", 5.0, 7.0, 3.0, 8.0, 2], ["toertchen", 2.6, 4.0, 3.0, 8.0, 2]]
const TINTS := {"donut": [Color("#f0386b"), Color("#35c7a6"), Color("#8a4a22")], "macaron": [Color("#35c7a6"), Color("#ff8fb0"), Color("#b58cff"), Color("#ffd36b")], "kandis_gross": [Color("#ffb04a"), Color("#ff7fb0"), Color("#9ad7ff")]}

var wide := 13.0
var icing := Color(1.0, 0.7, 0.8)
var seed_ := 1
var _at := PackedVector3Array()
var _out := PackedVector3Array()
var _run := PackedFloat32Array() ## Meter bis hierher


func _init(points: Array, opt := {}) -> void:
	wide = opt.get("wide", wide)
	icing = opt.get("icing", icing)
	seed_ = opt.get("seed", seed_)
	var curve := Curve3D.new()
	curve.bake_interval = 0.5
	for i in points.size():
		var before: Vector3 = points[maxi(i - 1, 0)]
		var after: Vector3 = points[mini(i + 1, points.size() - 1)]
		var here: Vector3 = points[i]
		var dir := (after - before).normalized()
		curve.add_point(here, -dir * here.distance_to(before) * 0.33, dir * here.distance_to(after) * 0.33)
	var n := int(curve.get_baked_length() / STEP)
	for i in n + 1:
		_at.append(curve.sample_baked(curve.get_baked_length() * i / n, true))
		_run.append(curve.get_baked_length() * i / n)
	for i in n + 1: # über drei Meter gemittelt, damit sich die Schichten in den Ecken nicht falten
		var d := _at[mini(i + 2, n)] - _at[maxi(i - 2, 0)]
		_out.append(Vector3(d.z, 0, -d.x).normalized())


func _ready() -> void:
	_build()
	_topping()
	_solid()


func _point(j: int, off: float, y: float) -> Vector3:
	return Vector3(_at[j].x, 0, _at[j].z) + _out[j] * off + Vector3.UP * y


func _high(j: int, k: float) -> float:
	return SEA + (k * DEEP if k <= 0.0 else k * (_at[j].y - SEA))


func _build() -> void:
	var last := _at.size() - 1
	for from in range(0, last, 40): # in Stücken, damit die Sichtprüfung greift
		var n := mini(40, last - from)
		var m := Teig.Masse.new()
		for i in LAYERS.size() - 1:
			var a: Array = LAYERS[i]
			var b: Array = LAYERS[i + 1]
			var cream: bool = a[3] == Teig.SAHNE
			m.sheet(4, n, func(k: int, j: int) -> Vector3:
				var q := from + j
				var f := k / 4.0
				var s := _run[q]
				var wave := 0.22 * sin(s * 0.31 + i * 1.7) + 0.1 * sin(s * 0.83 + i)
				var off := lerpf(a[0], b[0], f) + 0.12 * sin(s * 1.9 + i * 2.3 + k)
				if cream: # Sahne quillt zwischen den Böden hervor
					off -= sin(f * PI) * (0.5 + 0.14 * sin(s * 1.3 + i))
				var y0 := _high(q, a[1]) + (wave if i > 0 else 0.0)
				var y1 := _high(q, b[1]) + (0.22 * sin(s * 0.31 + (i + 1) * 1.7) + 0.1 * sin(s * 0.83 + i + 1) if i < LAYERS.size() - 2 else 0.0)
				return _point(q, off, lerpf(y0, y1, f)), a[2], a[3], func(k: int, _j: int) -> float: return 1.0 if cream else 0.5 + 0.5 * sin(clampf(k / 4.0, 0.12, 0.88) * PI), true)
		# Zuckerguss läuft über die Kante
		var fine := 3
		m.sheet(6, n * fine, func(k: int, j: int) -> Vector3:
			var q := from + j / fine
			var t := float(j % fine) / fine
			var s := _run[q] + t * STEP
			var drop := 0.35 + 1.9 * pow(0.5 + 0.5 * sin(s * 1.55 + 1.6 * sin(s * 0.21)), 2.0) * (0.55 + 0.45 * sin(s * 0.47 + 1.0))
			var row: Array = [[3.6, 0.35], [2.3, 0.62], [1.35, 0.42], [0.85, -0.1], [0.78, -0.7 - drop * 0.6], [0.85, -1.15 - drop], [1.25, -1.3 - drop]][k]
			var u := _point(q, row[0], _at[q].y + row[1])
			return u if t == 0.0 else u.lerp(_point(q + 1, row[0], _at[q + 1].y + row[1]), t), icing, Teig.GUSS, func(k: int, _j: int) -> float: return 0.75 if k == 6 else 1.0)
		# Oberseite und Rücken
		m.sheet(5, n, func(k: int, j: int) -> Vector3:
			var q := from + j
			return _point(q, lerpf(3.6, wide, k / 5.0), _at[q].y + 0.35 + (0.35 * sin(_run[q] * 0.27 + k * 1.1) if k > 0 and k < 5 else 0.0) - (0.5 if k == 5 else 0.0)), icing, Teig.GUSS, Callable(), true)
		m.sheet(4, n, func(k: int, j: int) -> Vector3:
			var q := from + j
			return _point(q, wide + 0.9 * sin(k * 0.8), lerpf(_at[q].y - 0.15, SEA - 6.0, k / 4.0)), Teig.CREAM, Teig.BISKUIT, Callable(), true, func(k: int, _j: int) -> Color: return [icing, Teig.SPONGE, Teig.BERRY, Teig.SPONGE, Teig.COCOA][k])
		Teig.show(self, m.mesh())


func _topping() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var bag: Array[int] = []
	for i in TOPPING.size():
		for k: int in TOPPING[i][5]:
			bag.append(i)
	var spots := {}
	var s := 1.5
	var j := 0
	while s < _run[-1] - 1.5:
		while _run[j + 1] < s:
			j += 1
		var t: Array = TOPPING[bag[rng.randi() % bag.size()]]
		var size := rng.randf_range(t[1], t[2])
		var pos := _point(j, minf(rng.randf_range(t[3], t[4]), wide - 1.5), _at[j].y + 0.3)
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		if t[0] == "donut": # aufrecht in den Guss gesteckt
			turn = turn * Basis(Vector3.RIGHT, PI / 2 + rng.randf_range(-0.2, 0.2))
			pos.y += size * 0.3
		if not spots.has(t[0]):
			spots[t[0]] = [] as Array[Transform3D]
		(spots[t[0]] as Array[Transform3D]).append(Transform3D(turn.scaled(Vector3.ONE * Teig.fit(t[0], size)), pos))
		s += rng.randf_range(1.1, 3.0)
	for kind: String in spots:
		Konfekt.scatter(self, kind, spots[kind], {"tints": TINTS.get(kind, []), "shadow": false})
	var rim: Array[Transform3D] = [] # Sahnetupfen säumen die Kante
	for i in range(0, _at.size() - 1, 2):
		rim.append(Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3.ONE * Teig.fit("sahne_tupfen", 1.5 + 0.25 * sin(i * 2.1))), _point(i, 2.1, _at[i].y + 0.45)))
	Konfekt.scatter(self, "sahne_tupfen", rim, {"shadow": false})


## Feste Form: senkrechte Kästen, 20 m höher als die Torte. Darüber fliegt nur der Korken aus dem Flaschenturm.
func _solid() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
	body.collision_mask = 0
	for i in range(0, _at.size() - 1, 2):
		var a := _at[i]
		var b := _at[mini(i + 2, _at.size() - 1)]
		var d := Vector3(b.x - a.x, 0, b.z - a.z)
		var box := BoxShape3D.new()
		var top := maxf(a.y, b.y) + 20.0
		var low := SEA - 30.0
		box.size = Vector3(d.length() + 0.8, top - low, 2.0)
		var col := CollisionShape3D.new()
		col.shape = box
		col.transform = Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), Vector3(a.x + b.x, top + low, a.z + b.z) / 2 + _out[i] * 0.95)
		body.add_child(col)
	add_child(body)
