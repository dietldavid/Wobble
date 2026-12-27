class_name HausTeile
## Bausteine der Versunkenen Konditorei: Boden, Beere als Kanonenkugel, Rollladen, Deckel, Zahnrad …


## Fester, begehbarer Quader ohne eigenes Aussehen. top = Mitte der Oberseite.
class Boden extends Walkable:
	var size: Vector3

	func _init(top: Vector3, area: Vector3) -> void:
		position = top
		size = area
		step_sound = "step"
		var box := BoxShape3D.new()
		box.size = Vector3(area.x, area.y - 0.1, area.z)
		add_body(box, Vector3(0, -area.y / 2.0 - 0.05, 0), LAYER_SOLID)

	func edge_distance(pos: Vector3) -> float:
		var d := (pos - global_position).abs()
		return minf(size.x / 2.0 - d.x, size.z / 2.0 - d.z)

	func height(_pos: Vector3) -> float:
		return global_position.y


## Schwere Riesenbeere: liegt am Grund, rollt vor Druckstößen und Remplern davon. Wird das Meer fest,
## schießt sie wie eine Kanonenkugel senkrecht nach oben, umso höher, je tiefer sie lag.
class Beere extends Node3D:
	signal shot
	const R := 1.3

	var sea: Meer
	var ground := 0.0 ## Höhe, auf der sie liegt
	var range_x := Vector2(-INF, INF) ## so weit rollt sie
	var dish := INF ## hier liegt eine Schale: Darin bleibt sie liegen
	var power := 0.7 ## Flughöhe über dem Pegel je Meter Tiefe
	var targets: Array[Dictionary] = [] ## {at: Vector3, r: float, hit: Callable}: was sie oben treffen kann
	var fly := false
	var awake := false ## erst wenn Klecks im Abschnitt ist, sonst schießt sie schon beim Vorabzeichnen
	var _v := Vector3.ZERO
	var _home := Vector3.ZERO
	var _roll := 0.0
	var _ball: Node3D
	var _trail: CPUParticles3D
	var _body: StaticBody3D

	func _init(of: Meer, tone := Color(1.0, 0.16, 0.34)) -> void:
		sea = of
		_ball = Node3D.new()
		add_child(_ball)
		var m := Teig.Masse.new()
		m.add(Kit.sphere(R), Transform3D.IDENTITY, tone, Teig.GUMMI, 0.9)
		for i in 60: # Kernchen
			var y := 1.0 - 2.0 * (i + 0.5) / 60.0
			var dir := Vector3(cos(i * 2.4) * sqrt(1 - y * y), y, sin(i * 2.4) * sqrt(1 - y * y))
			m.add(Kit.sphere(0.1), Transform3D(Basis(Quaternion(Vector3.UP, dir)) * Basis.from_scale(Vector3(0.8, 0.5, 1.3)), dir * R), Color(1.0, 0.8, 0.35), Teig.ZUCKER)
		for i in 6:
			var turn := Basis(Vector3.UP, TAU * i / 6.0)
			m.add(Kit.sphere(0.42), Transform3D(turn * Basis.from_scale(Vector3(0.45, 0.22, 1.2)), turn * Vector3(0, R * 0.98, 0.42)), Color(0.35, 0.75, 0.25), Teig.GUMMI, 0.4)
		Teig.show(_ball, m.mesh())
		_trail = Kit.particles(Color(0.85, 1, 1), 16, 0.6, 0.16)
		_trail.lifetime = 1.6
		_trail.gravity = Vector3(0, 5.0, 0)
		_trail.position.y = R
		add_child(_trail)
		_body = StaticBody3D.new()
		_body.collision_layer = Walkable.LAYER_SOLID
		var col := CollisionShape3D.new()
		var ball := SphereShape3D.new()
		ball.radius = R * 0.9
		col.shape = ball
		_body.add_child(col)
		add_child(_body)

	func _ready() -> void:
		add_to_group("tippy")
		add_to_group("pulse")
		_home = position

	func reset() -> void:
		position = _home
		_v = Vector3.ZERO
		fly = false
		visible = true
		process_mode = Node.PROCESS_MODE_INHERIT
		reset_physics_interpolation()

	## Zerplatzt am Ziel zu Marmelade.
	func _splat() -> void:
		fly = false
		visible = false
		process_mode = Node.PROCESS_MODE_DISABLED
		Kit.burst(get_parent(), global_position, Color(1.0, 0.1, 0.3), 70, 12.0, 0.3)
		Sfx.at("splat", global_position, 0.8, 0.0)

	func cork_to(_pos: Vector3) -> float:
		return -INF

	func tip(solid: bool) -> void:
		var depth := sea.global_position.y - global_position.y
		if solid and depth > 0.5 and visible and awake:
			fly = true
			_v = Vector3(0, sqrt(2.0 * Tuning.GRAVITY * maxf(depth * power, 1.0)), 0)
			Sfx.at("rocket", global_position, 1.3, -6.0)
			Juice.add_shake(0.25)
			shot.emit()

	func pulsed(from: Vector3, strength: float) -> void:
		if not sea.solid and from.distance_to(global_position) < 13.0:
			_v.x += signf(global_position.x - from.x) * 9.0 * clampf(strength, 0.4, 1.0)
			Sfx.at("boing", global_position, 0.6, -10.0)

	func _physics_process(delta: float) -> void:
		var p := Player.current
		if p == null:
			return
		var level := sea.global_position.y
		_trail.emitting = not sea.solid and not fly and global_position.y < level - 2.0
		if fly:
			var rise := _v.y
			if global_position.y < level: # im Pudding: wie ein Korken
				rise = Tuning.CORK_SPEED
				if randf() < 0.4:
					Kit.burst(get_parent(), global_position, TipThings.VANILLA, 4, 3.0, 0.14)
			else:
				_v.y -= Tuning.GRAVITY * delta
			global_position.y += rise * delta
			for t in targets:
				if rise > 0.0 and absf(global_position.x - t.at.x) < t.r and global_position.y + R > t.at.y and global_position.y - R < t.at.y:
					targets.erase(t)
					Juice.freeze(0.06)
					Juice.add_shake(0.4)
					(t.hit as Callable).call()
					_splat()
					return
			if rise < 0.0 and global_position.y < level + R * 0.8 + 0.1:
				global_position.y = level + R * 0.8
				fly = absf(_v.y) > 6.0
				Sfx.at("stomp", global_position, 1.2, -6.0 if fly else -14.0)
				_v.y = -_v.y * 0.3 if fly else 0.0
		elif sea.solid:
			_v.x *= exp(-6.0 * delta)
			if global_position.y > level - R:
				global_position.y = maxf(global_position.y, level + R * 0.8)
		else:
			var floor_y := ground + R
			_v.y = move_toward(_v.y, -7.0, 14.0 * delta) if global_position.y > floor_y + 0.02 else 0.0
			var to := p.global_position + Vector3.UP * 0.8 - global_position
			if Vector2(to.x, to.y).length() < R + 0.95 and p.velocity.x * -to.x > 0.0: # anrempeln
				_v.x = move_toward(_v.x, signf(-to.x) * 5.0, 30.0 * delta)
			if absf(global_position.x - dish) < 2.4: # reicht bis an den rechten Rand, sonst bliebe sie daneben liegen
				_v.x += (dish - global_position.x) * 26.0 * delta
				_v.x *= exp(-5.0 * delta)
			_v.x *= exp(-1.3 * delta)
			global_position.y = maxf(global_position.y + _v.y * delta, floor_y)
		var was := global_position.x
		global_position.x = clampf(was + _v.x * delta, range_x.x + R, range_x.y - R)
		if global_position.x == range_x.x + R or global_position.x == range_x.y - R:
			_v.x *= -0.4
		_roll -= _v.x * delta / R
		_ball.rotation.z = _roll
		_body.process_mode = Node.PROCESS_MODE_INHERIT
		(_body.get_child(0) as CollisionShape3D).disabled = fly or sea.solid


## Rollladen aus Schokoriegeln: fährt hoch oder fällt zu. Breite in z.
class Rollo extends Node3D:
	var tall := 4.0
	var open := false
	var _parts: Node3D
	var _shape: CollisionShape3D

	func _init(h: float, deep := 7.4) -> void:
		tall = h
		_parts = Node3D.new()
		add_child(_parts)
		var m := Teig.Masse.new()
		var n := int(h / 0.55)
		for i in n:
			m.add(Teig.brick(Vector3(0.7, h / n * 0.96, deep), 0.16), Transform3D(Basis.IDENTITY, Vector3(0, (i + 0.5) * h / n, 0)), Teig.COCOA if i % 2 else Teig.DARK, Teig.SCHOKO)
		Teig.show(_parts, m.mesh())
		var body := StaticBody3D.new()
		body.collision_layer = Walkable.LAYER_SOLID
		_shape = CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.7, h, deep)
		_shape.shape = box
		_shape.position.y = h / 2.0
		body.add_child(_shape)
		add_child(body)

	func set_open(on: bool, quick := false) -> void:
		if on == open:
			return
		open = on
		_shape.set_deferred("disabled", on)
		var goal := Vector3(1, 0.06, 1) if on else Vector3.ONE
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK if on else Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		var time := 0.01 if quick else 0.9 if on else 0.5
		t.tween_property(_parts, "scale", goal, time)
		t.tween_property(_parts, "position:y", tall * 0.94 if on else 0.0, time)
		if not quick:
			Sfx.at("zahnrad", global_position, 1.0, -3.0)


## Schokodecke, die eine Beere durchschlägt.
class Deckel extends Node3D:
	var broken := false
	var _size: Vector3
	var _look: MeshInstance3D
	var _shape: CollisionShape3D

	func _init(size: Vector3) -> void:
		_size = size
		var m := Teig.Masse.new()
		var n := int(size.x / 1.5)
		for i in n:
			for k in 3:
				var at := Vector3((i + 0.5) * size.x / n - size.x / 2, size.y * 0.1, (k - 1) * size.z / 3.0)
				m.add(Teig.brick(Vector3(size.x / n * 0.97, size.y, size.z / 3.0 * 0.97), 0.18), Transform3D(Basis.IDENTITY, at), Teig.COCOA.lightened(0.06 * ((i + k) % 2)), Teig.SCHOKO)
		_look = Teig.show(self, m.mesh())
		var body := StaticBody3D.new()
		body.collision_layer = Walkable.LAYER_SOLID
		_shape = CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		_shape.shape = box
		body.add_child(_shape)
		add_child(body)

	func smash() -> void:
		if broken:
			return
		broken = true
		_look.visible = false
		_shape.set_deferred("disabled", true)
		Sfx.at("crumble", global_position, 0.9, 0.0)
		Sfx.at("crack", global_position, 0.8, 0.0)
		for i in 9: # Bruchstücke
			var piece := Teig.part(get_parent(), Teig.block(Vector3(randf_range(0.5, 1.3), 0.6, randf_range(0.6, 1.4))), Teig.COCOA, Teig.SCHOKO, position + Vector3(randf_range(-0.5, 0.5) * _size.x, 0, randf_range(-0.3, 0.3) * _size.z))
			piece.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			var away := Vector3(randf_range(-4, 4), randf_range(4, 9), randf_range(0, 5))
			var from := piece.position
			var t := piece.create_tween()
			t.tween_method(func(s: float) -> void:
				piece.position = from + away * s + Vector3.DOWN * 13.0 * s * s
				piece.rotation = away * s, 0.0, 1.5, 1.5)
			t.tween_callback(piece.queue_free)
		Kit.burst(get_parent(), global_position, Teig.COCOA, 50, 10.0, 0.25)

	func mend() -> void:
		broken = false
		_look.visible = true
		_shape.set_deferred("disabled", false)


## Großes Keks-Zahnrad, das den Turm ausfüllt. Innen hohl, mit Lücken: hinein, mitfahren, oben hinaus.
class Zahnrad extends AnimatableBody3D:
	var radius := 5.2
	var speed := 0.4 ## rad/s
	var sea: Sea
	var gaps := 3
	var _tick := 0.0

	func _init(of: Sea, r: float, turn: float, holes: int) -> void:
		sea = of
		radius = r
		speed = turn
		gaps = holes
		sync_to_physics = false
		collision_layer = Walkable.LAYER_SOLID
		collision_mask = 0
		var m := Teig.Masse.new()
		var n := 36
		for i in n:
			var a := TAU * i / n
			if fposmod(a * gaps / TAU, 1.0) > 1.0 - 3.3 * gaps / (TAU * r): # Lücke von 3,3 m
				continue
			var turned := Basis(Vector3.BACK, a)
			var piece := Vector3(1.0, TAU * r / n * 1.12, 6.4)
			var at := turned * Vector3(r, 0, 0)
			m.add(Teig.brick(piece, 0.16), Transform3D(turned, at), Color(0.86, 0.6, 0.3) if i % 2 else Color(0.8, 0.52, 0.25), Teig.KEKS)
			m.add(Kit.sphere(0.2), Transform3D(Basis.IDENTITY, turned * Vector3(r, 0, 3.2)), Teig.DARK, Teig.SCHOKO)
			if i % 3 == 1:
				m.add(Teig.brick(Vector3(0.9, 0.7, 5.6), 0.2), Transform3D(turned, turned * Vector3(r + 0.8, 0, 0)), Color(0.72, 0.45, 0.2), Teig.KEKS)
			var col := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = piece
			col.shape = box
			col.transform = Transform3D(turned, at)
			add_child(col)
		Teig.show(self, m.mesh())

	func _physics_process(delta: float) -> void:
		if sea.solid:
			return
		rotation.z += speed * delta
		_tick += absf(speed) * delta
		if _tick > TAU / 12.0:
			_tick = 0.0
			Sfx.at("tick", global_position, 0.8, -8.0)


## Klaviertaste aus Macarons: klingt, wenn man darüberläuft.
class Taste extends Node3D:
	signal played(nr: int)
	const SCALE := [0, 2, 4, 5, 7, 9, 11, 12]
	var nr := 0
	var _on := false
	var _look: MeshInstance3D

	func _init(i: int) -> void:
		nr = i
		_look = Konfekt.model(self, "macaron", Vector3(0, 0.05, 0), {"scale": Teig.fit("macaron", 1.3), "tint": Color.from_hsv(i / 8.0, 0.45, 1.0)})

	func _physics_process(delta: float) -> void:
		var p := Player.current
		var on := p != null and p.grounded and absf(p.global_position.x - global_position.x) < 0.62 and absf(p.global_position.y - global_position.y) < 1.0
		if on and not _on:
			Sfx.note("perle", 72 + SCALE[nr], -3.0)
			Kit.ring(get_parent(), global_position + Vector3.UP * 0.4, Color.from_hsv(nr / 8.0, 0.4, 1.0), 1.6)
			played.emit(nr)
		_on = on
		_look.position.y = lerpf(_look.position.y, -0.22 if on else 0.05, 1.0 - exp(-20.0 * delta))
