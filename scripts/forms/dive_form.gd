class_name DiveForm
extends Form
## Taucherglocke: freies Schwimmen in alle Richtungen. Vorwärts heißt: dorthin, wohin die
## Kamera schaut. Stampfen sendet eine Druckwelle; wer gleich danach den Schub zündet,
## reitet auf ihr. Über Wasser läuft Klecks ganz normal.

var swimming := false
var bubble: DiveThings.Bubble ## trägt Klecks gerade nach oben

var _dash := 0.0
var _wait := 0.0
var _pulse_wait := 0.0
var _since := 9.0 ## Sekunden seit der letzten Druckwelle
var _ride := 0.0
var _out := 0.0
var _dash_dir := Vector3.FORWARD
var _nose := Vector3.FORWARD
var _bell: MeshInstance3D
var _trail: CPUParticles3D
var held := false ## ein Ritt oder eine Szene führt Klecks
var _zone: ViewZone
var _kept := Vector3.ZERO ## Richtung von vor dem Kamerawechsel, gilt bis man loslässt
var _kept_input := Vector2.ZERO


func enter() -> void:
	title = "Taucherglocke"
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bubble.gdshader")
	m.set_shader_parameter("tone", Color(0.6, 0.95, 1.0))
	_bell = Kit.part(self, Kit.sphere(1.0), m, Vector3(0, 0.95, 0), Vector3(0.95, 1.0, 0.95))
	_bell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim := PackedVector3Array()
	for k in 28:
		rim.append(Vector3(cos(TAU * k / 28.0), 0, sin(TAU * k / 28.0)) * 0.62)
	Kit.candy(self, Kit.tube(rim, 0.09, 10, true), Color(1, 0.75, 0.15), Vector3(0, 0.2, 0), {"rough": 0.2})
	Kit.candy(self, Kit.sphere(0.16), Color(1, 0.75, 0.15), Vector3(0, 1.98, 0), {"rough": 0.2})
	_trail = Kit.particles(Color(1, 1, 1), 26, 1.0, 0.09)
	_trail.gravity = Vector3(0, 2.5, 0)
	_trail.lifetime = 0.9
	_trail.position.y = 0.4
	_trail.emitting = false
	add_child(_trail)


func reset() -> void:
	swimming = false
	bubble = null
	_dash = 0.0
	_ride = 0.0
	_kept_input = Vector2.ZERO
	p.visual.basis = Basis.IDENTITY


func drive(delta: float) -> bool:
	if held:
		_trail.emitting = true
		return true
	_wait -= delta
	_pulse_wait -= delta
	_since += delta
	_out -= delta
	var pool := Water.here(p.global_position, 0.6 if not swimming else 0.0)
	if pool == null or _out > 0.0:
		if swimming:
			_leave_water()
		_trail.emitting = false
		return false
	if not swimming:
		_splash(pool)
	_swim(pool, delta)
	return true


func _splash(pool: Water) -> void:
	swimming = true
	facing = PI
	p.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	p.stomp = Player.Stomp.NONE
	p.surfing = false
	p.hovering = false
	p.velocity *= 0.45
	Kit.burst(p.get_parent(), Vector3(p.global_position.x, pool.global_position.y, p.global_position.z), Color(1, 0.95, 0.6), 40, 9.0, 0.12)
	Sfx.play("splash", 1.3, -6.0)
	Waves.add(Vector3(p.global_position.x, pool.global_position.y, p.global_position.z), 0.6, false)


func _leave_water() -> void:
	swimming = false
	facing = INF
	bubble = null
	p.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	p.visual.basis = Basis.IDENTITY


func _swim(pool: Water, delta: float) -> void:
	var cam := get_viewport().get_camera_3d() as FollowCamera
	var pitch := cam.pitch if cam else 0.0
	var input := Vector2.ZERO if p.frozen else Input.get_vector("left", "right", "forward", "back")
	var look := Basis(Vector3.UP, p.camera_yaw) * Basis(Vector3.RIGHT, clampf(pitch + 0.28, -1.1, 1.1))
	var wish := look * Vector3(input.x, 0, input.y)
	var zone := ViewZone.at(p.global_position)
	if zone != _zone:
		_zone = zone
		_kept_input = input
		_kept = zone.flatten(p.wish) if zone else p.wish
	if zone:
		wish = zone.steer(input, p.global_position)
	if _kept_input.length() > 0.3 and input.length() > 0.3 and input.normalized().dot(_kept_input.normalized()) > 0.85 and _kept.length() > 0.3:
		wish = _kept
	else:
		_kept_input = Vector2.ZERO
	p.wish = wish
	if Input.is_action_pressed("jump") and not p.frozen and not (zone and zone.kind != ViewZone.Kind.SIDE):
		wish.y += Tuning.DIVE_RISE / Tuning.DIVE_SPEED
	var v := p.velocity
	p.grounded = false
	p.surface = null
	if p._pressed("stomp") and _pulse_wait <= 0.0:
		_pulse()
	if p._pressed("whirl") and _wait <= 0.0:
		_start_dash(wish)
	p.can_wave_jump = _since > Tuning.PULSE_RIDE_FROM and _since < Tuning.PULSE_RIDE_TO and _wait <= 0.0
	p.whirl_left = maxf(_dash, 0.0)
	if _dash > 0.0:
		_dash -= delta
		v = _dash_dir * Tuning.DIVE_DASH
	elif _ride > 0.0:
		_ride -= delta
		if wish.length() > 0.2:
			_dash_dir = _dash_dir.slerp(wish.normalized(), minf(3.0 * delta, 1.0)) if _dash_dir.dot(wish.normalized()) > -0.9 else _dash_dir
		v = _dash_dir * lerpf(Tuning.DIVE_DASH, Tuning.PULSE_RIDE_SPEED, clampf(_ride / 0.5, 0.0, 1.0))
	elif bubble:
		v = bubble.carry(p, wish, delta)
	else:
		v = v.move_toward(wish.limit_length(1.0) * Tuning.DIVE_SPEED * p.rush.speed(), Tuning.DIVE_ACCEL * delta)
		if wish.length() < 0.1:
			v.y = lerpf(v.y, sin(Waves.time * 1.6) * 0.35, 1.0 - exp(-2.0 * delta))
	p.surfing = _ride > 0.0
	for c: DiveThings.Current in get_tree().get_nodes_in_group("current"):
		v += c.push(p.global_position + Vector3.UP * 0.8, v) * delta
	if zone:
		v = zone.flatten(v)
	p.velocity = v
	p.move_and_slide()
	if zone:
		p.global_position = p.global_position.lerp(zone.hold(p.global_position), 1.0 - exp(-7.0 * delta))
	for w in Walkable.all: # weicher Grund
		if w.edge_distance(p.global_position) > 0.0:
			var h := w.height(p.global_position)
			if p.global_position.y < h and p.global_position.y > h - 2.0:
				p.global_position.y = h
				p.velocity.y = maxf(p.velocity.y, 0.0)
	var top := pool.global_position.y - 1.15
	if p.global_position.y > top: # an der Oberfläche treiben oder hinausspringen
		if p._pressed("jump") or (v.y > 9.0 and wish.y > 0.0) or _ride > 0.0 and v.y > 5.0:
			_leap()
			return
		p.global_position.y = lerpf(p.global_position.y, top, 1.0 - exp(-10.0 * delta))
		p.velocity.y = minf(p.velocity.y, 0.0)
	_lean(v, delta)
	_trail.emitting = v.length() > 2.0
	p.over_ground = false


func _leap() -> void:
	var v := p.velocity
	var power := Tuning.DIVE_RIDE_LEAP if _ride > 0.0 else Tuning.DIVE_LEAP
	_leave_water()
	_out = 0.35
	p.global_position.y += 0.3
	p.velocity = Vector3(v.x, power, v.z)
	p._can_cut = true
	p._hover = Tuning.HOVER_TIME
	p.visual.jumped(true)
	Kit.burst(p.get_parent(), p.global_position, Color(1, 0.95, 0.6), 34, 9.0, 0.11)
	Sfx.play("splash", 1.6, -9.0)


func _pulse() -> void:
	_pulse_wait = Tuning.PULSE_WAIT
	_since = 0.0
	var wave := Pulse.send(p.get_parent(), p.global_position + Vector3.UP * 0.9, Tuning.PULSE_SPEED, Tuning.PULSE_RANGE * (1.6 if p.rush.active() else 1.0), Color(0.75, 1.0, 1.0) if not p.rush.active() else Color(1, 0.8, 0.3))
	wave._hit[p] = true
	p.visual.landed(1.0)
	Sfx.play("pulse", 1.0, -3.0)
	Juice.add_shake(0.22)
	Juice.rumble(0.3, 0.7, 0.2)


func _start_dash(wish: Vector3) -> void:
	_dash_dir = wish.normalized() if wish.length() > 0.2 else _nose
	_wait = Tuning.DIVE_DASH_WAIT
	bubble = null
	if p.can_wave_jump: # im richtigen Moment: auf der Druckwelle reiten
		_ride = 1.1
		Sfx.play("super", 1.1, -6.0)
		Kit.ring(p.get_parent(), p.global_position + Vector3.UP * 0.7, Color(1, 0.9, 0.5), 3.0)
		Juice.freeze(0.05)
		p.wave_jumped.emit(0.0)
	else:
		_dash = Tuning.DIVE_DASH_TIME
		Sfx.play("whirl", 0.7, -10.0)
	Kit.burst(p.get_parent(), p.global_position + Vector3.UP * 0.7, Color.WHITE, 16, 4.0, 0.1)


## Klecks legt sich in Schwimmrichtung.
func _lean(v: Vector3, delta: float) -> void:
	if v.length() > 1.0:
		_nose = _nose.slerp(v.normalized(), 1.0 - exp(-8.0 * delta)).normalized() if _nose.dot(v.normalized()) > -0.95 else v.normalized()
	var flat := Vector3(_nose.x, 0, _nose.z)
	if flat.length() < 0.05:
		return
	var ahead := Basis.looking_at(flat.normalized(), Vector3.UP)
	var tilt := clampf(v.length() / Tuning.DIVE_SPEED, 0.0, 1.0) * 0.75 + (-asin(clampf(_nose.y, -1, 1)) * 0.7)
	p.visual.basis = p.visual.basis.orthonormalized().slerp(ahead * Basis(Vector3.RIGHT, -tilt), 1.0 - exp(-9.0 * delta))
	basis = p.visual.basis


func shields(_from: Vector3) -> bool:
	_dash = 0.0
	_ride = 0.0
	return false


func pose() -> Dictionary:
	if not swimming:
		return {}
	if _dash > 0.0 or _ride > 0.0:
		return {"arm_l": Vector2(0, 0.1), "arm_r": Vector2(0, 0.1), "mood": PlayerVisual.Mood.STAR, "lean": 0.0}
	var t := Waves.time * (5.0 if p.velocity.length() > 2.0 else 2.0)
	var s := sin(t)
	return {"arm_l": Vector2(-0.8 + s * 0.6, 1.0 + s * 0.6), "arm_r": Vector2(-0.8 + s * 0.6, 1.0 + s * 0.6), "foot": sin(t * 2.0) * 0.2, "lean": 0.0, "mood": PlayerVisual.Mood.CALM}


func camera(cam: FollowCamera, delta: float) -> bool:
	if not swimming:
		cam.pitch_range = Vector2(-1.25, 0.15)
		return false
	cam.pitch_range = Vector2(-1.2, 0.95)
	var at := p.get_global_transform_interpolated().origin + Vector3.UP * 0.9
	if p.velocity.length() > 3.0:
		cam.follow_behind(p.velocity, 0.9, delta)
	cam.orbit(at + p.velocity * 0.1, 8.0, delta, {"wide": 64.0 + (14.0 if _ride > 0.0 or _dash > 0.0 else 0.0), "quick": 8.0})
	var pool := Water.here(p.global_position)
	if pool and pool.depth(p.global_position) > 2.2 and cam.global_position.y > pool.global_position.y - 0.9: # sonst sieht man nur die Oberfläche
		cam.global_position.y = pool.global_position.y - 0.9
		cam.look_at(cam._focus)
	return true
