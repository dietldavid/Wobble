class_name HafenThings
## Leben im Hafen: Bewohner, Entchen, Fußball, Boote, Möwen, Flaschenpost, Glocke, Laternen.


## Dorfbewohner. Festes Meer: läuft Schlittschuh. Flüssiges Meer: paddelt im Schwimmreifen heim.
class Bewohner extends Node3D:
	enum State { LAND, EIS, RING }

	const JUHU: Array[String] = ["Juhu, es ist fest!", "Alle aufs Meer!", "Wer ist Erster?", "Schlittschuhe an!", "Endlich!"]
	const PLUMPS: Array[String] = ["Hilfeee!", "Platsch!", "Nicht schon wieder!", "Brrr, nass!", "He, wer war das?", "Mein Hut!"]
	const AUTSCH: Array[String] = ["Huch!", "Uff!", "Aua, mein Popo!", "Pass doch auf!", "Noch mal!"]

	var sea: Sea
	var ground: Callable ## (pos) -> Höhe des Landes
	var place := Vector3.ZERO
	var tone := Color.WHITE
	var skater := true
	var state := State.LAND
	var mark: Label3D ## Ausrufezeichen über dem Kopf
	var dancing := false
	var _body: Node3D
	var _ring: Node3D
	var _speech: Label3D
	var _speech_time := 0.0
	var _goal := Vector3.ZERO
	var _wait := 0.0
	var _go_out := INF
	var _v := Vector3.ZERO
	var _up := 0.0
	var _vy := 0.0
	var _tumble := 0.0
	var _spin := 0.0
	var _rng := RandomNumberGenerator.new()

	func _init(of: Sea, land: Callable, at: Vector3, color: Color, goes_out := true, size := 1.45) -> void:
		sea = of
		ground = land
		place = at
		tone = color
		skater = goes_out
		_rng.seed = hash(at)
		_body = Node3D.new()
		_body.scale = Vector3.ONE * size
		add_child(_body)

	func _ready() -> void:
		add_to_group("tippy")
		add_to_group("bewohner")
		Kit.model(_body, "konditor", tone)
		_ring = Node3D.new()
		_ring.position.y = 0.3
		_ring.visible = false
		_body.add_child(_ring)
		var line := PackedVector3Array()
		for k in 24:
			line.append(Vector3(cos(TAU * k / 24.0), 0, sin(TAU * k / 24.0)) * 0.34)
		Kit.candy(_ring, Kit.cached("reifen", func() -> Mesh:
			return Kit.tube(line, 0.13, 10, true, func(_u: float, v: float) -> Color:
				return Color(1, 0.15, 0.25) if fmod(v * 4.0, 1.0) < 0.5 else Color.WHITE)), Color.WHITE)
		_speech = PlayThings.sign_at(self, "", Vector3(0, 2.35, 0), 58, Color.WHITE)
		global_position = place
		_goal = place
		_wait = _rng.randf() * 3.0
		_land()

	func call_out(text: String, seconds := 1.9) -> void:
		_speech.text = text
		_speech_time = seconds

	func some(lines: Array[String], chance := 1.0) -> void:
		if _rng.randf() < chance:
			call_out(lines[_rng.randi() % lines.size()])

	func hop(power := 5.0) -> void:
		if _up <= 0.0:
			_vy = power

	func cork_to(_pos: Vector3) -> float:
		return -INF

	func tip(solid: bool) -> void:
		if solid:
			if state == State.RING:
				state = State.EIS
				_ring.visible = false
				hop(6.5)
			elif skater:
				_go_out = _rng.randf_range(0.2, 2.6)
				some(JUHU, 0.55)
		else:
			_go_out = INF
			if state == State.EIS:
				state = State.RING
				_tumble = 0.0
				_ring.visible = true
				hop(5.0)
				some(PLUMPS, 0.6)
				Kit.burst(get_parent(), global_position, sea.tone, 12, 6.0, 0.12)
				Sfx.at("splash", global_position, _rng.randf_range(1.5, 2.0), -14.0)

	func _over_sea() -> bool:
		return ground.call(global_position) < sea.level(global_position) - 0.1

	func _land() -> void:
		var h: float = ground.call(global_position)
		if state == State.RING:
			h = maxf(h, sea.level(global_position) - 0.42 + sin(Waves.time * 2.2 + place.x) * 0.07)
		elif sea.solid:
			h = maxf(h, sea.skin.height(global_position))
		global_position.y = h + _up

	func _physics_process(delta: float) -> void:
		_speech_time -= delta
		HafenThings.show_words(_speech, _speech_time)
		if mark:
			mark.position.y = 3.0 + sin(Waves.time * 4.0) * 0.15
		var p := Player.current
		if p == null:
			return
		var to := p.global_position - global_position
		var near := Vector2(to.x, to.z).length()
		_go_out -= delta
		if _go_out <= 0.0 and state == State.LAND and sea.solid:
			state = State.EIS
			_go_out = INF
		_tumble = maxf(_tumble - delta, 0.0)
		var lean := 0.0
		match state:
			State.LAND:
				_walk(delta, to, near)
			State.EIS:
				lean = _skate(delta, p, to, near)
			State.RING:
				var home := place - global_position
				home.y = 0
				_v = _v.lerp(home.normalized() * 2.1, 1.0 - exp(-1.5 * delta))
				rotation.y = lerp_angle(rotation.y, atan2(home.x, home.z), 0.05)
				if not _over_sea():
					state = State.LAND
					_ring.visible = false
					hop(4.0)
		global_position += _v * delta
		if _up <= 0.0 and state != State.RING and Waves.lift(global_position.x, global_position.z, sea.global_position.y) > 0.4:
			_vy = 6.0
		if dancing and _up <= 0.0 and _rng.randf() < 0.05:
			_vy = _rng.randf_range(3.0, 6.0)
		_vy -= 18.0 * delta
		_up = maxf(_up + _vy * delta, 0.0)
		if _up == 0.0:
			_vy = maxf(_vy, 0.0)
		_land()
		var step := sin(Waves.time * 14.0) * float(state == State.LAND and _v.length() > 0.5)
		_body.position.y = absf(step) * 0.1
		_body.rotation = Vector3(-1.35 * smoothstep(0.0, 0.25, _tumble), _spin, step * 0.12 + lean)

	func _walk(delta: float, to: Vector3, near: float) -> void:
		var d := _goal - global_position
		d.y = 0
		if near < 5.5 or dancing:
			_v = Vector3.ZERO
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 0.1)
			if near < 3.0 and _rng.randf() < 0.012:
				hop(3.2)
		elif d.length() > 0.3:
			_v = d.normalized() * (3.4 if d.length() > 7.0 else 1.8)
			rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 0.12)
		else:
			_v = Vector3.ZERO
			_wait -= delta
			if _wait <= 0.0:
				_wait = _rng.randf_range(1.0, 5.0)
				_goal = place + (Vector3(_rng.randf_range(-3.5, 3.5), 0, _rng.randf_range(-3.5, 3.5)) if skater else Vector3.ZERO)

	func _skate(delta: float, p: Player, to: Vector3, near: float) -> float:
		if _tumble > 0.0:
			_v *= exp(-1.2 * delta)
			return 0.0
		var flat := Vector3(p.velocity.x, 0, p.velocity.z)
		if near < 1.2 and absf(to.y) < 1.5 and flat.length() > 4.0:
			_tumble = 1.5
			_v = flat * 1.15
			some(AUTSCH)
			Sfx.at("squeak", global_position, _rng.randf_range(1.2, 1.6), -6.0)
			hop(3.0)
			return 0.0
		# große Runde um die Mitte der Bucht, jeder auf seiner eigenen Bahn
		var mid := sea.global_position + Vector3(-2, 0, 6)
		var out := global_position - mid
		out.y = 0
		var want := 7.0 + fposmod(place.x * 1.7 + place.z, 7.0)
		var side := Vector3(-out.z, 0, out.x).normalized() * (1.0 if want > 10.0 else -1.0)
		var wish := (side * 1.0 - out.normalized() * clampf((out.length() - want) * 0.25, -1.0, 1.0)).normalized() * (6.8 if out.length() < 20.0 else 7.6)
		var old := _v
		_v = _v.lerp(wish, 1.0 - exp(-1.6 * delta))
		if _spin > 0.0:
			_spin = maxf(_spin - delta * 13.0, 0.0)
		elif _rng.randf() < 0.0018:
			_spin = TAU * 2.0
			hop(4.5)
		rotation.y = lerp_angle(rotation.y, atan2(_v.x, _v.z), 0.12)
		return clampf(old.cross(_v).y * 1.6 / maxf(delta * 60.0, 0.1), -0.3, 0.3) + sin(Waves.time * 5.0 + place.x) * 0.13


## Ausgerissenes Entchen. Flüssig schwimmt es davon, fest rutscht es nur noch herum.
class Ente extends Node3D:
	enum State { FREI, FOLGT, DAHEIM }

	signal caught
	var sea: Sea
	var ground: Callable
	var state := State.FREI
	var leader: Node3D ## wem sie nachwatschelt: Klecks oder das Entchen davor
	var nest := Vector3.ZERO
	var _duck: MeshInstance3D
	var _v := Vector3.ZERO
	var _turn := 0.0
	var _quack := 1.0
	var _hop := 0.0

	func _init(of: Sea, land: Callable) -> void:
		sea = of
		ground = land

	func _ready() -> void:
		add_to_group("tippy")
		_duck = Kit.model(self, "ente", Color.WHITE, Vector3.ZERO, {"rough": 0.15, "coat": 1.0, "glow": 0.15})
		_duck.scale = Vector3.ONE * 1.15
		_turn = randf() * TAU

	func cork_to(_pos: Vector3) -> float:
		return -INF

	func tip(solid: bool) -> void:
		if state == State.FREI:
			_hop = 0.5
			if solid:
				Sfx.at("quack", global_position, 0.8, -4.0)

	func _physics_process(delta: float) -> void:
		var p := Player.current
		if p == null:
			return
		var here := global_position
		var flat := Vector3(p.global_position.x - here.x, 0, p.global_position.z - here.z)
		_quack -= delta
		_hop = maxf(_hop - delta, 0.0)
		var skid := 0.0
		match state:
			State.FREI:
				_turn += randf_range(-1.0, 1.0) * 2.5 * delta
				var wish := Vector3(sin(_turn), 0, cos(_turn)) * 1.2
				var out := Vector3(here.x - sea.global_position.x, 0, here.z - sea.global_position.z)
				if flat.length() < 9.0: # nichts wie weg, im Bogen am Ufer entlang
					wish = -flat.normalized() * (3.2 if sea.solid else 9.5)
					if out.length() > 24.0:
						var side := Vector3(-out.z, 0, out.x).normalized()
						wish = side * signf(side.dot(wish) + 0.01) * wish.length()
					if _quack <= 0.0:
						_quack = randf_range(0.5, 1.1)
						Sfx.at("quack", here, randf_range(1.0, 1.3), -7.0)
				if out.length() > 27.0:
					wish -= out.normalized() * 4.0
				_v = _v.lerp(wish, 1.0 - exp((-1.0 if sea.solid else -4.0) * delta))
				skid = 1.0 if sea.solid and flat.length() < 9.0 else 0.0
				if flat.length() < 1.7 and absf(p.global_position.y - here.y) < 2.2:
					state = State.FOLGT
					_hop = 0.5
					Sfx.play("quack", 1.5, -2.0)
					Kit.confetti(get_parent(), here + Vector3.UP, 24)
					caught.emit()
			State.FOLGT:
				var gap := leader.global_position - here
				gap.y = 0
				_v = gap.normalized() * clampf((gap.length() - 1.5) * 4.0, 0.0, 16.0)
				if _quack <= 0.0:
					_quack = randf_range(1.5, 4.0)
					Sfx.at("quack", here, randf_range(1.2, 1.6), -14.0)
			State.DAHEIM:
				var gap := nest - here
				gap.y = 0
				_v = gap.normalized() * clampf(gap.length() * 3.0, 0.0, 7.0)
		here += _v * delta
		var water := sea.skin.height(here) if sea.solid else sea.level(here) - 0.12
		here.y = maxf(ground.call(here), water) + absf(sin(_hop * TAU)) * 0.7
		global_position = here
		if _v.length() > 0.4:
			rotation.y = lerp_angle(rotation.y, atan2(_v.x, _v.z), 1.0 - exp(-9.0 * delta))
		var t := Waves.time * (16.0 if _v.length() > 2.0 else 4.0) + _turn
		_duck.rotation = Vector3(-0.5 * skid, sin(t * 1.3) * 0.5 * skid, sin(t) * (0.16 + 0.2 * skid))


## Riesenkirsche als Ball. Rollt auf festem Meer, treibt auf flüssigem.
class Ball extends Node3D:
	signal shot(dir: Vector3, power: float)
	const SIZE := 1.05
	var sea: Sea
	var ground: Callable
	var spot := Vector3.ZERO ## Anstoßpunkt
	var goal := Vector3.INF ## Tor; Schüsse ungefähr dorthin gehen auch hinein
	var live := false ## Klecks hat den Ball seit dem Anstoß berührt
	var v := Vector3.ZERO
	var _mesh: Node3D
	var _touch := 0.0
	var _lost := 0.0
	var _fall := 0.0

	func _init(of: Sea, land: Callable, at: Vector3) -> void:
		sea = of
		ground = land
		spot = at

	func _ready() -> void:
		add_to_group("hittable")
		add_to_group("pulse")
		_mesh = Node3D.new()
		add_child(_mesh)
		Kit.candy(_mesh, Kit.sphere(SIZE), Color(0.95, 0.05, 0.2), Vector3.ZERO, {"rough": 0.08, "coat": 1.0, "glow": 0.35})
		for i in 6: # helle Flecken, damit man das Rollen sieht
			var d := Vector3(cos(i * 2.4), sin(i * 1.9), sin(i * 2.4)).normalized()
			Kit.candy(_mesh, Kit.sphere(0.36), Color(1, 0.92, 0.9), d * (SIZE - 0.24))
		reset()

	func reset() -> void:
		v = Vector3.ZERO
		live = false
		_lost = 0.0
		global_position = spot
		_fall = 5.0
		reset_physics_interpolation()

	func kick(dir: Vector3, power: float) -> void:
		dir.y = 0
		v = dir.normalized() * power
		shot.emit(dir.normalized(), power)
		Sfx.at("bonk", global_position, 0.8 + power * 0.03, -4.0)
		Kit.burst(get_parent(), global_position, Color(1, 0.5, 0.6), 12, 5.0, 0.1)

	func whirled(from: Vector3) -> void:
		if _touch <= 0.0:
			_touch = 0.3
			live = true
			kick(_aimed(global_position - from), 22.0)
			Juice.freeze(0.04)

	## Zielhilfe: Wer grob aufs Tor zielt, trifft den Rahmen. In welche Ecke, bleibt der eigene Schuss.
	func _aimed(dir: Vector3) -> Vector3:
		var to := goal - global_position
		if not goal.is_finite() or to.x > -1.0 or Vector2(dir.x, dir.z).normalized().dot(Vector2(to.x, to.z).normalized()) < 0.8:
			return dir
		var hit := global_position.z + dir.z / minf(dir.x, -0.05) * to.x
		return Vector3(goal.x, 0, clampf(hit, goal.z - 3.1, goal.z + 3.1)) - Vector3(global_position.x, 0, global_position.z)

	func stomped_at(_pos: Vector3) -> void:
		pass

	func pulsed(from: Vector3, strength: float) -> void:
		kick(global_position - from, 5.0 + 9.0 * strength)

	func _physics_process(delta: float) -> void:
		_touch -= delta
		var p := Player.current
		if p == null:
			return
		var to := global_position - p.global_position
		var flat := Vector3(to.x, 0, to.z)
		if flat.length() < SIZE + 0.6 and absf(to.y - 0.6) < 1.6 and _touch <= 0.0:
			var push := Vector3(p.velocity.x, 0, p.velocity.z)
			var hard := push.dot(flat.normalized())
			if hard > 1.0:
				_touch = 0.12
				live = true
				kick(flat.normalized() * 0.55 + push.normalized() * 0.45, hard * 1.45)
		var here := global_position
		if sea.solid: # Wellen schieben den Ball vor sich her
			var e := 0.5
			var h := Waves.lift(here.x, here.z, sea.global_position.y)
			v += Vector3(h - Waves.lift(here.x + e, here.z, sea.global_position.y), 0, h - Waves.lift(here.x, here.z + e, sea.global_position.y)) / e * 26.0 * delta
		v *= exp((-0.42 if sea.solid else -1.6) * delta)
		here += v * delta
		_fall = maxf(_fall - 14.0 * delta, 0.0)
		var land: float = ground.call(here)
		if land > sea.global_position.y - 0.1: # Ufer: zurückrollen
			var in_dir := Vector3(sea.global_position.x - here.x, 0, sea.global_position.z - here.z).normalized()
			if v.dot(in_dir) < 0.0:
				v = v.bounce(in_dir) * 0.7
			v += in_dir * 6.0 * delta
		here.y = maxf(land, sea.skin.height(here) if sea.solid else sea.level(here) - 0.45) + SIZE + _fall
		global_position = here
		if v.length() > 0.1:
			_mesh.global_rotate(Vector3(v.z, 0, -v.x).normalized(), v.length() * delta / SIZE)
		_lost = _lost + delta if Vector2(here.x - spot.x, here.z - spot.z).length() > 21.0 else 0.0
		if _lost > 1.2:
			Sfx.at("whistle", here, 1.0, -6.0)
			reset()


## Torwart oder Verteidiger.
class Kicker extends Node3D:
	signal saved
	var ball: Ball
	var goal := Vector3.ZERO ## Mitte des Tors; das Tor öffnet sich nach +X
	var keeper := true
	var on := true
	var _body: Node3D
	var _wait := 0.0
	var _up := 0.0
	var _vy := 0.0

	func _init(of: Ball, at: Vector3, tone: Color, is_keeper: bool) -> void:
		ball = of
		goal = at
		keeper = is_keeper
		_body = Node3D.new()
		_body.scale = Vector3.ONE * (1.75 if keeper else 1.45)
		add_child(_body)
		Kit.model(_body, "konditor", tone)
		if keeper: # riesige Handschuhe
			for x: float in [-1.0, 1.0]:
				Kit.candy(_body, Kit.sphere(0.17), Color(1, 0.8, 0.1), Vector3(x * 0.36, 0.3, 0.08), {"rough": 0.5})

	func _physics_process(delta: float) -> void:
		var here := global_position
		var sea := ball.sea
		_wait -= delta
		var home := goal + (Vector3(1.6, 0, 0) if keeper else Vector3(9.0, 0, 0))
		var want := home
		if on and sea.solid:
			var b := ball.global_position
			if keeper:
				want.z = goal.z + clampf((b.z - goal.z) * 0.6, -1.4, 1.4) # die Ecken bleiben offen
			elif ball.live and Vector2(b.x - home.x, b.z - home.z).length() < 6.0 and b.x > goal.x + 3.0:
				want = b
		var d := Vector3(want.x - here.x, 0, want.z - here.z)
		if sea.solid:
			here += d.limit_length((2.4 if keeper else 3.0) * delta * (0.25 if _wait > 0.0 else 1.0))
			var reach := Vector2(ball.global_position.x - here.x, ball.global_position.z - here.z).length()
			if on and reach < (1.65 if keeper else 1.5) and _wait <= 0.0 and ball.global_position.y < here.y + 2.8:
				_wait = 1.7 if keeper else 3.2 # freut sich erst mal
				saved.emit()
				ball.kick(Vector3(1, 0, randf_range(-0.7, 0.7)), randf_range(9.0, 13.0))
				_vy = 5.0
		_vy -= 18.0 * delta
		_up = maxf(_up + _vy * delta, 0.0)
		here.y = (sea.skin.height(here) if sea.solid else sea.level(here) - 0.55) + _up
		global_position = here
		var look := ball.global_position - here
		rotation.y = lerp_angle(rotation.y, atan2(look.x, look.z), 0.1)
		_body.rotation.z = sin(Waves.time * 13.0) * 0.13 * float(d.length() > 0.3 and sea.solid)


## Nussschale mit Segel. Fährt im Kreis und nimmt Klecks mit; auf festem Meer steckt sie fest.
class Boot extends Walkable:
	const BUSY: Array[String] = ["He! Mein Boot steckt fest!", "Wer friert denn hier das Meer ein?", "Na toll. Pause."]
	const FREE: Array[String] = ["Leinen los!", "Na endlich!", "Volle Fahrt!"]
	var sea: Sea
	var mid := Vector3.ZERO
	var size := Vector2(9, 6)
	var turn := 0.0
	var tone := Color(1, 0.3, 0.4)
	var skipper: Label3D
	var _say := 0.0
	var _hull: Node3D

	func _init(of: Sea, center: Vector3, radii: Vector2, start: float, color: Color) -> void:
		sea = of
		mid = center
		size = radii
		turn = start
		tone = color
		safe = false

	func _ready() -> void:
		add_to_group("tippy")
		_hull = Node3D.new()
		add_child(_hull)
		Kit.model(_hull, "boot", Color.WHITE, Vector3.ZERO, {"rough": 0.45, "coat": 0.4}).scale = Vector3.ONE * 1.15
		Kit.candy(_hull, Kit.cyl(0.08, 0.1, 5.2), Color(0.98, 0.93, 0.85), Vector3(0, 3.0, 0.7))
		var sail := Kit.candy(_hull, Kit.cached("segel", func() -> Mesh:
			return Kit.surface(16, 16, func(u: float, v: float) -> Vector3:
				var side := 1.0 if u < 0.5 else -1.0
				var x := absf(u - 0.5) * 2.0
				return Vector3(side * 0.05 + sin(x * PI) * (1.0 - v) * 0.55, v * 3.9, -x * (1.0 - v) * 3.0))), tone, Vector3(0, 1.45, 0.62), {"rough": 0.7, "coat": 0.0, "glow": 0.35})
		sail.rotation.y = 0.35
		var chef := Kit.model(_hull, "konditor", tone, Vector3(0, 0.5, -1.35))
		chef.scale = Vector3.ONE * 1.25
		skipper = PlayThings.sign_at(self, "", Vector3(0, 3.0, 0), 58, Color.WHITE)
		_place(0.0)

	func cork_to(pos: Vector3) -> float:
		return height(pos) if edge_distance(pos) > 0.0 else -INF

	func tip(solid: bool) -> void:
		var lines := BUSY if solid else FREE
		skipper.text = lines[randi() % lines.size()]
		_say = 2.2

	func edge_distance(pos: Vector3) -> float:
		var d := (pos - global_position).rotated(Vector3.UP, -rotation.y)
		return (1.0 - Vector2(d.x / 1.5, d.z / 2.6).length()) * 1.5

	func height(_pos: Vector3) -> float:
		return global_position.y + 0.72

	func _place(delta: float) -> void:
		turn += delta * 3.0 / maxf(size.x, size.y)
		var here := mid + Vector3(cos(turn) * size.x, 0, sin(turn) * size.y)
		here.y = sea.level(here) + 0.12 + sin(Waves.time * 1.4 + mid.x) * 0.08
		move_to(here)
		rotation.y = atan2(-sin(turn) * size.x, cos(turn) * size.y)

	func _physics_process(delta: float) -> void:
		_say -= delta
		HafenThings.show_words(skipper, _say)
		if sea.solid:
			_moved = Vector3.ZERO
			return
		_place(delta)
		_hull.rotation = Vector3(sin(Waves.time * 1.4) * 0.05, 0, sin(Waves.time * 1.1 + 1.0) * 0.09)


## Kreist über der Bucht und ruft.
class Moewe extends Node3D:
	var mid := Vector3.ZERO
	var far := 20.0
	var speed := 0.35
	var turn := 0.0
	var _wings: Array[Node3D] = []
	var _cry := 3.0

	func _init(center: Vector3, radius: float, start: float, how_fast: float) -> void:
		mid = center
		far = radius
		turn = start
		speed = how_fast

	func _ready() -> void:
		Kit.model(self, "moewe", Color.WHITE, Vector3.ZERO, {"rough": 0.5}).scale = Vector3.ONE * 1.5
		for x: float in [-1.0, 1.0]:
			var hinge := Node3D.new()
			hinge.position = Vector3(x * 0.25, 0.55, 0)
			add_child(hinge)
			var wing := Kit.candy(hinge, Kit.sphere(1.0), Color(0.86, 0.9, 1.0), Vector3(x * 0.85, 0, -0.1), {"rough": 0.5})
			wing.scale = Vector3(0.95, 0.07, 0.34)
			_wings.append(hinge)
		_cry = randf_range(2.0, 14.0)

	func _physics_process(delta: float) -> void:
		turn += speed * delta
		global_position = mid + Vector3(cos(turn) * far, sin(turn * 2.3) * 1.6, sin(turn) * far)
		rotation.y = atan2(-sin(turn), cos(turn)) if speed > 0.0 else atan2(sin(turn), -cos(turn))
		rotation.z = -0.3 * signf(speed)
		var beat := sin(Waves.time * 7.0 + far) * 0.55 * smoothstep(-0.3, 0.6, sin(Waves.time * 0.7 + far)) + 0.12
		_wings[0].rotation.z = -beat
		_wings[1].rotation.z = beat
		_cry -= delta
		if _cry <= 0.0:
			_cry = randf_range(7.0, 18.0)
			Sfx.at("gull", global_position, randf_range(0.9, 1.15), -13.0)


## Flaschenpost mit einem Zettel darin.
class Flasche extends Node3D:
	signal read(text: String)
	var sea: Sea ## null = liegt fest
	var text := ""
	var _t := 0.0

	func _init(note: String, on: Sea = null) -> void:
		text = note
		sea = on

	func _ready() -> void:
		var glass := {"rough": 0.05, "coat": 1.0, "glow": 0.9}
		var b := Node3D.new()
		b.rotation.z = 0.9
		add_child(b)
		Kit.candy(b, Kit.pillow(0.27, 0.75, 0.12), Color(0.3, 0.95, 0.7), Vector3(0, -0.3, 0), glass)
		Kit.candy(b, Kit.cyl(0.09, 0.14, 0.4), Color(0.3, 0.95, 0.7), Vector3(0, 0.6, 0), glass)
		Kit.candy(b, Kit.cyl(0.11, 0.09, 0.18), Color(0.7, 0.42, 0.2), Vector3(0, 0.85, 0), {"rough": 0.8})
		Kit.candy(b, Kit.cyl(0.29, 0.29, 0.3), Color(1, 0.96, 0.85), Vector3(0, 0.08, 0), {"rough": 0.8})

	func _physics_process(delta: float) -> void:
		_t += delta
		rotation.y += delta * 0.7
		if sea and not sea.solid:
			global_position.y = sea.level(global_position) + 0.15 + sin(_t * 1.7) * 0.1
		var p := Player.current
		if p and (p.global_position + Vector3.UP * 0.7).distance_to(global_position) < 1.7:
			Kit.burst(get_parent(), global_position, Color(0.5, 1, 0.8), 20, 6.0, 0.1)
			Sfx.play("catch", 1.1, -4.0)
			read.emit(text)
			queue_free()


## Glocke am Steg: Schneebesen, Stampfer oder Druckwelle läutet sie, und alle drehen sich um.
class Glocke extends Node3D:
	signal rung
	var _bell: Node3D
	var _swing := Vector2.ZERO
	var _wait := 0.0

	func _ready() -> void:
		add_to_group("hittable")
		add_to_group("pulse")
		for x: float in [-1.0, 1.0]:
			Kit.candy(self, Kit.cyl(0.12, 0.14, 3.6), Color(1, 0.95, 0.9), Vector3(x * 0.95, 1.8, 0))
		Kit.candy(self, Kit.cyl(0.1, 0.1, 2.2), Color(1, 0.3, 0.45), Vector3(0, 3.5, 0)).rotation.z = PI / 2
		_bell = Node3D.new()
		_bell.position.y = 3.4
		add_child(_bell)
		Kit.candy(_bell, Kit.cached("glocke", func() -> Mesh:
			var prof: Array[Vector2] = [Vector2(0.001, 0), Vector2(0.28, -0.06), Vector2(0.42, -0.4), Vector2(0.52, -0.9), Vector2(0.72, -1.15), Vector2(0.66, -1.2), Vector2(0.001, -1.0)]
			return Kit.lathe(prof, 40)), Color(1.0, 0.72, 0.15), Vector3.ZERO, {"rough": 0.15, "coat": 1.0, "glow": 0.25})
		Kit.candy(_bell, Kit.sphere(0.16), Color(0.7, 0.4, 0.05), Vector3(0, -1.25, 0))

	func ring_it() -> void:
		if _wait > 0.0:
			return
		_wait = 0.5
		_swing.y += 7.0
		Sfx.play("gong", 1.7, 0.0)
		Kit.ring(get_parent(), global_position + Vector3.UP * 2.4, Color(1, 0.9, 0.5), 3.0)
		rung.emit()

	func whirled(_from: Vector3) -> void:
		ring_it()

	func stomped_at(pos: Vector3) -> void:
		if pos.distance_to(global_position) < 4.0:
			ring_it()

	func pulsed(_from: Vector3, _strength: float) -> void:
		ring_it()

	func _physics_process(delta: float) -> void:
		_wait -= delta
		_swing.y += (-_swing.x * 38.0 - _swing.y * 1.1) * delta
		_swing.x += _swing.y * delta
		_bell.rotation.x = _swing.x


## Leuchtende Papierlaterne. Dekoration, Fundstück oder Mitbringsel.
class Laterne extends Node3D:
	var tone := Color(1, 0.7, 0.2)
	var lamp: OmniLight3D

	func _init(color: Color, size := 1.0, shines := true) -> void:
		tone = color
		scale = Vector3.ONE * size
		Kit.candy(self, Kit.cached("laterne", func() -> Mesh:
			var prof: Array[Vector2] = [Vector2(0.001, 0.5), Vector2(0.2, 0.5)]
			for i in 13:
				var a := PI * (0.12 + 0.76 * i / 12.0)
				prof.append(Vector2(0.2 + sin(a) * 0.3, cos(a) * 0.48))
			prof.append(Vector2(0.001, -0.48))
			return Kit.lathe(prof, 48, Vector2(12, 0.035))), tone, Vector3.ZERO, {"rough": 0.6, "coat": 0.0, "glow": 3.0})
		for y: float in [-0.5, 0.52]:
			Kit.candy(self, Kit.pillow(0.24, 0.09, 0.03), Color(0.35, 0.1, 0.12), Vector3(0, y - 0.04, 0))
		if shines:
			lamp = OmniLight3D.new()
			lamp.light_color = tone.lerp(Color.WHITE, 0.3)
			lamp.omni_range = 9.0
			lamp.light_energy = 1.6
			add_child(lamp)


## Verschlossene Seekiste: Eine Druckwelle sprengt den Deckel auf.
class Truhe extends Node3D:
	signal opened
	var open := false
	var _lid: Node3D

	func _ready() -> void:
		add_to_group("pulse")
		var wood := Color(0.5, 0.24, 0.1)
		var base := BoxMesh.new()
		base.size = Vector3(1.9, 0.9, 1.2)
		Kit.candy(self, Kit.uncolored(base), wood, Vector3(0, 0.45, 0), {"rough": 0.6})
		_lid = Node3D.new()
		_lid.position = Vector3(0, 0.9, -0.6)
		add_child(_lid)
		var top := CylinderMesh.new()
		top.top_radius = 0.6
		top.bottom_radius = 0.6
		top.height = 1.92
		var cap := Kit.candy(_lid, Kit.uncolored(top), wood.lightened(0.1), Vector3(0, 0, 0.6), {"rough": 0.6})
		cap.rotation.z = PI / 2
		for x: float in [-0.65, 0.65]:
			var band := BoxMesh.new()
			band.size = Vector3(0.16, 0.95, 1.28)
			Kit.candy(self, Kit.uncolored(band), Color(1, 0.75, 0.2), Vector3(x, 0.46, 0), {"rough": 0.25})
		Kit.candy(self, Kit.sphere(0.17), Color(1, 0.8, 0.25), Vector3(0, 0.85, 0.62), {"glow": 0.8})

	func pulsed(_from: Vector3, _strength: float) -> void:
		if open:
			return
		open = true
		create_tween().tween_property(_lid, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play("glass", 0.8, -4.0)
		Kit.burst(get_parent(), global_position + Vector3.UP, Color(1, 0.85, 0.4), 40, 7.0, 0.12)
		opened.emit()


## Gesprochenes: von weitem größer, damit es lesbar bleibt, zu weit weg gar nicht. Nichts verdeckt es.
static func show_words(l: Label3D, left: float) -> void:
	var cam := l.get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(l.global_position) if cam else 0.0
	l.visible = left > 0.0 and far < 26.0
	l.no_depth_test = true
	l.pixel_size = 0.0075 * clampf(far / 10.0, 1.0, 2.2)
