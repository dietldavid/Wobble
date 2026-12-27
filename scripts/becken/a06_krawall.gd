extends Abschnitt
## Krawallkuchen (freiwillig): runde Arena im Meer mit Rängen voller Gummibärchen. Drei Runden.
## Flüssig sinken die Raufbolde ein, fest stecken sie: Der Schneebesen kickt sie dann ineinander.

const C := Karte.ARENA
const R := 15.0
const FLOOR := 34.0
const DOOR := Karte.GATE ## Das Tor zeigt zum Wal
const GONG := Vector3(5.5, 0.1, -7.5) ## steht gegenüber der Landung, neben dem Weg zum Tor
const ROUNDS := [[0.6, 2.7, 4.8], [0.2, 1.5, 2.8, 4.0, 5.3], [0.0, 1.05, 2.1, 3.14, 4.2, 5.2]] ## Winkel der Gegner

var wave := -1
var won := false
var foes: Array[Rowdy] = []
var gong: Spielerei.Wackel
var _rest := 0.0
var _crowd: MultiMesh
var _seats: Array[Transform3D] = []
var _joy := 0.0
var _gate: Node3D
var _bear: MeshInstance3D
var _spots: Array[Node3D] = []


func build() -> void:
	song = "becken_krawall"
	mood = "6"
	var way := Vector3(cos(DOOR), 0, sin(DOOR))
	lay_path([C + Vector3(0, 0.5, 2), C + way * 12.0 + Vector3.UP * 0.5, C + way * 26.0 + Vector3.UP * 0.5])
	_ring()
	_floor()
	_audience()
	_gong()
	coins(C + way * 5.0 + Vector3.UP, C + way * 21.0 + Vector3.UP, 5)
	rast(C + way.rotated(Vector3.UP, 0.62) * 12.5 + Vector3.UP * 0.2, C + way * 5.0 + Vector3.UP * 0.4, atan2(-way.x, -way.z), Karte.SOLID).near = 16.0
	level.total += 25


## Runde Tribüne, offen am Eingang.
func _ring() -> void:
	var gap := 0.17
	var layers := [[0.0, 20.0, Color(0.55, 0.08, 0.16), Teig.BISKUIT], [0.0, 39.2, Teig.CREAM, Teig.SAHNE], [0.0, 40.0, Color(0.85, 0.12, 0.22), Teig.GUSS], [0.0, 41.3, Color(1.0, 0.8, 0.35), Teig.METALL], [0.5, 41.6, Color(0.85, 0.12, 0.22), Teig.GUSS],
		[2.2, 41.6, Teig.CREAM, Teig.SAHNE], [2.2, 43.0, Color(0.85, 0.12, 0.22), Teig.GUSS], [4.4, 43.0, Teig.CREAM, Teig.SAHNE], [4.4, 44.4, Color(0.85, 0.12, 0.22), Teig.GUSS], [6.8, 44.4, Color(1.0, 0.8, 0.35), Teig.METALL], [7.2, 45.0, Color(0.7, 0.1, 0.18), Teig.GUSS], [7.6, 44.0, Color(0.55, 0.08, 0.16), Teig.BISKUIT], [8.4, 20.0]]
	var n := 252
	var m := Teig.Masse.new()
	for i in layers.size() - 1:
		var cream: bool = layers[i][3] == Teig.SAHNE
		var rows := 4 if cream else 1
		m.sheet(rows, n, func(k: int, j: int) -> Vector3:
			var a := DOOR + gap + (TAU - 2.0 * gap) * j / n
			var f := float(k) / rows
			var l0: Array = layers[i]
			var l1: Array = layers[i + 1]
			var r: float = R + 0.6 + lerpf(l0[0], l1[0], f)
			if cream: # gespritzte Sahne: rund und gerippt
				r -= sin(f * PI) * (0.16 + 0.12 * absf(sin(j * PI / 4.0)))
			return C + Vector3(cos(a) * r, lerpf(l0[1], l1[1], f) - C.y, sin(a) * r), layers[i][2], layers[i][3], func(k: int, j: int) -> float: return (0.6 + 0.4 * absf(sin(j * PI / 4.0))) if cream and k > 0 and k < 4 else 1.0, true)
	for step: Array in [[2.2, 43.0], [4.4, 44.4]]: # roter Guss läuft über jede Stufe
		m.sheet(6, n * 2, func(k: int, j: int) -> Vector3:
			var a := DOOR + gap + (TAU - 2.0 * gap) * j / (n * 2)
			var drop := 0.12 + 0.75 * Tortenwand.nose(a * (R + float(step[0])), 1.3, float(step[0]))
			var row: Array = [[0.9, 0.03], [0.3, 0.1], [-0.02, 0.02], [-0.24, -0.16], [-0.3, -0.2 - drop * 0.6], [-0.32, -0.2 - drop], [-0.05, -0.26 - drop]][k]
			var r: float = R + 0.6 + float(step[0]) + float(row[0])
			return C + Vector3(cos(a) * r, float(step[1]) + float(row[1]) - C.y, sin(a) * r), Color(0.88, 0.14, 0.24), Teig.GUSS, func(k: int, _j: int) -> float: return 0.6 if k == 6 else 1.0)
	var badges: Array[Transform3D] = [] # Butterkekse zieren die Bande
	for i in 40:
		var a := DOOR + gap + 0.08 + (TAU - 2.0 * gap - 0.16) * i / 39.0
		var out := Vector3(cos(a), 0, sin(a))
		badges.append(Transform3D(Basis(Vector3.UP.cross(-out), Vector3.UP, -out) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * Teig.fit("stadt_keks", 1.05)), C + out * (R + 0.62) + Vector3.UP * (40.66 - C.y)))
	Konfekt.scatter(fern, "stadt_keks", badges, {"far": 120.0})
	for side: float in [-1.0, 1.0]: # Stirnseiten am Eingang: Pfosten mit Goldkugeln
		var a := DOOR + side * gap
		for k in 4:
			var at := C + Vector3(cos(a), 0, sin(a)) * (R + 1.2 + k * 2.2)
			var high := 1.7 + k * 1.4 # über dem Meer: geschichtet wie ein Tortenstück, darunter ein glatter Sockel
			m.add(Teig.brick(Vector3(2.3, 16.0, 1.2), 0.3), Transform3D(Basis(Vector3.UP, -a), at + Vector3.UP * -10.0), Color(0.55, 0.08, 0.16), Teig.BISKUIT)
			for q in 6:
				var part := (high + 2.0) / 6.0
				m.add(Teig.brick(Vector3(2.36 if q % 2 else 2.24, part * (0.8 if q % 2 else 1.1), 1.34 if q % 2 else 1.2), 0.24), Transform3D(Basis(Vector3.UP, -a), at + Vector3.UP * (-2.0 + part * (q + 0.5))), Teig.CREAM if q % 2 else Color(0.88, 0.16, 0.26), Teig.SAHNE if q % 2 else Teig.BISKUIT)
			Konfekt.model(self, "sahne_tupfen", at + Vector3.UP * (high - 0.05), {"scale": Teig.fit("sahne_tupfen", 1.9), "turn": k * 1.1})
		var post := C + Vector3(cos(a), 0, sin(a)) * (R + 8.6)
		m.add(Kit.cane(9.0, 0.6, 0.0, Color(1, 0.2, 0.3), Teig.CREAM), Transform3D(Basis.IDENTITY, post - Vector3.UP * 1.5), Color(0, 0, 0, 0), Teig.ZUCKER)
		m.add(Kit.sphere(1.1), Transform3D(Basis.IDENTITY, post + Vector3.UP * 8.0), Color(1.0, 0.78, 0.3), Teig.METALL)
	Teig.show(fern, m.mesh())
	for i in 28: # Wände
		var a := DOOR + TAU * (i + 0.5) / 28.0
		if absf(angle_difference(a, DOOR)) < gap + 0.02:
			continue
		wall(C + Vector3(cos(a), -0.06, sin(a)) * (R + 5.0) + Vector3.UP * -2.0, Vector3(8.6, 20, 3.9), -a)
	_facade(gap)
	# Scheinwerfer auf Zuckerstangen
	for i in 4:
		var a := DOOR + 0.7 + i * (TAU - 1.4) / 3.0
		var foot := C + Vector3(cos(a), 0, sin(a)) * (R + 7.4)
		var pole := Teig.part(self, Kit.cane(13.0, 0.35, 1.6, Color(1, 0.3, 0.4), Teig.CREAM), Color(0, 0, 0, 0), Teig.ZUCKER, foot + Vector3.UP * 2.0)
		pole.rotation.y = PI - a
		var lamp := SpotLight3D.new()
		lamp.position = foot + Vector3.UP * 15.0
		lamp.light_color = [Color(1, 0.8, 0.55), Color(1, 0.55, 0.65), Color(0.7, 0.75, 1.0), Color(1, 0.8, 0.55)][i]
		lamp.light_energy = 7.0
		lamp.spot_range = 34.0
		lamp.spot_angle = 24.0
		add_child(lamp)
		lamp.look_at_from_position(lamp.position, C)
		_spots.append(lamp)



## Außen: Zirkusstreifen, Tortenguss, Glühbirnen, Wimpel und der Torbogen mit Bärenkopf.
func _facade(gap: float) -> void:
	var m := Teig.Masse.new()
	var glow := Teig.Masse.new()
	var n := 168
	var at := func(a: float, r: float, y: float) -> Vector3: return C + Vector3(cos(a) * r, y - C.y, sin(a) * r)
	var along := func(j: int) -> float: return DOOR + gap + (TAU - 2.0 * gap) * j / n
	m.sheet(3, n, func(k: int, j: int) -> Vector3:
		return at.call(along.call(j), R + 8.32 + 0.12 * k + 0.1 * absf(sin(j * PI / 4.0)), 43.6 - k * 5.0), Teig.CREAM, Teig.BISKUIT, Callable(), true, func(_k: int, j: int) -> Color:
			return Color(0.93, 0.2, 0.32) if j % 8 < 4 else Color(1.0, 0.93, 0.8))
	m.sheet(5, n * 2, func(k: int, j: int) -> Vector3:
		var a: float = along.call(j * 0.5)
		var drop := 0.75 + 0.55 * sin(j * 0.9) * sin(j * 0.23 + 1.0) + 0.3 * sin(j * 0.51)
		var row: Array = [[7.3, 45.0], [7.9, 45.12], [8.6, 44.7], [8.85, 44.1 - 0.3 * drop], [8.86, 43.6 - drop], [8.4, 43.35 - drop]][k]
		return at.call(a, R + row[0], row[1]), Teig.CREAM, Teig.GUSS, Callable(), true)
	for ring: Array in [[8.95, 41.0, 0.24, Color(1.0, 0.78, 0.3), Teig.METALL], [7.0, 45.15, 0.28, Color(1.0, 0.62, 0.75), Teig.SAHNE]]:
		var points := PackedVector3Array()
		for j in n + 1:
			points.append(at.call(along.call(j), R + ring[0], ring[1] + (0.12 * sin(j * 1.6) if ring[4] == Teig.SAHNE else 0.0)))
		m.add(Kit.tube(points, ring[2], 8), Transform3D.IDENTITY, ring[3], ring[4])
	for j in 56:
		var a: float = DOOR + gap + (TAU - 2.0 * gap) * (j + 0.5) / 56.0
		glow.add(Kit.sphere(0.2), Transform3D(Basis.IDENTITY, at.call(a, R + 9.15, 41.0)), [Color(1, 0.85, 0.45), Color(1, 0.5, 0.6), Color(0.5, 0.9, 1.0)][j % 3], Teig.LICHT)
	# Torbogen
	var side := Vector3(-sin(DOOR), 0, cos(DOOR))
	var mid: Vector3 = at.call(DOOR, R + 8.8, 0.0)
	var arch := PackedVector3Array()
	for j in 33:
		var w := PI * j / 32.0
		arch.append(mid + side * cos(w) * 4.2 + Vector3.UP * (48.6 + sin(w) * 3.4))
	m.add(Kit.tube(arch, 0.62, 14, false, func(t: float, _u: float) -> Color: return Color(0.93, 0.2, 0.32) if fmod(t * 9.0, 1.0) < 0.5 else Teig.CREAM), Transform3D.IDENTITY, Color(0, 0, 0, 0), Teig.ZUCKER)
	for j in 15:
		var w := PI * (j + 0.5) / 15.0
		glow.add(Kit.sphere(0.23), Transform3D(Basis.IDENTITY, mid + side * cos(w) * 4.2 + Vector3.UP * (48.6 + sin(w) * 3.4) + Vector3(cos(DOOR), 0, sin(DOOR)) * 0.62), Color(1, 0.88, 0.5), Teig.LICHT)
	Teig.show(self, m.mesh())
	Teig.show(self, glow.mesh(), Vector3.ZERO, {"glow": 2.2, "shadow": false})
	var bear := Teig.Masse.new() # grimmiger Bärenkopf als Schild
	var red := Color(0.95, 0.22, 0.3)
	bear.add(Kit.sphere(1.5), Transform3D(Basis.from_scale(Vector3(1.1, 1.0, 0.75)), Vector3.ZERO), red, Teig.GUMMI, 0.8)
	bear.add(Kit.sphere(0.62), Transform3D(Basis.from_scale(Vector3(1.1, 0.8, 0.8)), Vector3(0, -0.45, 1.05)), Color(1.0, 0.55, 0.5), Teig.GUMMI, 0.8)
	bear.add(Kit.sphere(0.2), Transform3D(Basis.from_scale(Vector3(1.3, 0.9, 0.8)), Vector3(0, -0.2, 1.5)), Teig.DARK, Teig.SCHOKO)
	for s: float in [-1.0, 1.0]:
		bear.add(Kit.sphere(0.56), Transform3D(Basis.IDENTITY, Vector3(s * 1.2, 1.15, 0)), red, Teig.GUMMI, 0.8)
		bear.add(Kit.sphere(0.3), Transform3D(Basis.IDENTITY, Vector3(s * 1.2, 1.15, 0.36)), Color(1.0, 0.55, 0.5), Teig.GUMMI, 0.8)
		bear.add(Kit.sphere(0.24), Transform3D(Basis.IDENTITY, Vector3(s * 0.58, 0.28, 1.0)), Teig.DARK, Teig.SCHOKO)
		bear.add(Teig.brick(Vector3(0.75, 0.2, 0.25), 0.09), Transform3D(Basis(Vector3.BACK, s * 0.45), Vector3(s * 0.56, 0.66, 1.05)), Teig.DARK, Teig.SCHOKO)
	_bear = Teig.show(self, bear.mesh(), mid + Vector3.UP * 53.0)
	_bear.rotation.y = PI / 2 - DOOR
	_bear.scale = Vector3.ONE * 1.25
	_flags()


## Wimpelketten zwischen den Scheinwerfern, über der Arena.
func _flags() -> void:
	var m := Teig.Masse.new()
	var tints := [Color(1, 0.33, 0.45), Color(1, 0.8, 0.25), Color(0.3, 0.8, 0.75), Color(0.65, 0.5, 1.0)]
	for i in 4:
		var a := DOOR + 0.7 + i * (TAU - 1.4) / 3.0
		var from := C + Vector3(cos(a), 0, sin(a)) * (R + 7.4) + Vector3.UP * 14.0
		var next := DOOR + 0.7 + (i + 1) * (TAU - 1.4) / 3.0
		var to := C + Vector3(cos(next), 0, sin(next)) * (R + 7.4) + Vector3.UP * 14.0
		if i == 3: # vorn hängt die Kette am Torbogen vorbei
			continue
		var rope := PackedVector3Array()
		for k in 25:
			var t := k / 24.0
			rope.append(from.lerp(to, t) - Vector3.UP * 4.5 * 4.0 * t * (1.0 - t))
		m.add(Kit.tube(rope, 0.06, 5), Transform3D.IDENTITY, Teig.CREAM, Teig.ZUCKER)
		var dir := (to - from).normalized()
		for k in range(1, 24):
			var top := rope[k]
			var tint: Color = tints[k % 4]
			m.sheet(1, 1, func(u: int, v: int) -> Vector3: return top + dir * (u - 0.5) * 1.3 * (1.0 - v) - Vector3.UP * 1.5 * v, tint, Teig.GUMMI)
			m.sheet(1, 1, func(u: int, v: int) -> Vector3: return top + dir * (u - 0.5) * 1.3 * (1.0 - v) - Vector3.UP * 1.5 * v, tint, Teig.GUMMI, Callable(), true)
	Teig.show(self, m.mesh(), Vector3.ZERO, {"shadow": false})


func _floor() -> void:
	add_child(HausTeile.Boden.new(Vector3(C.x, FLOOR, C.z), Vector3(R * 2 + 1, 3, R * 2 + 1)))
	var m := Teig.Masse.new()
	m.add(Kit.pillow(R + 0.8, 1.4, 0.3), Transform3D(Basis.IDENTITY, Vector3(C.x, FLOOR - 1.4, C.z)), Color(0.95, 0.8, 0.6), Teig.BISKUIT)
	for i in 24: # Stern aus Zuckerguss
		var a := TAU * i / 24.0
		var r := 11.0 if i % 2 else 6.0
		m.add(Kit.sphere(0.9), Transform3D(Basis.from_scale(Vector3(1, 0.2, 1)), Vector3(C.x + cos(a) * r, FLOOR + 0.02, C.z + sin(a) * r)), Color(0.9, 0.2, 0.35), Teig.GUSS)
	Teig.show(self, m.mesh())


## Gummibärchen auf den Rängen.
func _audience() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for row in 3:
		var n := 30 + row * 5
		for i in n:
			var a := DOOR + 0.3 + (TAU - 0.6) * (i + rng.randf() * 0.4) / n
			var r := R + 1.9 + row * 2.2
			if rng.randf() < 0.12:
				continue
			_seats.append(Transform3D(Basis(Vector3.UP, -a - PI / 2).scaled(Vector3.ONE * rng.randf_range(0.9, 1.25)), C + Vector3(cos(a) * r, 1.6 + row * 1.4, sin(a) * r)))
	_crowd = Publikum.herd(_seats.size())
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _crowd
	mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Konfekt.look(mmi, {"glow": 0.12, "shadow": false})
	add_child(mmi)
	var pads: Array[Transform3D] = [] # jeder sitzt auf seinem Macaron
	for s in _seats:
		pads.append(Transform3D(s.basis.orthonormalized().scaled(Vector3.ONE * Teig.fit("stadt_macaron", 1.5)), s.origin - Vector3.UP * 0.1))
	Konfekt.scatter(self, "stadt_macaron", pads, {"tints": [Color("#ff8fb0"), Color("#ffe6c8"), Color("#ffd36b"), Color("#8fd8c8")], "far": 120.0})
	for i in _seats.size():
		_seats[i].origin.y += 0.32
		_crowd.set_instance_transform(i, _seats[i])


func _gong() -> void:
	gong = Spielerei.Wackel.new()
	gong.position = C + GONG
	gong.on = level.sea_low.skin
	gong.sound = ""
	gong.reach = 1.8
	gong.tall = 4.0
	gong.stiff = 60.0
	add_child(gong)
	var m := Teig.Masse.new()
	for side: float in [-1.0, 1.0]:
		m.add(Kit.cane(5.0, 0.22, 0.0, Color(1, 0.3, 0.4), Teig.CREAM), Transform3D(Basis.IDENTITY, Vector3(0, -0.6, side * 1.9)), Color(0, 0, 0, 0), Teig.ZUCKER)
	m.add(Kit.cyl(0.18, 0.18, 4.2), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 4.3, 0)), Color(1, 0.8, 0.35), Teig.METALL)
	m.add(Kit.lathe([Vector2(0.0, 0.3), Vector2(0.4, 0.28), Vector2(0.55, 0.12), Vector2(1.45, 0.08), Vector2(1.6, -0.1), Vector2(1.45, -0.05), Vector2(0.0, 0.0)] as Array[Vector2], 48), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 2.5, 0)), Color(1.0, 0.75, 0.25), Teig.METALL)
	Teig.show(gong.skin, m.mesh())
	gong.poked.connect(func(_s: float) -> void: _begin())
	_gate = Node3D.new() # Samtkordel vor dem Eingang
	_gate.position = C + Vector3(cos(DOOR), 0, sin(DOOR)) * (R + 0.4)
	_gate.rotation.y = PI - DOOR
	add_child(_gate)
	var rope := PackedVector3Array()
	for k in 21:
		var z := (k / 10.0 - 1.0) * 3.2
		rope.append(Vector3(0, 1.8 - 0.7 * (1.0 - z * z / 10.24), z))
	Teig.part(_gate, Kit.tube(rope, 0.22, 10), Color(0.85, 0.1, 0.2), Teig.GUMMI)
	_gate.visible = false


# --- Kampf ---

func _begin() -> void:
	if wave >= 0 or won:
		return
	wave = 0
	_rest = 1.4
	level.sea_low.swell_gain = 0.2 # ruhige See: Pucks sollen gleiten
	_joy = 1.0
	Sfx.play("gong", 0.8, 0.0)
	Sfx.play("cheer", 0.9, -6.0)
	Music.stage(1)
	_gate.visible = true
	gong.visible = false
	gong.process_mode = Node.PROCESS_MODE_DISABLED


func _send() -> void:
	Sfx.play("gong", 1.0 + wave * 0.15, -3.0)
	Music.stage(wave + 1)
	var list: Array = ROUNDS[wave]
	for i in list.size():
		var foe := Rowdy.new(level.sea_low, 1.0 + 0.5 * i)
		foe.middle = C
		foe.radius = R
		foe.crown = wave == 2 and i % 3 == 0
		foe.position = C + Vector3(cos(list[i]), 0, sin(list[i])) * 10.5
		foe.position.y = level.sea_low.level(foe.position) + 7.0
		add_child(foe)
		foe._vy = 0.0
		foe._air = true
		foes.append(foe)
		foe.popped.connect(func(_at: Vector3) -> void:
			foes.erase(foe)
			_joy = 1.0
			Sfx.play("cheer", randf_range(0.95, 1.15), -10.0))
		Kit.burst(self, foe.position, Color(1, 0.8, 0.3), 20, 6.0)


func _physics_process(delta: float) -> void:
	var p := player()
	_joy = move_toward(_joy, 0.25 if wave >= 0 else 0.0, delta * 0.6)
	_bear.rotation.z = sin(Waves.time * 5.0) * 0.16 * _joy + sin(Waves.time * 1.1) * 0.04
	for i in _seats.size():
		var s := _seats[i]
		if _joy > 0.02:
			s.origin.y += absf(sin(Waves.time * 8.0 + i * 1.7)) * _joy * 0.9
		else:
			s.origin.y += 0.04 * sin(Waves.time * 2.0 + i)
		_crowd.set_instance_transform(i, s)
	if p == null or level.here != nr or p.dead:
		return
	for i in _spots.size():
		var at := p.global_position if wave >= 0 and i < 2 else C + Vector3(cos(Waves.time * 0.7 + i * 2.0), 0, sin(Waves.time * 0.9 + i)) * 7.0
		_spots[i].look_at(_spots[i].global_position + (at - _spots[i].global_position).normalized().slerp(-_spots[i].global_basis.z, 0.93))
	if wave < 0:
		return
	var off := (p.global_position - C) * Vector3(1, 0, 1) # erst zu Ende kämpfen
	if off.length() > R - 0.4:
		p.global_position -= off.normalized() * (off.length() - R + 0.4)
	if p.global_position.y < FLOOR + 0.1 and (p.form as DiveForm).swimming:
		p.global_position.y = FLOOR + 0.1
	if not foes.is_empty():
		if wave == 0 and not level.is_solid():
			level.show_key("stomp", "hold")
		return
	_rest -= delta
	if _rest > 0.0:
		return
	if _rest > -1.0: # Welle kommt
		_rest = -9.0
		_send()
		return
	wave += 1
	if wave < ROUNDS.size():
		if p.hearts < p.max_hearts and Balance.level < Balance.MASTER:
			_throw_heart(p)
		_rest = 1.6
		return
	_win()


## Ein Bärchen von den Rängen wirft Klecks zwischen zwei Runden ein Herz zu.
func _throw_heart(p: Player) -> void:
	var heart := Pickups.Heart.new()
	heart.scale = Vector3.ONE * 1.5
	add_child(heart)
	heart.set_physics_process(false) # im Flug noch nicht zu greifen
	var out := ((p.global_position - C) * Vector3(1, 0, 1)).normalized()
	var from := C + (out if out != Vector3.ZERO else Vector3.BACK) * (R + 2.5) + Vector3.UP * 3.5
	heart.global_position = from
	heart.reset_physics_interpolation()
	_joy = 1.0
	Sfx.at("whistle", from, 1.3, -8.0)
	var fly := heart.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	fly.tween_method(func(k: float) -> void:
		heart.global_position = from.lerp(p.global_position + Vector3.UP * 0.8, k) + Vector3.UP * 14.0 * k * (1.0 - k)
		heart.rotation.y += 0.12, 0.0, 1.0, 0.9)
	fly.tween_callback(heart.set_physics_process.bind(true))


func _win() -> void:
	wave = -1
	level.sea_low.swell_gain = 1.0
	won = true
	_joy = 6.0
	_gate.visible = false
	Music.stage(1)
	Music.jingle("becken_sieg")
	Sfx.play("cheer", 1.0, 0.0)
	for i in 4:
		Kit.confetti(self, C + Vector3(cos(i * PI / 2) * 6.0, 4.0, sin(i * PI / 2) * 6.0), 60)
	for i in 25:
		var c := Coin.new()
		var a := i * 2.4
		c.position = C + Vector3(cos(a), 0, sin(a)) * (1.0 + i * 0.28) + Vector3.UP * 1.2
		add_child(c)
	var gift := Zutat.new("gold")
	gift.position = C + Vector3.UP * 1.2
	add_child(gift)
	player().heal()


func restart() -> void:
	if wave < 0:
		return
	for f in foes:
		if is_instance_valid(f):
			f.queue_free()
	foes.clear()
	wave = -1
	level.sea_low.swell_gain = 1.0
	Music.stage(1)
	_gate.visible = false
	gong.visible = true
	gong.process_mode = Node.PROCESS_MODE_INHERIT
