class_name Getier
## Kleine Meeresbewohner, die auf das Kippen reagieren: flüssig schwimmen sie, fest stecken sie.


## Gemeinsames: weiß, ob das Meer fest ist, und steckt dann oben in der Haut.
class Schwimmer extends Walkable:
	var sea: Sea
	var stuck := false
	var _look := Node3D.new()

	func _init(of: Sea) -> void:
		sea = of
		safe = false
		add_child(_look)

	func _ready() -> void:
		add_to_group("tippy")
		stuck = sea.solid
		_build()

	func _build() -> void:
		pass

	func cork_to(_pos: Vector3) -> float:
		return -INF

	func tip(now_solid: bool) -> void:
		stuck = now_solid

	func far(p: Player, limit := 55.0) -> bool:
		return p == null or p.global_position.distance_squared_to(global_position) > limit * limit


## Kugelfischkind: zieht Kreise, bläht sich vor Schreck auf. Fest steckt es als Trampolin im Pudding.
class Kugelfisch extends Schwimmer:
	var way := 4.0
	var tone := Color(1, 0.75, 0.2)
	var _middle := Vector3.ZERO
	var _fat := 0.0
	var _want := 0.0
	var _shift := randf() * TAU
	var _wobble := Vector2.ZERO

	func _init(of: Sea, circle := 4.0, color := Color(1, 0.75, 0.2)) -> void:
		super(of)
		way = circle
		tone = color
		bounce = 14.0

	func _build() -> void:
		_middle = position
		add_to_group("pulse")
		Kit.candy(_look, Kit.sphere(0.55), tone, Vector3.ZERO, {"rough": 0.15, "coat": 1.0})
		Kit.candy(_look, Kit.sphere(0.46), Color(1, 0.97, 0.9), Vector3(0, -0.14, -0.06), {"rough": 0.3})
		for x: float in [-1.0, 1.0]:
			Kit.candy(_look, Kit.sphere(0.13), Color(0.08, 0.03, 0.12), Vector3(x * 0.27, 0.16, -0.44), {"rough": 0.05})
			var fin := Kit.candy(_look, Kit.sphere(0.2), tone.lightened(0.3), Vector3(x * 0.6, 0, 0.05), {"rough": 0.2})
			fin.scale = Vector3(1.0, 0.35, 0.8)
		var tail := Kit.candy(_look, Kit.sphere(0.24), tone.lightened(0.3), Vector3(0, 0.05, 0.62), {"rough": 0.2})
		tail.scale = Vector3(0.3, 1.0, 0.8)
		for i in 14:
			var y := 0.9 - 1.5 * i / 13.0
			var a := i * 2.4
			var dir := Vector3(cos(a) * sqrt(1 - y * y), y, absf(sin(a)) * sqrt(1 - y * y)).normalized()
			var thorn := Kit.candy(_look, Kit.cyl(0.0, 0.05, 0.22), Color(1, 0.95, 0.85), dir * 0.6, {"rough": 0.4})
			thorn.basis = Basis(Quaternion(Vector3.UP, dir))

	func pulsed(_from: Vector3, _strength: float) -> void:
		_scare(1.0)

	func _scare(much: float) -> void:
		if _want < 0.5:
			Sfx.at("puff", global_position, 1.5, -8.0)
		_want = much

	func edge_distance(pos: Vector3) -> float:
		return 1.0 - flat_distance(pos) if stuck else -1.0

	func height(_pos: Vector3) -> float:
		return global_position.y + 0.75

	func touched(_pos: Vector3, _impact: float) -> void:
		_wobble.y = 9.0
		Sfx.at("squeak", global_position, 1.3 + randf() * 0.2, -5.0)

	func _physics_process(delta: float) -> void:
		var p := Player.current
		if far(p):
			return
		_shift += delta * (0.0 if stuck else 0.55)
		var goal := _middle + Vector3(cos(_shift), sin(_shift * 1.7) * 0.25, sin(_shift)) * way
		if stuck:
			goal.y = sea.skin.height(global_position) + 0.2
			_want = 1.0
			position.y = lerpf(position.y, goal.y, 1.0 - exp(-9.0 * delta))
		else:
			position = position.lerp(goal, 1.0 - exp(-3.0 * delta))
			_look.rotation.y = lerp_angle(_look.rotation.y, -_shift + PI, 1.0 - exp(-4.0 * delta))
			if p.global_position.distance_to(global_position) < 3.0:
				_scare(1.0)
			_want = move_toward(_want, 0.0, delta * 0.45)
		_fat = lerpf(_fat, 1.0 if _want > 0.3 else 0.0, 1.0 - exp(-10.0 * delta))
		_wobble.y += (-_wobble.x * 260.0 - _wobble.y * 7.0) * delta
		_wobble.x += _wobble.y * delta
		var s := 0.75 + 0.75 * _fat
		_look.scale = Vector3(s * (1.0 + _wobble.x * 0.4), s * (1.0 - _wobble.x), s * (1.0 + _wobble.x * 0.4))


## Goldene Krabbe: flüssig viel zu schnell. Fest steckt sie bis zum Bauch: einmal wirbeln, Talerregen.
class Goldkrabbe extends Schwimmer:
	signal caught

	const WORTH := 12
	var area: Rect2 ## x, z: hier flitzt sie herum
	var _v := Vector3.ZERO
	var _goal := Vector3.ZERO
	var _legs: Array[Node3D] = []
	var _claws: Array[Node3D] = []
	var _tease := 0.0

	func _init(of: Sea, field: Rect2) -> void:
		super(of)
		area = field

	func _build() -> void:
		add_to_group("hittable")
		var gold := {"rough": 0.12, "glow": 0.7, "coat": 1.0}
		var shell := Kit.candy(_look, Kit.sphere(0.8), Color(1, 0.72, 0.12), Vector3(0, 0.35, 0), gold)
		shell.scale = Vector3(1.25, 0.62, 0.95)
		for x: float in [-1.0, 1.0]:
			Kit.candy(_look, Kit.cyl(0.06, 0.06, 0.5), Color(1, 0.8, 0.3), Vector3(x * 0.3, 0.95, -0.35), gold)
			Kit.candy(_look, Kit.sphere(0.17), Color.WHITE, Vector3(x * 0.3, 1.25, -0.35), {"rough": 0.05})
			Kit.candy(_look, Kit.sphere(0.09), Color(0.08, 0.02, 0.1), Vector3(x * 0.3, 1.27, -0.49), {"rough": 0.05})
			var claw := Node3D.new()
			claw.position = Vector3(x * 1.1, 0.5, -0.5)
			_look.add_child(claw)
			Kit.candy(claw, Kit.sphere(0.36), Color(1, 0.6, 0.1), Vector3(x * 0.15, 0.1, -0.25), gold).scale = Vector3(0.8, 0.7, 1.2)
			_claws.append(claw)
			for k in 3:
				var leg := Node3D.new()
				leg.position = Vector3(x * 0.8, 0.3, -0.3 + k * 0.4)
				_look.add_child(leg)
				Kit.candy(leg, Kit.sphere(0.12), Color(1, 0.65, 0.1), Vector3(x * 0.35, -0.1, 0), gold).scale = Vector3(3.2, 0.8, 0.8)
				_legs.append(leg)
		var shine := Kit.particles(Color(1, 0.9, 0.4), 12, 1.0, 0.1)
		_look.add_child(shine)
		_goal = position

	func whirled(_from: Vector3) -> void:
		if stuck:
			_give()
		else:
			_flee(_from)

	func stomped_at(pos: Vector3) -> void:
		if stuck and pos.distance_to(global_position) < 2.6:
			_give()

	func _give() -> void:
		Sfx.at("krabbe_fang", global_position, 1.0, -3.0)
		Sfx.play("cheer", 1.1, -8.0)
		Juice.freeze(0.06)
		Kit.burst(get_parent(), global_position + Vector3.UP * 0.6, Color(1, 0.85, 0.3), 60, 11.0, 0.16)
		for i in WORTH:
			var a := TAU * i / WORTH
			var c := Coin.new()
			c.position = position + Vector3(cos(a), 0, sin(a)) * (1.4 + 0.8 * (i % 2)) + Vector3.UP * 0.9
			get_parent().add_child(c)
		var gift := Zutat.new("gold")
		gift.position = position + Vector3.UP
		get_parent().add_child(gift)
		caught.emit()
		queue_free()

	func _flee(from: Vector3) -> void:
		Sfx.from("krabbe_lauf", global_position, 1.0, -7.0)
		var away := (global_position - from) * Vector3(1, 0, 1)
		away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
		var best := -INF
		for i in 8: # der Fluchtpunkt, der am weitesten von Klecks liegt
			var at := Vector3(randf_range(area.position.x, area.end.x), 0, randf_range(area.position.y, area.end.y))
			var d := at.distance_to(from * Vector3(1, 0, 1)) + 5.0 * (at - global_position * Vector3(1, 0, 1)).normalized().dot(away)
			if d > best:
				best = d
				_goal = at

	func _physics_process(delta: float) -> void:
		var p := Player.current
		if far(p, 70.0):
			return
		var t := Waves.time
		if stuck:
			position.y = lerpf(position.y, sea.skin.height(global_position) - 0.25, 1.0 - exp(-9.0 * delta))
			for i in _legs.size():
				_legs[i].rotation.z = sin(t * 30.0 + i * 2.0) * 0.5
			for i in 2:
				_claws[i].rotation.x = 0.6 + sin(t * 18.0 + i * PI) * 0.5
			_look.rotation.z = sin(t * 24.0) * 0.06
			_tease -= delta
			if _tease <= 0.0 and p.global_position.distance_to(global_position) < 14.0:
				_tease = 0.9
				Sfx.at("squeak", global_position, 1.8, -10.0)
			return
		var flat := Vector3(position.x, 0, position.z)
		if p.global_position.distance_to(global_position) < 8.0 and flat.distance_to(_goal) < 2.0:
			_flee(p.global_position)
		var want := ((_goal - flat) * 4.0).limit_length(13.0)
		_v = _v.lerp(want, 1.0 - exp(-7.0 * delta))
		position += _v * delta
		position.y = lerpf(position.y, sea.level(global_position) - 0.5, 1.0 - exp(-8.0 * delta))
		_look.rotation.z = 0.0
		if _v.length() > 1.0: # Krabben laufen seitwärts
			_look.rotation.y = lerp_angle(_look.rotation.y, atan2(-_v.x, -_v.z) + PI / 2, 1.0 - exp(-10.0 * delta))
		for i in _legs.size():
			_legs[i].rotation.z = sin(t * 34.0 + i * 2.0) * 0.7 * clampf(_v.length() / 6.0, 0.15, 1.0)


## Marzipan-Ente, die auf einer Fontäne balanciert. Anstupsen: Quak.
class Ente extends Schwimmer:
	var jet: TipThings.Geyser
	var _wobble := Vector2.ZERO
	var _quiet := 0.0

	func _init(of: Sea, on: TipThings.Geyser) -> void:
		super(of)
		jet = on

	func _build() -> void:
		add_to_group("hittable")
		var skin := {"rough": 0.35}
		Kit.candy(_look, Kit.sphere(0.75), Color(1, 0.86, 0.25), Vector3(0, 0.55, 0), skin).scale = Vector3(0.9, 0.72, 1.15)
		Kit.candy(_look, Kit.sphere(0.46), Color(1, 0.86, 0.25), Vector3(0, 1.3, -0.5), skin)
		Kit.candy(_look, Kit.sphere(0.24), Color(1, 0.5, 0.1), Vector3(0, 1.22, -0.98), skin).scale = Vector3(1.1, 0.45, 1.0)
		Kit.candy(_look, Kit.sphere(0.25), Color(1, 0.86, 0.25), Vector3(0, 0.85, 0.85), skin).scale = Vector3(0.8, 0.7, 1.0)
		for x: float in [-1.0, 1.0]:
			Kit.candy(_look, Kit.sphere(0.08), Color(0.08, 0.03, 0.1), Vector3(x * 0.2, 1.45, -0.87), {"rough": 0.05})
			Kit.candy(_look, Kit.sphere(0.3), Color(1, 0.78, 0.2), Vector3(x * 0.66, 0.6, 0.1), skin).scale = Vector3(0.4, 0.7, 1.3)

	func whirled(from: Vector3) -> void:
		quack(from)

	func stomped_at(pos: Vector3) -> void:
		if pos.distance_to(global_position) < 6.0:
			quack(pos)

	func quack(from: Vector3) -> void:
		if _quiet > 0.0:
			return
		_quiet = 0.45
		Sfx.at("quack", global_position, randf_range(0.95, 1.15), -2.0)
		_wobble.y = 5.0 * signf(global_position.x - from.x + 0.01)

	func _physics_process(delta: float) -> void:
		var p := Player.current
		if far(p):
			return
		_quiet -= delta
		global_position = jet.global_position + Vector3.UP * (jet.tall - 0.1)
		if p.global_position.distance_to(global_position) < 1.9:
			quack(p.global_position)
		_wobble.y += (-_wobble.x * 60.0 - _wobble.y * 2.2) * delta
		_wobble.x += _wobble.y * delta
		_look.rotation.z = _wobble.x * 0.7
		if not stuck:
			_look.rotation.y += delta * 0.8


## Brausequalle fürs Becken: Ist das Meer fest, steckt sie zitternd in der Haut und ist harmlos.
## Ein Wirbel kickt sie dann davon.
class Brausequalle extends Qualle:
	var sea: Sea
	var _slide := Vector3.ZERO

	func _init(of: Sea, floor_under: Walkable) -> void:
		super(floor_under)
		sea = of

	func _physics_process(delta: float) -> void:
		if sea.solid:
			_stick(delta)
			return
		_slide = Vector3.ZERO
		super(delta)

	func _stick(delta: float) -> void:
		var p := Player.current
		if p == null or p.global_position.distance_to(global_position) > 60.0:
			return
		var top := sea.skin.height(global_position)
		if top - global_position.y > 5.0: # zu tief: bleibt unsichtbar im Pudding
			return
		global_position.y = lerpf(global_position.y, top - 0.15, 1.0 - exp(-9.0 * delta))
		body.scale = body.scale.lerp(Vector3.ONE, 1.0 - exp(-6.0 * delta))
		body.rotation.z = sin(Waves.time * 40.0) * 0.05
		if _slide.length() > 1.0:
			global_position += _slide * delta
			_slide *= exp(-0.5 * delta)
			for o: Node in get_tree().get_nodes_in_group("enemy"):
				var e := o as Enemy
				if e and e != self and not e.is_queued_for_deletion() and e.global_position.distance_to(global_position) < 2.0:
					e.pop()
					pop()
					return
			if _slide.length() < 5.0 or absf(global_position.x) > 27.0:
				pop()

	func whirled(from: Vector3) -> void:
		if sea.solid and _slide == Vector3.ZERO:
			_slide = ((global_position - from) * Vector3(1, 0, 1)).normalized() * 20.0
			Juice.freeze(0.05)
			Sfx.at("bonk", global_position, 1.3, -3.0)

	func stomped_at(pos: Vector3) -> void:
		if sea.solid and pos.distance_to(global_position) < 2.4:
			pop()
