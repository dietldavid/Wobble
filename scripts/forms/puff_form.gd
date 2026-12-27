class_name PuffForm
extends Form
## Windbeutel: in der Luft Springen halten bläst ihn auf, Klecks steigt. Der Schneebesen lässt
## die Luft ab, und er schießt davon wie ein losgelassener Ballon. Loslassen heißt gleiten.
## Aufwind und Böen (aus Stampfern auf Wolken) tragen ihn und füllen den Vorrat nach.

var fill := 0.0 ## 0 leer .. 1 prall
var air := 1.0 ## Vorrat zum Steigen
var jet := 0.0 ## Restzeit des Davonschießens
var gliding := false

var _jet_dir := Vector3.FORWARD
var _jet_speed := 0.0
var _spin := 0.0
var _flung := 0.0
var _bun: Node3D
var _gas: CPUParticles3D
var _lifted := false


func enter() -> void:
	title = "Windbeutel"
	hands_free = false
	plain = true
	_bun = Node3D.new()
	p.visual.trunk.add_child(_bun)
	_bun.position = Vector3(0, 0.5, 0)
	var crust := {"rough": 0.6, "coat": 0.25, "sugar_amount": 0.6}
	var shell := Kit.cached("choux", func() -> Mesh:
		return Kit.surface(40, 22, func(u: float, v: float) -> Vector3:
			var a := -u * TAU
			var s := v * PI
			var lump := 1.0 + 0.05 * sin(a * 5.0 + 1.0) * sin(s * 3.0) + 0.04 * sin(a * 3.0 - s * 4.0)
			return Vector3(cos(a) * sin(s), maxf(cos(s), -0.1) * 0.95, sin(a) * sin(s)) * lump))
	var lid := Kit.candy(_bun, shell, Color(0.9, 0.55, 0.2), Vector3(0, 0.08, 0), crust)
	lid.scale = Vector3(1, 0.95, 1) * 0.62
	var base := Kit.candy(_bun, shell, Color(0.8, 0.44, 0.14), Vector3(0, -0.08, 0), crust)
	base.scale = Vector3(1, 0.8, 1) * 0.62
	base.rotation.x = PI
	var cream := PackedVector3Array()
	for k in 60:
		var a := TAU * k / 60.0
		cream.append(Vector3(cos(a), 0.12 * sin(a * 12.0), sin(a)) * 0.6)
	Kit.candy(_bun, Kit.tube(cream, 0.13, 8, true), Color(1, 0.97, 0.92), Vector3.ZERO, {"rough": 0.45})
	_gas = Kit.particles(Color(1, 0.98, 0.94), 40, 8.0, 0.14)
	_gas.spread = 14.0
	_gas.gravity = Vector3.ZERO
	_gas.lifetime = 0.4
	_gas.position.y = 0.7
	_gas.emitting = false
	add_child(_gas)


func leave() -> void:
	_bun.queue_free()
	Sfx.loop("wind", false, 1.0)


func reset() -> void:
	fill = 0.0
	air = 1.0
	jet = 0.0


func speed() -> float:
	return 1.0 if p.grounded else Tuning.PUFF_SPEED / Tuning.RUN_SPEED


func air_grip() -> float:
	return 0.25 if _flung > 0.0 else 0.5


func drive(delta: float) -> bool:
	_flung -= delta
	_spin = lerpf(_spin, 0.0, 1.0 - exp(-4.0 * delta))
	gliding = false
	if p.grounded:
		air = 1.0
		if fill > 0.0:
			fill = maxf(fill - delta * 4.0, 0.0)
	_bun.scale = Vector3.ONE * lerpf(1.0, 2.05, fill) * (1.0 + sin(Waves.time * 30.0) * 0.02 * fill)
	_gas.emitting = jet > 0.0
	Sfx.loop("wind", jet > 0.0 or (fill > 0.3 and not p.grounded), delta, 1.4 if jet > 0.0 else 0.6, -13.0 if jet > 0.0 else -28.0)
	if jet <= 0.0:
		return false
	_fly_jet(delta)
	return true


## Steigen, Gleiten und Aufwind in der Luft.
func lift(delta: float) -> bool:
	var held := Input.is_action_pressed("jump") and not p.frozen
	var v := p.velocity.y
	var draft := WindThings.lift_at(p.global_position)
	if draft > 0.0 and (held or fill > 0.1):
		fill = move_toward(fill, 1.0, delta * 3.0)
		air = 1.0
		p.velocity.y = move_toward(v, draft, 45.0 * delta)
		if not _lifted:
			Sfx.play("puff", 1.3, -8.0)
		_lifted = true
		return true
	_lifted = false
	if held and (v < 2.0 or fill > 0.02) and air > 0.0:
		if fill <= 0.02:
			Sfx.play("puff", 0.9, -8.0)
		fill = move_toward(fill, 1.0, delta / Tuning.PUFF_FILL_TIME)
		air -= delta / Tuning.PUFF_AIR
		p.velocity.y = move_toward(v, Tuning.PUFF_RISE * fill, 40.0 * delta)
		_suck(delta)
		return true
	if fill > 0.05:
		gliding = true
		if held: # Vorrat leer: langsam sinken
			fill = move_toward(fill, 0.45, delta * 0.4)
		p.velocity.y = maxf(v - Tuning.GRAVITY * 0.55 * delta, -lerpf(9.0, Tuning.PUFF_SINK, fill))
		return true
	return false


func whirl() -> bool:
	if p.grounded or fill < 0.12 or p.stomp != Player.Stomp.NONE:
		return false
	var power := fill
	var way := p.wish.normalized() if p.wish.length() > 0.25 else Vector3(sin(p.visual._yaw), 0, cos(p.visual._yaw))
	var cam := get_viewport().get_camera_3d() as FollowCamera
	var tilt := clampf((cam.pitch if cam else -0.4) + 0.62, -0.5, 0.95) # wer nach oben schaut, schießt nach oben
	_jet_dir = (way * cos(tilt) + Vector3.UP * sin(tilt)).normalized()
	_jet_speed = lerpf(Tuning.JET_SPEED.x, Tuning.JET_SPEED.y, power)
	jet = lerpf(Tuning.JET_TIME.x, Tuning.JET_TIME.y, power)
	fill = 0.0
	Sfx.play("jet", 1.25 - power * 0.35, -4.0)
	Juice.add_shake(0.15 + power * 0.15)
	Juice.rumble(0.5, 0.4, 0.3)
	Kit.ring(p.get_parent(), p.global_position + Vector3.UP * 0.6, Color(1, 0.97, 0.9), 2.0 + power * 2.5, 0.3)
	_blast(power)
	return true


func _fly_jet(delta: float) -> void:
	jet -= delta
	_spin += delta * 15.0
	if p.wish.length() > 0.3:
		var turn := (p.wish.normalized() + Vector3.UP * _jet_dir.y).normalized()
		_jet_dir = _jet_dir.slerp(turn, minf(Tuning.JET_STEER * delta, 1.0)).normalized() if _jet_dir.dot(turn) > -0.9 else _jet_dir
	var side := _jet_dir.cross(Vector3.UP).normalized()
	var wobble := side * sin(_spin * 1.3) * 2.0 + Vector3.UP * cos(_spin * 1.7) * 1.4
	p.velocity = _jet_dir * _jet_speed + wobble
	p.grounded = false
	p.surface = null
	p.whirl_left = 0.1
	p.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	p.move_and_slide()
	for w in Walkable.all:
		if w.edge_distance(p.global_position) > 0.0:
			var h := w.height(p.global_position)
			if p.global_position.y < h and p.global_position.y > h - 1.5:
				p.global_position.y = h
				_jet_dir.y = absf(_jet_dir.y)
	if p.is_on_wall():
		_jet_dir = _jet_dir.bounce(p.get_wall_normal()).normalized()
		Sfx.play("bonk", 1.2, -10.0)
	_gas.direction = -_jet_dir
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var foe := e as Enemy
		if foe and not foe.tossed and not foe.held and foe.global_position.distance_to(p.global_position) < 1.9:
			foe.blown(Vector3(_jet_dir.x, 0, _jet_dir.z).normalized(), 18.0)
			Juice.freeze(0.05)
	for n: Node3D in get_tree().get_nodes_in_group("windy"):
		n.wind(p.global_position, 3.2, delta * 2.2)
	p.visual.basis = Basis(Quaternion(Vector3.UP, Vector3.UP.slerp(_jet_dir, 0.7))) * Basis(_jet_dir, sin(_spin) * 0.25)
	if jet <= 0.0:
		p.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
		p.visual.basis = Basis.IDENTITY
		p.velocity = _jet_dir * _jet_speed * 0.55 + Vector3.UP * 2.0
		p.whirl_left = 0.0
		p._air_speed = Tuning.RUN_SPEED
		_flung = 0.9
		p.crest = null
	p._sense_ground(delta)
	p.teetering = false
	p.check_sea()


## Beim Aufblasen zieht der Sog leichte Gegner heran ...
func _suck(delta: float) -> void:
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var foe := e as Enemy
		if foe == null or foe.tossed or foe.held or foe.kind == "keks":
			continue
		var d := p.global_position - foe.global_position
		if d.length() < 8.0 and d.length() > 3.0:
			d.y = 0
			foe.global_position += d.normalized() * 4.5 * fill * delta


## ... und das Ablassen pustet alle ringsum weg.
func _blast(power: float) -> void:
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var foe := e as Enemy
		if foe == null or foe.tossed or foe.held:
			continue
		var d := foe.global_position - p.global_position
		if Vector2(d.x, d.z).length() < 2.5 + power * 2.5 and absf(d.y) < 5.0:
			d.y = 0
			foe.blown(d.normalized(), 9.0 + power * 12.0)


## Stampfer schickt eine Bö los: Aufwind auf dem Wellenkamm.
func stomped(power: float) -> void:
	var g := WindThings.Gust.new()
	g.power = power
	p.get_parent().add_child(g)
	g.global_position = p.global_position
	air = 1.0


func shields(_from: Vector3) -> bool:
	if fill > 0.5: # prall gefüllt federt er einen Treffer ab und verliert die Luft
		_jet_dir = (p.global_position - _from).normalized()
		fill = 0.0
		p.velocity = _jet_dir * 9.0 + Vector3.UP * 8.0
		_flung = 0.6
		Sfx.play("jet", 1.5, -6.0)
		return true
	return false


func pose() -> Dictionary:
	if p.grounded and fill < 0.1:
		return {}
	var wide := 1.3 + fill * 0.4
	return {"arm_l": Vector2(0, wide + sin(Waves.time * 9.0) * 0.12), "arm_r": Vector2(0, wide - sin(Waves.time * 9.0) * 0.12),
		"mood": PlayerVisual.Mood.STAR if jet > 0.0 else (PlayerVisual.Mood.FOCUS if fill > 0.7 else PlayerVisual.Mood.HAPPY)}


func camera(cam: FollowCamera, delta: float) -> bool:
	cam.pitch_range = Vector2(-1.25, 0.45)
	if p.grounded:
		return false
	var at := p.get_global_transform_interpolated().origin
	if jet > 0.0 or p.velocity.length() > 5.0:
		cam.follow_behind(p.velocity, 1.0 if jet > 0.0 else 0.5, delta)
	cam.orbit(at + Vector3.UP * 1.0 + p.velocity * 0.06, 10.5 + fill * 1.5, delta, {"wide": 64.0 + (14.0 if jet > 0.0 else 0.0), "quick": 9.0})
	return true
