extends Abschnitt
## Strömung: Stromschnelle durch eine Schlucht aus Schichttorte. Unten reißender Strom, oben Bobbahn, ein
## Tipp auf Stampfen wechselt. Aufbau: zwei Lektionen, Slalom, Schanze, Schokoröhre, Weggabelung, dann
## schaut die Kamera zurück auf die Kaugummikugel; zum Schluss der Sprung in die untere Schüssel.

const STOPS := [ # Punkt, halbe Breite, Querneigung; bis zum Rand der Schüssel (z = -410) knapp unter dem Pegel, damit keine Stufe entsteht
	[Vector3(0, 89.85, -392), 7.0], [Vector3(0, 89.8, -409), 6.4], [Vector3(0, 88.7, -424), 6.0], [Vector3(16, 85.5, -478), 5.0, -9.0], [Vector3(-14, 82, -540), 5.0, 10.0],
	[Vector3(-34, 79, -600), 5.0, -8.0], [Vector3(6, 75.5, -650), 5.0, -12.0], [Vector3(38, 72.5, -704), 5.5, 6.0], [Vector3(22, 69.5, -764), 5.5, 12.0],
	[Vector3(-18, 67, -812), 5.5, 8.0], [Vector3(-10, 65, -862), 6.0, -6.0], [Vector3(0, 64.2, -905), 8.0]]

## Meter auf der Bahn: O = Schranke oben (abtauchen), U = Gitter unten (fest), L/R/M = Pfeiler
const PLAN := [[64, "O"], [100, "U"], [130, "O"], [156, "L"], [172, "R"], [232, "U"], [252, "O"],
	[278, "O"], [297, "U"], [316, "O"], [362, "<O"], [362, ">U"], [382, "<O"], [382, ">U"], [522, "U"], [541, "O"]]
const RAMPS: Array[Vector3] = [Vector3(188, 11, 2.3), Vector3(338, 9, 1.7), Vector3(553, 11, 2.4)] ## s, Länge, Höhe
const RINGS: Array[Vector3] = [Vector3(207, 0, 3.7), Vector3(331, 0, 1.0), Vector3(372, -3.5, -2.0), Vector3(372, 3.5, 1.0), Vector3(396, 0, 1.0), Vector3(569, 0, 3.6)] ## s, x, h
const TUBE := Vector2(262, 330)
const FORK := Vector2(346, 392)
const CHASE := Vector2(408, 500)
const REST := [[Vector2(212, 0), Karte.SOLID], [Vector2(400, 0), Karte.SOLID]] ## Rückkehrpunkte
const PACE := [16.0, 18.0, 20.0]

var fluss: Fluss
var kugel: Kugel
var track: Bahn
var rings: Array[Dictionary] = []
var hoops: Array[MeshInstance3D] = [] ## Leuchtringe der Schokoröhre, einer je Ton
var crowd: Publikum
var _heard := 0
var _taught := 0


func build() -> void:
	song = "becken_strom"
	track = Bahn.new(STOPS)
	fluss = Fluss.new(level, track)
	add_child(fluss)
	add_child(Fluss.Rinne.new(track, level.sea_high.solid))
	fluss.exit_push = Vector3(0, 7.5, -23)
	fluss.land_y = Karte.LOW + 0.5
	fluss.ramps = RAMPS
	fluss.ended.connect(func() -> void: level.last_ride_end = Waves.time)
	fluss.flipped.connect(func(_on: bool) -> void: _taught += 1)
	var points := []
	for s in range(0, int(track.length), 40):
		points.append(track.at(s))
	lay_path(points)
	_canyon()
	_water()
	for entry: Array in PLAN:
		_hurdle(entry[1], entry[0])
	_ramps()
	_tube()
	_fork()
	_rings()
	_money()
	_scenery()
	_garden()
	_inlay()
	_fans()
	for stop: Array in REST:
		var s: float = stop[0].x
		var r := rast(track.at(s, track.half(s) + 1.5, 1.0), track.at(s, 0.0, 0.3), atan2(-track.dir(s).x, -track.dir(s).z), stop[1])
		r.near = 11.0
	kugel = Kugel.new(fluss, CHASE.x, CHASE.y)
	add_child(kugel)


# --- Schlucht ---

## Wie hoch die Wand hier ist: an Aussichtsstellen niedrig, dazwischen steil.
func _tall(s: float) -> float:
	var h := 0.55 + 0.45 * sin(s * 0.027 + 0.6) * sin(s * 0.011 + 1.0)
	h *= 1.0 - 0.75 * exp(-pow((s - 212.0) / 26.0, 2.0)) # Schanze mit Aussicht
	h *= smoothstep(0.0, 45.0, s) * smoothstep(573.0, 535.0, s)
	return clampf(h, 0.08, 1.0)


## Schichten der Schlucht von unten nach oben: Abstand von der Bahnkante, Höhe (bei voller Wand), Farbe, Stoff, Nummer der
## Welle in _rim, zweite Farbe (die Böden unter Wasser wechseln entlang der Bahn).
const JAM := Color(0.92, 0.2, 0.36)
const LAYERS := [[0.75, -7.6, Teig.COCOA, Teig.BISKUIT, 0], [0.95, -5.75, JAM, Teig.GUMMI, 1], [0.95, -5.4, Color(1.0, 0.58, 0.66), Teig.BISKUIT, 1, Color(0.8, 0.62, 0.97)], [1.0, -3.4, Teig.CREAM, Teig.SAHNE, 2],
	[0.95, -2.75, Color(0.4, 0.92, 0.76), Teig.BISKUIT, 3, Color(1.0, 0.8, 0.44)], [1.0, -0.75, Teig.CREAM, Teig.SAHNE, 4], [1.0, 0.3, JAM, Teig.GUMMI, 4], [1.0, 0.7, Teig.BERRY, Teig.BISKUIT, 4], [2.3, 3.4, Teig.CREAM, Teig.SAHNE, 5],
	[2.1, 4.3, Teig.SPONGE, Teig.BISKUIT, 6], [3.6, 7.4, Teig.CREAM, Teig.SAHNE, 7], [3.3, 8.3, Teig.COCOA, Teig.BISKUIT, 8], [4.9, 11.0, Color(1.0, 0.7, 0.78), Teig.GUSS, 9], [4.2, 12.2, Color(1.0, 0.74, 0.8), Teig.GUSS, 10],
	[9.5, 12.6, Teig.SPONGE, Teig.BISKUIT, 11], [12.0, -9.0, Teig.SPONGE, Teig.BISKUIT, 12]]


func _canyon() -> void:
	var chunk := 72
	for start in range(0, int(track.length), chunk):
		var end := minf(start + chunk, track.length)
		for side: float in [-1.0, 1.0]:
			var m := Teig.Masse.new()
			for i in LAYERS.size() - 1:
				_layer(m, i, start, end, side)
			var s := start + 12.0
			while s < end: # Zuckerstangen gliedern die Wand, oben ragt eine Kirsche aus dem Strom
				m.add(Zuckerstange.mesh(8.7, 0.4, 0.95), Transform3D(track.frame(s), track.at(s, side * (track.half(s) + 0.95), -7.6)), Color(0, 0, 0, 0), Teig.ZUCKER)
				m.add(Kit.sphere(0.62), Transform3D(track.frame(s), track.at(s, side * (track.half(s) + 0.95), 1.3)), Color(0.9, 0.06, 0.18), Teig.GUMMI)
				s += 24.0
			Riff.wet(Teig.show(self, m.mesh()))
	var posts := Teig.Masse.new() # zwei dicke Zuckerstangen fassen das offene Ende am Wasserfall ein
	for side: float in [-1.0, 1.0]:
		var s := track.length - 0.5
		posts.add(Zuckerstange.mesh(10.4, 0.95, 2.4), Transform3D(track.frame(s), track.at(s, side * (track.half(s) + 1.1), -8.4)), Color(0, 0, 0, 0), Teig.ZUCKER)
		posts.add(Kit.sphere(1.4), Transform3D(track.frame(s), track.at(s, side * (track.half(s) + 1.1), 2.9)), Color(0.9, 0.06, 0.18), Teig.GUMMI)
	Riff.wet(Teig.show(self, posts.mesh()))
	var bed := Teig.Masse.new()
	var n := int(track.length / 2.0)
	bed.sheet(10, n, func(i: int, j: int) -> Vector3:
		var s := track.length * j / n
		var k := i / 5.0 - 1.0
		return track.at(s, k * (track.half(s) + 0.9), _dune(s) - 7.4 - 0.7 * (1.0 - k * k) + 0.25 * sin(s * 0.7 + i)), Color(0.98, 0.82, 0.58), Teig.SAND)
	Teig.show(self, bed.mesh(), Vector3.ZERO, {"shadow": false})


## Sandhügel am Anfang der Bahn: deckt die Lippe der oberen Schüssel zu, die sonst durch den Grund stößt.
func _dune(s: float) -> float:
	return 2.1 * exp(-pow((s - 20.0) / 6.5, 2.0))


## Eine Schicht: Böden mit runden Kanten und Krume, dazwischen gespritzte Sahne und eine dünne Lage Konfitüre.
func _layer(m: Teig.Masse, i: int, start: float, end: float, side: float) -> void:
	var a: Array = LAYERS[i]
	var b: Array = LAYERS[i + 1]
	var cream: bool = a[3] == Teig.SAHNE
	var jam: bool = a[3] == Teig.GUMMI
	var deep: bool = a[1] < 0.5
	var cake: bool = a[3] == Teig.BISKUIT and i < LAYERS.size() - 2
	var up := 2 if jam else 5 if deep else 4
	var along := maxi(int((end - start) / 1.4), 1) * (2 if deep else 1) # gleiches Raster in allen Schichten, sonst klaffen die Fugen
	var other: Color = a[5] if a.size() > 5 else a[2]
	m.sheet(up, along, func(k: int, j: int) -> Vector3:
		var s := lerpf(start, end, float(j) / along)
		var f := float(k) / up
		var at := _rim(a, s, a[4]).lerp(_rim(b, s, b[4]), f)
		var edge := sqrt(sin(PI * clampf(f, 0.0, 1.0)))
		at.x += 0.22 * (1.0 - edge if cream or jam or cake else 1.0) # an den Fugen treffen sich alle Schichten in derselben Tiefe
		if cream: # quillt in Muscheln zwischen den Böden hervor
			at.x -= sin(f * PI) * (0.3 + 0.24 * sqrt(absf(sin(s * 1.45 + i))))
		elif jam:
			at.x -= 0.1 * sin(f * PI) * (1.0 + 0.8 * sin(s * 2.1 + i))
		elif cake:
			at.x -= edge * edge * (0.1 * sin(s * 2.3 + k * 2.6 + i) * sin(s * 1.1 - k * 1.7) + 0.07 * sin(s * 0.9 + k * 0.9 + i * 3.1))
		return track.at(s, side * (track.half(s) + at.x), at.y), a[2], a[3], func(k: int, j: int) -> float:
			if jam or not (cream or cake):
				return 1.0
			if cream:
				return 0.68 + 0.32 * sqrt(absf(sin(lerpf(start, end, float(j) / along) * 1.45 + i)))
			return 0.5 + 0.5 * sin(clampf(float(k) / up, 0.12, 0.88) * PI), side < 0.0, func(k: int, j: int) -> Color:
				if not cake:
					return a[2]
				var s := lerpf(start, end, float(j) / along)
				return (a[2] as Color).lerp(other, smoothstep(-0.5, 0.5, sin(s * 0.024 + i))).lerp(Color.WHITE, 0.09 + 0.09 * sin(s * 0.37 + i * 1.9 + k * 0.6)).darkened(maxf(0.0, 0.14 * sin(s * 0.23 + i * 2.7 - k * 0.8))))


## Punkt einer Schichtgrenze: Abstand von der Bahnkante und Höhe, leicht gewellt.
func _rim(layer: Array, s: float, i: int) -> Vector2:
	var h: float = layer[1]
	if h > 0.8:
		h = 0.8 + (h - 0.8) * _tall(s) + 0.3 * sin(s * 0.21 + i * 1.3) * _tall(s)
	elif h < -1.0 and h > -7.0:
		h += 0.2 * sin(s * 0.19 + floorf(h) * 1.3)
	return Vector2(layer[0] * lerpf(0.75, 1.0, _tall(s)) + 0.25 * sin(s * 0.33 + i * 2.1), h)


## Wie weit die Wand in dieser Höhe hinter der Bahnkante steht.
func _wall_at(s: float, h: float) -> float:
	for i in LAYERS.size() - 2:
		var a := _rim(LAYERS[i], s, LAYERS[i][4])
		var b := _rim(LAYERS[i + 1], s, LAYERS[i + 1][4])
		if h < b.y:
			return lerpf(a.x, b.x, clampf(inverse_lerp(a.y, b.y, h), 0.0, 1.0))
	return 5.0


## Eingebackenes und Bewuchs an den Wänden der Schlucht und der Weggabelung, dazu Lampen in der Sahnefuge.
func _inlay() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var bands := [ # Höhe von/bis, Abstand von/bis, was dort vorkommt
		[-6.9, -6.1, 5.0, 9.0, ["koralle_roehre", "kandis_mittel", "strom_teller", "stadt_keks"]],
		[-4.9, -4.0, 2.6, 5.0, ["stadt_erdbeere", "strom_teller", "stadt_keks", "koralle_faecher", "kirsche", "kandis_mittel", "macaron", "koralle_ast"]],
		[-2.2, -1.3, 2.8, 5.4, ["stadt_erdbeere", "stadt_keks", "strom_teller", "macaron", "koralle_ast", "kirsche", "kandis_mittel"]],
		[1.6, 2.6, 5.0, 11.0, ["stadt_erdbeere", "stadt_keks", "macaron", "sahne_tupfen"]], [5.2, 6.4, 6.0, 12.0, ["stadt_erdbeere", "stadt_keks", "kirsche", "macaron"]]]
	var sizes := {"koralle_roehre": 1.7, "kandis_mittel": 1.6, "strom_teller": 2.1, "stadt_keks": 1.6, "stadt_erdbeere": 1.6, "koralle_faecher": 1.9, "kirsche": 1.4, "macaron": 1.6, "koralle_ast": 1.7, "sahne_tupfen": 1.6, "strom_lampe": 1.25}
	var lists := {}
	for kind: String in sizes:
		lists[kind] = [] as Array[Transform3D]
	var put := func(kind: String, s: float, side: float, x: float, h: float) -> void: # side = nach welcher Seite die Wand steht
		var f := track.frame(s)
		var out := -f.x * side
		var face := Basis(f.y.cross(out), f.y, out)
		var size: float = sizes[kind] * rng.randf_range(0.8, 1.3)
		var scale := Vector3.ONE * Teig.fit(kind, size)
		if kind in ["strom_teller", "strom_lampe"]:
			face *= Basis(Vector3.BACK, rng.randf_range(-0.25, 0.25))
		elif kind in ["koralle_roehre", "koralle_faecher", "koralle_ast", "kandis_mittel"]: # wächst heraus und biegt sich nach oben
			face *= Basis(Vector3.RIGHT, PI / 2.0 * rng.randf_range(0.55, 0.85)) * Basis(Vector3.UP, rng.randf() * TAU)
		else: # eingebacken, die Schauseite zeigt heraus
			face *= Basis(Vector3.BACK, rng.randf_range(-0.5, 0.5))
			if kind in ["stadt_keks", "macaron", "sahne_tupfen"]:
				face *= Basis(Vector3.RIGHT, PI / 2.0)
			if kind == "kirsche":
				h -= size * 0.4
			x += 0.05
		(lists[kind] as Array[Transform3D]).append(Transform3D(face * Basis.from_scale(scale), track.at(s, x * side, h)))
	for band: Array in bands:
		for side: float in [-1.0, 1.0]:
			var s := rng.randf_range(8.0, 14.0)
			while s < track.length - 6.0:
				var h := rng.randf_range(band[0], band[1])
				var high: float = 0.8 + (h - 0.8) * _tall(s) if h > 0.8 else h
				if h < 0.8 or _tall(s) > 0.6:
					put.call(band[4][rng.randi() % band[4].size()], s, side, track.half(s) + _wall_at(s, high), high)
				s += rng.randf_range(band[2], band[3])
	for side: float in [-1.0, 1.0]:
		var s := 9.0
		while s < track.length - 6.0:
			put.call("strom_lampe", s, side, track.half(s) + _wall_at(s, -3.08) - 0.3, -3.08)
			s += 8.0
		s = FORK.x + 5.0
		while s < FORK.y - 5.0:
			var wide := _island(s)
			put.call(["stadt_erdbeere", "strom_teller", "stadt_keks", "macaron"][rng.randi() % 4], s, -side, -wide, rng.randf_range(-4.8, -4.2))
			put.call(["stadt_erdbeere", "kirsche", "stadt_keks", "kandis_mittel"][rng.randi() % 4], s + 1.7, -side, -wide, rng.randf_range(-2.1, -1.5))
			s += rng.randf_range(3.0, 4.6)
	var coral: Array = [Color("#ff6f91"), Color("#ffb347"), Color("#8e7bff"), Color("#4fd8c4")]
	for kind: String in lists:
		var tint: Array = coral if kind.begins_with("koralle") or kind.begins_with("strom_t") or kind in ["macaron", "kandis_mittel"] else []
		Konfekt.scatter(self, kind, lists[kind], {"tints": tint, "tile": 60.0, "far": 130.0, "sway": 0.1 if kind == "koralle_faecher" else 0.0, "glow": 2.2 if kind == "strom_lampe" else 0.0})


func _water() -> void:
	var top := track.ribbon(func(k: float, s: float) -> Vector2: return Vector2(k * (track.half(s) + 0.9), 0.0), 8)
	Meer.flow_band(self, top, 13.0, 5.9).mats[1].set_shader_parameter("naht", 38.0)
	var n := 22 # Wasserfall am Ende
	var fall := Kit.surface(16, n, func(u: float, v: float) -> Vector3:
		var t := v * 1.55
		return track.at(track.length, (u - 0.5) * 17.8, 0.0) + Vector3(0, -8.6 * t * t - 0.5 * t, -9.0 * t))
	Meer.flow_band(self, fall, 15.0)
	for s in range(40, int(track.length), 70): # Zuckerstangen tragen die Rinne
		var pole := Teig.part(fern, Zuckerstange.mesh(70.0, 1.6, 6.0, Color(1, 0.35, 0.45)), Color(0, 0, 0, 0), Teig.ZUCKER, track.at(s) - Vector3.UP * 78.0)
		pole.name = "stuetze"


# --- Hindernisse ---

func _hurdle(kind: String, at_s: float) -> void:
	var w := track.half(at_s) + 0.7
	var from := Vector3(at_s, -w, 0.3)
	var to := Vector3(at_s + 0.8, w, 4.4)
	if kind.begins_with("<"): # halbe Bahn an der Gabelung
		to.y = -1.4
	elif kind.begins_with(">"):
		from.y = 1.4
	kind = kind.right(1)
	match kind:
		"U":
			from.z = -7.0
			to.z = -0.45
		"L":
			to.y = -0.6
			from.z = -7.0
		"R":
			from.y = 0.6
			from.z = -7.0
	var wide := to.y - from.y
	var m := Teig.Masse.new()
	var tone := Color(1, 0.3, 0.4)
	match kind:
		"O": # Zuckerstangen quer über der Bahn, dazwischen Lakritzbänder
			for k in 3:
				m.add(Zuckerstange.mesh(wide + 1.0, 0.3, 0.9, Color(1, 0.25, 0.35)), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(wide / 2 + 0.5, -1.55 + k * 1.45, 0)), Color(0, 0, 0, 0), Teig.ZUCKER)
			for x: float in [-0.5, 0.5]:
				m.add(Kit.cyl(0.42, 0.5, 6.0), Transform3D(Basis.IDENTITY, Vector3(x * (wide + 0.6), -0.2, 0)), Teig.CREAM, Teig.ZUCKER)
				m.add(Kit.sphere(0.75), Transform3D(Basis.IDENTITY, Vector3(x * (wide + 0.6), 3.1, 0)), Color(1, 0.2, 0.3), Teig.GUMMI)
		"U": # Waffelgitter im Strom, Kirschen zeigen von oben, wo es liegt
			tone = Teig.WAFER
			for k in int(wide / 1.5) + 1:
				m.add(Teig.brick(Vector3(0.38, 6.4, 0.62), 0.12), Transform3D(Basis.IDENTITY, Vector3(-wide / 2 + k * 1.5, 0, 0)), Teig.WAFER, Teig.WAFFEL)
			for k in 5:
				m.add(Teig.brick(Vector3(wide, 0.38, 0.48), 0.12), Transform3D(Basis.IDENTITY, Vector3(0, -2.9 + k * 1.5, 0)), Teig.WAFER.darkened(0.12), Teig.WAFFEL)
			for x: float in [-0.5, 0.5]:
				m.add(Kit.sphere(0.6), Transform3D(Basis.IDENTITY, Vector3(x * (wide - 0.4), 4.0, 0)), Color(0.9, 0.05, 0.15), Teig.GUMMI)
		_: # Pfeiler aus Waffelröllchen
			tone = Teig.WAFER
			for k in 3:
				var tall := 11.4 - k * 1.3
				m.add(Kit.cyl(0.95, 0.95, tall), Transform3D(Basis.IDENTITY, Vector3((k - 1) * wide * 0.31, (tall - 11.4) / 2, 0.15 * (k - 1))), Teig.WAFER.lightened(0.08 * k), Teig.WAFFEL)
				m.add(Kit.cyl(1.0, 1.0, 1.7), Transform3D(Basis.IDENTITY, Vector3((k - 1) * wide * 0.31, tall / 2 + (tall - 11.4) / 2 - 0.8, 0.15 * (k - 1))), Teig.COCOA, Teig.SCHOKO)
	var node := Teig.show(self, m.mesh(), track.at(at_s, (from.y + to.y) / 2, (from.z + to.z) / 2))
	node.basis = track.frame(at_s)
	var o := Fluss.Hurdle.new(from, to, node)
	o.broke = func() -> void:
		node.visible = false
		Kit.burst(self, node.global_position, tone, 40, 11.0, 0.3)
		Sfx.play("crack", 1.0, -3.0)
		Sfx.play("crumble", 1.2, -6.0)
	fluss.hurdles.append(o)


## Eingefrorene Wellen: nur im festen Zustand da.
func _ramps() -> void:
	for r in RAMPS:
		var m := Teig.Masse.new()
		m.sheet(10, 14, func(i: int, j: int) -> Vector3:
			var k := j / 14.0
			var x := i / 5.0 - 1.0
			return track.at(r.x + r.y * k, x * (track.half(r.x) - 0.3), r.z * k * k * (3.0 - 2.0 * k) * (1.0 - 0.12 * x * x) + 0.03), Color(1.0, 0.86, 0.45), Teig.HAUT)
		m.sheet(10, 4, func(i: int, j: int) -> Vector3:
			var x := i / 5.0 - 1.0
			var top := r.z * (1.0 - 0.12 * x * x) + 0.03
			return track.at(r.x + r.y + 0.35 * sin(j / 4.0 * PI), x * (track.half(r.x) - 0.3), top * (1.0 - j / 4.0)), Teig.CREAM, Teig.SAHNE)
		var node := Teig.show(self, m.mesh())
		node.visible = level.is_solid()
		level.tipped.connect(func(solid: bool) -> void: node.visible = solid)


## Schokoröhre: innen Tafelschokolade mit Rillen, bunte Zuckerperlen und Leuchtringe.
func _tube() -> void:
	var m := Teig.Masse.new()
	var n := int((TUBE.y - TUBE.x) / 0.5)
	var bow := func(i: float, s: float, r: float) -> Vector3:
		var a := PI * i * 1.1 - 0.05 * PI
		return track.at(s, -cos(a) * r, sin(a) * r * 0.98)
	var groove := func(i: int, j: int) -> float: # 1 in den Rillen zwischen den Stücken, rundum acht Stück, jedes gut zwei Meter lang
		return 1.0 if i % 5 == 0 or j % 5 == 0 else 0.0
	m.sheet(40, n, func(i: int, j: int) -> Vector3:
		var s := lerpf(TUBE.x, TUBE.y, float(j) / n)
		return bow.call(i / 40.0, s, track.half(s) + 1.1 + 0.28 * groove.call(i, j) - (0.0 if groove.call(i, j) else 0.07 * float(i % 5 in [2, 3] and j % 5 in [2, 3]))), Color(0.5, 0.26, 0.14), Teig.SCHOKO, func(i: int, j: int) -> float: return 0.55 if groove.call(i, j) else 1.0, true, func(i: int, j: int) -> Color:
			return Color(0.5, 0.26, 0.14).lerp(Color(1.0, 0.9, 0.74), 1.0 if (int(i / 5.0) * 3 + int(j / 5.0)) % 7 == 0 and i % 5 > 0 and j % 5 > 0 else 0.0)) # hier und da ein weißes Stück
	m.sheet(18, int(n / 4.0), func(i: int, j: int) -> Vector3:
		var s := lerpf(TUBE.x, TUBE.y, float(j) / int(n / 4.0))
		return bow.call(i / 18.0, s, track.half(s) + 1.9), Teig.COCOA, Teig.SCHOKO)
	Teig.show(self, m.mesh())
	var pearls: Array[Transform3D] = []
	for j in range(1, int(n / 5.0)):
		for i in range(1, 8):
			var s := TUBE.x + j * 2.5
			pearls.append(Transform3D(track.frame(s) * Basis.from_scale(Vector3.ONE * 0.5), bow.call(i / 8.0, s, track.half(s) + 1.28)))
	Konfekt.scatter(self, "strom_perle", pearls, {"tints": [Color("#ff6f91"), Color("#ffc93c"), Color("#5cc8ff"), Color("#7fd94a"), Color("#b06cff")], "glow": 1.4, "tile": 40.0})
	for k in 9:
		var s := lerpf(TUBE.x, TUBE.y, k / 8.0)
		var hoop := PackedVector3Array()
		for i in 25:
			var a := PI * i / 24.0
			hoop.append(track.at(s, -cos(a) * (track.half(s) + 0.6), sin(a) * (track.half(s) + 0.6)))
		var edge := k == 0 or k == 8
		if edge:
			Teig.part(self, Kit.tube(hoop, 0.9, 10), Teig.CREAM, Teig.SAHNE)
		else:
			hoops.append(Teig.part(self, Kit.tube(hoop, 0.22, 8), Color.from_hsv(0.52 + k * 0.06, 0.6, 1.0), Teig.LICHT, Vector3.ZERO, {"glow": 1.0, "shadow": false}))
		if k % 2 == 0:
			var lamp := OmniLight3D.new()
			lamp.position = track.at(s, 0, 3.5)
			lamp.light_color = Color(1.0, 0.82, 0.6)
			lamp.light_energy = 1.6
			lamp.omni_range = 11.0
			add_child(lamp)


## Halbe Breite der Torteninsel: Bug und Heck rund.
func _island(s: float) -> float:
	return 1.25 * sqrt(1.0 - pow(absf(clampf(inverse_lerp(FORK.x, FORK.y, s), 0.0, 1.0) * 2.0 - 1.0), 12.0)) + 0.02


## Weggabelung: eine Torteninsel teilt die Bahn. Links geht es untendurch, rechts obendrüber.
func _fork() -> void:
	var m := Teig.Masse.new()
	var n := 64
	var tiers := [[-7.4, Teig.COCOA, Teig.BISKUIT], [-5.75, JAM, Teig.GUMMI], [-5.4, Color(1.0, 0.58, 0.66), Teig.BISKUIT], [-3.4, Teig.CREAM, Teig.SAHNE], [-2.75, Color(0.4, 0.92, 0.76), Teig.BISKUIT], [-0.75, Teig.CREAM, Teig.SAHNE],
		[0.7, Teig.BERRY, Teig.BISKUIT], [2.6, Teig.CREAM, Teig.SAHNE], [3.4, Color(0.6, 0.85, 0.8), Teig.GUSS], [3.9]]
	for side: float in [-1.0, 1.0]:
		for i in tiers.size() - 1:
			var cream: bool = tiers[i][2] == Teig.SAHNE
			m.sheet(4, n, func(k: int, j: int) -> Vector3:
				var s := lerpf(FORK.x, FORK.y, 0.5 - 0.5 * cos(PI * j / n)) # an den Enden dichter
				var f := k / 4.0
				var wide := _island(s)
				if i == tiers.size() - 2: # Deckel
					wide = (wide + 0.25) * cos(f * PI / 2.0)
				else:
					wide -= 0.16 * (1.0 - sqrt(sin(PI * f)))
				if cream:
					wide += sin(f * PI) * (0.2 + 0.16 * sqrt(absf(sin(s * 1.45 + i))))
				return track.at(s, side * maxf(wide, 0.0), lerpf(tiers[i][0], tiers[i + 1][0], sin(f * PI / 2.0) if i == tiers.size() - 2 else f)), tiers[i][1], tiers[i][2], func(k: int, _j: int) -> float: return 1.0 if cream else 0.55 + 0.45 * sin(clampf(k / 4.0, 0.12, 0.88) * PI), side > 0.0)
	for s: float in [FORK.x + 0.2, FORK.y - 0.2]: # Zuckerstange mit Kirsche an Bug und Heck
		m.add(Zuckerstange.mesh(11.4, 0.55, 1.3), Transform3D(track.frame(s), track.at(s, 0.0, -7.6)), Color(0, 0, 0, 0), Teig.ZUCKER)
		m.add(Kit.sphere(0.95), Transform3D(track.frame(s), track.at(s, 0.0, 4.3)), Color(0.9, 0.06, 0.18), Teig.GUMMI)
	var node := Riff.wet(Teig.show(self, m.mesh()))
	var o := Fluss.Hurdle.new(Vector3(FORK.x + 3.0, -0.6, -7.0), Vector3(FORK.y - 3.0, 0.6, 3.6), node)
	fluss.hurdles.append(o)
	for k in 5:
		var s := lerpf(FORK.x + 6.0, FORK.y - 6.0, k / 4.0)
		Konfekt.model(self, "toertchen" if k % 2 == 0 else "kirsche", track.at(s, 0, 3.85), {"scale": Teig.fit("toertchen", 1.8)})


# --- Ringe, Taler, Kulisse ---

func _rings() -> void:
	for r in RINGS:
		var holder := Node3D.new()
		holder.transform = Transform3D(track.frame(r.x), track.at(r.x, r.y, r.z + 0.8))
		add_child(holder)
		Konfekt.model(holder, "strom_ring", Vector3.ZERO, {"scale": 0.8 if r.y != 0.0 else 1.0, "glow": 0.25}) # an der Gabelung ist jede Hälfte nur gut vier Meter breit
		rings.append({"at": r, "node": holder, "used": false})


func _money() -> void:
	var lane := func(from: float, to: float, x: float, h: float, bow := 0.0) -> void:
		var n := int((to - from) / 4.5) + 1
		for i in n:
			var f := float(i) / maxi(n - 1, 1)
			coin(track.at(lerpf(from, to, f), x, h + 4.0 * f * (1.0 - f) * bow))
	lane.call(46, 74, 0.0, -1.6) # untendurch
	lane.call(88, 112, 0.0, 0.7) # obendrüber
	lane.call(121, 140, -2.0, -1.6)
	lane.call(150, 160, 2.8, 0.6)
	lane.call(168, 177, -2.8, 0.6)
	lane.call(200, 219, 0.0, 2.4, 1.6)
	lane.call(262, 286, 0.0, -1.6)
	lane.call(291, 303, 0.0, 0.7)
	lane.call(309, 324, 0.0, -1.6)
	lane.call(352, 388, -3.2, -1.6)
	lane.call(352, 388, 3.2, 0.7)
	lane.call(412, 430, -2.5, 0.7)
	lane.call(444, 462, 2.5, 0.7)
	lane.call(478, 496, 0.0, 0.7)
	for i in 10: # der Bogen über den Wasserfall
		var t := 0.15 + i * 0.17
		coin(track.at(track.length, 0, 0.8) + Vector3(0, 7.5 * t - Tuning.GRAVITY * 0.35 * t * t, -23.0 * t))


func _scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var lists := {"sahne_tupfen": [], "kirsche": [], "zuckerstange": [], "macaron": [], "strom_donut": [], "loeffelbiskuit": []}
	var kinds := ["sahne_tupfen", "sahne_tupfen", "macaron", "zuckerstange", "sahne_tupfen", "strom_donut", "loeffelbiskuit"]
	var sizes := {"sahne_tupfen": 1.9, "kirsche": 1.3, "zuckerstange": 4.2, "macaron": 2.0, "strom_donut": 2.6, "loeffelbiskuit": 3.2}
	for side: float in [-1.0, 1.0]:
		var s := 30.0
		while s < track.length - 12.0:
			var kind: String = kinds[rng.randi() % kinds.size()]
			var rim := _rim([5.4, 12.25], s, 8)
			var turn := Basis(Vector3.UP, rng.randf() * TAU)
			if kind in ["strom_donut", "loeffelbiskuit"]:
				turn = turn * Basis(Vector3.RIGHT, rng.randf_range(0.6, 1.3))
			var at := Transform3D(track.frame(s) * turn, track.at(s, side * (track.half(s) + rim.x + rng.randf_range(0.0, 2.5)), rim.y + (0.6 if kind in ["strom_donut", "loeffelbiskuit"] else 0.0)))
			lists[kind].append(at.scaled_local(Vector3.ONE * Teig.fit(kind, sizes[kind] * rng.randf_range(0.8, 1.25))))
			if kind == "sahne_tupfen" and rng.randf() < 0.45:
				lists.kirsche.append(Transform3D(at.basis, at.origin + Vector3.UP * 1.45).scaled_local(Vector3.ONE * Teig.fit("kirsche", 1.2)))
			s += rng.randf_range(2.2, 4.6)
	for kind: String in lists:
		var spots: Array[Transform3D] = []
		spots.assign(lists[kind])
		Konfekt.scatter(self, kind, spots, {"shadow": true, "tile": 60.0})


## Gummibärchen an der Aussichtsschanze und am Wasserfall: Sie springen, wenn Klecks vorbeisaust.
func _fans() -> void:
	crowd = Publikum.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for part: Vector2 in [Vector2(192, 236), Vector2(500, 540)]:
		for i in 15:
			for side: float in [-1.0, 1.0]:
				var s := lerpf(part.x, part.y, i / 14.0) + rng.randf_range(-0.8, 0.8)
				var rim := _rim([5.2, 12.45], s, 8)
				var at := track.frame(s) * Basis(Vector3.UP, side * -PI / 2 + rng.randf_range(-0.3, 0.3))
				crowd.seats.append(Transform3D(at.scaled_local(Vector3.ONE * rng.randf_range(1.1, 1.7)), track.at(s, side * (track.half(s) + rim.x + rng.randf_range(0.4, 1.6)), rim.y)))
	add_child(crowd)


## Jeder Leuchtring klingt beim Durchfahren einen Ton höher und blitzt auf.
func _chime(s: float) -> void:
	while _heard < hoops.size() and s > lerpf(TUBE.x, TUBE.y, (_heard + 1) / 8.0):
		var hoop := hoops[_heard]
		Sfx.note("perle", Music.tone(_heard + 1), -5.0)
		var fade := create_tween()
		fade.tween_method(func(k: float) -> void: hoop.set_instance_shader_parameter("glow", k), 5.0, 1.0, 0.7)
		_heard += 1

# --- Ablauf ---

func _physics_process(_delta: float) -> void:
	var p := player()
	if p == null or p.dead or level.here != nr:
		return
	if not fluss.on:
		if p.form and level.last_ride_end + 2.0 < Waves.time and p.global_position.y < Karte.HIGH + 3.0 and p.global_position.z < -398.0:
			var s := track.locate(p.global_position)
			if s < track.length - 25.0 and p.global_position.distance_to(track.at(s)) < 14.0:
				_ride(p)
		return
	var s := fluss.s
	fluss.view = -1.0 if s > CHASE.x and s < CHASE.y + 6.0 and fluss._fly == Vector3.ZERO else 1.0
	for r in rings:
		var at: Vector3 = r.at
		if not r.used and s > at.x - 0.4 and s < at.x + 1.6:
			r.used = true
			if Vector2(fluss.x - at.y, fluss.h - at.z).length() < 2.4:
				_through(r, p)
	_chime(s)
	for at_s: float in [198.0, 504.0]:
		if s > at_s and s < at_s + 1.0 and crowd._joy < 0.6:
			crowd.cheer(1.6)
	_teach()


func _ride(p: Player) -> void:
	fluss.pace = PACE[Balance.level]
	reset()
	fluss.begin(p)


func _through(r: Dictionary, p: Player) -> void:
	fluss.boost = 1.3
	Sfx.play("super", 1.15, -5.0)
	Kit.ring(self, (r.node as Node3D).global_position, Color(1, 0.85, 0.4), 5.0)
	Kit.confetti(self, p.global_position, 24)
	Juice.rumble(0.4, 0.3, 0.2)


## Tastenbild vor den ersten Hindernissen, solange man auf der falschen Ebene ist.
func _teach() -> void:
	if _taught >= 3:
		return
	for o in fluss.hurdles:
		if o.done or o.from.x < fluss.s or o.from.x > fluss.s + fluss.speed * 1.7:
			continue
		var bar := o.from.z > -1.0 # oben quer
		if bar and level.is_solid() or o.to.z < 1.0 and not level.is_solid():
			level.show_key("stomp", "tap")
		return


func reset() -> void:
	_heard = 0
	fluss.reset_hurdles()
	for o in fluss.hurdles:
		if o.node:
			o.node.visible = true
	for r in rings:
		r.used = false
	kugel.reset()


func restart() -> void:
	reset()
	level.last_ride_end = -9.0 # sofort wieder aufnehmen, sonst fällt Klecks ins Leere


## Garten im Strom: Tang und Korallen am Grund, dicht an den Wänden.
func _garden() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var sizes := {"saitentang": 4.2, "koralle_faecher": 2.4, "koralle_ast": 2.0, "koralle_roehre": 2.2, "kandis_mittel": 2.0}
	var names := sizes.keys()
	var lists := {}
	for kind: String in names:
		lists[kind] = []
	for side: float in [-1.0, 1.0]:
		var s := 14.0
		while s < track.length - 10.0:
			var kind: String = names[rng.randi() % names.size()]
			var at := Transform3D(track.frame(s) * Basis(Vector3.UP, rng.randf() * TAU), track.at(s, side * (track.half(s) - rng.randf_range(-0.2, 1.3)), _dune(s) - 7.5))
			lists[kind].append(at.scaled_local(Vector3.ONE * Teig.fit(kind, sizes[kind] * rng.randf_range(0.7, 1.2))))
			s += rng.randf_range(1.6, 3.6)
	for kind: String in names:
		var spots: Array[Transform3D] = []
		spots.assign(lists[kind])
		Konfekt.scatter(self, kind, spots, {"sway": 0.5 if kind == "saitentang" else 0.0, "tile": 60.0, "tints": [Color("#ff6f91"), Color("#ffb347"), Color("#8e7bff"), Color("#4fd8c4")]})
