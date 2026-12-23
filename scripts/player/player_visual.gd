class_name PlayerVisual
extends Node3D
## Aussehen und Animation von Klecks. Liest nur den Zustand des Players.

enum Mood { CALM, HAPPY, STAR, SHOCK, FOCUS, DIZZY }

const HIP := 0.8 ## Drehpunkt für Salto und Pirouette

var _p: Player
var _yaw := 0.0
var _turn: Node3D ## Blickrichtung
var _tilt: Node3D ## Neigung und Squash & Stretch, Drehpunkt an den Füßen
var _flip: Node3D ## Salto und Pirouette, Drehpunkt an der Hüfte
var _head: Node3D
var _arms: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _visor: ShaderMaterial
var _jets: Array[CPUParticles3D] = []
var _spray: CPUParticles3D
var _swoosh: MeshInstance3D
var _swoosh_mat: StandardMaterial3D

var _squash := Vector2.ZERO # x = Wert, y = Geschwindigkeit (Feder)
var _step := 0.0
var _dent := 0.0
var _dent_on: JellyIsland
var _phase := 0.0
var _idle := 0.0
var _cheer := 0.0
var _star := 0.0
var _ouch := 0.0
var _twirl := 0.0
var _flip_angle := 0.0
var _last_foot := 0.0
var _lean := Vector2.ZERO
var _blink := 2.0


func _init(player: Player) -> void:
	_p = player


func _ready() -> void:
	_turn = _node(self, Vector3.ZERO)
	_tilt = _node(_turn, Vector3.ZERO)
	_flip = _node(_tilt, Vector3.UP * HIP)
	_build()


# --- Ereignisse vom Player ---

func jumped(on_wave: bool) -> void:
	_squash = Vector2(-0.28, -2.0)
	_idle = 0.0
	if on_wave:
		_star = 1.1
		_twirl = 1.0


func landed(hit: float) -> void:
	_squash.y += 2.5 + hit * 6.5
	_twirl = 0.0


func smooth_step(height: float) -> void:
	_step = clampf(-height, -0.6, 0.6)


func cheer(seconds: float) -> void:
	_cheer = maxf(_cheer, seconds)


func hurt() -> void:
	_ouch = 0.8
	_squash.y += 5.0


# --- Animation ---

func _physics_process(delta: float) -> void:
	visible = not _p.dead and (_p.invincible <= 0.0 or fmod(_p.invincible, 0.16) < 0.1)
	var flat := Vector3(_p.velocity.x, 0, _p.velocity.z)
	var speed := flat.length()
	var pace := clampf(speed / Tuning.RUN_SPEED, 0.0, 1.4)
	var still := _p.grounded and speed < 0.4 and _p.whirl_left <= 0.0
	_idle = _idle + delta if still and not _p.teetering else 0.0

	_squash.y += (-_squash.x * 260.0 - _squash.y * 14.0) * delta
	_squash.x += _squash.y * delta
	var s := clampf(_squash.x, -0.35, 0.42)
	if not _p.grounded:
		s = clampf(s - absf(_p.velocity.y) * 0.008, -0.35, 0.42)
	elif _p.surfing:
		s += 0.1
	_tilt.scale = Vector3(1.0 + s * 0.55, 1.0 - s, 1.0 + s * 0.55)

	# Blickrichtung
	if speed > 0.5 and _p.wish.length() > 0.1:
		var want := atan2(flat.x, flat.z)
		var turn := angle_difference(_yaw, want)
		_yaw += turn * (1.0 - exp(-16.0 * delta))
		_lean.y = lerpf(_lean.y, clampf(-turn, -1, 1) * 0.35 * pace, 1.0 - exp(-10.0 * delta))
	else:
		_lean.y = lerpf(_lean.y, 0.0, 1.0 - exp(-10.0 * delta))
	_turn.rotation.y = lerp_angle(_turn.rotation.y, _yaw + (0.95 if _p.surfing else 0.0), 1.0 - exp(-16.0 * delta))

	_phase += speed * delta * 2.3
	var swing := sin(_phase) * minf(pace, 1.0) if _p.grounded and not _p.surfing else 0.0
	var now := Time.get_ticks_msec() * 0.001

	# Zielhaltung: Arme (x = vor/zurück, z = abspreizen), Neigung, Füße
	var arm_l := Vector2(-swing * 0.95, 0.18 + pace * 0.1)
	var arm_r := Vector2(swing * 0.95, 0.18 + pace * 0.1)
	var lean_x := pace * 0.2
	var foot_z := swing * 0.3
	var foot_drop := 0.0
	var mood := Mood.CALM
	var look := Vector2.ZERO
	var head := Vector3(0, 0, 0)

	if _p.stomp == Player.Stomp.WINDUP:
		arm_l = Vector2(-0.6, 1.2)
		arm_r = arm_l
		mood = Mood.FOCUS
	elif _p.stomp == Player.Stomp.FALL:
		arm_l = Vector2(0, 2.7)
		arm_r = arm_l
		foot_drop = 0.08
		mood = Mood.FOCUS
	elif _p.whirl_left > 0.0:
		arm_l = Vector2(0, 1.5)
		arm_r = arm_l
		mood = Mood.FOCUS
	elif _p.surfing:
		var sway := sin(now * 7.0) * 0.18
		arm_l = Vector2(0, 1.35 + sway)
		arm_r = Vector2(0, 1.35 - sway)
		lean_x = 0.12
		_lean.y = lerpf(_lean.y, sway * 0.6, 0.1)
		mood = Mood.STAR
	elif _p.teetering:
		arm_l = Vector2(now * 13.0, 1.2)
		arm_r = Vector2(now * 13.0 + PI, 1.2)
		lean_x = sin(now * 6.0) * 0.22
		mood = Mood.SHOCK
		look = Vector2(0, -0.6)
	elif _p.hovering:
		var flap := sin(now * 26.0) * 0.25
		arm_l = Vector2(0, 1.45 + flap)
		arm_r = arm_l
		foot_drop = 0.07
		lean_x = pace * 0.22
	elif not _p.grounded:
		var up := _p.velocity.y > 0.0
		arm_l = Vector2(-0.5 if up else 0.0, 2.3 if up else 1.3)
		arm_r = Vector2(0.3 if up else 0.0, 0.7 if up else 1.3)
		foot_z = 0.14
		foot_drop = 0.05
		if _p.velocity.y < -15.0:
			mood = Mood.SHOCK
	elif _idle > 0.0:
		var breath := sin(now * 2.4)
		arm_l.y += breath * 0.05
		arm_r.y += breath * 0.05
		_tilt.scale.y *= 1.0 + breath * 0.012
		var t := fmod(_idle, 11.0)
		if t > 3.0 and t < 5.5: # umschauen
			head.y = sin((t - 3.0) / 2.5 * TAU) * 0.7
			look.x = head.y
		elif t > 7.0 and t < 9.6: # Teig in der Luft rühren
			arm_r = Vector2(-1.35 + sin(now * 11.0) * 0.22, 0.15 + cos(now * 11.0) * 0.22)
			head.z = sin(now * 5.5) * 0.12
			mood = Mood.HAPPY

	_cheer = maxf(_cheer - delta, 0.0)
	_star = maxf(_star - delta, 0.0)
	_ouch = maxf(_ouch - delta, 0.0)
	if _ouch > 0.0:
		mood = Mood.DIZZY
	elif _star > 0.0:
		mood = Mood.STAR
	elif _cheer > 0.0 and mood == Mood.CALM:
		mood = Mood.HAPPY

	var quick := 1.0 - exp(-18.0 * delta)
	_pose_arm(_arms[0], arm_l, 1.0, quick)
	_pose_arm(_arms[1], arm_r, -1.0, quick)
	_lean.x = lerpf(_lean.x, lean_x, quick)
	_tilt.rotation = Vector3(_lean.x, 0, _lean.y)
	_head.rotation = _head.rotation.lerp(head, 1.0 - exp(-9.0 * delta))
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var lift := maxf(0.0, cos(_phase) * side) * 0.17 * minf(pace, 1.0) if _p.grounded and not _p.surfing else 0.0
		var at := Vector3(side * (0.18 if not _p.surfing else 0.27), 0.12 + lift - foot_drop - HIP, 0.03 + foot_z * side)
		_feet[i].position = _feet[i].position.lerp(at, 1.0 - exp(-30.0 * delta))
	_flip.position.y = HIP + absf(sin(_phase)) * 0.05 * minf(pace, 1.0) * float(_p.grounded and not _p.surfing)

	# Salto beim Ausholen, Pirouette beim Wellensprung und Wirbeln
	if _p.stomp == Player.Stomp.WINDUP:
		_flip_angle = minf(_flip_angle + TAU * 4.6 * delta, TAU)
	else:
		_flip_angle = 0.0
	_twirl = maxf(_twirl - delta * 1.7, 0.0)
	var spin := ease(_twirl, 2.0) * TAU * 2.0
	if _p.whirl_left > 0.0:
		spin += _p.whirl_left / Tuning.WHIRL_TIME * TAU * 2.0
	_flip.rotation = Vector3(_flip_angle, spin, 0)

	_step = lerpf(_step, 0.0, 1.0 - exp(-18.0 * delta))
	_update_dent(delta)
	_update_effects(speed)
	_update_eyes(delta, mood, look)


func _pose_arm(arm: Node3D, pose: Vector2, side: float, weight: float) -> void:
	arm.rotation.x = lerp_angle(arm.rotation.x, pose.x, weight)
	arm.rotation.z = lerpf(arm.rotation.z, pose.y * side, weight)


## Füße drücken eine kleine Delle ins Gelee, Shader und Figur sinken gleich tief.
func _update_dent(delta: float) -> void:
	var on := _p.surface as JellyIsland
	if on != _dent_on and _dent_on:
		_dent_on.set_dent(global_position, 0.0)
	_dent_on = on
	_dent = lerpf(_dent, 0.14 if on else 0.0, 1.0 - exp(-12.0 * delta))
	if on:
		on.set_dent(_p.global_position, _dent)
	position.y = _step - (_dent * 0.8 if on else 0.0)


func _update_effects(speed: float) -> void:
	for j in _jets:
		j.emitting = _p.hovering
	_spray.emitting = _p.surfing or _p.chasing
	_swoosh.visible = _p.whirl_left > 0.0
	if _swoosh.visible:
		var k := _p.whirl_left / Tuning.WHIRL_TIME
		_swoosh.scale = Vector3(1, 0.5, 1) * lerpf(Tuning.WHIRL_RADIUS, 0.8, k * k)
		_swoosh_mat.albedo_color.a = k * 0.75
	if _p.grounded and speed > 2.0 and not _p.surfing:
		var foot := signf(sin(_phase))
		if foot != _last_foot:
			_last_foot = foot
			Sfx.play("step", randf_range(0.9, 1.15), -24.0)


func _update_eyes(delta: float, mood: Mood, look: Vector2) -> void:
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(1.8, 4.5)
	_visor.set_shader_parameter("mood", mood)
	_visor.set_shader_parameter("look", look)
	_visor.set_shader_parameter("lid", 1.0 if _blink < 0.11 else 0.0)


# --- Aufbau ---

func _node(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _build() -> void:
	var cream := Kit.mat(Color(0.97, 0.94, 0.88), 0.2, 1.0)
	var mint := Kit.mat(Color(0.05, 0.68, 0.6), 0.25, 1.0)
	var berry := Kit.mat(Color(0.88, 0.08, 0.3), 0.25, 1.0)
	var steel := Kit.mat(Color(0.8, 0.82, 0.86), 0.2, 0.0, 1.0)
	var body := _node(_flip, Vector3.DOWN * HIP)
	Kit.part(body, Kit.sphere(0.36), cream, Vector3(0, 0.55, 0), Vector3(1, 1.05, 0.95))
	Kit.part(body, Kit.sphere(0.36), mint, Vector3(0, 0.5, 0.045), Vector3(0.88, 0.85, 0.92))
	Kit.part(body, Kit.sphere(0.07), berry, Vector3(0, 0.62, 0.36))
	# Kopf
	_head = _node(body, Vector3(0, 0.85, 0))
	Kit.part(_head, Kit.sphere(0.46), cream, Vector3(0, 0.3, 0), Vector3(1.08, 0.88, 0.98))
	_visor = ShaderMaterial.new()
	_visor.shader = preload("res://shaders/visor.gdshader")
	var visor := Kit.part(_head, Kit.sphere(0.42), _visor, Vector3(0, 0.29, 0.1), Vector3(0.98, 0.76, 0.95))
	visor.rotation.y = PI # Kugel-UV u = 0.5 nach vorne (+Z)
	for x: float in [-1.0, 1.0]:
		var ear := Kit.part(_head, Kit.cyl(0.13, 0.13, 0.1), berry, Vector3(x * 0.5, 0.3, 0))
		ear.rotation.z = PI / 2
	Kit.part(_head, Kit.cyl(0.27, 0.25, 0.2), berry, Vector3(0, 0.72, -0.03))
	for i in 5:
		var a := TAU * i / 5.0
		Kit.part(_head, Kit.sphere(0.19), cream, Vector3(cos(a) * 0.17, 0.91, sin(a) * 0.17 - 0.03))
	Kit.part(_head, Kit.sphere(0.2), cream, Vector3(0, 1.0, -0.03))
	# Klecks schaut nach +Z: links ist +X, die rechte Hand (-X) hält den Schneebesen
	for x: float in [1.0, -1.0]:
		var arm := _node(body, Vector3(x * 0.38, 0.75, 0))
		Kit.part(arm, Kit.capsule(0.075, 0.34), cream, Vector3(x * 0.05, -0.13, 0))
		Kit.part(arm, Kit.sphere(0.12), mint, Vector3(x * 0.07, -0.32, 0))
		if x < 0:
			Kit.part(arm, Kit.cyl(0.03, 0.03, 0.3), steel, Vector3(x * 0.07, -0.32, 0.2)).rotation.x = PI / 2
			for r in 3:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.115
				ring.outer_radius = 0.14
				var wire := Kit.part(arm, ring, steel, Vector3(x * 0.07, -0.32, 0.5), Vector3(0.9, 1, 1.4))
				wire.rotation.z = PI * r / 3.0
		_arms.append(arm)
		var foot := _node(_flip, Vector3(x * 0.18, 0.12 - HIP, 0.03))
		Kit.part(foot, Kit.sphere(0.17), berry, Vector3.ZERO, Vector3(1, 0.75, 1.35))
		_feet.append(foot)
		var jet := Kit.particles(Color(0.6, 1.0, 0.95), 26, 7.0, 0.09)
		(jet.mesh.surface_get_material(0) as StandardMaterial3D).emission_enabled = true
		(jet.mesh.surface_get_material(0) as StandardMaterial3D).emission = Color(0.3, 0.9, 0.8)
		jet.direction = Vector3.DOWN
		jet.spread = 9.0
		jet.gravity = Vector3.ZERO
		jet.lifetime = 0.28
		jet.position = Vector3(x * 0.18, 0.05, 0)
		jet.emitting = false
		_turn.add_child(jet)
		_jets.append(jet)
	_spray = Kit.particles(Color(1.0, 0.8, 0.5), 30, 4.5, 0.07)
	_spray.lifetime = 0.45
	_spray.emitting = false
	add_child(_spray)
	_swoosh_mat = StandardMaterial3D.new()
	_swoosh_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_swoosh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_swoosh_mat.albedo_color = Color(1, 1, 0.95, 0.7)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.82
	torus.outer_radius = 1.0
	_swoosh = Kit.part(self, torus, _swoosh_mat, Vector3(0, 0.6, 0))
	_swoosh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_swoosh.visible = false
