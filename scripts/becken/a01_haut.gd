extends Abschnitt
## Auf der Haut: locker über das feste Puddingmeer, Vormittag. Blasen hüpfen, Kirschen kegeln, auf dem
## Buckel des Wals über den Zaun, auf dünner Haut einbrechen und hochfliegen. Siehe Drehbuch.

const FENCE_Z := -58.0
const FENCE_TALL := 3.2
const THIN: Array[Vector3] = [Vector3(1, -68, 2.7), Vector3(-6, -76, 2.4), Vector3(5, -83, 2.9), Vector3(-2, -92, 2.4)] ## x, z, Radius
const PATIENCE := 0.8 ## so lange hält die dünne Haut
const GEYSER := 18.0 ## Absprungtempo der Fontäne
const HUMP := Vector2(9.0, 3.6) ## Radius, Höhe des Walbuckels
const HUMP_SPEED := 9.0
const HUMP_EVERY := 7.5

var skin: Walkable
var _greeted := false
var _letters: Array[Spielerei.Wackel] = []
var _ladle: Node3D
var _hump := 0.0 ## Uhr des Buckels
var _hump_from := Vector3.ZERO
var _hump_way := Vector3.FORWARD
var _hump_long := 0.0
var _hump_pace := HUMP_SPEED
var _seen := false ## der erste Buckel quer über den Weg war schon da
var _thrown := false
var _stood := PackedFloat32Array()
var _open := PackedFloat32Array() ## Sekunden, die ein Loch noch offen ist
var _jets: Array[CPUParticles3D] = []
var _biscuits: Array[Spielerei.Wackel] = []


func build() -> void:
	song = "pudding"
	skin = level.sea_high.skin
	lay_path([Vector3(0, 90, 18), Vector3(2, 90, 4), Vector3(-2, 90, -10), Vector3(1, 90, -26), Vector3(0, 90, -44), Vector3(0, 90, -60), Vector3(1, 90, -78), Vector3(0, 90, -96), Vector3(0, 91, -108)])
	_shore()
	_title()
	_bubbles()
	_bowling()
	_fence()
	_thin()
	_spoon()
	_toys()


# --- Gelände ---

## Halbe Breite des Wegs.
func _wide(z: float) -> float:
	return 19.0 + 3.0 * sin(z * 0.07) + 9.0 * smoothstep(-84.0, -112.0, z)


func _shore() -> void:
	for side: float in [-1.0, 1.0]:
		var line := PackedVector3Array()
		var z := 26.0
		while z > -122.0:
			line.append(Vector3(side * (_wide(z) + 2.2), 90.1 + 0.5 * sin(z * 0.23 + side), z))
			z -= 3.0
		var bank := Kit.candy(fern, Kit.tube(line, 2.6, 14), Color(0.93, 0.68, 0.36), Vector3.ZERO, {"rough": 0.85, "coat": 0.0, "sugar_amount": 0.5})
		bank.scale.y = 1.0
		for i in range(0, line.size() - 1, 2):
			var at := line[i]
			var top := Kit.candy(fern, Kit.swirl(1.7, 1.8), Color(1, 0.96, 0.9), at + Vector3(0, 2.2, 0), {"rough": 0.6})
			top.rotation.y = i * 1.3
			top.scale = Vector3.ONE * (1.0 + 0.25 * sin(i * 2.1))
			if i % 4 == 0:
				Kit.candy(fern, Kit.sphere(0.6), Color(0.88, 0.05, 0.2), at + Vector3(0, 4.3 + 0.3 * sin(i * 2.1), 0), {"rough": 0.08, "coat": 1.0})
		for i in range(0, line.size() - 4, 4):
			var a := line[i]
			var c := line[i + 4]
			var way := c - a
			wall((a + c) / 2 + Vector3(0, 6, 0), Vector3(3.6, 16, way.length() + 1.5), atan2(way.x, way.z), Walkable.LAYER_SOLID)
	wall(Vector3(0, 96, 27.5), Vector3(48, 16, 3), 0.0, Walkable.LAYER_SOLID)


# --- Auftakt ---

func _title() -> void:
	var stage := Node3D.new()
	stage.position = Vector3(0, 90, 1)
	add_child(stage)
	var plain := Schrift.word(stage, "Puddingbecken", 2.5, Color(1, 0.35, 0.5), {"glow": 0.35, "rough": 0.1, "coat": 1.0}, 0.15)
	for i in plain.size():
		var w := Spielerei.Wackel.new()
		w.position = stage.position + plain[i].position
		w.on = skin
		w.reach = 1.0
		w.tall = 2.6
		w.sound = "boing"
		w.pitch = 0.8 + i * 0.06
		w.stiff = 90.0
		plain[i].reparent(w.skin, false)
		plain[i].position = Vector3.ZERO
		plain[i].set_instance_shader_parameter("tint", [Color(1, 0.33, 0.5), Color(1, 0.62, 0.12), Color(0.2, 0.75, 0.7), Color(0.62, 0.42, 1)][i % 4])
		add_child(w)
		_letters.append(w)
	stage.queue_free()
	_ladle = Node3D.new()
	add_child(_ladle)
	var bowl: Array[Vector2] = [Vector2(0.001, -1.5), Vector2(1.0, -1.35), Vector2(1.75, -0.8), Vector2(2.0, 0.0), Vector2(1.88, 0.0), Vector2(1.62, -0.7), Vector2(0.9, -1.2), Vector2(0.001, -1.3)]
	Kit.candy(_ladle, Kit.lathe(bowl, 40), Color(0.86, 0.88, 0.93), Vector3.ZERO, {"rough": 0.12, "coat": 1.0})
	var grip := PackedVector3Array()
	for k in 14:
		grip.append(Vector3(0, k * 0.9 - 0.2, 1.9 + pow(k / 13.0, 2.0) * 3.0))
	Kit.candy(_ladle, Kit.tube(grip, 0.24, 12), Color(0.86, 0.88, 0.93), Vector3.ZERO, {"rough": 0.12, "coat": 1.0})
	_ladle.visible = false


func enter() -> void:
	if _greeted or Becken.first != 1:
		return
	_greeted = true
	_open_scene()


## Schöpfkelle, Platsch, der Titel hüpft.
func _open_scene() -> void:
	var p := player()
	var drop := Vector3(0, 90, 13)
	var rest := Vector3(0, 98.5, 13)
	_ladle.visible = true
	_ladle.global_position = rest
	var clock := [0.0, false, false]
	var skipped := await level.play_scene(5.6, func(t: float) -> Transform3D:
		clock[0] = t
		var tilt := smoothstep(1.9, 2.5, t) * 1.7
		_ladle.rotation = Vector3(-tilt, 0, sin(t * 3.0) * 0.05)
		_ladle.global_position = rest + Vector3(0, sin(t * 2.0) * 0.12 + smoothstep(3.2, 5.0, t) * 16.0, 0)
		if t < 2.25:
			p.place(_ladle.global_position + Vector3(0, -1.1, 0))
			p.velocity = Vector3.ZERO
		elif not clock[1]:
			clock[1] = true
			p.place(drop + Vector3(0, 8.0, -1.4))
			Sfx.play("whistle", 1.0, -8.0)
		elif not clock[2] and p.grounded:
			clock[2] = true
			_plop(p)
		var far := Transform3D(Basis.IDENTITY, Vector3(34, 124, 62)).looking_at(Vector3(0, 86, -70))
		var near := Transform3D(Basis.IDENTITY, Vector3(3.5, 96.0, 27.0)).looking_at(Vector3(0, 95.0, 6))
		var low := Transform3D(Basis.IDENTITY, Vector3(1.6, 93.2, 25.0)).looking_at(Vector3(0, 91.6, 2))
		var a := smoothstep(0.3, 1.9, t)
		var b := smoothstep(2.4, 3.1, t)
		return far.interpolate_with(near, a).interpolate_with(low, b), {"fov": 58.0})
	_ladle.visible = false
	if skipped or not clock[2]:
		p.place(drop + Vector3.UP * 0.5)
		if not clock[2]:
			_plop(p)
	level.camera.yaw = 0.0
	level.camera.snap()
	await get_tree().create_timer(3.5, false).timeout
	_dive_letters()


func _plop(p: Player) -> void:
	Waves.add(Vector3(p.global_position.x, 90, p.global_position.z), 1.5, false)
	Kit.burst(self, p.global_position, Color(1, 0.85, 0.45), 50, 9.0, 0.2)
	Sfx.play("splat", 0.8, -2.0)
	Juice.add_shake(0.3)
	p.visual.landed(1.0)
	p.visual.cheer(1.6)


## Die Buchstaben tauchen einer nach dem anderen in den Pudding ab und lassen Taler zurück.
func _dive_letters() -> void:
	for i in _letters.size():
		var w := _letters[i]
		if not is_instance_valid(w):
			continue
		var t := w.create_tween()
		t.tween_interval(i * 0.13)
		t.tween_callback(func() -> void:
			w.poke(w.global_position + Vector3(0.1, 0, 0.3), 1.0)
			w.remove_from_group("hittable"))
		t.tween_interval(0.28)
		t.tween_callback(func() -> void: w.set_physics_process(false))
		t.tween_property(w, "position:y", 86.6, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		t.tween_callback(func() -> void:
			Sfx.at("bubble", w.global_position, 0.8 + i * 0.07, -8.0)
			Kit.burst(self, Vector3(w.position.x, 90.1, w.position.z), Color(1, 0.86, 0.45), 10, 4.0, 0.14)
			w.queue_free())


# --- Hüpfblasen und Kegeln ---

func _bubbles() -> void:
	for spot: Vector3 in [Vector3(4, 90, 5), Vector3(-9, 90, 8), Vector3(1, 90, -6), Vector3(-1.5, 90, -12.5), Vector3(1.5, 90, -19), Vector3(11, 90, -14), Vector3(13, 90, 2)]:
		var blob := Puddingblase.new(level.sea_high, 2.3)
		blob.position = spot
		add_child(blob)
	coins(Vector3(0.6, 92.0, -7), Vector3(-1.2, 92.0, -11.5), 4, 2.4)
	coins(Vector3(-1.2, 92.4, -13.5), Vector3(1.2, 92.4, -18), 4, 2.4)
	coins(Vector3(1.4, 92.4, -20.5), Vector3(0.5, 91.0, -27), 5, 2.6)


func _bowling() -> void:
	var game := Kegeln.new(skin)
	game.position = Vector3(-12, 90, -20)
	add_child(game)
	level.total += game.prize
	game.strike.connect(func() -> void: spill(Vector3(-12, 91.0, -34), game.prize, skin))
	for i in 5: # Bahn aus Taler-Punkten zeigt die Richtung
		coin(Vector3(-12, 90.9, -23.5 - i * 1.6), skin)


# --- Der Buckel ---

func _fence() -> void:
	var half := _wide(FENCE_Z) + 1.0
	var n := int(half * 2.0 / 1.15)
	for i in n:
		var x := -half + (i + 0.5) * half * 2.0 / n
		var w := Spielerei.Wackel.new()
		w.position = Vector3(x, 89.7, FENCE_Z)
		w.reach = 0.0
		w.stiff = 220.0
		add_child(w)
		var tall := FENCE_TALL + 0.3 + 0.25 * sin(i * 1.9)
		var b := Kit.candy(w.skin, Kit.cane(tall, 0.5, 0.0, Color(0.97, 0.8, 0.5), Color(0.9, 0.62, 0.3)), Color.WHITE, Vector3.ZERO, {"rough": 0.9, "sugar_amount": 0.8})
		b.scale.z = 0.62
		w.remove_from_group("hittable")
		_biscuits.append(w)
	wall(Vector3(0, 90 + FENCE_TALL / 2, FENCE_Z), Vector3(half * 2, FENCE_TALL, 0.7), 0.0, Walkable.LAYER_SOLID)
	coins(Vector3(0, 94.5, FENCE_Z + 1.0), Vector3(0, 92.0, FENCE_Z - 9.0), 7, 2.4)


func _hump_cycle(delta: float) -> void:
	var sea := level.sea_high
	var p := player()
	if not sea.solid:
		sea.bumps.clear()
		sea.bump_speed.clear()
		return
	var z := p.global_position.z
	if _hump <= 0.0:
		sea.bumps.clear()
		sea.bump_speed.clear()
		if not _seen and z < -31.0 and z > FENCE_Z: # der erste zieht quer vorbei: Da ist etwas!
			_seen = true
			_start_hump(Vector3(-24, 90, -46), Vector3(24, 90, -43))
			Sfx.at("whale", Vector3(-10, 90, -45), 0.9, -4.0)
		elif _seen and z < -24.0 and z > FENCE_Z - 4.0:
			var x := clampf(p.global_position.x, -13.0, 13.0)
			_start_hump(Vector3(x, 90, -30), Vector3(x, 90, FENCE_Z + 1.0))
		return
	_hump += delta
	var run := (_hump - 1.1) * _hump_pace
	var tail := _hump_long / _hump_pace + 1.1
	var amp := HUMP.y * smoothstep(0.0, 1.0, _hump) * (1.0 - smoothstep(tail, tail + 0.55, _hump))
	var at := _hump_from + _hump_way * clampf(run, 0.0, _hump_long + 3.0)
	sea.bumps = [Vector4(at.x, at.z, HUMP.x, amp)]
	sea.bump_speed = [_hump_way * _hump_pace if run > 0.0 and run < _hump_long and _hump_way.z < -0.9 else Vector3.ZERO]
	var off := p.global_position - at
	off.y = 0.0
	if _hump_way.z < -0.9 and run > 0.0 and run < _hump_long and p.grounded and p.surface == skin and off.length() < 6.5: # wer drauf ist, bleibt drauf
		var lag := 1.0 - Meer.bump_weight(sea.bumps[0], p.global_position.x, p.global_position.z)
		p.global_position += (_hump_way * _hump_pace * lag - off * (3.0 if p.wish.length() < 0.2 else 1.0)) * delta
	if fmod(_hump, 0.22) < delta:
		Kit.burst(self, at + Vector3(randf_range(-3, 3), amp + 0.1, randf_range(-3, 3)), Color(1, 0.88, 0.5), 5, 3.0, 0.14)
	if _hump_way.z < -0.9 and run >= _hump_long - 2.2 and not _thrown:
		_thrown = true
		Sfx.at("whale", at, 1.25, -5.0)
		for i in _biscuits.size():
			if absf(_biscuits[i].position.x - at.x) < 8.0:
				_biscuits[i].poke(at, 0.6)
		var d := p.global_position - at
		if Vector2(d.x, d.z).length() < 5.6 and d.y > amp - 1.6 and p.grounded:
			p.bounce(14.0)
			p.velocity.z = -15.0
			p.velocity.x *= 0.4
			p._air_speed = 15.0
			p.visual.jumped(true)
			Kit.ring(self, p.global_position, Color(1, 0.95, 0.7), 3.0)
			Sfx.play("super", 1.0, -5.0)
			Juice.rumble(0.4, 0.5, 0.25)
	if _hump > maxf(tail + 0.7, HUMP_EVERY if _hump_way.z < -0.9 else 0.0):
		_hump = 0.0


func _start_hump(from: Vector3, to: Vector3) -> void:
	_hump = 0.001
	_thrown = false
	_hump_from = from
	_hump_way = (to - from).normalized()
	_hump_long = from.distance_to(to)
	_hump_pace = HUMP_SPEED if _hump_way.z < -0.9 else 15.0
	Sfx.at("grow", from, 0.6, -6.0)


# --- Dünne Haut ---

func _thin() -> void:
	_stood.resize(THIN.size())
	_open.resize(THIN.size())
	for i in THIN.size():
		var spot := THIN[i]
		level.sea_high.thin.append(Vector4(spot.x, spot.y, spot.z, 0.0))
		var jet := Kit.particles(Color(0.75, 1.0, 0.95), 90, 19.0, 0.2)
		jet.position = Vector3(spot.x, 90, spot.y)
		jet.spread = 9.0
		jet.initial_velocity_min = 14.0
		jet.gravity = Vector3(0, -26, 0)
		jet.lifetime = 1.4
		jet.emitting = false
		add_child(jet)
		_jets.append(jet)
		coins(Vector3(spot.x, 95.2, spot.y), Vector3(spot.x, 97.0, spot.y - 0.8), 3)
		coin(Vector3(spot.x, 90.8, spot.y), skin)
	for at: Vector3 in [Vector3(6, 0, -74), Vector3(4, 0, -79), Vector3(-3, 0, -86)]:
		var g := Gummidrop.new(skin, 1.0 + randf())
		g.position = Vector3(at.x, 90, at.z)
		level.total += 3
		g.popped.connect(func(pos: Vector3) -> void: spill(Vector3(pos.x, 90.5, pos.z), 3, skin))
		add_child(g)


func _thin_ice(delta: float) -> void:
	var sea := level.sea_high
	var p := player()
	for i in THIN.size():
		var spot := THIN[i]
		var at := Vector3(spot.x, 90, spot.y)
		var d := p.global_position - at
		var over := Vector2(d.x, d.z).length() < spot.z and d.y < 1.2 and d.y > -3.0
		if _open[i] > 0.0:
			_open[i] -= delta
			_jets[i].emitting = _open[i] > 0.9
			if over and p.velocity.y < 4.0 and _open[i] > 0.4 and not p.dead:
				_blow(p, at)
			var k := smoothstep(0.0, 0.9, _open[i])
			_set_hole(i, spot.z * k)
			sea.thin[i].w = k
			if _open[i] <= 0.0:
				_stood[i] = 0.0
				Sfx.at("set", at, 1.3, -12.0)
			continue
		var on_it := over and p.grounded and sea.solid
		var before := _stood[i]
		_stood[i] = clampf(_stood[i] + (delta if on_it else -delta * 0.5), 0.0, PATIENCE)
		sea.thin[i].w = _stood[i] / PATIENCE * 0.9
		for mark: float in [0.02, 0.35, 0.6]:
			if before < mark and _stood[i] >= mark:
				Sfx.at("crack", at, 1.5 - mark, -8.0)
		if on_it and p._stomped and p._air_time < 0.05 and before == 0.0 or _stood[i] >= PATIENCE:
			_break(i, at)


func _break(i: int, at: Vector3) -> void:
	_open[i] = 3.2
	Sfx.at("glass", at, 0.8, -3.0)
	Sfx.at("rocket", at, 1.2, -8.0)
	Kit.burst(self, at, Color(1, 0.93, 0.6), 34, 9.0, 0.22)
	Juice.add_shake(0.2)
	_set_hole(i, THIN[i].z)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if e is Enemy and Vector2(e.global_position.x - at.x, e.global_position.z - at.z).length() < THIN[i].z + 1.0:
			(e as Enemy).toss(16.0)
	_blow(player(), at)


func _blow(p: Player, at: Vector3) -> void:
	p.global_position.y = maxf(p.global_position.y, 90.1)
	p.bounce(GEYSER)
	p.velocity.x += (at.x - p.global_position.x) * 1.5
	p.velocity.z += (at.z - p.global_position.z) * 1.5
	p.visual.jumped(true)
	Kit.burst(self, at + Vector3.UP * 0.4, Color(0.7, 1, 0.95), 30, 12.0, 0.2)
	Sfx.play("splash", 1.2, -4.0)
	Juice.rumble(0.3, 0.4, 0.2)


func _set_hole(i: int, r: float) -> void:
	var list := level.sea_high.round_holes
	for k in list.size():
		if absf(list[k].x - THIN[i].x) < 0.01 and absf(list[k].y - THIN[i].y) < 0.01:
			if r < 0.05:
				list.remove_at(k)
			else:
				list[k].z = r
			return
	if r >= 0.05:
		list.append(Vector3(THIN[i].x, THIN[i].y, r))


# --- Versteck: der Riesenlöffel ---

func _spoon() -> void:
	var bowl_at := Vector3(12.5, 92.6, -30)
	var steel := {"rough": 0.1, "coat": 1.0}
	var hop := Puddingblase.new(level.sea_high, 2.3, 16.0)
	hop.position = Vector3(9.5, 90, -25.0)
	add_child(hop)
	var dish := Kit.candy(self, Kit.pillow(3.0, 0.7, 0.3), Color(0.85, 0.88, 0.94), bowl_at + Vector3(0, -0.7, 0), steel)
	dish.scale.z = 1.25
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID
	var col := CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = 2.9
	disc.height = 0.7
	col.shape = disc
	body.add_child(col)
	body.position = bowl_at + Vector3(0, -0.35, 0)
	add_child(body)
	var from := bowl_at + Vector3(0, -0.45, -2.4)
	var to := Vector3(17.5, 103.2, -47)
	var way := to - from
	var plank := BoxShape3D.new()
	plank.size = Vector3(1.7, 0.5, way.length())
	var ramp := StaticBody3D.new()
	ramp.collision_layer = Walkable.LAYER_SOLID
	var c2 := CollisionShape3D.new()
	c2.shape = plank
	ramp.add_child(c2)
	add_child(ramp)
	ramp.look_at_from_position((from + to) / 2, to)
	var grip := Kit.candy(ramp, Kit.tube(PackedVector3Array([Vector3(0, 0, way.length() / 2), Vector3.ZERO, Vector3(0, 0, -way.length() / 2 - 1.0)]), 0.9, 16), Color(0.85, 0.88, 0.94), Vector3.ZERO, steel)
	grip.scale.y = 0.3
	Kit.candy(self, Kit.pillow(1.9, 0.6, 0.25), Color(1, 0.75, 0.2), to + Vector3(0, -0.45, -0.8), steel)
	var top := StaticBody3D.new()
	top.collision_layer = Walkable.LAYER_SOLID
	var c3 := CollisionShape3D.new()
	var plate := CylinderShape3D.new()
	plate.radius = 1.85
	plate.height = 0.6
	c3.shape = plate
	top.add_child(c3)
	top.position = to + Vector3(0, -0.15, -0.8)
	add_child(top)
	coins(from + Vector3(0, 1.4, -1), to + Vector3(0, 1.2, 1.5), 7)
	konditor(0, to + Vector3(0, 0.4, -0.8))


# --- Spielereien ---

func _toys() -> void:
	for spot: Array in [[Vector3(-6, 90, 0), 150, 2.6, false], [Vector3(7, 90, -12), 130, 2.4, true], [Vector3(-7, 90, -40), 150, 2.8, false], [Vector3(8, 90, -96), 130, 2.5, true]]:
		var pile := Kruemel.new(skin, spot[1], spot[2], spot[3])
		pile.position = spot[0]
		add_child(pile)
	for i in 4: # Trommeln, eine Leiter aus Tönen
		var drum := Spielerei.Trommel.new([0, 4, 7, 12][i], [Color(0.9, 0.2, 0.35), Color(1, 0.65, 0.1), Color(0.15, 0.7, 0.65), Color(0.55, 0.35, 0.95)][i], skin)
		drum.position = Vector3(9.0 + i * 2.5, 90, -48.0 + absf(i - 1.5) * 1.2)
		add_child(drum)
		coin(drum.position + Vector3(0, 3.4, 0))
	for spot: Array in [[Vector3(-14, 90, 4), 1.0], [Vector3(15, 90, -8), 1.3], [Vector3(-15.5, 90, -45), 1.5], [Vector3(-13, 90, -66), 1.1], [Vector3(14, 90, -72), 1.4], [Vector3(-14, 90, -90), 1.3], [Vector3(15, 90, -100), 1.0]]:
		_cupcake(spot[0], spot[1])
	for i in 9: # Lutscher am Rand, sie schwingen und klingen
		var z := 8.0 - i * 13.0
		var side := -1.0 if i % 2 else 1.0
		_lolly(Vector3(side * (_wide(z) - 2.6), 90, z), i)


func _cupcake(at: Vector3, big: float) -> void:
	var w := Spielerei.Wackel.new()
	w.position = at
	w.on = skin
	w.reach = 1.25 * big
	w.pitch = 1.5 / big
	w.sound = "squeak"
	add_child(w)
	Kit.model(w.skin, "cupcake", Color.WHITE)
	w.skin.scale = Vector3.ONE * big
	var paid := [3]
	level.total += 3
	w.poked.connect(func(_s: float) -> void:
		if paid[0] > 0:
			paid[0] -= 1
			spill(w.global_position + Vector3(0, 1.6, 0), 1))


func _lolly(at: Vector3, i: int) -> void:
	var w := Spielerei.Wackel.new()
	w.position = at
	w.on = skin
	w.reach = 0.9
	w.tall = 3.0
	w.sound = "thread"
	w.pitch = pow(2.0, [0, 2, 4, 7, 9, 12, 14, 16, 19][i] / 12.0) * 0.8
	w.stiff = 60.0
	add_child(w)
	Kit.candy(w.skin, Kit.cyl(0.1, 0.12, 2.6), Color(1, 0.98, 0.94), Vector3(0, 1.3, 0))
	var head := Kit.candy(w.skin, Kit.lolly(0.95, [Color(1, 0.3, 0.45), Color(0.2, 0.7, 0.95), Color(1, 0.7, 0.15)][i % 3], Color(1, 0.97, 0.92)), Color.WHITE, Vector3(0, 3.2, 0), {"rough": 0.12, "coat": 1.0})
	head.rotation.y = 0.4 * (1 if i % 2 else -1)


# --- Ablauf ---

func _physics_process(delta: float) -> void:
	if player() == null or level.here != nr:
		return
	_hump_cycle(delta)
	_thin_ice(delta)


func leave() -> void:
	level.sea_high.bumps.clear()
	level.sea_high.bump_speed.clear()
	_hump = 0.0


func restart() -> void:
	_hump = 0.0
