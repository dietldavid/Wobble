extends Abschnitt
## Krawallkuchen (freiwillig): runde Arena im Meer mit Rängen voller Gummibärchen. Drei Runden.
## Flüssig sinken die Raufbolde ein, fest stecken sie: Der Schneebesen kickt sie dann ineinander.

const C := Karte.ARENA
const R := 15.0
const FLOOR := 34.0
const DOOR := PI ## Eingang zeigt nach -x, zum Landeplatz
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
var _spots: Array[Node3D] = []


func build() -> void:
	song = "becken_krawall"
	mood = "6"
	lay_path([Vector3(46, 40, -1078), Vector3(58, 40, -1084), C])
	_ring()
	_floor()
	_audience()
	_gong()
	coins(Vector3(47, 41, -1079), Vector3(57, 41, -1084), 5)
	rast(Vector3(56.5, 40.2, -1079.5), Vector3(55, 40.4, -1083), -PI / 2, Karte.SOLID).near = 6.0
	level.total += 25


## Runde Tribüne, offen am Eingang.
func _ring() -> void:
	var gap := 0.17
	var layers := [[0.0, 20.0, Color(0.55, 0.08, 0.16), Teig.BISKUIT], [0.0, 39.2, Teig.CREAM, Teig.SAHNE], [0.0, 40.0, Color(0.85, 0.12, 0.22), Teig.GUSS], [0.0, 41.3, Color(1.0, 0.8, 0.35), Teig.METALL], [0.5, 41.6, Color(0.85, 0.12, 0.22), Teig.GUSS],
		[2.2, 41.6, Teig.CREAM, Teig.SAHNE], [2.2, 43.0, Color(0.85, 0.12, 0.22), Teig.GUSS], [4.4, 43.0, Teig.CREAM, Teig.SAHNE], [4.4, 44.4, Color(0.85, 0.12, 0.22), Teig.GUSS], [6.8, 44.4, Color(1.0, 0.8, 0.35), Teig.METALL], [7.2, 45.0, Color(0.7, 0.1, 0.18), Teig.GUSS], [7.6, 44.0, Color(0.55, 0.08, 0.16), Teig.BISKUIT], [8.4, 20.0]]
	var n := 84
	var m := Teig.Masse.new()
	for i in layers.size() - 1:
		m.sheet(1, n, func(k: int, j: int) -> Vector3:
			var a := DOOR + gap + (TAU - 2.0 * gap) * j / n
			var l: Array = layers[i + k]
			var r: float = R + 0.6 + l[0] + (0.18 * sin(a * 40.0) if layers[i][3] == Teig.SAHNE else 0.0)
			return C + Vector3(cos(a) * r, l[1] - C.y, sin(a) * r), layers[i][2], layers[i][3], Callable(), true)
	for side: float in [-1.0, 1.0]: # Stirnseiten am Eingang: Pfosten mit Goldkugeln
		var a := DOOR + side * gap
		for k in 4:
			var at := C + Vector3(cos(a), 0, sin(a)) * (R + 1.2 + k * 2.2)
			m.add(Teig.brick(Vector3(2.3, 25.0 + k * 1.4, 1.2), 0.3), Transform3D(Basis(Vector3.UP, -a), at + Vector3.UP * (-10.8 + k * 0.7)), Color(0.85, 0.12, 0.22), Teig.GUSS)
		var post := C + Vector3(cos(a), 0, sin(a)) * (R + 8.6)
		m.add(Kit.cane(9.0, 0.6, 0.0, Color(1, 0.2, 0.3), Teig.CREAM), Transform3D(Basis.IDENTITY, post - Vector3.UP * 1.5), Color(0, 0, 0, 0), Teig.ZUCKER)
		m.add(Kit.sphere(1.1), Transform3D(Basis.IDENTITY, post + Vector3.UP * 8.0), Color(1.0, 0.78, 0.3), Teig.METALL)
	Teig.show(fern, m.mesh())
	for i in 28: # Wände
		var a := DOOR + TAU * (i + 0.5) / 28.0
		if absf(angle_difference(a, DOOR)) < gap + 0.02:
			continue
		wall(C + Vector3(cos(a), -0.06, sin(a)) * (R + 5.0) + Vector3.UP * -2.0, Vector3(8.6, 20, 3.9), -a, Walkable.LAYER_SOLID)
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
	var m := Teig.Masse.new()
	m.add(Kit.sphere(0.42), Transform3D(Basis.from_scale(Vector3(1, 1.15, 0.85)), Vector3(0, 0.45, 0)), Color.WHITE, Teig.GUMMI, 0.9)
	m.add(Kit.sphere(0.34), Transform3D(Basis.IDENTITY, Vector3(0, 1.08, 0)), Color.WHITE, Teig.GUMMI, 0.9)
	for side: float in [-1.0, 1.0]:
		m.add(Kit.sphere(0.13), Transform3D(Basis.IDENTITY, Vector3(side * 0.24, 1.38, 0)), Color.WHITE, Teig.GUMMI, 0.9)
		m.add(Kit.sphere(0.15), Transform3D(Basis.from_scale(Vector3(1, 1.7, 1)), Vector3(side * 0.42, 0.75, 0.05)), Color.WHITE, Teig.GUMMI, 0.9)
		m.add(Kit.sphere(0.06), Transform3D(Basis.IDENTITY, Vector3(side * 0.13, 1.14, 0.3)), Color(0.05, 0.02, 0.05), Teig.SCHOKO)
	_crowd = MultiMesh.new()
	_crowd.transform_format = MultiMesh.TRANSFORM_3D
	_crowd.use_colors = true
	_crowd.mesh = m.mesh()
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
	_crowd.instance_count = _seats.size()
	for i in _seats.size():
		_crowd.set_instance_transform(i, _seats[i])
		_crowd.set_instance_color(i, [Color(1, 0.25, 0.3), Color(1, 0.75, 0.15), Color(0.35, 0.85, 0.35), Color(1, 0.5, 0.15), Color(0.95, 0.95, 0.85)][rng.randi() % 5])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _crowd
	mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.material_override = Kit.mat(Color.WHITE, 0.12, 0.9)
	(mmi.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
	(mmi.material_override as StandardMaterial3D).vertex_color_is_srgb = true
	add_child(mmi)


func _gong() -> void:
	gong = Spielerei.Wackel.new()
	gong.position = C + Vector3.UP * 0.1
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
		_rest = 1.6
		return
	_win()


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
