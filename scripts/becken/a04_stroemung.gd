extends Abschnitt
## Strömung: Stromschnelle durch eine Schlucht aus Schichttorte. Unten reißender Strom, oben Bobbahn, ein
## Tipp auf Stampfen wechselt. Aufbau: zwei Lektionen, Slalom, Schanze, Schokoröhre, Weggabelung, dann
## schaut die Kamera zurück auf die Kaugummikugel; zum Schluss der Sprung in die untere Schüssel.

const STOPS := [ # Punkt, halbe Breite, Querneigung
	[Vector3(0, 89.4, -392), 7.0], [Vector3(0, 88.8, -422), 6.0], [Vector3(16, 85.5, -478), 5.0, -9.0], [Vector3(-14, 82, -540), 5.0, 10.0],
	[Vector3(-34, 79, -600), 5.0, -8.0], [Vector3(6, 75.5, -650), 5.0, -12.0], [Vector3(38, 72.5, -704), 5.5, 6.0], [Vector3(22, 69.5, -764), 5.5, 12.0],
	[Vector3(-18, 67, -812), 5.5, 8.0], [Vector3(-10, 65, -862), 6.0, -6.0], [Vector3(0, 64.2, -905), 8.0]]

## Meter auf der Bahn: O = Schranke oben (abtauchen), U = Gitter unten (fest), L/R/M = Pfeiler
const PLAN := [[64, "O"], [100, "U"], [130, "O"], [156, "L"], [172, "R"], [232, "U"], [252, "O"],
	[278, "O"], [297, "U"], [316, "O"], [362, "<O"], [362, ">U"], [382, "<O"], [382, ">U"], [522, "U"], [541, "O"]]
const RAMPS: Array[Vector3] = [Vector3(188, 11, 2.3), Vector3(338, 9, 1.7), Vector3(553, 11, 2.4)] ## s, Länge, Höhe
const RINGS: Array[Vector3] = [Vector3(207, 0, 3.7), Vector3(331, 0, 1.0), Vector3(372, -3.2, -2.0), Vector3(372, 3.2, 1.0), Vector3(396, 0, 1.0), Vector3(569, 0, 3.6)] ## s, x, h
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


func _canyon() -> void:
	# Schichten von unten nach oben: Abstand von der Bahnkante, Höhe (bei voller Wand), Farbe, Stoff
	var layers := [[0.7, -7.4, Teig.COCOA, Teig.BISKUIT], [0.9, -4.9, Teig.CREAM, Teig.SAHNE], [0.9, -4.1, Teig.SPONGE, Teig.BISKUIT], [1.0, -1.4, Teig.CREAM, Teig.SAHNE], [1.0, 0.75, Teig.BERRY, Teig.BISKUIT], [2.3, 3.4, Teig.CREAM, Teig.SAHNE], [2.1, 4.3, Teig.SPONGE, Teig.BISKUIT],
		[3.6, 7.4, Teig.CREAM, Teig.SAHNE], [3.3, 8.3, Teig.COCOA, Teig.BISKUIT], [4.9, 11.0, Color(1.0, 0.7, 0.78), Teig.GUSS], [4.2, 12.2, Color(1.0, 0.74, 0.8), Teig.GUSS], [9.5, 12.6, Teig.SPONGE, Teig.BISKUIT], [12.0, -9.0]]
	var cell := 1.5
	for start in range(0, int(track.length), 96):
		var end := minf(start + 96.0, track.length)
		var rows := maxi(int((end - start) / cell), 1)
		for side: float in [-1.0, 1.0]:
			var m := Teig.Masse.new()
			for i in layers.size() - 1:
				var cream: bool = layers[i][3] == Teig.SAHNE
				m.sheet(3, rows, func(k: int, j: int) -> Vector3:
					var s := lerpf(start, end, float(j) / rows)
					var a := _rim(layers[i], s, i)
					var b := _rim(layers[i + 1], s, i + 1)
					var f := k / 3.0
					var at := a.lerp(b, f)
					if cream: # Sahne quillt zwischen den Böden hervor
						at.x -= sin(f * PI) * (0.45 + 0.12 * sin(s * 1.7 + i))
					return track.at(s, side * (track.half(s) + at.x), at.y), layers[i][2], layers[i][3], func(k: int, _j: int) -> float: return 1.0 if cream or i > 8 else 0.55 + 0.45 * sin(clampf(k / 3.0, 0.1, 0.9) * PI), side < 0.0)
			Teig.show(self, m.mesh())
	var bed := Teig.Masse.new()
	var n := int(track.length / 2.0)
	bed.sheet(10, n, func(i: int, j: int) -> Vector3:
		var s := track.length * j / n
		var k := i / 5.0 - 1.0
		return track.at(s, k * (track.half(s) + 0.9), -7.4 - 0.7 * (1.0 - k * k) + 0.25 * sin(s * 0.7 + i)), Color(0.98, 0.82, 0.58), Teig.SAND)
	Teig.show(self, bed.mesh(), Vector3.ZERO, {"shadow": false})


## Punkt einer Schichtgrenze: Abstand von der Bahnkante und Höhe, leicht gewellt.
func _rim(layer: Array, s: float, i: int) -> Vector2:
	var h: float = layer[1]
	if h > 0.8:
		h = 0.8 + (h - 0.8) * _tall(s) + 0.3 * sin(s * 0.21 + i * 1.3) * _tall(s)
	return Vector2(layer[0] * lerpf(0.75, 1.0, _tall(s)) + 0.25 * sin(s * 0.33 + i * 2.1), h)


func _water() -> void:
	var top := track.ribbon(func(k: float, s: float) -> Vector2: return Vector2(k * (track.half(s) + 0.9), 0.0), 8)
	Meer.flow_band(self, top, 13.0, 5.9)
	var n := 22 # Wasserfall am Ende
	var fall := Kit.surface(16, n, func(u: float, v: float) -> Vector3:
		var t := v * 1.55
		return track.at(track.length, (u - 0.5) * 17.8, 0.0) + Vector3(0, -8.6 * t * t - 0.5 * t, -9.0 * t))
	Meer.flow_band(self, fall, 15.0)
	for s in range(40, int(track.length), 70): # Zuckerstangen tragen die Rinne
		var pole := Teig.part(fern, Kit.cane(70.0, 1.6, 0.0, Color(1, 0.35, 0.45), Color(1, 0.97, 0.94)), Color(0, 0, 0, 0), Teig.ZUCKER, track.at(s) - Vector3.UP * 78.0)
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
				m.add(Kit.cane(wide + 1.0, 0.3, 0.0, Color(1, 0.25, 0.35), Color(1, 0.97, 0.94)), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(wide / 2 + 0.5, -1.55 + k * 1.45, 0)), Color(0, 0, 0, 0), Teig.ZUCKER)
			for x: float in [-0.5, 0.5]:
				m.add(Kit.cyl(0.42, 0.5, 6.0), Transform3D(Basis.IDENTITY, Vector3(x * (wide + 0.6), -0.2, 0)), Teig.CREAM, Teig.ZUCKER)
				m.add(Kit.sphere(0.75), Transform3D(Basis.IDENTITY, Vector3(x * (wide + 0.6), 3.1, 0)), Color(1, 0.2, 0.3), Teig.GUMMI)
		"U": # Waffelgitter im Strom, Kirschen zeigen von oben, wo es liegt
			tone = Teig.WAFER
			for k in int(wide / 1.5) + 1:
				m.add(Teig.block(Vector3(0.35, 6.4, 0.6)), Transform3D(Basis.IDENTITY, Vector3(-wide / 2 + k * 1.5, 0, 0)), Teig.WAFER, Teig.WAFFEL)
			for k in 5:
				m.add(Teig.block(Vector3(wide, 0.35, 0.45)), Transform3D(Basis.IDENTITY, Vector3(0, -2.9 + k * 1.5, 0)), Teig.WAFER.darkened(0.12), Teig.WAFFEL)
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


## Schokoröhre mit Leuchtringen.
func _tube() -> void:
	var m := Teig.Masse.new()
	var n := int((TUBE.y - TUBE.x) / 2.0)
	for layer: Array in [[0.0, Color(0.4, 0.19, 0.1), Teig.SCHOKO, true], [0.9, Teig.COCOA, Teig.SCHOKO, false]]:
		m.sheet(18, n, func(i: int, j: int) -> Vector3:
			var s := lerpf(TUBE.x, TUBE.y, float(j) / n)
			var a := PI * (i / 18.0) * 1.1 - 0.05 * PI
			var r := track.half(s) + 0.9 + float(layer[0])
			return track.at(s, -cos(a) * r, sin(a) * r * 0.98), layer[1], layer[2], Callable(), layer[3])
	Teig.show(self, m.mesh())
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


## Weggabelung: eine Torteninsel teilt die Bahn. Links geht es untendurch, rechts obendrüber.
func _fork() -> void:
	var m := Teig.Masse.new()
	var n := 30
	var tiers := [[-7.2, Teig.DARK, Teig.BISKUIT], [-0.6, Teig.CREAM, Teig.SAHNE], [0.7, Teig.BERRY, Teig.BISKUIT], [2.6, Teig.CREAM, Teig.SAHNE], [3.4, Color(0.6, 0.85, 0.8), Teig.GUSS], [3.9]]
	for side: float in [-1.0, 1.0]:
		for i in tiers.size() - 1:
			m.sheet(2, n, func(k: int, j: int) -> Vector3:
				var f := float(j) / n
				var s := lerpf(FORK.x, FORK.y, f)
				var wide := 1.25 * pow(sin(clampf(f, 0.0, 1.0) * PI), 0.5) + 0.02
				var top := i == tiers.size() - 2
				var h := lerpf(tiers[i][0], tiers[i + 1][0], k / 2.0)
				if top:
					wide *= 1.0 - k / 2.0
				return track.at(s, side * wide * (1.0 + (0.15 if tiers[i][2] == Teig.SAHNE and k == 1 else 0.0)), h), tiers[i][1], tiers[i][2], Callable(), side > 0.0)
	var node := Teig.show(self, m.mesh())
	var o := Fluss.Hurdle.new(Vector3(FORK.x + 3.0, -0.6, -7.0), Vector3(FORK.y - 3.0, 0.6, 3.6), node)
	fluss.hurdles.append(o)
	for k in 5:
		var s := lerpf(FORK.x + 6.0, FORK.y - 6.0, k / 4.0)
		Konfekt.model(self, "toertchen" if k % 2 == 0 else "kirsche", track.at(s, 0, 3.85), {"scale": Teig.fit("toertchen", 1.8)})


# --- Ringe, Taler, Kulisse ---

func _rings() -> void:
	var size := Teig.fit("donut", 5.2)
	for r in RINGS:
		var holder := Node3D.new()
		holder.transform = Transform3D(track.frame(r.x), track.at(r.x, r.y, r.z + 0.8))
		add_child(holder)
		Konfekt.model(holder, "donut", Vector3.ZERO, {"scale": size, "turn": Vector3(PI / 2, 0, 0), "glow": 0.25})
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
	var lists := {"sahne_tupfen": [], "kirsche": [], "zuckerstange": [], "macaron": [], "donut": [], "loeffelbiskuit": []}
	var kinds := ["sahne_tupfen", "sahne_tupfen", "macaron", "zuckerstange", "sahne_tupfen", "donut", "loeffelbiskuit"]
	var sizes := {"sahne_tupfen": 1.9, "kirsche": 1.3, "zuckerstange": 4.2, "macaron": 2.0, "donut": 2.6, "loeffelbiskuit": 3.2}
	for side: float in [-1.0, 1.0]:
		var s := 30.0
		while s < track.length - 12.0:
			var kind: String = kinds[rng.randi() % kinds.size()]
			var rim := _rim([5.4, 12.25], s, 8)
			var turn := Basis(Vector3.UP, rng.randf() * TAU)
			if kind in ["donut", "loeffelbiskuit"]:
				turn = turn * Basis(Vector3.RIGHT, rng.randf_range(0.6, 1.3))
			var at := Transform3D(track.frame(s) * turn, track.at(s, side * (track.half(s) + rim.x + rng.randf_range(0.0, 2.5)), rim.y + (0.6 if kind in ["donut", "loeffelbiskuit"] else 0.0)))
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
			var at := Transform3D(track.frame(s) * Basis(Vector3.UP, rng.randf() * TAU), track.at(s, side * (track.half(s) - rng.randf_range(-0.2, 1.3)), -7.5))
			lists[kind].append(at.scaled_local(Vector3.ONE * Teig.fit(kind, sizes[kind] * rng.randf_range(0.7, 1.2))))
			s += rng.randf_range(1.6, 3.6)
	for kind: String in names:
		var spots: Array[Transform3D] = []
		spots.assign(lists[kind])
		Konfekt.scatter(self, kind, spots, {"sway": 0.5 if kind == "saitentang" else 0.0, "tile": 60.0, "tints": [Color("#ff6f91"), Color("#ffb347"), Color("#8e7bff"), Color("#4fd8c4")]})
