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
var _trail: CPUParticles3D
var jet := 0.0 ## > 0: eine Fontäne trägt Klecks, er kann sie von oben einfrieren
var held := false ## ein Ritt oder eine Szene führt Klecks
var _zone: ViewZone
var _kept := Vector3.ZERO ## Richtung von vor dem Kamerawechsel, gilt bis man loslässt
var _kept_input := Vector2.ZERO

# Kippen: Stampfen halten, zielen, loslassen
var charging := false
var armed := false ## Loslassen kippt jetzt
var blocked := false ## über der Glocke ist kein Platz
var _may := false
var _hold := 0.0 ## echte Sekunden
var _aimed := 0.0
var _sea: Sea
var _cork: Sea ## schießt gerade nach oben
var _in: Sea ## hier schwimmt Klecks
var _cork_from := 0.0
var _halo: MeshInstance3D
var _spot: MeshInstance3D ## hier kommt die Glocke heraus
var _look := 0.0 ## 1 = Überblick beim Zielen


func enter() -> void:
	title = "Taucherglocke"
	add_child(Taucherhaube.new(p))
	_trail = Kit.particles(Color(1, 1, 1), 26, 1.0, 0.09)
	_trail.gravity = Vector3(0, 2.5, 0)
	_trail.lifetime = 0.9
	var film := ShaderMaterial.new()
	film.shader = preload("res://shaders/bubble.gdshader")
	film.set_shader_parameter("tone", Color(0.75, 0.97, 1.0))
	_trail.material_override = film
	_trail.position.y = 0.4
	_trail.emitting = false
	add_child(_trail)
	var hoop := PackedVector3Array()
	for k in 48:
		hoop.append(Vector3(cos(TAU * k / 48.0), 0, sin(TAU * k / 48.0)))
	var thin := Kit.tube(hoop, 0.06, 8, true)
	_halo = Kit.candy(self, thin, Color.WHITE, Vector3.ZERO, {"glow": 4.0})
	_spot = Kit.candy(self, thin, Color.WHITE, Vector3.ZERO, {"glow": 4.0})
	for ring: MeshInstance3D in [_halo, _spot]:
		ring.top_level = true
		ring.visible = false
		ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _exit_tree() -> void:
	_stop_aim()


func reset() -> void:
	_stop_aim()
	_may = false
	_cork = null
	_in = null
	_leave_water() # auch den Schwimmmodus des Körpers, sonst gilt fester Boden als Luft
	_dash = 0.0
	_ride = 0.0
	_kept_input = Vector2.ZERO
	p.visual.basis = Basis.IDENTITY


func drive(delta: float) -> bool:
	if held:
		_trail.emitting = true
		return true
	_tip(delta)
	if swimming and not _cork and is_instance_valid(_in) and _in.solid: # jemand anderes hat das Meer fest gemacht
		cork(_in)
	if not swimming and not _cork and _out <= 0.0:
		_free()
	if _cork:
		_rise(delta)
		return true
	_wait -= delta
	_pulse_wait -= delta
	_since += delta
	_out -= delta
	jet -= delta
	var pool := Water.here(p.global_position, 0.6 if not swimming else 0.0)
	if pool == null or _out > 0.0:
		if swimming:
			_leave_water()
		_trail.emitting = false
		_stay_on_plane(delta)
		return false
	if not swimming:
		_splash(pool)
	_in = pool as Sea
	_swim(pool, delta)
	return true


## In der Seitenansicht bleibt Klecks auch zu Fuß auf der Ebene.
func _stay_on_plane(delta: float) -> void:
	var zone := ViewZone.at(p.global_position)
	if zone and zone.kind == ViewZone.Kind.SIDE:
		p.velocity = zone.flatten(p.velocity)
		p.global_position = p.global_position.lerp(zone.hold(p.global_position), 1.0 - exp(-7.0 * delta))


## Wer in festem Meer steckt (durch eine Tür hineingelaufen, hineingeschoben), wird hinausgedrückt.
func _free() -> void:
	var around := Sea.near(p.global_position)
	if around and around.solid and around.skin.edge_distance(p.global_position) > 0.3 and around.skin.height(p.global_position) - p.global_position.y > 1.7:
		cork(around)


func _splash(pool: Water) -> void:
	swimming = true
	facing = PI
	p.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	p.stomp = Player.Stomp.NONE
	p.surfing = false
	p.hovering = false
	var fall := -p.velocity.y
	p.velocity *= 0.45
	Kit.burst(p.get_parent(), Vector3(p.global_position.x, pool.global_position.y, p.global_position.z), Color(1, 0.95, 0.6), 40, 9.0, 0.12)
	Sfx.play("splash", 1.3, -6.0)
	if pool is Sea:
		(pool as Sea).swell(p.global_position, clampf((fall - 9.0) / 23.0, 0.0, 1.0) * 2.6)
	else:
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
	if (p._pressed("whirl") or p._pressed("dash")) and _wait <= 0.0:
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
	var top := pool.level(p.global_position) - 1.15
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


## Auf dem Strahl einer Fontäne heißt Stampfen: einfrieren.
func stomp() -> bool:
	return jet > 0.0


func _pulse() -> void:
	_pulse_wait = Tuning.PULSE_WAIT
	_since = 0.0
	var wave := Pulse.send(p.get_parent(), p.global_position + Vector3.UP * 0.9, Tuning.PULSE_SPEED, Tuning.PULSE_RANGE * (1.6 if p.rush.active() else 1.0), Color(0.75, 1.0, 1.0) if not p.rush.active() else Color(1, 0.8, 0.3))
	wave._hit[p] = true
	var sea := Sea.near(p.global_position)
	if sea:
		sea.swell(p.global_position, Tuning.SWELL_HEIGHT * clampf(1.15 - sea.depth(p.global_position) / Tuning.SWELL_DEPTH, 0.0, 1.0))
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


# --- Kippen ---

## Tippen bleibt ein Stampfer oder eine Druckwelle. Wer weiter hält, zielt in Zeitlupe;
## Loslassen kippt das Meer, der Schneebesen bricht ab.
func _tip(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	if p._pressed("stomp"):
		_may = true
		_hold = 0.0
		_aimed = 0.0
	if p.frozen or not Input.is_action_pressed("stomp"):
		var go := charging and armed and not p.frozen
		var sea := _sea
		_stop_aim()
		_may = false
		if go:
			_flip(sea)
		return
	if not _may:
		return
	_hold += real
	if p._pressed("whirl"):
		if charging:
			Sfx.play("bonk", 1.6, -14.0)
		_may = false
		_stop_aim()
		return
	var here := Sea.near(p.global_position)
	if here == null or _hold < 0.2 or _cork or not (swimming or jet > 0.0 or p.grounded and p.stomp == Player.Stomp.NONE):
		_stop_aim()
		return
	charging = true
	_sea = here
	_aimed += real
	if not armed and _hold >= Tuning.TIP_HOLD and _aimed >= Tuning.TIP_AIM:
		armed = true
		Sfx.play("target", 1.2, -12.0)
	here.aim = clampf(_aimed / Tuning.TIP_AIM, 0.0, 1.0)
	blocked = swimming and not here.solid and not _room_above(here)
	var tired := smoothstep(Tuning.TIP_SLOW_TIME, Tuning.TIP_SLOW_TIME + 1.0, _aimed)
	Juice.pace(lerpf(1.0, Tuning.TIP_SLOW, here.aim * (1.0 - tired)))
	Sfx.loop("aim", true, real, 0.7 + here.aim * 0.5, -22.0)


func _stop_aim() -> void:
	if not charging:
		return
	charging = false
	armed = false
	_aimed = 0.0
	if is_instance_valid(_sea):
		_sea.aim = 0.0
	Juice.pace(1.0)
	Sfx.loop("aim", false, 1.0)


func _physics_process(_delta: float) -> void:
	if charging and (p.dead or held):
		_stop_aim()
		_may = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED: # wer in der Pause loslässt, soll nichts auslösen
		_stop_aim()
		_may = false


## Freie Bahn für die Glocke bis über die Oberfläche?
func _room_above(sea: Sea) -> bool:
	var from := p.global_position + Vector3.UP * 0.9
	var way := sea.level(p.global_position) + 0.9 - from.y
	if way <= 0.0:
		return true
	var ball := SphereShape3D.new()
	ball.radius = 0.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform = Transform3D(Basis.IDENTITY, from)
	q.motion = Vector3.UP * way
	q.collision_mask = Walkable.LAYER_SOLID
	return p.get_world_3d().direct_space_state.cast_motion(q)[0] >= 1.0


func _flip(sea: Sea) -> void:
	var up := (swimming or jet > 0.0) and not sea.solid
	if up and not _room_above(sea):
		Sfx.play("bonk", 0.7, -5.0)
		Juice.add_shake(0.2)
		p.visual.landed(0.6)
		if Hud.current:
			Hud.current.announce("Hier ist etwas im Weg", 1.0)
		return
	var stood := p.surface == sea.skin
	sea.tip(p.global_position)
	Sfx.play("set" if sea.solid else "melt", 1.0, -6.0)
	Sfx.play("kipp_fest" if sea.solid else "kipp_fluessig", 1.0, -4.0)
	Juice.freeze(0.07)
	Juice.add_shake(0.42)
	Juice.rumble(0.8, 1.0, 0.3)
	Kit.burst(p.get_parent(), p.global_position + Vector3.UP * 0.5, TipThings.VANILLA if sea.solid else sea.tone, 40, 9.0, 0.13)
	if up:
		cork(sea)
	elif stood and not sea.solid: # einbrechen
		p.velocity.y = -7.0
		p._leave_ground()


## Wie ein Korken aus dem festen Meer nach oben.
func cork(sea: Sea) -> void:
	_cork = sea
	_cork_from = p.global_position.y
	bubble = null
	_dash = 0.0
	_ride = 0.0


## Festes Meer drückt die Glocke nach oben.
func _rise(delta: float) -> void:
	var goal: float = _cork.skin.height(p.global_position)
	for n: Node in p.get_tree().get_nodes_in_group("tippy"):
		if n.sea == _cork:
			goal = maxf(goal, n.cork_to(p.global_position))
	p.velocity = Vector3.UP * Tuning.CORK_SPEED
	p.global_position.y += Tuning.CORK_SPEED * delta
	_trail.emitting = true
	if p.global_position.y < goal + 0.1:
		return
	p.global_position.y = goal + 0.1
	_leave_water()
	_cork = null
	_out = 0.35
	p.velocity = Vector3.UP * clampf(Tuning.CORK_HOP + (goal - _cork_from) * 0.35, Tuning.CORK_HOP, 11.0)
	p._can_cut = false
	p._hover = Tuning.HOVER_TIME
	p._leave_ground()
	p.visual.jumped(true)
	Kit.burst(p.get_parent(), p.global_position, TipThings.VANILLA, 30, 8.0, 0.14)
	Kit.ring(p.get_parent(), p.global_position + Vector3.UP * 0.1, Color(1, 0.95, 0.8), 3.0)
	Sfx.play("pop", 0.6, -3.0)


func _process(_delta: float) -> void:
	_halo.visible = charging
	_spot.visible = charging and swimming and is_instance_valid(_sea) and not _sea.solid
	if not charging or not is_instance_valid(_sea):
		return
	var at := p.get_global_transform_interpolated().origin
	var k := clampf(_aimed / Tuning.TIP_AIM, 0.0, 1.0)
	var pulse := 1.0 + (0.06 * sin(Time.get_ticks_msec() * 0.015) if armed else 0.0)
	var tone := Color(1, 0.2, 0.25) if blocked else (TipThings.VANILLA if not _sea.solid else _sea.tone)
	_halo.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * lerpf(3.2, 1.35, k) * pulse), at + Vector3.UP * (0.9 if swimming else 0.15))
	_halo.set_instance_shader_parameter("tint", tone)
	_spot.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.1 * pulse), Vector3(at.x, _sea.level(at) + 0.15, at.z))
	_spot.set_instance_shader_parameter("tint", tone)


## Klecks legt sich in Schwimmrichtung.
func _lean(v: Vector3, delta: float) -> void:
	if v.length() > 1.0:
		var to := v.normalized()
		var same := _nose.dot(to) # fast gleich oder fast entgegengesetzt: slerp fände keine saubere Drehachse
		_nose = _nose.slerp(to, 1.0 - exp(-8.0 * delta)).normalized() if same > -0.95 and same < 0.9999 else to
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
		return {"arm_l": Vector2(0, 0.1), "arm_r": Vector2(0, 0.1), "head": Vector3(-0.7, 0, 0), "mood": PlayerVisual.Mood.STAR, "lean": 0.0}
	if p.velocity.length() < 2.0: # treiben: Arme rudern sacht, Beine baumeln
		var s := sin(Waves.time * 2.0)
		return {"arm_l": Vector2(-0.5 + s * 0.25, 1.1 + s * 0.3), "arm_r": Vector2(-0.5 - s * 0.25, 1.1 - s * 0.3), "foot": sin(Waves.time * 2.6) * 0.16, "lean": 0.05 * s, "head": Vector3(0.0, 0.3 * sin(Waves.time * 0.9), 0.0), "mood": PlayerVisual.Mood.CALM}
	# Brustzug: nach vorn strecken, kräftig zur Seite und nach hinten ziehen, gleiten; die Beine strampeln
	var u := fmod(Waves.time * 1.25, 1.0)
	var pull := smoothstep(0.12, 0.5, u) * (1.0 - smoothstep(0.62, 0.98, u))
	var arm := Vector2(lerpf(-2.5, -0.15, pull), 0.25 + 1.35 * sin(PI * clampf((u - 0.12) / 0.42, 0.0, 1.0)))
	return {"arm_l": arm, "arm_r": arm, "foot": sin(Waves.time * 15.0) * 0.24, "lean": 0.12 * pull, "head": Vector3(-0.62 - 0.12 * pull, 0, 0), "mood": PlayerVisual.Mood.CALM}


func camera(cam: FollowCamera, delta: float) -> bool:
	if not swimming:
		cam.pitch_range = Vector2(-1.25, 0.15)
		return false
	cam.pitch_range = Vector2(-1.2, 0.95)
	var at := p.get_global_transform_interpolated().origin + Vector3.UP * 0.9
	_look = move_toward(_look, 1.0 if charging and not blocked and _aimed > 0.05 else 0.0, delta * 4.0)
	if _look > 0.0 and is_instance_valid(_sea): # über die Oberfläche steigen: Man sieht, was gleich erstarrt
		var k := smoothstep(0.0, 1.0, _look)
		var mine := cam.pitch
		cam.pitch = lerpf(mine, -0.42, k)
		cam.orbit(at.lerp(Vector3(at.x, _sea.level(at) + 1.5, at.z), k), lerpf(8.0, 14.0, k), delta, {"wide": 64.0, "quick": 9.0})
		cam.pitch = mine
		return true
	if p.velocity.length() > 3.0 and not cam.guided(Vector3(p.velocity.x, 0, p.velocity.z), 1.1, delta):
		cam.follow_behind(p.velocity, 0.9, delta)
	cam.orbit(at + p.velocity * 0.1, 8.0, delta, {"wide": 64.0 + (14.0 if _ride > 0.0 or _dash > 0.0 else 0.0), "quick": 8.0})
	var pool := Water.here(p.global_position)
	if pool and not _cork and pool.depth(p.global_position) > 2.2 and cam.global_position.y > pool.global_position.y - 0.9: # sonst sieht man nur die Oberfläche
		cam.global_position.y = pool.global_position.y - 0.9
		cam.look_at(cam._focus)
	return true
