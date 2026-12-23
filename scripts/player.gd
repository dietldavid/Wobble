class_name Player
extends CharacterBody3D
## Klecks, der Konditor-Roboter. Ursprung = Füße.

signal coins_changed(value: int)
signal hearts_changed(value: int)
signal wave_jumped

const RUN := 8.5
const ACCEL := 60.0
const AIR_ACCEL := 32.0
const GRAVITY := 25.0
const JUMP := 9.5
const HOVER_TIME := 1.1
const COYOTE := 0.12
const BUFFER := 0.13
const WAVE_THRESHOLD := 0.4
const KILL_Y := -5.5

var camera_yaw := 0.0
var coins := 0
var hearts := 3
var island: JellyIsland # Insel, auf der wir gerade stehen
var grounded := false

var _coyote := 0.0
var _buffer := 0.0
var _hover := 0.0
var _stomp := 0 # 0 = nein, 1 = Ausholen, 2 = Sturz
var _stomp_top := 0.0
var _invincible := 0.0
var _can_cut := false
var _safe := Vector3.ZERO
var _squash := Vector2.ZERO # x = Wert, y = Geschwindigkeit (Feder)
var _dent := 0.0
var _run_phase := 0.0
var _happy := 0.0

var _model: Node3D
var _arms: Array[Node3D] = []
var _feet: Array[MeshInstance3D] = []
var _visor: ShaderMaterial
var _jets: CPUParticles3D


func _ready() -> void:
	add_to_group("player")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.5
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 0.75
	add_child(col)
	_build_model()
	_safe = global_position


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("left", "right", "forward", "back")
	var wish := Vector3(input.x, 0, input.y).rotated(Vector3.UP, camera_yaw)
	_buffer = BUFFER if Input.is_action_just_pressed("jump") else _buffer - delta
	_coyote = COYOTE if grounded else _coyote - delta
	_invincible -= delta

	var flat := Vector3(velocity.x, 0, velocity.z)
	if _stomp == 2:
		wish *= 0.25
	flat = flat.move_toward(wish * RUN, (ACCEL if grounded else AIR_ACCEL) * delta)
	if grounded and island:
		flat -= island.slope(global_position).limit_length(1.5) * 14.0 * delta # Wellen schieben mit
	velocity.x = flat.x
	velocity.z = flat.z

	var hovering := false
	if _stomp == 2:
		velocity.y = -30.0
	elif not grounded:
		var g := GRAVITY
		if velocity.y > 0.0 and _can_cut and not Input.is_action_pressed("jump"):
			g *= 2.2
		elif velocity.y < 0.0:
			g *= 1.25
		velocity.y -= g * delta
		if _stomp == 0 and velocity.y < 0.5 and Input.is_action_pressed("jump") and _hover > 0.0:
			_hover -= delta
			velocity.y = move_toward(velocity.y, 0.6, 90.0 * delta)
			hovering = true
	_jets.emitting = hovering

	if Input.is_action_just_pressed("stomp") and _stomp == 0:
		_stomp = 1
		_can_cut = false
		velocity.y = 7.5 if grounded else 4.0
		_leave_ground()
	elif _stomp == 1 and velocity.y < 1.0:
		_stomp = 2
		_stomp_top = global_position.y
	elif _buffer > 0.0 and _coyote > 0.0 and _stomp == 0:
		_jump()

	var before := global_position.y
	var was_grounded := grounded
	var fall_speed := -velocity.y
	move_and_slide()
	_resolve_ground(before, was_grounded, fall_speed)

	if global_position.y < KILL_Y:
		_fell()
	_animate(delta, flat, hovering)


func _jump() -> void:
	var lift := island.lift(global_position) if island else 0.0
	_buffer = 0.0
	velocity.y = JUMP
	_can_cut = true
	if lift > WAVE_THRESHOLD:
		velocity.y += minf(lift, 1.6) * 7.0
		_can_cut = false
		_happy = 1.2
		Kit.burst(get_parent(), global_position, Color(1, 0.85, 0.3), 26, 9.0)
		Sfx.play("super", 1.0, -6.0)
		wave_jumped.emit()
	else:
		Sfx.play("jump")
	_squash = Vector2(-0.25, 0)
	_leave_ground()


func _leave_ground() -> void:
	grounded = false
	island = null
	_coyote = 0.0


func _resolve_ground(before: float, was_grounded: bool, fall_speed: float) -> void:
	var on: JellyIsland = null
	if velocity.y <= 0.01:
		for j: JellyIsland in get_tree().get_nodes_in_group("jelly"):
			if not j.contains(global_position):
				continue
			var h := j.height(global_position)
			var sticking := was_grounded and island == j
			if sticking or (global_position.y <= h and before > h - 1.5):
				global_position.y = h
				on = j
	var solid := is_on_floor()
	grounded = on != null or solid
	island = on
	if grounded:
		velocity.y = 0.0
		_hover = HOVER_TIME
		if not was_grounded:
			_land(fall_speed)
		if on or solid:
			_safe = global_position
	else:
		_push_out_of_jelly()


func _land(fall_speed: float) -> void:
	var hit := clampf(fall_speed / 30.0, 0.0, 1.0)
	_squash.y += 3.0 + hit * 6.0
	if _stomp == 2:
		_stomp = 0
		var amp := clampf(1.15 + (_stomp_top - global_position.y) * 0.1, 1.15, 2.0)
		if island:
			island.add_wave(global_position, amp, true)
		Kit.burst(get_parent(), global_position, Color(1, 0.5, 0.65), 30, 8.0)
		Sfx.play("stomp", 1.0, -2.0)
		get_tree().call_group("camera", "shake", 0.35)
		get_tree().call_group("enemy", "stomped_at", global_position)
		Input.start_joy_vibration(0, 0.4, 0.9, 0.2)
	else:
		_stomp = 0
		if island and hit > 0.25:
			island.add_wave(global_position, hit * 0.3, false)
		Sfx.play("land", 1.0, -14.0)


## Wer seitlich gegen eine Insel springt, wird an den Rand geschoben.
func _push_out_of_jelly() -> void:
	for j: JellyIsland in get_tree().get_nodes_in_group("jelly"):
		var d := global_position - j.global_position
		if d.y < -1.0:
			var r := Vector2(d.x, d.z)
			if r.length() < j.radius + 0.5:
				r = r.normalized() * (j.radius + 0.5)
				global_position.x = j.global_position.x + r.x
				global_position.z = j.global_position.z + r.y


func bounce(strength: float) -> void:
	_stomp = 0
	velocity.y = strength
	_leave_ground()


func collect() -> void:
	coins += 1
	_happy = 0.5
	coins_changed.emit(coins)


func hurt(from: Vector3) -> void:
	if _invincible > 0.0 or _stomp == 2:
		return
	_invincible = 1.5
	var away := global_position - from
	away.y = 0
	velocity = away.normalized() * 11.0
	bounce(7.0)
	Sfx.play("hurt")
	_lose_heart()


func _fell() -> void:
	Kit.burst(get_parent(), global_position, Color(0.3, 0.13, 0.06), 40, 11.0, 0.18)
	Sfx.play("hurt", 0.8)
	var home := _safe
	for j: JellyIsland in get_tree().get_nodes_in_group("jelly"):
		if Vector2(home.x - j.global_position.x, home.z - j.global_position.z).length() < j.radius:
			home = home.lerp(j.global_position, 0.3) # weg vom Rand
	home.y = _safe.y + 4.0
	global_position = home
	velocity = Vector3.ZERO
	_stomp = 0
	_invincible = 1.5
	_leave_ground()
	_lose_heart()


func _lose_heart() -> void:
	hearts -= 1
	if hearts <= 0:
		hearts = 3
		global_position = Vector3(0, 5, 6)
		velocity = Vector3.ZERO
	hearts_changed.emit(hearts)


func _build_model() -> void:
	_model = Node3D.new()
	add_child(_model)
	var cream := Kit.mat(Color(0.97, 0.94, 0.88), 0.2, 1.0)
	var mint := Kit.mat(Color(0.2, 0.78, 0.68), 0.25, 1.0)
	var berry := Kit.mat(Color(0.93, 0.2, 0.42), 0.25, 1.0)
	var steel := Kit.mat(Color(0.8, 0.82, 0.86), 0.2, 0.0, 1.0)
	# Körper mit Schürze und Kirschknopf
	Kit.part(_model, Kit.sphere(0.36), cream, Vector3(0, 0.55, 0), Vector3(1, 1.05, 0.95))
	Kit.part(_model, Kit.sphere(0.36), mint, Vector3(0, 0.5, 0.045), Vector3(0.88, 0.85, 0.92))
	Kit.part(_model, Kit.sphere(0.07), berry, Vector3(0, 0.62, 0.36))
	# Kopf mit Visier
	Kit.part(_model, Kit.sphere(0.46), cream, Vector3(0, 1.15, 0), Vector3(1.08, 0.88, 0.98))
	_visor = ShaderMaterial.new()
	_visor.shader = preload("res://shaders/visor.gdshader")
	var visor := Kit.part(_model, Kit.sphere(0.42), _visor, Vector3(0, 1.14, 0.1), Vector3(0.98, 0.76, 0.95))
	visor.rotation.y = PI # Kugel-UV u = 0.5 nach vorne (+Z)
	for x: float in [-1.0, 1.0]:
		var ear := Kit.part(_model, Kit.cyl(0.13, 0.13, 0.1), berry, Vector3(x * 0.5, 1.15, 0))
		ear.rotation.z = PI / 2
	# Kochmütze
	Kit.part(_model, Kit.cyl(0.27, 0.25, 0.2), berry, Vector3(0, 1.57, -0.03))
	for i in 5:
		var a := TAU * i / 5.0
		Kit.part(_model, Kit.sphere(0.19), cream, Vector3(cos(a) * 0.17, 1.76, sin(a) * 0.17 - 0.03))
	Kit.part(_model, Kit.sphere(0.2), cream, Vector3(0, 1.85, -0.03))
	# Arme (rechts mit Schneebesen) und Füße
	for x: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(x * 0.38, 0.75, 0)
		_model.add_child(arm)
		Kit.part(arm, Kit.capsule(0.075, 0.34), cream, Vector3(x * 0.05, -0.13, 0))
		Kit.part(arm, Kit.sphere(0.12), mint, Vector3(x * 0.07, -0.32, 0))
		if x < 0:
			Kit.part(arm, Kit.cyl(0.025, 0.025, 0.25), steel, Vector3(x * 0.07, -0.32, 0.2)).rotation.x = PI / 2
			for r in 3:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.1
				ring.outer_radius = 0.12
				var wire := Kit.part(arm, ring, steel, Vector3(x * 0.07, -0.32, 0.45), Vector3(0.9, 1, 1.4))
				wire.rotation.z = PI * r / 3.0
		_arms.append(arm)
		_feet.append(Kit.part(_model, Kit.sphere(0.17), berry, Vector3(x * 0.18, 0.12, 0.03), Vector3(1, 0.75, 1.35)))
	_jets = Kit.particles(Color(0.75, 1.0, 0.95), 40, 6.0, 0.09)
	_jets.direction = Vector3.DOWN
	_jets.spread = 14.0
	_jets.gravity = Vector3.ZERO
	_jets.lifetime = 0.35
	_jets.position.y = 0.1
	_jets.emitting = false
	add_child(_jets)


func _animate(delta: float, flat: Vector3, hovering: bool) -> void:
	# Feder für Squash & Stretch
	_squash.y += (-_squash.x * 260.0 - _squash.y * 14.0) * delta
	_squash.x += _squash.y * delta
	var s := clampf(_squash.x, -0.35, 0.45)
	if not grounded:
		s = clampf(s - absf(velocity.y) * 0.008, -0.35, 0.45)
	_model.scale = Vector3(1.0 + s * 0.6, 1.0 - s, 1.0 + s * 0.6)

	var speed := flat.length()
	if speed > 0.5:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(flat.x, flat.z), 1.0 - exp(-14.0 * delta))
	_model.rotation.x = TAU * clampf(1.0 - (velocity.y - 1.0) / 6.5, 0, 1) if _stomp == 1 else lerpf(_model.rotation.x, speed * 0.02, 0.1)

	_run_phase += speed * delta * 2.1
	var swing := sin(_run_phase) * clampf(speed / RUN, 0, 1) if grounded else 0.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_feet[i].position.z = 0.03 + swing * side * 0.28
		_feet[i].position.y = 0.12 + maxf(0.0, cos(_run_phase) * side) * 0.16 * clampf(speed / RUN, 0, 1) * float(grounded)
		var spread := 0.15 if grounded else (1.5 + sin(_run_phase + Time.get_ticks_msec() * 0.03) * 0.2 if hovering else 1.0)
		_arms[i].rotation.x = -swing * side * 0.9
		_arms[i].rotation.z = lerpf(_arms[i].rotation.z, side * spread, 1.0 - exp(-16.0 * delta))

	_happy = maxf(_happy - delta, 0.0)
	_visor.set_shader_parameter("happy", 1.0 if _happy > 0.0 else 0.0)
	_model.visible = _invincible <= 0.0 or fmod(_invincible, 0.16) < 0.1

	# Delle im Gelee unter den Füßen
	_dent = lerpf(_dent, 0.16 if island else 0.0, 1.0 - exp(-12.0 * delta))
	_model.position.y = -_dent * 0.8 if island else 0.0
	if island:
		island.set_dent(global_position, _dent)
	else:
		get_tree().call_group("jelly", "set_dent", global_position, 0.0)
