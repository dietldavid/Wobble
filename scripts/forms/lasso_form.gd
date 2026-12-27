class_name LassoForm
extends Form
## Karamell-Lasso: der Schneebesen schießt einen Faden. An Haken schwingt Klecks, an klebrige
## Wände zieht er sich heran und läuft hoch, Gegner wirbelt er herum und wirft sie.
## Stampfen im Schwung schickt eine Welle durch den Faden: kommt sie zurück, leuchtet er
## golden - wer dann loslässt, fliegt weit.

enum State { FREE, SWING, REEL, FLAIL, ZIP, CLIMB }

var state := State.FREE
var target: Node3D ## was der nächste Wurf treffen würde
var tied: Node3D
var gold := 0.0
var flung := false

var _anchor := Vector3.ZERO
var _rope := 5.0
var _wave := -1.0
var _held := 0.0
var _hold_mode := false
var _angle := 0.0
var _climb_left := 0.0
var _wall: LassoThings.Wall
var _wait := 0.0
var _swing_time := 0.0
var _thread: MeshInstance3D
var _mat: ShaderMaterial
var _mark: MeshInstance3D
var _flash := 0.0
var _loose := 0.0 ## kurz nach dem Absprung zählt Gegenlenken noch nicht


func enter() -> void:
	title = "Karamell-Lasso"
	hands_free = false
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/rope.gdshader")
	var line := PackedVector3Array()
	for i in 41:
		line.append(Vector3(0, 0, i / 40.0))
	_thread = Kit.part(self, Kit.tube(line, 0.05, 6), _mat)
	_thread.top_level = true
	_thread.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_thread.custom_aabb = AABB(Vector3(-2, -2, 0), Vector3(4, 4, 1))
	_thread.visible = false
	var torus := TorusMesh.new()
	torus.inner_radius = 0.8
	torus.outer_radius = 1.0
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1, 0.8, 0.2)
	glow.no_depth_test = true
	_mark = Kit.part(self, torus, glow)
	_mark.top_level = true
	_mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# aufgerollter Faden am Gürtel
	for i in 3:
		var coil := PackedVector3Array()
		for k in 18:
			coil.append(Vector3(cos(TAU * k / 18.0) * 0.17, 0, sin(TAU * k / 18.0) * 0.17))
		var ring := Kit.candy(p.visual.trunk, Kit.tube(coil, 0.035, 6, true), Color(1, 0.55, 0.08), Vector3(0.36, 0.42 + i * 0.05, 0), {"rough": 0.15})
		ring.rotation.z = PI / 2 * 0.9
		ring.add_to_group("form_part")


func leave() -> void:
	_let_go()
	for n in get_tree().get_nodes_in_group("form_part"):
		n.queue_free()


func reset() -> void:
	_let_go()
	flung = false


func _let_go() -> void:
	if state in [State.REEL, State.FLAIL] and is_instance_valid(tied):
		(tied as Enemy).held = false
		(tied as Enemy).toss(4.0)
	state = State.FREE
	tied = null
	_wall = null
	_wave = -1.0
	gold = 0.0
	facing = INF
	p.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED


func air_grip() -> float:
	if not flung:
		return 1.0
	return 0.9 if _loose <= 0.0 and p.wish.dot(Vector3(p.velocity.x, 0, p.velocity.z).normalized()) < -0.5 else 0.22 # gegenlenken bremst, sonst bleibt der Schwung


func speed() -> float:
	return 0.8 if state == State.FLAIL else 1.0


func hand() -> Vector3:
	return p.global_position + Vector3.UP * 1.3


func drive(delta: float) -> bool:
	_wait -= delta
	_loose -= delta
	gold = maxf(gold - delta, 0.0)
	if p.grounded:
		flung = false
	match state:
		State.FREE:
			target = _find()
		State.SWING:
			_swing(delta)
			return true
		State.ZIP:
			_zip(delta)
			return true
		State.CLIMB:
			_climb(delta)
			return true
		State.REEL, State.FLAIL:
			_flail(delta)
	return false


## Bestes Ziel: nah an der Blickmitte, Haken vor allem anderen.
func _find() -> Node3D:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var ahead := -cam.global_basis.z
	var flat := Vector3(ahead.x, 0, ahead.z).normalized()
	if p.wish.length() > 0.3:
		flat = p.wish.normalized()
	var fly := Vector3(p.velocity.x, 0, p.velocity.z)
	fly = fly.normalized() if not p.grounded and fly.length() > 5.0 else flat
	var best: Node3D = null
	var best_score := INF
	for n: Node3D in get_tree().get_nodes_in_group("lasso"):
		if n == tied:
			continue
		var kind: String = n.lasso_kind()
		if kind == "":
			continue
		var d: Vector3 = n.lasso_point(hand()) - hand()
		var far := d.length()
		if far > Tuning.ROPE_RANGE or far < 1.2 or (kind == "hook" and d.y < 1.5):
			continue
		if kind == "enemy" and far < 2.6: # ganz nah schlägt der Schneebesen
			continue
		var side := maxf(Vector3(d.x, 0, d.z).normalized().dot(flat), Vector3(d.x, 0, d.z).normalized().dot(fly))
		if side < 0.25 and Vector2(d.x, d.z).length() > 1.5:
			continue
		var score := far * 0.5 + (1.0 - side) * 14.0 + (0.0 if kind == "hook" else 1.0)
		if score < best_score:
			best_score = score
			best = n
	return best


func whirl() -> bool:
	if state == State.FLAIL or state == State.REEL:
		_throw()
		return true
	if target == null or not is_instance_valid(target) or _wait > 0.0:
		return false
	_shoot(target)
	return true


func _shoot(n: Node3D) -> void:
	_wait = 0.12
	tied = n
	_anchor = n.lasso_point(hand())
	_held = 0.0
	_hold_mode = false
	Sfx.play("thread", 1.0, -7.0)
	Juice.rumble(0.3, 0.1, 0.1)
	match String(n.lasso_kind()):
		"hook":
			state = State.SWING
			_swing_time = 0.0
			_rope = maxf(hand().distance_to(_anchor), Tuning.ROPE_MIN)
			p.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
			p.stomp = Player.Stomp.NONE
			p.hovering = false
			p.surfing = false
			p._leave_ground()
			if p.velocity.length() < 7.0: # kleiner Anschub, damit es gleich losgeht
				var way := _anchor - p.global_position
				way.y = 0
				p.velocity += way.normalized() * 5.0
			flung = true
			n.grabbed()
		"wall":
			_wall = n as LassoThings.Wall
			state = State.ZIP
			p.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
			p.stomp = Player.Stomp.NONE
			p._leave_ground()
		"lever":
			n.pulled()
			_flash = 0.3
			tied = null
		"enemy":
			var e := n as Enemy
			if e.snared():
				state = State.REEL
				e.held = true
				Brawl.done(e)
				var d := e.global_position - p.global_position
				_angle = atan2(d.z, d.x)
			else:
				e.yanked(p.global_position)
				_flash = 0.3
				tied = null


# --- Schwingen ---

func _swing(delta: float) -> void:
	_swing_time += delta
	if not is_instance_valid(tied):
		_let_go()
		return
	_anchor = tied.lasso_point(hand())
	var v := p.velocity
	v.y -= Tuning.ROPE_GRAVITY * delta
	var out := (hand() - _anchor).normalized()
	v += p.wish.slide(out) * Tuning.ROPE_PUMP * delta
	_rope = move_toward(_rope, clampf(_rope, Tuning.ROPE_MIN, Tuning.ROPE_MAX), Tuning.ROPE_REEL * 2.5 * delta)
	p.velocity = v
	p.move_and_slide()
	v = p.velocity
	out = hand() - _anchor
	if out.length() > _rope:
		out = out.normalized()
		p.global_position = _anchor + out * _rope - Vector3.UP * 1.3
		v -= out * maxf(v.dot(out), 0.0)
	var under := Walkable.below(p.global_position + Vector3.UP * 0.8, 0.3)
	if under and p.global_position.y < under.height(p.global_position):
		p.global_position.y = under.height(p.global_position)
		v.y = maxf(v.y, 0.0)
		_rope = maxf(_rope - 4.0 * delta, Tuning.ROPE_MIN)
	p.velocity = v
	if _wave >= 0.0:
		_wave += Tuning.ROPE_WAVE_SPEED * delta
		if _wave >= _rope * 2.0:
			_wave = -1.0
			gold = Tuning.ROPE_GOLD_TIME
			Sfx.play("catch", 1.2, -8.0)
			Juice.rumble(0.5, 0.0, 0.15)
	elif p._pressed("stomp"):
		_wave = 0.0
		v = v.limit_length(maxf(v.length() - 0.5, 0.0))
		tied.grabbed()
		Sfx.play("twang", 1.0, -6.0)
	p.can_wave_jump = gold > 0.0
	# Loslassen: Sprungtaste, oder die gehaltene Schneebesen-Taste freigeben
	_held += delta if Input.is_action_pressed("whirl") else 0.0
	if _held > 0.3:
		_hold_mode = true
	if p._pressed("jump") or (_hold_mode and not Input.is_action_pressed("whirl")):
		_release()
	elif p._pressed("whirl") and _swing_time > 0.15:
		var next := _find()
		if next and String(next.lasso_kind()) in ["hook", "wall"]:
			_shoot(next)
	p._sense_ground(delta)
	p.teetering = false
	_tilt(-out if out.length() > 0.1 else Vector3.UP, delta)
	p.check_sea()


func _release() -> void:
	var v := p.velocity
	if gold > 0.0:
		v = v * Tuning.ROPE_GOLD + Vector3.UP * Tuning.ROPE_GOLD_LIFT
		Kit.ring(p.get_parent(), hand(), Color(1, 0.9, 0.5), 4.0)
		Kit.burst(p.get_parent(), hand(), Color(1, 0.85, 0.3), 34, 10.0)
		Sfx.play("super", 1.0, -5.0)
		Juice.freeze(0.06)
		p.wave_jumped.emit(0.0)
	else:
		v = v * Tuning.ROPE_RELEASE + Vector3.UP * (Tuning.ROPE_LIFT if v.y > -2.0 else 1.0)
		Sfx.play("jump", 1.1)
	_let_go()
	_fling(v)
	p.visual.jumped(true)


func _fling(v: Vector3) -> void:
	p.velocity = v
	p._can_cut = false
	p._buffer = 0.0
	p._hover = Tuning.HOVER_TIME
	p._air_speed = clampf(Vector2(v.x, v.z).length(), Tuning.RUN_SPEED, 24.0)
	_loose = 0.4
	flung = true


func stomped(_power: float) -> void:
	pass


# --- Wand ---

func _zip(delta: float) -> void:
	var goal := _anchor + _wall.normal() * 0.6 - Vector3.UP * 0.9
	var d := goal - p.global_position
	p.velocity = d.normalized() * Tuning.ROPE_ZIP
	if d.length() < Tuning.ROPE_ZIP * delta * 1.5:
		p.global_position = goal
		p.velocity = Vector3.ZERO
		state = State.CLIMB
		_climb_left = Tuning.WALL_TIME
		Sfx.play("splat", 1.3, -8.0)
		return
	p.global_position += p.velocity * delta
	p._sense_ground(delta)
	p.teetering = false


func _climb(delta: float) -> void:
	_climb_left -= delta
	var n := _wall.normal()
	var side := Vector3.UP.cross(n)
	facing = atan2(-n.x, -n.z)
	var into := clampf(p.wish.dot(-n), -1.0, 1.0)
	var fade := clampf(_climb_left / Tuning.WALL_TIME * 1.6, 0.0, 1.0)
	var v := side * p.wish.dot(side) * 6.0
	if _climb_left > 0.0:
		v += Vector3.UP * (Tuning.WALL_RUN * fade if into > 0.2 else -1.0)
	else:
		v += Vector3.DOWN * 3.5
	p.velocity = v
	p.global_position += v * delta
	p.visual._phase += v.length() * delta * 2.3
	if p._pressed("jump"):
		_let_go()
		_fling(n * Tuning.WALL_JUMP.x + Vector3.UP * Tuning.WALL_JUMP.y + side * p.wish.dot(side) * 4.0)
		Sfx.play("jump", 1.1)
		p.visual.jumped(true)
		return
	if p._pressed("whirl"):
		var next := _find()
		if next and next != _wall:
			_shoot(next)
			facing = INF
			return
	var over := p.global_position.y + 0.5 - _wall.top()
	if over > 0.0: # oben angekommen: über die Kante
		_let_go()
		_fling(-n * 5.0 + Vector3.UP * 9.0)
		flung = false
		Sfx.play("jump", 1.2)
	elif _climb_left < -1.2 or absf(_wall.across(p.global_position)) > _wall.size.x / 2 or p.global_position.y < _wall.global_position.y - _wall.size.y / 2 - 1.5:
		_let_go()
	p._sense_ground(delta)
	p.teetering = false
	p.check_sea()


# --- Gegner wirbeln ---

func _flail(delta: float) -> void:
	if not is_instance_valid(tied) or tied.is_queued_for_deletion():
		state = State.FREE
		tied = null
		return
	var e := tied as Enemy
	_angle += Tuning.FLAIL_SPEED / Tuning.FLAIL_RADIUS * delta
	var goal := p.global_position + Vector3(cos(_angle) * Tuning.FLAIL_RADIUS, 0.9, sin(_angle) * Tuning.FLAIL_RADIUS)
	if state == State.REEL:
		e.global_position = e.global_position.move_toward(goal, 32.0 * delta)
		if e.global_position.distance_to(goal) < 0.6:
			state = State.FLAIL
			Sfx.play("whirl", 0.8, -12.0)
	else:
		e.global_position = goal
	_anchor = e.global_position + Vector3.UP * 0.4
	e.body.rotation.y += delta * 9.0
	p.invincible = maxf(p.invincible, 0.0)
	for other: Node3D in get_tree().get_nodes_in_group("enemy"):
		var o := other as Enemy
		if o and o != e and not o.held and not o.tossed and o.global_position.distance_to(e.global_position) < 1.7:
			o.bowled((o.global_position - p.global_position).normalized(), 14.0)
			Juice.freeze(0.05)
			Sfx.play("bonk", 1.4, -6.0)
	for b: Node3D in get_tree().get_nodes_in_group("hittable"):
		if b is CreamBlob and b.global_position.distance_to(e.global_position) < 1.6:
			b.whirled(p.global_position)


func _throw() -> void:
	var e := tied as Enemy
	state = State.FREE
	tied = null
	if not is_instance_valid(e):
		return
	var way := Vector3(sin(p.visual._yaw), 0, cos(p.visual._yaw))
	if p.wish.length() > 0.3:
		way = p.wish.normalized()
	var best := 0.35
	for other: Node3D in get_tree().get_nodes_in_group("enemy"):
		var o := other as Enemy
		if o == null or o == e or o.tossed:
			continue
		var d := o.global_position - p.global_position
		d.y = 0
		if d.length() < 20.0 and d.normalized().dot(way) - d.length() * 0.01 > best:
			best = d.normalized().dot(way) - d.length() * 0.01
			way = d.normalized()
	e.held = false
	e.global_position = p.global_position + way * 1.8 + Vector3.UP * 0.9
	e.toss(4.5, way, Tuning.THROW_SPEED)
	_wait = 0.25
	Sfx.play("whirl", 1.2, -6.0)
	Juice.rumble(0.4, 0.4, 0.15)


# --- Bild ---

func _tilt(toward: Vector3, delta: float) -> void:
	var want := Basis.IDENTITY
	if toward.y > 0.05:
		want = Basis(Quaternion(Vector3.UP, Vector3.UP.slerp(toward.normalized(), 0.8)))
	p.visual.basis = p.visual.basis.orthonormalized().slerp(want, 1.0 - exp(-10.0 * delta))


func _process(delta: float) -> void:
	_flash -= delta
	var show := state != State.FREE and state != State.CLIMB
	if not show and p.visual.basis != Basis.IDENTITY:
		p.visual.basis = p.visual.basis.orthonormalized().slerp(Basis.IDENTITY, 1.0 - exp(-10.0 * delta))
	_thread.visible = (show or _flash > 0.0) and not p.dead
	if _thread.visible:
		var from := p.visual.hand.global_transform * Vector3(-0.075, -0.33, 0.5)
		from = p.get_global_transform_interpolated().origin + (from - p.global_position)
		var to := _anchor
		if state in [State.REEL, State.FLAIL] and is_instance_valid(tied):
			to = tied.get_global_transform_interpolated().origin + Vector3.UP * 0.5
		var d := to - from
		if d.length() > 0.2:
			var b := Basis.looking_at(-d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT)
			_thread.global_transform = Transform3D(Basis(b.x, b.y, b.z * d.length()), from)
			_mat.set_shader_parameter("meters", d.length())
			var w := -1.0
			if _wave >= 0.0:
				w = (_wave if _wave < _rope else _rope * 2.0 - _wave) / _rope
			_mat.set_shader_parameter("wave", w)
			_mat.set_shader_parameter("gold", 1.0 if gold > 0.0 else 0.0)
	var aim: Node3D = target if state == State.FREE and is_instance_valid(target) else null
	_mark.visible = aim != null and not p.frozen
	var cam := get_viewport().get_camera_3d()
	if aim and cam:
		_mark.global_position = aim.lasso_point(hand())
		_mark.global_basis = cam.global_basis * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * (0.75 + sin(Time.get_ticks_msec() * 0.01) * 0.08))


func pose() -> Dictionary:
	match state:
		State.SWING, State.ZIP:
			return {"arm_l": Vector2(0.3, 0.7), "arm_r": Vector2(0, 2.95), "mood": PlayerVisual.Mood.STAR if gold > 0.0 else PlayerVisual.Mood.HAPPY}
		State.CLIMB:
			var s := sin(Waves.time * 20.0) * 0.6
			return {"arm_l": Vector2(-1.8 + s, 0.4), "arm_r": Vector2(-1.8 - s, 0.4), "mood": PlayerVisual.Mood.FOCUS}
		State.REEL, State.FLAIL:
			return {"arm_r": Vector2(0, 2.4), "mood": PlayerVisual.Mood.FOCUS}
	return {}


func camera(cam: FollowCamera, delta: float) -> bool:
	if state in [State.FREE, State.REEL, State.FLAIL] and (not flung or p.grounded):
		return false
	var at := p.get_global_transform_interpolated().origin
	if p.velocity.length() > 5.0 and state != State.CLIMB:
		cam.follow_behind(p.velocity, 0.7, delta, -0.22)
	elif state == State.CLIMB:
		cam.follow_behind(-_wall.normal(), 2.0, delta, -0.1)
	cam.orbit(at + Vector3.UP * 1.3 + p.velocity * 0.12, 11.0, delta, {"wide": 66.0 + p.velocity.length() * 0.5, "quick": 9.0})
	return true
