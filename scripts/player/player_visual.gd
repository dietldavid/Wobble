class_name PlayerVisual
extends Node3D
## Aussehen und Animation von Klecks. Liest nur den Zustand des Players.

enum Mood { CALM, HAPPY, STAR, SHOCK, FOCUS, DIZZY, SLEEP }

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
var _spray: CPUParticles3D
var _swoosh: MeshInstance3D
var _swoosh_mat: StandardMaterial3D

var _squash := Vector2.ZERO # x = Wert, y = Geschwindigkeit (Feder)
var _step := 0.0
var _dent := 0.0
var _dent_on: Walkable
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
var _dance := 0.0
var hand: Node3D ## rechte Hand mit dem Schneebesen, hier bauen Verwandlungen an
var trunk: Node3D ## Rumpf
var whisk: Node3D
var life: KlecksLeben
var _hat: Node3D
var _hat_swing := Vector3.ZERO ## Neigung der Mütze (x, z) und Stauchung (y)
var _hat_speed := Vector3.ZERO
var _was_velocity := Vector3.ZERO
var _skid := 0.0 ## bremst quietschend beim Umkehren
var _daze := 0.0 ## Drehwurm nach dem Kreisel
var _open := 1.0 ## Augen kneifen kurz, wenn die Laune wechselt
var _mood := Mood.CALM
var _funnel: MeshInstance3D ## Sahnewirbel beim Kreisel


func _init(player: Player) -> void:
	_p = player
	life = KlecksLeben.new(player)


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
	if hit > 0.75:
		life.say("uff", 1.5)


func smooth_step(height: float) -> void:
	_step = clampf(-height, -0.6, 0.6)


func cheer(seconds: float) -> void:
	_cheer = maxf(_cheer, seconds)


func yaw() -> float:
	return _yaw


func won() -> void:
	life.won()


## Ende des langen Kreisels: Ihm dreht sich alles.
func dizzy() -> void:
	_daze = 0.75


func hurt() -> void:
	_ouch = 0.8
	life.say("aua", 1.0)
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
	elif _p.surfing or _p.sliding:
		s += 0.1
	_tilt.scale = Vector3(1.0 + s * 0.55, 1.0 - s, 1.0 + s * 0.55)

	if _p.grounded and speed > 4.0 and _p.wish.length() > 0.3 and flat.normalized().dot(_p.wish.normalized()) < -0.4 and _skid <= 0.0:
		_skid = 0.24
		Kit.burst(_p.get_parent(), _p.global_position + Vector3.UP * 0.1, Color(1, 0.95, 0.88), 10, 3.5, 0.08)
		Sfx.play("squeak", 0.7, -20.0)
	_skid = maxf(_skid - delta, 0.0)
	_daze = maxf(_daze - delta, 0.0)
	life.tick(delta, _idle)
	# Blickrichtung
	if speed > 0.5 and _p.wish.length() > 0.1:
		var want := atan2(flat.x, flat.z)
		var turn := angle_difference(_yaw, want)
		_yaw += turn * (1.0 - exp(-16.0 * delta))
		_lean.y = lerpf(_lean.y, clampf(-turn, -1, 1) * 0.35 * pace, 1.0 - exp(-10.0 * delta))
	else:
		_lean.y = lerpf(_lean.y, 0.0, 1.0 - exp(-10.0 * delta))
	var turned := _p.ride.facing() if _p.ride else (_p.form.facing if _p.form else INF)
	if turned < INF:
		_yaw = turned
	elif life.turn < INF:
		_yaw = life.turn
	_turn.rotation.y = lerp_angle(_turn.rotation.y, _yaw + (0.95 if _p.surfing or _p.sliding else 0.0), 1.0 - exp(-16.0 * delta))

	_phase += speed * delta * 2.3
	var swing := sin(_phase) * minf(pace, 1.0) if _p.grounded and not _p.surfing and not _p.sliding else 0.0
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
	var hop := 0.0
	var foot_out := 0.0
	var reach := 0.0
	var flat_out := 0.0 ## liegt beim Düsenstoß flach in der Luft

	if _p.stomp == Player.Stomp.WINDUP:
		arm_l = Vector2(-0.6, 1.2)
		arm_r = arm_l
		mood = Mood.FOCUS
	elif _p.stomp == Player.Stomp.FALL:
		arm_l = Vector2(0, 2.7)
		arm_r = arm_l
		foot_drop = 0.08
		mood = Mood.FOCUS
	elif _p.dash_left > 0.0:
		arm_l = Vector2(-0.25, 0.25)
		arm_r = Vector2(-2.9, 0.1) # Schneebesen voraus
		foot_drop = 0.05
		flat_out = 1.15
		head.x = -0.85
		mood = Mood.STAR
	elif _p.whirl_left > 0.0:
		arm_l = Vector2(0, 1.5)
		arm_r = arm_l
		mood = Mood.FOCUS
	elif _p.surfing or _p.sliding:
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
		var shake := sin(now * 47.0) * 0.05 # der Rucksack rüttelt an ihm, die Beine baumeln
		arm_l = Vector2(0.25 + shake, 0.95 + sin(now * 5.0) * 0.16)
		arm_r = Vector2(0.25 - shake, 0.95 - sin(now * 5.0) * 0.16)
		foot_drop = 0.09
		foot_z = sin(now * 7.0) * 0.12
		lean_x = pace * 0.3
		head.x = -0.12
		mood = Mood.HAPPY if _p.velocity.y > 1.2 else Mood.CALM
		if _p._hover < 0.25:
			mood = Mood.SHOCK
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

	if _p.form or _p.ride:
		var own := _p.ride.pose() if _p.ride else _p.form.pose()
		arm_l = own.get("arm_l", arm_l)
		arm_r = own.get("arm_r", arm_r)
		lean_x = own.get("lean", lean_x)
		mood = own.get("mood", mood)
		foot_z = own.get("foot", foot_z)
		head = own.get("head", head)
	elif _skid > 0.0:
		lean_x = -0.42
		arm_l = Vector2(-0.9, 0.9)
		arm_r = Vector2(-0.9, 0.9)
		foot_z = 0.2
		mood = Mood.FOCUS
	if not _p.ride and _p.stomp == Player.Stomp.NONE and _p.whirl_left <= 0.0 and _p.dash_left <= 0.0 and not (_p.form is DiveForm and (_p.form as DiveForm).swimming):
		var extra := life.pose()
		arm_l = extra.get("arm_l", arm_l)
		arm_r = extra.get("arm_r", arm_r)
		lean_x = extra.get("lean", lean_x)
		mood = extra.get("mood", mood)
		head = extra.get("head", head)
		look = extra.get("look", look)
		hop = extra.get("hop", 0.0)
		foot_out = extra.get("foot_out", 0.0)
		reach = extra.get("reach", 0.0)
		if life.act == KlecksLeben.Act.NONE:
			head += Vector3(-life.gaze.y * 0.6, life.gaze.x * 0.8, 0)
			look = life.gaze
		if life.wary and mood == Mood.CALM:
			mood = Mood.FOCUS
	if _dance > 0.0:
		_dance -= delta
		var beat := sin(now * 9.0)
		arm_l = Vector2(0, 2.2 + beat * 0.5)
		arm_r = Vector2(0, 2.2 - beat * 0.5)
		head.z = beat * 0.2
		_lean.y = beat * 0.14
		if absf(beat) > 0.97 and absf(_squash.x) < 0.05:
			_squash.y += 2.5
	_cheer = maxf(_cheer - delta, 0.0)
	_star = maxf(_star - delta, 0.0)
	_ouch = maxf(_ouch - delta, 0.0)
	if _ouch > 0.0:
		mood = Mood.DIZZY
	elif _star > 0.0:
		mood = Mood.STAR
	elif _cheer > 0.0 and mood == Mood.CALM:
		mood = Mood.HAPPY
	if _daze > 0.0 and _ouch <= 0.0: # Drehwurm: torkelt
		mood = Mood.DIZZY
		head = Vector3(sin(now * 9.0) * 0.2, 0, cos(now * 9.0) * 0.28)
		_lean.y = sin(now * 7.0) * 0.16 * _daze

	var quick := 1.0 - exp(-18.0 * delta)
	_pose_arm(_arms[0], arm_l, 1.0, quick)
	_arms[0].position = Vector3(0.33, 0.7, 0) + Vector3(0.05, 0.02, 0.1) * reach # beim Winken neben dem breiten Kopf
	_arms[0].scale = Vector3.ONE * (1.0 + 0.45 * reach)
	_pose_arm(_arms[1], arm_r, -1.0, quick)
	_lean.x = lerpf(_lean.x, lean_x, quick)
	_tilt.rotation = Vector3(_lean.x, 0, _lean.y)
	_head.rotation = _head.rotation.lerp(head, 1.0 - exp(-9.0 * delta))
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var lift := maxf(0.0, cos(_phase) * side) * 0.17 * minf(pace, 1.0) if _p.grounded and not _p.surfing and not _p.sliding else 0.0
		var at := Vector3(side * (0.18 if not _p.surfing else 0.27), 0.12 + lift - foot_drop - HIP + foot_out * 0.26, 0.03 + foot_z * side + foot_out * 0.34)
		_feet[i].position = _feet[i].position.lerp(at, 1.0 - exp(-30.0 * delta))
	_flip.position.y = HIP + hop - foot_out * 0.3 + absf(sin(_phase)) * 0.05 * minf(pace, 1.0) * float(_p.grounded and not _p.surfing and not _p.sliding)

	# Salto beim Ausholen, Pirouette beim Wellensprung und Wirbeln
	if _p.stomp == Player.Stomp.WINDUP:
		_flip_angle = minf(_flip_angle + TAU * 4.6 * delta, TAU)
	else:
		_flip_angle = lerpf(fmod(_flip_angle, TAU), flat_out, 1.0 - exp(-20.0 * delta)) if flat_out > 0.0 or _flip_angle < 1.3 else 0.0
	_twirl = maxf(_twirl - delta * 1.7, 0.0)
	var spin := ease(_twirl, 2.0) * TAU * 2.0
	if _p.whirl_left > 0.0:
		spin += _p.spin_turn
	_flip.rotation = Vector3(_flip_angle, spin, 0)

	_step = lerpf(_step, 0.0, 1.0 - exp(-18.0 * delta))
	_update_dent(delta)
	_update_effects(speed)
	_swing_hat(delta)
	_update_eyes(delta, mood, look)


## Die Mütze hängt an einer Feder: Sie kippt gegen jede Beschleunigung und staucht sich bei der Landung.
func _swing_hat(delta: float) -> void:
	var jolt := (_p.velocity - _was_velocity).limit_length(14.0)
	_was_velocity = _p.velocity
	var local := jolt.rotated(Vector3.UP, -_turn.rotation.y)
	_hat_speed += Vector3(-local.z, local.y, local.x) * Vector3(0.5, 0.35, 0.5)
	_hat_speed += (-_hat_swing * 210.0 - _hat_speed * 9.0) * delta
	_hat_swing = (_hat_swing + _hat_speed * delta).clamp(Vector3(-0.5, -0.3, -0.5), Vector3(0.5, 0.3, 0.5))
	_hat.rotation = Vector3(_hat_swing.x, 0, _hat_swing.z)
	_hat.scale = Vector3(1.0 + _hat_swing.y * 0.4, 1.0 - _hat_swing.y, 1.0 + _hat_swing.y * 0.4)


func _pose_arm(arm: Node3D, pose: Vector2, side: float, weight: float) -> void:
	arm.rotation.x = lerp_angle(arm.rotation.x, pose.x, weight)
	arm.rotation.z = lerpf(arm.rotation.z, pose.y * side, weight)


## Füße drücken eine kleine Delle ins Gelee, Shader und Figur sinken gleich tief.
func _update_dent(delta: float) -> void:
	var on := _p.surface if _p.surface and _p.surface.soft else null
	if on != _dent_on and _dent_on:
		_dent_on.set_dent(global_position, 0.0)
	_dent_on = on
	_dent = lerpf(_dent, 0.14 if on else 0.0, 1.0 - exp(-12.0 * delta))
	if on:
		on.set_dent(_p.global_position, _dent)
	position.y = _step - (_dent * 0.8 if on else 0.0)


func _update_effects(speed: float) -> void:
	_spray.emitting = _p.surfing or _p.chasing or _p.sliding
	_swoosh.visible = _p.whirl_left > 0.0
	if _swoosh.visible:
		var k := clampf(_p.whirl_left / Tuning.WHIRL_TIME, 0.0, 1.0)
		_swoosh.scale = Vector3(1, 0.5, 1) * lerpf(_p.whirl_reach(), 0.8, k * k)
		_swoosh_mat.albedo_color.a = k * 0.75
	var long := clampf(_p.long_whirl * 3.0, 0.0, 1.0)
	_funnel.visible = long > 0.0
	if _funnel.visible:
		_funnel.rotation.y -= 0.3
		_funnel.scale = Vector3(1.0, 0.75 + 0.25 * long, 1.0) * (0.45 + 0.55 * long)
	if _p.grounded and speed > 2.0 and not _p.surfing and not _p.sliding:
		var foot := signf(sin(_phase))
		if foot != _last_foot:
			_last_foot = foot
			Sfx.play(_p.surface.step_sound if _p.surface and _p.surface.step_sound else "step", randf_range(0.9, 1.15), -22.0)


func _update_eyes(delta: float, mood: Mood, look: Vector2) -> void:
	if mood != _mood:
		_mood = mood
		_open = 0.0
	_open = move_toward(_open, 1.0, delta * 9.0)
	_visor.set_shader_parameter("open", _open)
	_visor.set_shader_parameter("talk", absf(sin(life.talk * 34.0)) if life.talk > 0.0 else 0.0)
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
	var lack := {"rough": 0.2, "coat": 1.0, "kante": 0.9}
	var white := Color.WHITE
	var steel := Kit.mat(Color(0.8, 0.82, 0.86), 0.18, 0.0, 1.0)
	var body := _node(_flip, Vector3.DOWN * HIP)
	trunk = body
	Kit.model(body, "klecks_body", white, Vector3.ZERO, lack)
	_head = _node(body, Vector3(0, 0.85, 0))
	Kit.model(_head, "klecks_head", white, Vector3.ZERO, lack)
	_hat = _node(_head, Vector3(0, 0.66, -0.03))
	Kit.model(_node(_hat, Vector3.ZERO), "klecks_hat", white, Vector3.ZERO, lack).rotation = Vector3(-0.07, 0, -0.09)
	body.add_child(Rucksack.new(_p))
	add_child(Halstuch.new(_p, body))
	_visor = ShaderMaterial.new()
	_visor.shader = preload("res://shaders/visor.gdshader")
	var visor := Kit.part(_head, Kit.sphere(1.0), _visor, Vector3(0, 0.28, 0.165), Vector3(0.375, 0.275, 0.3))
	visor.rotation.y = PI # im Shader zeigt -Z nach vorne
	# Klecks schaut nach +Z: links ist +X, die rechte Hand (-X) hält den Schneebesen
	for x: float in [1.0, -1.0]:
		var arm := _node(body, Vector3(x * 0.33, 0.7, 0))
		Kit.model(arm, "klecks_arm", white, Vector3.ZERO, lack).scale.x = x
		if x < 0:
			hand = arm
			whisk = _whisk(arm, Vector3(-0.075, -0.33, 0.02), steel)
		_arms.append(arm)
		var foot := _node(_flip, Vector3(x * 0.18, 0.12 - HIP, 0.03))
		Kit.model(foot, "klecks_foot", white, Vector3.ZERO, lack)
		_feet.append(foot)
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
	var cream := StandardMaterial3D.new()
	cream.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cream.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cream.vertex_color_use_as_albedo = true
	cream.cull_mode = BaseMaterial3D.CULL_DISABLED
	_funnel = Kit.part(self, _swirl(), cream, Vector3.ZERO)
	_funnel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_funnel.visible = false


## Sahnewirbel: Bänder, die sich vom Boden nach außen hochschrauben, an den Enden durchsichtig.
static func _swirl() -> Mesh:
	return Kit.cached("sahnewirbel", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 8:
			var tone: Color = [Color(1, 1, 1), Color(1.0, 0.45, 0.62)][i % 2]
			var rows: Array[PackedVector3Array] = []
			for k in 31:
				var f := k / 30.0
				var a := TAU * (i / 8.0 + f * 0.7)
				var at := Vector3(cos(a), 0, sin(a)) * lerpf(0.9, 2.5, f) + Vector3.UP * (0.1 + 0.28 * (i % 3) + f * f * 1.1)
				var half := (Vector3(cos(a), 0, sin(a)) * 0.45 + Vector3.UP).normalized() * 0.24 * sin(PI * pow(f, 0.7))
				rows.append(PackedVector3Array([at - half, at + half]))
			for k in 30:
				for c: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
					tone.a = pow(sin(PI * (k + c.x) / 30.0), 0.5)
					st.set_color(tone)
					st.add_vertex(rows[k + c.x][c.y])
		return st.commit())


## Schneebesen: Griff und vier Drahtschlaufen in einem Stück, Spitze nach vorne.
func _whisk(arm: Node3D, at: Vector3, steel: Material) -> Node3D:
	var w := _node(arm, at)
	Kit.candy(w, Kit.tube(PackedVector3Array([Vector3(0, 0, -0.16), Vector3(0, 0, 0.0), Vector3(0, 0, 0.17)]), 0.04, 12), Color(0.95, 0.6, 0.1), Vector3.ZERO, {"rough": 0.3})
	for i in 4:
		var loop := PackedVector3Array()
		var dir := Vector3(cos(PI * i / 4.0), sin(PI * i / 4.0), 0)
		for k in 25:
			var a := TAU * k / 24.0 - PI / 2
			var out := cos(a)
			var along := (sin(a) + 1.0) * 0.5
			loop.append(dir * out * 0.15 * (0.55 + 0.6 * along) + Vector3(0, 0, 0.15 + along * 0.42))
		Kit.part(w, Kit.tube(loop, 0.011, 6), steel)
	return w


## Freudentanz am Levelende.
func dance(seconds: float) -> void:
	_cheer = seconds
	_dance = seconds


func face(yaw: float) -> void:
	_yaw = yaw
	if _idle <= 0.0:
		_turn.rotation.y = yaw
