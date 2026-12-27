class_name Tortenwand
extends Node3D
## Hohe Wand aus Schichttorte entlang einer Linie: schließt Buchten und Schluchten der unteren Schüssel ein.
## Punkte sind (x, Oberkante, z). Der Weg liegt in Laufrichtung der Linie rechts, die Torte links davon.

const SEA := Karte.LOW ## üblicher Pegel; opt "sea" setzt einen anderen
const STEP := 1.5
const FINE := 4 ## so viele Netzspalten je STEP, der Guss doppelt so viele
const JAM := Color(0.9, 0.2, 0.34) ## dünne Lage Konfitüre teilt die hohen Böden
## Schichten von unten nach oben: Abstand nach außen, Höhe (−1 Fuß … 0 Meer … 1 Oberkante), Farbe, Stoff.
## Bis über Kopfhöhe steht die Wand senkrecht, damit die feste Form genau zum Bild passt.
const LAYERS := [
	[-1.3, -1.0, Color(0.56, 0.32, 0.2), Teig.BISKUIT], [-1.0, -0.8, Teig.CREAM, Teig.SAHNE], [-1.0, -0.765, Color(0.62, 0.36, 0.23), Teig.BISKUIT], [-0.7, -0.62, Teig.CREAM, Teig.SAHNE], [-0.8, -0.56, Color(0.55, 0.78, 0.74), Teig.BISKUIT], [-0.5, -0.42, JAM, Teig.GUMMI], [-0.5, -0.395, Color(0.62, 0.82, 0.76), Teig.BISKUIT],
	[-0.1, -0.24, Teig.CREAM, Teig.SAHNE], [-0.2, -0.18, Color(0.93, 0.5, 0.6), Teig.BISKUIT], [0.0, 0.02, JAM, Teig.GUMMI], [0.0, 0.045, Color(0.96, 0.6, 0.66), Teig.BISKUIT], [0.1, 0.2, Teig.CREAM, Teig.SAHNE],
	[0.0, 0.27, Teig.SPONGE, Teig.BISKUIT], [0.35, 0.42, JAM, Teig.GUMMI], [0.35, 0.445, Color(1.0, 0.84, 0.54), Teig.BISKUIT], [0.7, 0.58, Teig.CREAM, Teig.SAHNE],
	[0.5, 0.65, Color(0.72, 0.56, 0.84), Teig.BISKUIT], [0.95, 0.79, JAM, Teig.GUMMI], [0.95, 0.812, Color(0.78, 0.64, 0.88), Teig.BISKUIT], [1.5, 0.93, Teig.CREAM, Teig.SAHNE], [1.3, 1.0]]
const DEEP := 20.0
## Schmuck auf der Torte: Modell, Größe von/bis, Abstand vom Rand von/bis, Gewicht
const TOPPING := [["sahne_tupfen", 2.2, 4.6, 2.6, 9.0, 7], ["kirsche", 1.6, 2.6, 2.4, 6.0, 4], ["muffin", 3.0, 5.0, 4.0, 9.0, 3], ["macaron", 2.4, 3.6, 3.0, 8.0, 3], ["donut", 3.4, 5.4, 4.5, 9.5, 2],
	["zuckerstange", 6.0, 9.0, 3.0, 9.0, 2], ["kandis_gross", 3.5, 6.0, 4.0, 10.0, 2], ["haut_lutscher", 5.0, 7.0, 3.0, 8.0, 2], ["toertchen", 2.6, 4.0, 3.0, 8.0, 2]]
const TINTS := {"donut": [Color("#f0386b"), Color("#35c7a6"), Color("#8a4a22")], "macaron": [Color("#35c7a6"), Color("#ff8fb0"), Color("#b58cff"), Color("#ffd36b")], "stadt_macaron": [Color("#35c7a6"), Color("#ff8fb0"), Color("#b58cff"), Color("#ffd36b")], "kandis_gross": [Color("#ffb04a"), Color("#ff7fb0"), Color("#9ad7ff")]}

## In die Böden eingebacken: Modell, Größe von/bis, wie weit die Mitte vor der Wand liegt (Anteil der Größe), flach gedrückt, Gewicht
const BAKED := [["stadt_erdbeere", 1.7, 2.7, 0.02, 0.8, 4], ["stadt_keks", 1.7, 2.6, -0.04, 1.0, 3], ["kirsche", 1.1, 1.5, 0.0, 0.7, 4], ["stadt_macaron", 1.6, 2.2, -0.08, 0.8, 2]]

var sea := SEA
var wide := 13.0
var icing := Color(1.0, 0.7, 0.8)
var seed_ := 1
var _at := PackedVector3Array()
var _out := PackedVector3Array()
var _run := PackedFloat32Array() ## Meter bis hierher


func _init(points: Array, opt := {}) -> void:
	sea = opt.get("sea", sea)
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
	_baked()
	_solid()


func _point(j: int, off: float, y: float) -> Vector3:
	return Vector3(_at[j].x, 0, _at[j].z) + _out[j] * off + Vector3.UP * y


func _high(j: int, k: float) -> float:
	return sea + (k * DEEP if k <= 0.0 else k * (_at[j].y - sea))


## Ort zwischen zwei Stützpunkten: i in Schritten von STEP / n.
func _between(i: int, n: int, off: float, y: float) -> Vector3:
	var q := i / n
	var t := float(i % n) / n
	return _point(q, off, y) if t == 0.0 else _point(q, off, y).lerp(_point(q + 1, off, y), t)


func _along(list: PackedFloat32Array, i: int, n: int) -> float:
	return list[i / n] if i % n == 0 else lerpf(list[i / n], list[i / n + 1], float(i % n) / n)


## Zuckergussnasen: 0 zwischen zwei Nasen … 1 an der längsten Spitze, unten rund. s in Metern.
static func nose(s: float, pitch := 1.7, seed_x := 0.0) -> float:
	var c := floorf(s / pitch)
	var x := (s / pitch - c) * 2.0 - 1.0
	var tall := fposmod(sin(c * 12.9898 + seed_x) * 43758.5453, 1.0)
	return lerpf(0.22, 1.0, tall * tall) * smoothstep(0.02, 0.72, 0.5 + 0.5 * cos(PI * x))


func _wave(i: int, s: float) -> float:
	return 0.22 * sin(s * 0.31 + i * 1.7) + 0.1 * sin(s * 0.83 + i) if i > 0 and i < LAYERS.size() - 1 else 0.0


func _build() -> void:
	var last := _at.size() - 1
	var tops := PackedFloat32Array()
	for p in _at:
		tops.append(p.y)
	for from in range(0, last, 40): # in Stücken, damit die Sichtprüfung greift
		var n := mini(40, last - from)
		var m := Teig.Masse.new()
		for i in LAYERS.size() - 1:
			var a: Array = LAYERS[i]
			var b: Array = LAYERS[i + 1]
			var cream: bool = a[3] == Teig.SAHNE
			var jam: bool = a[3] == Teig.GUMMI
			var tone: Color = a[2]
			var rows := 4 if jam else 6
			m.sheet(rows, n * FINE, func(k: int, j: int) -> Vector3:
				var q := from * FINE + j
				var f := float(k) / rows
				var s := _along(_run, q, FINE)
				var tall := _along(tops, q, FINE) - sea
				var edge := sin(PI * f) # an den Kanten treffen sich alle Lagen im selben Punkt, sonst klafft ein Spalt
				var off := lerpf(a[0] + 0.1 * sin(s * 0.9 + i * 2.3), b[0] + 0.1 * sin(s * 0.9 + (i + 1) * 2.3), f) + 0.26 * (1.0 - sqrt(maxf(edge, 0.0)))
				if cream: # gespritzte Muscheln quellen zwischen den Böden hervor
					off -= edge * (0.34 + 0.3 * sqrt(absf(sin(PI * s / STEP + i))))
				elif jam:
					off -= 0.12 * edge * (1.0 + 0.8 * sin(s * 2.1 + i))
				else: # Boden: runde Kanten, in der Mitte krumig
					off -= edge * (0.09 * sin(s * 4.7 + k * 2.6 + i) * sin(s * 2.9 - k * 1.7) + 0.08 * sin(s * 1.7 + k * 0.9 + i * 3.1))
				var y0: float = sea + (a[1] * DEEP if a[1] <= 0.0 else a[1] * tall) + _wave(i, s)
				var y1: float = sea + (b[1] * DEEP if b[1] <= 0.0 else b[1] * tall) + _wave(i + 1, s)
				return _between(q, FINE, off, lerpf(y0, y1, f)), tone, a[3], func(k: int, j: int) -> float:
				if jam:
					return 0.85
				if cream:
					return 0.62 + 0.38 * sqrt(absf(sin(PI * _along(_run, from * FINE + j, FINE) / STEP + i)))
				return 0.5 + 0.5 * sin(clampf(float(k) / rows, 0.12, 0.88) * PI), true, Callable() if cream or jam else func(k: int, j: int) -> Color:
				var s := _along(_run, from * FINE + j, FINE) # wolkig gebräunt
				return tone.lerp(Color.WHITE, 0.1 + 0.1 * sin(s * 0.37 + i * 1.9 + k * 0.6)).darkened(maxf(0.0, 0.14 * sin(s * 0.23 + i * 2.7 - k * 0.8))))
		# Zuckerguss läuft in runden Nasen über die Kante
		var fine := FINE * 2
		m.sheet(9, n * fine, func(k: int, j: int) -> Vector3:
			var q := from * fine + j
			var s := _along(_run, q, fine)
			var drop := 0.7 + 3.1 * nose(s, 1.7, seed_) * (0.6 + 0.4 * sin(s * 0.19 + seed_))
			var row: Array = [[3.6, 0.35], [2.3, 0.62], [1.35, 0.42], [0.86, -0.1], [0.8, -0.1 - drop * 0.4], [0.78, -0.1 - drop * 0.7], [0.62, -0.1 - drop * 0.88], [0.68, -0.1 - drop], [0.95, -0.2 - drop], [1.35, -0.1 - drop]][k]
			return _between(q, fine, row[0], _along(tops, q, fine) + row[1]), icing, Teig.GUSS, func(k: int, _j: int) -> float: return [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.8, 0.55, 0.45][k])
		# Oberseite und Rücken. Nur sie werfen den Schatten der Wand: die fein gegliederte Vorderseite wäre viermal so teuer.
		var back := Teig.Masse.new()
		back.sheet(5, n, func(k: int, j: int) -> Vector3:
			var q := from + j
			return _point(q, lerpf(3.6, wide, k / 5.0), _at[q].y + 0.35 + (0.35 * sin(_run[q] * 0.27 + k * 1.1) if k > 0 and k < 5 else 0.0) - (0.5 if k == 5 else 0.0)), icing, Teig.GUSS, Callable(), true)
		back.sheet(4, n, func(k: int, j: int) -> Vector3:
			var q := from + j
			return _point(q, wide + 0.9 * sin(k * 0.8), lerpf(_at[q].y - 0.15, sea - 6.0, k / 4.0)), Teig.CREAM, Teig.BISKUIT, Callable(), true, func(k: int, _j: int) -> Color: return [icing, Teig.SPONGE, Teig.BERRY, Teig.SPONGE, Teig.COCOA][k])
		Teig.show(self, m.mesh(), Vector3.ZERO, {"shadow": false})
		Teig.show(self, back.mesh()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED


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


## Früchte, Kekse und Sahnerosetten in den hohen Böden, Streusel auf dem Guss. Alles flach, damit nichts in den Weg ragt.
func _baked() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + 77
	var bag: Array[int] = []
	for i in BAKED.size():
		for k: int in BAKED[i][5]:
			bag.append(i)
	var spots := {}
	for i in LAYERS.size() - 1:
		var a: Array = LAYERS[i]
		var b: Array = LAYERS[i + 1]
		if a[3] != Teig.BISKUIT or i == 0:
			continue
		var s := rng.randf_range(1.0, 6.0)
		var j := 0
		while s < _run[-1] - 1.0:
			while _run[j + 1] < s:
				j += 1
			var y0 := _high(j, a[1])
			var y1 := _high(j, b[1])
			var t: Array = BAKED[bag[rng.randi() % bag.size()]]
			var size := minf(rng.randf_range(t[1], t[2]), (y1 - y0) * 0.74)
			if size > 0.8:
				var z := -_out[j]
				var face := Basis(Vector3.UP.cross(z).normalized(), Vector3.UP, z) * Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5))
				if t[0] in ["stadt_keks", "sahne_tupfen", "stadt_macaron"]: # liegen im Kasten, hier schauen sie mit der Oberseite heraus
					face = face * Basis(Vector3.RIGHT, PI / 2)
				var flat := Vector3(1, 1, t[4]) if t[0] in ["stadt_erdbeere", "kirsche"] else Vector3(1, t[4], 1)
				var at := _point(j, lerpf(a[0], b[0], 0.5) - 0.05 - size * float(t[3]), lerpf(y0, y1, rng.randf_range(0.42, 0.58)) - (size * 0.5 if t[0] == "kirsche" else 0.0))
				if not spots.has(t[0]):
					spots[t[0]] = [] as Array[Transform3D]
				(spots[t[0]] as Array[Transform3D]).append(Transform3D(face * Basis.from_scale(flat * Teig.fit(t[0], size)), at))
			s += rng.randf_range(3.2, 8.5)
	for kind: String in spots:
		Konfekt.scatter(self, kind, spots[kind], {"tints": TINTS.get(kind, []), "shadow": false, "far": 130.0})
	var crumbs: Array[Transform3D] = []
	for i in int(_run[-1] * 2.2):
		var j := rng.randi() % (_at.size() - 1)
		crumbs.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, 0)).scaled(Vector3.ONE * Teig.fit("streusel", rng.randf_range(0.5, 0.75))), _point(j, rng.randf_range(1.2, 3.4), _at[j].y + 0.55).lerp(_point(j + 1, 2.0, _at[j].y + 0.55), rng.randf() * 0.6)))
	Konfekt.scatter(self, "streusel", crumbs, {"tints": [Color("#ff4f7b"), Color("#ffc93c"), Color("#37b6f6"), Color.WHITE, Color("#7fd94a"), Color("#b06cff")], "shadow": false, "far": 90.0})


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
		var low := sea - 30.0
		box.size = Vector3(d.length() + 0.8, top - low, 2.0)
		var col := CollisionShape3D.new()
		col.shape = box
		col.transform = Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), Vector3(a.x + b.x, top + low, a.z + b.z) / 2 + _out[i] * 0.95)
		body.add_child(col)
	add_child(body)
