extends Abschnitt
## Der eingefrorene Sprung: Der Wal will über den Zuckerwall und schafft es immer knapp nicht. Wird
## das Meer fest, während er oben hängt, bleiben er und die Wasserkrone in der Luft stehen. Klecks
## klettert über die Spritzer und den Rücken bis zur Nase und auf den Wall.

enum { SWIM, RISE, HANG, FALL }

const SEA := Karte.LOW
const POT := Vector3(0, SEA, -2060) ## Mitte des Topfs, den der Wall umschließt
const R_IN := 74.0
const R_OUT := 100.0
const TOP := 66.0
const RAFT := Vector3(-26, SEA + 0.9, -1937)
const LOOK := -1.3 ## Blick vom Floß auf den Sprung
const CARAMEL := Color(1.0, 0.63, 0.3)
const SIZE := 1.25
const TILT := 54.0
const NOSE_AT := Vector3(0, 67.4, -1961.6) ## da ist die Nase oben im Sprung
const RING := Vector3(0, SEA, -1942) ## Mitte der Wasserkrone
const RISE_TIME := 1.35
const FALL_TIME := 1.35
const PERIOD := 11.0
const GRACE := 0.14 ## so viel zu früh oder zu spät zählt noch
const STAIR := [[172, 10.0, 41.6], [148, 10.0, 42.9], [125, 9.6, 44.2], [101, 9.2, 45.5], [77, 8.6, 46.8], [51, 7.8, 48.1], [24, 6.8, 49.4], [-8, 5.2, 50.6]] ## Winkel, Abstand, Höhe der Tritte
const AWAY := [Vector3(-1.5, 48.1, -1929.8), Vector3(-5.5, 49.4, -1927.8), Vector3(-9.8, 50.7, -1929.6)] ## Seitenweg zum Versteck
const DROPS := 170

var whale: Wal
var phase := SWIM
var clock := 0.0
var caught := false
var misses := 0
var leaps := 0
var running := false
var done := false
var _tips: Array[Tritt] = []
var _crown: MeshInstance3D
var _drops := MultiMesh.new()
var _seeds: PackedVector4Array = [] ## je Tropfen Winkel, Schwung nach außen, nach oben, Verspätung
var _syrup: StandardMaterial3D
var _wet: Array[GeometryInstance3D] = [] ## alles, was mit dem Meer fest wird
var _loop := Curve3D.new()
var _apex: Transform3D
var _was_solid := false
var _busy := false
var _next_ball := 2.0
var _stuck := 0.0
var _raft: Node3D
var _home: Rast
var _gold: Array[Coin] = [] ## hängen erst in der Luft, wenn die Krone steht
var _heave := Vector2.ZERO
var _baron: Baron ## lugt über den Wall
var _peek := 0.0 ## 0 geduckt … 1 oben
var _show_for := 0.0
var _flee := -1.0 ## Sekunden auf der Flucht


## Trittfläche eines erstarrten Spritzers.
class Tritt extends Walkable:
	var r := 1.65
	var on := false
	var note := -1 ## Stufen klingen beim Betreten: die Treppe ist ein Glockenspiel
	var _last := -9.0

	func edge_distance(pos: Vector3) -> float:
		return r - Vector2(pos.x - global_position.x, pos.z - global_position.z).length() if on else -1.0

	func touched(_pos: Vector3, _impact: float) -> void:
		if note < 0 or Waves.time - _last < 0.5:
			return
		_last = Waves.time
		Sfx.note("perle", Music.tone(note), -4.0)
		Kit.ring(get_parent(), global_position + Vector3.UP * 0.1, Color(1, 0.85, 0.45), r * 1.5)


func build() -> void:
	song = "becken_sprung"
	mood = "9"
	Music.prepare("becken_sprung")
	lay_path([RAFT + Vector3(2, 1, 12), RAFT + Vector3(0, 1, 0), RING + Vector3(2, 4, 8), RING + Vector3(4, 10, -3), Vector3(0, 60, -1957), Vector3(0, TOP + 1, -1966), Vector3(0, TOP + 1, -1984)])
	_dam()
	_make_raft()
	whale = Wal.new(SIZE)
	whale.stone = Color(0.55, 0.78, 1.0) # Kandiszucker, hautfarben sähe er nackt aus
	add_child(whale)
	var lean := Basis(Vector3.RIGHT, deg_to_rad(TILT))
	_apex = Transform3D(lean, NOSE_AT - lean * (Wal.NOSE * SIZE))
	for q: Vector3 in [Vector3(0, 32, -1946), Vector3(20, 30, -1940), Vector3(31, 30, -1920), Vector3(18, 31, -1902), Vector3(-6, 32, -1900), Vector3(-26, 31, -1912), Vector3(-26, 29, -1932), Vector3(-12, 23, -1941), Vector3(0, 17, -1942)]:
		_loop.add_point(q)
	for i in _loop.point_count:
		var reach := (_loop.get_point_position(mini(i + 1, _loop.point_count - 1)) - _loop.get_point_position(maxi(i - 1, 0))) / 6.0
		_loop.set_point_in(i, -reach)
		_loop.set_point_out(i, reach)
	whale.visible = false
	_make_crown()
	_show_leap()
	_baron = Baron.new()
	_baron.rotation.y = PI # zum Wasser
	_baron.scale = Vector3.ONE * 0.75
	_baron.visible = false
	_baron.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_baron)
	_home = rast(RAFT + Vector3(-3.4, 0, 1.0), RAFT + Vector3(0, 0.2, 0.6), LOOK, Karte.LIQUID)
	konditor(4, AWAY[2] + Vector3.UP * 0.4)
	for q: Array in STAIR:
		var a := deg_to_rad(float(q[0]))
		_gold.append(coin(Vector3(RING.x + cos(a) * float(q[1]), float(q[2]) + 1.1, RING.z + sin(a) * float(q[1]))))
	for q: Vector3 in AWAY:
		_gold.append(coin(q + Vector3(0.9, 1.1, 0)))
	coins(Vector3(-3, TOP + 1, -1966), Vector3(-9, TOP + 1, -1976), 5)
	coins(Vector3(3, TOP + 1, -1966), Vector3(9, TOP + 1, -1976), 5)
	rast(Vector3(7.5, TOP, -1969), Vector3(3, TOP + 0.2, -1968.5), 0.0, Karte.ANY)


# --- Kulisse ---

func _dam() -> void:
	var m := Teig.Masse.new()
	var prof: Array[Vector2] = [Vector2(73, -22), Vector2(R_IN, 0), Vector2(R_IN, 20), Vector2(74.6, 24.6), Vector2(76, 26), Vector2(87, 26), Vector2(98, 26), Vector2(99.4, 24.8), Vector2(R_OUT, 22), Vector2(101, 10), Vector2(102.5, 0), Vector2(107, -22)]
	var ring := Kit.lathe(prof, 144)
	m.add(ring, Transform3D.IDENTITY, Color(1.0, 0.8, 0.78), Teig.ZUCKER)
	for q: Array in [[1.5, 102.4, 1.1, Color(0.95, 0.4, 0.55)], [8.0, 101.4, 0.8, Color(1, 0.95, 0.88)], [16.0, 100.7, 0.8, Color(1, 0.95, 0.88)]]: # Bänder aus Zuckerguss
		var band := Kit.lathe([Vector2(q[1] - 0.6, q[2]), Vector2(q[1] + 0.35, q[2] * 0.75), Vector2(q[1] + 0.6, 0), Vector2(q[1] + 0.4, -q[2] * 0.75), Vector2(q[1] - 0.6, -q[2])] as Array[Vector2], 144)
		m.add(band, Transform3D(Basis.IDENTITY, Vector3.UP * float(q[0])), q[3], Teig.GUSS)
	var turns := PackedFloat32Array() # vorn, wo man hinkommt, fein, hinten grob
	var step := 0.0
	while step < TAU:
		turns.append(step)
		step += 0.0034 if absf(step - PI / 2) < 0.95 else 0.013
	turns.append(TAU)
	for inside in 2: # Zuckerguss läuft in runden Nasen über die Kante
		var sign_ := -1.0 if inside else 1.0
		m.sheet(11, turns.size() - 1, func(j: int, i: int) -> Vector3:
			var a := turns[i]
			var drip := 1.5 + 5.4 * Tortenwand.nose(a * 100.0, 100.0 * TAU / 236.0, 3.0 + inside) * (0.7 + 0.3 * sin(a * 17.0))
			var row: Array = [[0.0, 26.35], [4.0, 26.36], [9.0, 26.4], [11.6, 26.35], [12.9, 25.95], [13.45, 25.2], [13.5, 25.0 - drip * 0.4], [13.6, 25.0 - drip * 0.75], [13.85, 25.0 - drip * 0.92], [13.8, 25.0 - drip], [13.3, 24.8 - drip], [12.7, 25.1 - drip]][j]
			var r := 87.0 + sign_ * float(row[0]) + (clampf((25.0 - float(row[1])) * 0.08, 0.0, 0.6) if not inside else 0.0)
			return Vector3(cos(a) * r, row[1], sin(a) * r), Color(1, 0.4, 0.58), Teig.GUSS, func(j: int, _i: int) -> float: return [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.95, 0.75, 0.55, 0.45][j], inside == 0)
	for i in 48: # Sahnegirlanden zwischen den Macarons
		var a0 := TAU * (i * 2 + 0.5) / 96.0
		var swag := PackedVector3Array()
		for k in 17:
			var f := k / 16.0
			var a := a0 + TAU / 48.0 * f
			swag.append(Vector3(cos(a) * 100.95, 15.9 - 2.6 * 4.0 * f * (1.0 - f) * 0.75 + 0.14 * absf(sin(k * PI / 2.0)), sin(a) * 100.95))
		m.add(Kit.tube(swag, 0.42, 8), Transform3D.IDENTITY, Teig.CREAM, Teig.SAHNE)
	Teig.show(fern, m.mesh(), POT)
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	col.shape = ring.create_trimesh_shape()
	body.add_child(col)
	body.position = POT
	fern.add_child(body)
	var rope: Array[Transform3D] = [] # gespritzte Sahnestränge auf den Bändern, nur auf der Seite, von der man kommt
	for y: float in [8.0, 16.6]:
		for i in 150:
			var a := PI / 2 + (i - 74.5) * 0.0198
			rope.append(Transform3D(Basis(Vector3(-sin(a), 0, cos(a)), Vector3(cos(a), 0, sin(a)), Vector3.UP).orthonormalized().scaled(Vector3(1.0, 1.25, 1.5)), POT + Vector3(cos(a) * (101.55 if y < 10.0 else 100.9), y, sin(a) * (101.55 if y < 10.0 else 100.9))))
	Konfekt.scatter(fern, "sahne_wulst", rope)
	var lists := {"macaron": [], "kirsche": [], "sahne_tupfen": [], "zuckerstange": [], "stadt_erdbeere": []}
	for i in 96:
		var a := TAU * (i + 0.5) / 96.0
		var out := Vector3(cos(a), 0, sin(a))
		var face := Basis.looking_at(-out)
		if i % 2 == 0:
			lists["macaron"].append(Transform3D((face * Basis(Vector3.RIGHT, PI / 2)).scaled(Vector3.ONE * Teig.fit("macaron", 5.2)), POT + out * 100.6 + Vector3.UP * 12.0))
		else:
			lists["kirsche"].append(Transform3D(face.scaled(Vector3.ONE * Teig.fit("kirsche", 2.8)), POT + out * 101.0 + Vector3.UP * 11.0))
		if i % 2 == 0: # Erdbeeren in der unteren Reihe
			lists["stadt_erdbeere"].append(Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out).scaled(Vector3.ONE * Teig.fit("stadt_erdbeere", 3.0)), POT + Vector3(cos(a + 0.0327), 0, sin(a + 0.0327)) * 101.9 + Vector3.UP * 4.6))
		for edge: float in [97.0, 77.0]:
			var spot := POT + out * edge + Vector3.UP * 26.2
			if absf(spot.x) < 9.0 and spot.z > POT.z: # hier kommt man an und hier geht es hinein
				continue
			var tall := 3.4 if i % 4 else 6.5
			lists["zuckerstange" if i % 4 == 0 else "sahne_tupfen"].append(Transform3D(Basis(Vector3.UP, a * 7.0).scaled(Vector3.ONE * Teig.fit("zuckerstange" if i % 4 == 0 else "sahne_tupfen", tall)), spot))
	for kind: String in lists:
		var list: Array[Transform3D] = []
		list.assign(lists[kind])
		Konfekt.scatter(fern, kind, list, {"tints": [Color(1, 0.62, 0.7), Color(0.62, 0.88, 0.78), Color(1, 0.82, 0.5), Color(0.75, 0.62, 1.0)] if kind == "macaron" else []})


func _make_raft() -> void:
	var floor_ := HausTeile.Boden.new(RAFT, Vector3(11, 1.4, 11))
	add_child(floor_)
	_raft = Node3D.new()
	_raft.position = RAFT
	add_child(_raft)
	Konfekt.model(_raft, "sprung_floss")
	var streu: Array[Transform3D] = []
	for i in 44: # Streusel auf dem Gussrand
		var s := fmod(i * 0.618, 1.0) * 10.4 - 5.2
		streu.append(Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * Teig.fit("streusel", 0.42)), Basis(Vector3.UP, (i % 4) * PI / 2) * Vector3(s, 0.0, 5.42 + 0.14 * sin(i * 3.0))))
	Konfekt.scatter(_raft, "streusel", streu, {"tints": [Color("#ff4f7b"), Color("#ffc93c"), Color("#37b6f6"), Color.WHITE, Color("#7fd94a")]})
	for i in 4:
		var at := Basis(Vector3.UP, i * PI / 2) * Vector3(4.95, -0.04, 4.95)
		Konfekt.model(_raft, "sahne_tupfen", at, {"scale": Teig.fit("sahne_tupfen", 1.7), "turn": i * 1.3})
	Konfekt.model(_raft, "kirsche", Vector3(4.95, 1.25, 4.95), {"scale": Teig.fit("kirsche", 1.2)})


# --- Wasserkrone und Tropfen ---

func _make_crown() -> void:
	_syrup = Kit.mat(Color(1.0, 0.5, 0.45), 0.05, 1.0)
	_syrup.emission_enabled = true
	_syrup.emission = Color(0.5, 0.12, 0.2)
	_syrup.rim_enabled = true
	_syrup.rim = 0.5
	_syrup.rim_tint = 0.6
	_syrup.backlight_enabled = true # die Abendsonne scheint durch
	_syrup.backlight = Color(0.9, 0.35, 0.3)
	_syrup.cull_mode = BaseMaterial3D.CULL_DISABLED
	_crown = MeshInstance3D.new()
	_crown.mesh = Konfekt.mesh("sprung_krone") # die Tritte im Modell stehen nach STAIR
	_wet.append(_crown)
	_crown.position = RING
	_crown.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_crown)
	for q: Array in STAIR:
		var a := deg_to_rad(float(q[0]))
		_tread(Vector3(RING.x + cos(a) * float(q[1]), q[2], RING.z + sin(a) * float(q[1])))
	for i in AWAY.size(): # frei schwebende Riesentropfen
		_tread(AWAY[i])
		var blob := MeshInstance3D.new()
		blob.mesh = Konfekt.mesh("sprung_tropfen")
		blob.scale = Vector3.ONE * (1.75 if i < 2 else 2.2)
		_wet.append(blob)
		_tips[-1].r = 1.7 if i < 2 else 2.1
		_tips[-1].add_child(blob)
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	var ball := SphereMesh.new() # leicht: es fliegen fast zweihundert
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 26
	ball.rings = 13
	_drops.mesh = Teig.wear(Kit.uncolored(ball), CARAMEL, Teig.KARAMELL)
	_drops.instance_count = DROPS
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in DROPS:
		_seeds.append(Vector4(rng.randf() * TAU, rng.randf_range(1.0, 9.0), rng.randf_range(6.0, 17.0), rng.randf_range(0.0, 0.5)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _drops
	_wet.append(mi)
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mi.custom_aabb = AABB(RING - Vector3(40, 5, 40), Vector3(80, 45, 80))
	add_child(mi)
	_glaze(false)


## Flüssig ist das Wasser rosa und klar, fest wird es zu Karamell.
func _glaze(solid: bool) -> void:
	for i in _gold.size():
		if is_instance_valid(_gold[i]):
			_gold[i].visible = solid and phase == HANG
	for g in _wet:
		if solid:
			g.material_override = null
			Konfekt.look(g, {"glow": 0.22})
		else:
			g.material_override = _syrup


func _tread(at: Vector3) -> void:
	var t := Tritt.new()
	t.position = at
	t.step_sound = "step"
	t.safe = false
	t.note = _tips.size() + 1
	add_child(t)
	_tips.append(t)


## 0 … 1: wie weit die Krone steht.
func _crown_up() -> float:
	match phase:
		RISE: return ease(clampf(clock / RISE_TIME * 1.25 - 0.25, 0.0, 1.0), 0.45)
		HANG: return 1.0
		FALL: return 1.0 - smoothstep(0.1, 0.85, clock / FALL_TIME)
	return 0.0


## Sekunden, die die Tropfen schon fliegen; oben im Sprung bleibt die Zeit fast stehen.
func _air_time() -> float:
	match phase:
		RISE: return clock
		HANG: return RISE_TIME + 0.12 * clock / hang()
		FALL: return RISE_TIME + 0.12 + clock
	return -1.0


func _show_leap() -> void:
	var up := _crown_up()
	_crown.visible = up > 0.01
	_crown.scale = Vector3(0.6 + 0.4 * up, maxf(up, 0.01), 0.6 + 0.4 * up)
	var solid := level.sea_low.solid
	for i in _tips.size():
		var t := _tips[i]
		if i < STAIR.size():
			var q: Array = STAIR[i]
			var a := deg_to_rad(float(q[0]))
			t.global_position = RING + Vector3(cos(a) * float(q[1]) * (0.6 + 0.4 * up), (float(q[2]) - SEA) * up, sin(a) * float(q[1]) * (0.6 + 0.4 * up))
		else:
			t.global_position = AWAY[i - STAIR.size()] - Vector3.UP * (1.0 - up) * 16.0
			t.visible = up > 0.25
		t.on = solid and up > 0.3
	var u := _air_time()
	for i in DROPS:
		var s := _seeds[i]
		var t := u - s.w - 0.15
		var y := s.z * t - 4.6 * t * t
		if u < 0.0 or t <= 0.0 or y < -0.5:
			_drops.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), RING))
			continue
		var out := Vector3(cos(s.x), 0, sin(s.x))
		var way := out * s.y + Vector3.UP * (s.z - 9.2 * t)
		var size := 0.14 + 0.5 * fmod(i * 0.618, 1.0) ** 3.0
		var long := 1.0 + clampf(way.length() * 0.05, 0.0, 0.8)
		var b := Basis(Quaternion(Vector3.UP, way.normalized())) if way.length() > 0.1 else Basis.IDENTITY
		_drops.set_instance_transform(i, Transform3D(b * Basis.from_scale(Vector3(size, size * long, size)), RING + out * (5.5 + s.y * t) + Vector3.UP * y))


# --- Der Sprung ---

func hang() -> float:
	return [1.6, 1.0, 0.65][Balance.level]


func swim_time() -> float:
	return PERIOD - RISE_TIME - FALL_TIME - hang()


func _pose_at(what: int, time: float) -> Transform3D:
	match what:
		RISE:
			var k := 1.0 - (1.0 - clampf(time / RISE_TIME, 0.0, 1.0)) ** 2.2
			var lean := Basis(Vector3.RIGHT, deg_to_rad(lerpf(74.0, TILT, smoothstep(0.2, 1.0, k)))) * Basis(Vector3.BACK, (1.0 - k) * 0.7)
			return Transform3D(lean, _apex.origin - lean * Vector3(0, 0, -1) * 37.0 * (1.0 - k))
		HANG: # er rudert mit den Flossen und rutscht ein Stück
			var k := time / hang()
			return Transform3D(_apex.basis * Basis(Vector3.BACK, 0.05 * sin(time * 9.0) * k), _apex.origin + _apex.basis * Vector3(0, 0, 0.5 * k * k))
		FALL:
			var k := clampf(time / FALL_TIME, 0.0, 1.0)
			var lean := Basis(Vector3.RIGHT, deg_to_rad(lerpf(TILT, 4.0, smoothstep(0.1, 0.95, k)))) * Basis(Vector3.BACK, 0.5 * sin(k * PI))
			return Transform3D(lean, _apex.origin.lerp(Vector3(3, SEA - 0.5, -1943), k * k) + _apex.basis * Vector3(0, 0, 0.5))
	var length := _loop.get_baked_length()
	var part := clampf(time / swim_time(), 0.0, 1.0)
	var s := length * (part + 0.06 * sin(part * TAU))
	var at := _loop.sample_baked(s, true)
	var to := _loop.sample_baked(minf(s + 3.0, length), true)
	var look := Basis.looking_at(to - at) if at.distance_to(to) > 0.5 else Basis(Vector3.RIGHT, deg_to_rad(74.0))
	var pose := Transform3D(look, at)
	pose = _pose_at(FALL, FALL_TIME).interpolate_with(pose, smoothstep(0.0, 1.3, time))
	return pose.interpolate_with(_pose_at(RISE, 0.0), smoothstep(swim_time() - 1.4, swim_time(), time))


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_spy(delta)
	if not running:
		return
	_raft_bob(delta)
	var solid := level.sea_low.solid
	if solid != _was_solid:
		_was_solid = solid
		_tipped(solid)
	if solid:
		if whale.stiff:
			_roll_balls(delta)
			_watch_top()
			if not caught:
				_stuck += delta
				if _stuck > 5.0:
					_ask()
		else: # er wartet unten und pocht gegen die Decke
			_stuck += delta
			if _stuck > 5.0:
				_ask()
		return
	clock += delta
	var ends: float = [swim_time(), RISE_TIME, hang(), FALL_TIME][phase]
	if clock >= ends:
		clock -= ends
		phase = (phase + 1) % 4
		_began()
	if phase == SWIM and clock > swim_time() - 1.5 and clock - delta <= swim_time() - 1.5: # Ankündigung
		Sfx.at("wal_1", RING, 0.9, 0.0)
		for i in 5:
			Kit.burst(self, RING + Vector3(randf_range(-4, 4), 0.3, randf_range(-4, 4)), Color(1, 0.9, 0.85), 16, 5.0, 0.2)
	if phase == RISE or phase == HANG:
		if leaps > 1 and (phase == HANG or clock > RISE_TIME * 0.45):
			_ask()
		_look_up(delta)
	_push_swimmer()


func _process(_delta: float) -> void:
	if not running or whale.stiff:
		return
	var ahead := 0.0 if level.sea_low.solid else (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second
	whale.lead(_pose_at(phase, maxf(clock + ahead, 0.0)))
	_show_leap()


func _began() -> void:
	match phase:
		RISE:
			leaps += 1
			Sfx.at("splash", RING, 0.6, 5.0)
			Sfx.at("wal_3", RING, 0.95, 2.0)
			whale.mood("angestrengt")
			whale.flap()
			level.sea_low.swell(RING, 1.3)
			Juice.add_shake(0.4)
			_heave.y += 1.4
		HANG:
			whale.mood("staunend")
			Sfx.at("whistle", NOSE_AT, 0.8, -8.0)
		FALL:
			Sfx.at("wal_haa", RING, 1.15, -2.0)
			_jeer(2.6, 4.0)
		SWIM:
			whale.mood("")
			Sfx.at("splash", RING, 0.5, 6.0)
			level.sea_low.swell(Vector3(0, SEA, -1943), 1.6)
			Juice.add_shake(0.6)
			Juice.rumble(0.5, 0.8, 0.3)
			_heave.y += 2.4
			for i in 6:
				Kit.burst(self, Vector3(randf_range(-7, 7), SEA + 0.5, -1943 + randf_range(-9, 9)), Color(1, 0.92, 0.88), 40, 14.0, 0.3)


func _tipped(solid: bool) -> void:
	_stuck = 0.0
	_glaze(solid)
	if not solid:
		if whale.stiff:
			whale.harden(false)
			Sfx.at("wal_haa", RING, 1.0, 0.0)
			if phase == HANG or phase == RISE:
				phase = FALL
				clock = 0.0
		if caught and not done:
			Music.stage(1)
		caught = false
		_home.state = Karte.LIQUID
		_clear_balls()
		return
	var high := phase == HANG or phase == RISE and clock > RISE_TIME - GRACE or phase == FALL and clock < GRACE
	if high:
		phase = HANG
		clock = 0.0
	if high or phase == FALL and clock < FALL_TIME * 0.7 or phase == RISE and clock > RISE_TIME * 0.35:
		whale.lead(_pose_at(phase, clock))
		whale.harden(true)
	_show_leap()
	if not high:
		if whale.stiff:
			misses += 1
			whale.mood("traurig" if Wal.MOODS.has("traurig") else "muede")
		return
	caught = true
	_home.state = Karte.SOLID # die Skulptur bleibt stehen, auch wenn die Herzen ausgehen
	for l in whale._stand.get_children(): # unten geht es nur über die Spritzer hinauf
		if l is Wal.Ledge and l.global_position.y < 51.2:
			l.queue_free()
	_celebrate.call_deferred()


## Alles steht still. Die Kamera fährt einmal um die Skulptur.
func _celebrate() -> void:
	if _busy or done:
		return
	_busy = true
	whale.mood("staunend")
	Music.stage(2)
	Music.jingle("becken_staunen")
	Sfx.play("kipp_fest", 0.7, 0.0)
	Juice.freeze(0.08)
	Juice.add_shake(0.5)
	var p := player()
	var from := p.global_position
	await level.play_scene(3.4, func(t: float) -> Transform3D:
		var k := smoothstep(0.0, 1.0, t / 3.4)
		var a := lerpf(2.5, 0.75, k)
		var eye := Vector3(cos(a) * 33.0, lerpf(44.0, 57.0, k), -1948.0 + sin(a) * 33.0)
		return Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(0, lerpf(50.0, 54.0, k), -1950), Vector3.UP), {"fov": 64.0})
	if p.global_position.distance_to(from) < 3.0:
		level.camera.yaw = atan2(p.global_position.x - RING.x, p.global_position.z - RING.z)
		level.camera.snap()
	if caught:
		Music.stage(3)
		whale.mood("neugierig")
	_next_ball = 3.0
	_busy = false


# --- Klettern: der Baron lässt Kaugummikugeln herunterrollen ---

class Murmel extends Node3D:
	const R := 1.0
	var line := PackedVector3Array()
	var t := -0.9 ## vor dem Losrollen wackelt sie an der Kante
	var pace := 9.0
	var hits := 0
	var _look: Node3D
	var _s := 0.0
	var _fall := Vector3.ZERO

	func _ready() -> void:
		_look = Node3D.new()
		add_child(_look)
		Teig.part(_look, Kit.sphere(R), [Color(1, 0.3, 0.5), Color(0.35, 0.8, 1.0), Color(1, 0.75, 0.2)][randi() % 3], Teig.GUMMI, Vector3.ZERO, {"glow": 0.35})
		Teig.part(_look, Kit.sphere(R * 0.45), Color.WHITE, Teig.GUSS, Vector3(0, R * 0.68, 0))
		global_position = line[0]
		Sfx.at("pfeife", global_position, 1.0, -2.0)

	func _physics_process(delta: float) -> void:
		t += delta
		if t < 0.0:
			_look.position.x = 0.14 * sin(t * 34.0)
			return
		if _fall == Vector3.ZERO:
			_s += pace * (0.45 + minf(t, 1.0)) * delta
			var i := mini(int(_s), line.size() - 2)
			var before := global_position
			global_position = line[i].lerp(line[i + 1], clampf(_s - i, 0.0, 1.0)) + Vector3.UP * 0.35 * absf(sin(_s * 0.9))
			_look.rotate_x((global_position - before).length() / R)
			if _s >= line.size() - 1.05:
				_fall = (global_position - before) / delta
		else:
			_fall.y -= 26.0 * delta
			global_position += _fall * delta
			_look.rotate_x(8.0 * delta)
			if global_position.y < Karte.LOW + 0.8:
				Kit.burst(get_parent(), global_position, Color(1, 0.7, 0.8), 22, 7.0, 0.18)
				Sfx.at("pop", global_position, 0.7, 0.0)
				queue_free()
		var p := Player.current
		if p and p.global_position.distance_to(global_position - Vector3.UP * 0.6) < R + 0.3:
			if p.invincible <= 0.0:
				hits += 1
			p.hurt(global_position)


## Der Baron taucht über der Wallkante auf und lacht.
func _jeer(seconds: float, volume := -4.0) -> void:
	if _flee >= 0.0:
		return
	_show_for = seconds
	_baron.mood("lachen")
	Sfx.at("baron_lach", _baron.global_position, 1.0, volume)


## Kurz bevor eine Kugel kommt, lugt er hervor; ist Klecks fast oben, nimmt er Reißaus.
func _spy(delta: float) -> void:
	var p := player()
	if _flee < 0.0 and caught and not _busy and p.grounded and p.global_position.y > TOP - 4.0:
		_flee = 0.0
		_baron.mood("schreck")
		_baron.hat_pop()
		Sfx.at("baron_ohje", _baron.global_position, 1.1, 0.0)
	if _flee >= 0.0:
		_flee += delta
		var k := maxf(_flee - 0.45, 0.0) / 1.3
		_baron.global_position = Vector3(3.4 + 3.0 * k, TOP + 1.9 + 12.0 * k - 34.0 * k * k, -1967.2 - 24.0 * k)
		_baron.rotation.x = -5.0 * k
		_peek = 1.0 if k < 1.0 else 0.0
	else:
		_show_for -= delta
		_peek = lerpf(_peek, 1.0 if _show_for > 0.0 else 0.0, 1.0 - exp(-(9.0 if _show_for > 0.0 else 5.0) * delta))
		_baron.global_position = Vector3(3.4 * _peek, TOP + 1.9 - 5.6 * (1.0 - _peek) + 0.25 * _peek * absf(sin(Waves.time * 9.0)), -1967.2)
		_baron.look_to(p.global_position)
	var there := _peek > 0.03
	if there != _baron.visible:
		_baron.visible = there
		_baron.process_mode = Node.PROCESS_MODE_INHERIT if there else Node.PROCESS_MODE_DISABLED
		_baron.reset_physics_interpolation()


func _roll_balls(delta: float) -> void:
	if not caught or _busy or done:
		return
	var p := player()
	if p.global_position.y < 50.0 or p.global_position.y > TOP - 1.5:
		return
	_next_ball -= delta
	if _next_ball < 0.9 and _show_for <= 0.0 and _flee < 0.0:
		_show_for = 2.4
		_baron.mood("hochmut")
	if _next_ball > 0.0:
		return
	_next_ball = [4.4, 3.3, 2.5][Balance.level]
	var ball := Murmel.new()
	ball.line.append(Vector3(0, TOP + 1.1, -1963.4))
	var z := -11.5
	while z < 7.0:
		var n := whale.global_basis.y.normalized()
		ball.line.append(whale._ridge(maxf(z, -11.0)) + n * 0.95)
		z += 1.0 / SIZE
	ball.pace = [8.0, 9.5, 11.0][Balance.level]
	add_child(ball)
	_jeer(1.5)


func _clear_balls() -> void:
	for c in get_children():
		if c is Murmel:
			c.queue_free()


## Oben angekommen: Blick zurück über das ganze Becken.
func _watch_top() -> void:
	var p := player()
	if done or p.global_position.y < TOP - 0.4 or p.global_position.z > -1962.2 or not p.grounded:
		return
	done = true
	_clear_balls()
	whale.mood("froh")
	whale.wink()
	Sfx.at("wal_2", NOSE_AT, 1.1, 0.0)
	Music.jingle("becken_staunen")
	level.play_scene(4.6, func(t: float) -> Transform3D:
		var k := smoothstep(0.0, 1.0, t / 4.6)
		var eye := Vector3(lerpf(-9.0, 5.0, k), lerpf(TOP + 3.0, TOP + 13.0, k), lerpf(-1972.0, -1984.0, k))
		return Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(0, lerpf(TOP, 44.0, k), lerpf(-1960.0, -1880.0, k)), Vector3.UP), {"fov": 66.0})


# --- Drumherum ---

## Zeigt die Taste, wenn er schon einmal umsonst gesprungen ist oder etwas feststeckt.
func _ask() -> void:
	var form := player().form as DiveForm
	if form and not _busy and not level.in_scene:
		level.show_key("stomp", "release" if form.armed else "hold")


func _look_up(delta: float) -> void:
	var p := player()
	if p.global_position.distance_to(RING) < 42.0 and not level.in_scene:
		level.camera.pitch = lerpf(level.camera.pitch, 0.0, 1.0 - exp(-2.2 * delta))


func _push_swimmer() -> void:
	var p := player()
	var off := p.global_position - RING
	if phase == RISE and clock < 0.5 and Vector2(off.x, off.z).length() < 7.0 and p.global_position.y < SEA + 3.0 and p.ride == null:
		off.y = 0.0
		p.global_position.y = maxf(p.global_position.y, SEA + 0.6)
		Wurf.fling(p, (off.normalized() if off.length() > 0.5 else Vector3.BACK) * 12.0 + Vector3.UP * 17.0)


func _raft_bob(delta: float) -> void:
	_heave.y += (-_heave.x * 30.0 - _heave.y * 1.8) * delta
	_heave.x += _heave.y * delta
	var calm := 0.0 if level.sea_low.solid else 1.0
	_raft.rotation = Vector3(_heave.x * 0.12, 0, _heave.x * 0.07 + 0.012 * sin(Waves.time * 1.3)) * calm


# --- Ablauf ---

func enter() -> void:
	var before: Node = level.sections.get(8)
	var riding: bool = before != null and before.get("ride") != null and before.get("ride").on
	if not running and not _busy and not riding: # sonst wartet er auf das Ende des Walritts, siehe take()
		begin()


func begin() -> void:
	running = true
	whale.visible = true
	phase = SWIM
	clock = swim_time() - 3.2
	_was_solid = level.sea_low.solid


## Der Walritt endet hier: Der Wal setzt Klecks auf dem Floß ab und schaut den Wall hinauf.
func take(ridden: Wal) -> void:
	var p := player()
	_busy = true
	p.place(ridden.back(0.36) + Vector3.UP * 0.3)
	var hop := Sprungbogen.new()
	hop.goal = RAFT + Vector3(0, 0.1, 0.6)
	add_child(hop)
	hop.begin(p)
	ridden.mood("neugierig")
	Sfx.play("jump", 0.9, -4.0)
	get_tree().create_timer(1.7).timeout.connect(func() -> void: _jeer(3.4, 6.0))
	var dive := create_tween()
	dive.tween_interval(3.0)
	dive.tween_method(func(k: float) -> void: ridden.lead(Transform3D(Basis(Vector3.RIGHT, -0.7 * smoothstep(0.0, 0.5, k)), Vector3(0, SEA + 0.7 - 24.0 * k * k, -1928.0 - 9.0 * k))), 0.0, 1.0, 1.4)
	await level.play_scene(4.6, func(t: float) -> Transform3D:
		var k := smoothstep(0.6, 4.2, t)
		return Transform3D(Basis.IDENTITY, Vector3(-34, SEA + 8.0 - 3.0 * k, -1906)).looking_at(Vector3(-12, SEA + 4.0, -1932).lerp(Vector3(0, TOP + 1.0, -1960), k), Vector3.UP), {"fov": 62.0})
	if is_instance_valid(hop):
		hop.finish(p)
		hop.queue_free()
		p.place(RAFT + Vector3(0, 0.1, 0.6))
	if dive.is_running():
		dive.kill()
	ridden.visible = false
	level.camera.yaw = LOOK
	level.camera.snap()
	_busy = false
	begin()


class Sprungbogen extends Fahrt:
	var goal := Vector3.ZERO
	var _t := 0.0
	var _from := Vector3.INF

	func drive(p: Player, delta: float) -> bool:
		if _from == Vector3.INF:
			_from = p.global_position
		_t = minf(_t + delta / 1.1, 1.0)
		p.global_position = _from.lerp(goal, _t) + Vector3.UP * 7.0 * 4.0 * _t * (1.0 - _t)
		p.velocity = Vector3.ZERO
		p.grounded = _t >= 1.0
		return true


func restart() -> void:
	_clear_balls()
	_flee = -1.0
	_baron.rotation.x = 0.0
	if whale.stiff and not level.sea_low.solid:
		whale.harden(false)
	caught = caught and level.sea_low.solid
	_was_solid = level.sea_low.solid
	if not level.sea_low.solid:
		begin()
