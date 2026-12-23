class_name Baronesse
extends Node3D
## Baronesse Baiser, Mini-Boss. Drei Phasen, jede läuft gleich ab:
##   1. Stampfringe mit Stacheln - drüberspringen
##   2. Baiserbombe auf eine markierte Stelle - ihre goldene Welle trägt Klecks nach oben
##   3. Sie ist außer Puste, die Zuckerglashaube ist weg - von oben treffen
## Trifft man nicht rechtzeitig, beginnt die Phase von vorn.

signal hit(left: int)
signal beaten
signal said(text: String)

enum State { WAIT, WIND, RINGS, AIM, THROW, TIRED, HURT, GONE }

const LIVES := 3
const GLASS := Vector3(2.8, 4.2, 2.8)
const SIZE := 1.3
const TOP := 5.9 ## ab dieser Höhe über dem Boden zählt ein Treffer von oben
const RINGS := [1, 2, 3]
const BOMBS := [1, 1, 2]
const TIRED_TIME := [9.0, 8.0, 7.5]

var island: JellyIsland
var state := State.WAIT
var lives := LIVES
var shielded := true
var harmless := false ## Tests

var _time := 1.5
var _left := 0
var _spin := 0.0
var _hop := 0.0
var _hop_speed := 0.0
var _goal := Vector3.ZERO
var _turn: Node3D
var _body: MeshInstance3D
var _head: MeshInstance3D
var _arms: Array[Node3D] = []
var _glass: MeshInstance3D
var _solid: StaticBody3D
var _squash := Vector2.ZERO
var _awake := false
var _round := 0


func _init(on: JellyIsland) -> void:
	island = on


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("boss")
	Kit.swirl(1.0, 1.4) # Netz der Bombe schon beim Laden berechnen
	_goal = position
	_turn = Node3D.new()
	_turn.scale = Vector3.ONE * SIZE
	add_child(_turn)
	Kit.candy(_turn, Kit.pillow(1.9, 0.45, 0.2), Color(1, 0.9, 0.95), Vector3(0, -0.1, 0), {"rough": 0.4})
	_body = Kit.model(_turn, "baronesse_body", Color.WHITE, Vector3(0, 0.3, 0), {"rough": 0.45, "coat": 0.4})
	_head = Kit.model(_body, "baronesse_head", Color.WHITE, Vector3(0, 2.68, 0), {"rough": 0.4, "coat": 0.5})
	for x: float in [1.0, -1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(x * 0.42, 2.45, 0)
		_body.add_child(arm)
		Kit.model(arm, "baronesse_arm", Color.WHITE, Vector3.ZERO, {"rough": 0.4}).scale.x = x
		_arms.append(arm)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bubble.gdshader")
	m.set_shader_parameter("tone", Color(1.0, 0.7, 0.9))
	_glass = Kit.part(self, Kit.sphere(1.0), m, Vector3(0, 3.0, 0), GLASS)
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shape := CylinderShape3D.new()
	shape.radius = 1.8
	shape.height = 5.0
	_solid = StaticBody3D.new()
	_solid.collision_layer = Walkable.LAYER_SOLID
	_solid.collision_mask = 0
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 2.1
	_solid.add_child(col)
	add_child(_solid)


func wake() -> void:
	_awake = true
	_switch(State.WAIT, 1.0)


func phase() -> int:
	return LIVES - lives


func _switch(next: State, time: float) -> void:
	state = next
	_time = time


func _physics_process(delta: float) -> void:
	_animate(delta)
	var p := Player.current
	if not _awake or p == null or state == State.GONE:
		return
	_time -= delta
	var n := mini(phase(), 2)
	match state:
		State.WAIT:
			_move(delta)
			if _time <= 0.0:
				_left = RINGS[n]
				_round += 1
				if _round == 1:
					said.emit("Baronesse Baiser: „Spring, du Blechlöffel!“")
				_switch(State.WIND, 1.0)
				Sfx.play("charge", 1.0, -12.0)
		State.WIND: # Ankündigung: hüpft hoch und schwebt kurz
			if _hop <= 0.0 and _hop_speed == 0.0 and _time < 0.75:
				_hop_speed = 9.0
			if _hop_speed < 0.0 and _hop <= 0.0:
				_land_ring()
		State.RINGS:
			if _time <= 0.0:
				if _left > 0:
					_switch(State.WIND, 0.8)
				else:
					_left = BOMBS[n]
					_switch(State.AIM, 0.6)
		State.AIM:
			if _time <= 0.0:
				_throw(p)
		State.THROW:
			if _time <= 0.0:
				if _left > 0:
					_switch(State.AIM, 0.5)
				else:
					shielded = false
					Sfx.play("glass", 0.8, -6.0)
					Kit.burst(get_parent(), global_position + Vector3.UP * 3.0, Color(1, 0.8, 0.95), 40, 8.0)
					_switch(State.TIRED, TIRED_TIME[n])
					said.emit("Sie ist außer Puste! Auf der goldenen Welle nach oben und von oben drauf!")
		State.TIRED:
			if n == 2: # letzte Phase: gleitet langsam weiter
				_move(delta * 0.5)
			if _time <= 0.0:
				shielded = true
				Sfx.play("laugh", 1.0, -6.0)
				_switch(State.WAIT, 1.2)
		State.HURT:
			_move(delta)
			if _time <= 0.0:
				_switch(State.WAIT, 0.6)
	if not p.dead and state != State.HURT:
		_contact(p)


func _move(delta: float) -> void:
	var to := _goal - position
	to.y = 0
	if to.length() > 0.05:
		position += to.normalized() * minf(5.0 * delta, to.length())


func _land_ring() -> void:
	_hop = 0.0
	_hop_speed = 0.0
	_squash.y += 7.0
	_left -= 1
	var w := Waves.add(Vector3(global_position.x, island.wave_base(), global_position.z), 1.1, false, 7.5 + phase() * 0.6)
	w.harm = true
	Kit.burst(get_parent(), global_position, Color(1, 0.3, 0.4), 30, 9.0)
	Sfx.play("boom", 1.3, -5.0)
	Juice.add_shake(0.25)
	Juice.rumble(0.3, 0.5, 0.2)
	_switch(State.RINGS, 0.45 if _left > 0 else 2.3)


func _throw(p: Player) -> void:
	_left -= 1
	# Die Bombe landet hinter Klecks, damit ihre Welle ihn zur Baronesse trägt.
	var out := p.global_position - global_position
	out.y = 0
	out = out.normalized() if out.length() > 0.5 else Vector3.BACK
	var spot := p.global_position + out * 3.2
	spot.y = global_position.y
	var limit := maxf(island.edge_distance(spot), -8.0)
	if limit < 1.6:
		spot -= out * (1.6 - limit)
	var bomb := MeringueBomb.new(island, 2.2)
	get_parent().add_child(bomb)
	bomb.launch(global_position + Vector3.UP * 4.8, spot, 1.5)
	Sfx.play("squirt", 0.7, -5.0)
	_squash.y += 3.0
	_switch(State.THROW, 1.6)


func _contact(p: Player) -> void:
	var d := p.global_position - global_position
	var flat := Vector2(d.x, d.z).length()
	if flat > 2.7 or d.y > 8.0:
		return
	if d.y > TOP - 1.4 and p.velocity.y < 1.0 and flat < 2.5:
		var away := Vector3(d.x, 0, d.z).normalized() if flat > 0.2 else Vector3.BACK
		p.bounce(13.0)
		p.velocity.x = away.x * 9.0
		p.velocity.z = away.z * 9.0
		if shielded:
			Sfx.play("clang", 1.0, -4.0)
			_squash.y += 2.0
		else:
			_take_hit()
	elif flat < 2.4 and d.y < 3.0 and not harmless:
		p.hurt(global_position)


func _take_hit() -> void:
	lives -= 1
	shielded = true
	_spin = 1.0
	_squash.y += 12.0
	Waves.active = Waves.active.filter(func(w: Waves.Wave) -> bool: return not w.harm)
	Kit.confetti(get_parent(), global_position + Vector3.UP * 6.0, 100)
	Kit.ring(get_parent(), global_position + Vector3.UP * 3.5, Color(1, 0.9, 0.5), 5.0)
	Sfx.play("super", 0.8, -3.0)
	Sfx.play("glass", 1.1, -6.0)
	Juice.freeze(0.14)
	Juice.add_shake(0.5)
	Juice.rumble(0.8, 0.8, 0.4)
	Music.excite(4.0)
	hit.emit(lives)
	if lives <= 0:
		_switch(State.GONE, 0.0)
		beaten.emit()
		return
	# weicht an eine andere Stelle aus
	var a := phase() * 2.3 + 0.6
	_goal = island.position + Vector3(cos(a), 0, sin(a)) * island.radius * 0.36
	_goal.y = position.y
	said.emit(["", "Baronesse Baiser: „Meine Frisur! Zwei Ringe für dich!“", "Baronesse Baiser: „Jetzt wird aufgeschlagen!“"][phase()])
	_switch(State.HURT, 2.4)


func whirled(_from: Vector3) -> void:
	pass


func stomped_at(_pos: Vector3) -> void:
	pass


func _animate(delta: float) -> void:
	if _hop_speed != 0.0 or _hop > 0.0:
		_hop += _hop_speed * delta
		_hop_speed -= 26.0 * delta
	position.y = island.wave_base() + maxf(_hop, 0.0) + 0.25
	var p := Player.current
	if p and _spin <= 0.0 and state != State.GONE:
		var d := p.global_position - global_position
		_turn.rotation.y = lerp_angle(_turn.rotation.y, atan2(d.x, d.z), 1.0 - exp(-5.0 * delta))
	if _spin > 0.0:
		_spin -= delta * 0.6
		_turn.rotation.y += _spin * 26.0 * delta
	_squash.y += (-_squash.x * 150.0 - _squash.y * 7.0) * delta
	_squash.x += _squash.y * delta
	var s := clampf(_squash.x, -0.3, 0.4)
	_turn.scale = Vector3(1 + s * 0.5, 1 - s, 1 + s * 0.5) * SIZE
	var t := Waves.time
	var tired := state == State.TIRED
	var arm := Vector2(sin(t * 2.0) * 0.15, 0.25)
	if state == State.WIND:
		arm = Vector2(0, 2.4)
	elif state == State.AIM:
		arm = Vector2(-2.7, 0.2)
	elif tired:
		arm = Vector2(0.25 * sin(t * 6.0), 0.1)
	for i in 2:
		_arms[i].rotation.x = lerpf(_arms[i].rotation.x, arm.x, 0.12)
		_arms[i].rotation.z = lerpf(_arms[i].rotation.z, arm.y * (1.0 if i == 0 else -1.0), 0.12)
	_head.rotation.x = lerpf(_head.rotation.x, 0.4 + sin(t * 6.0) * 0.12 if tired else 0.0, 0.1)
	_body.rotation.z = sin(t * 1.6) * 0.04
	_body.set_instance_shader_parameter("flash", maxf(_spin, 0.0) * 0.5)
	var show := 1.0 if shielded and state != State.GONE else 0.0
	_glass.scale = _glass.scale.lerp(GLASS * maxf(show, 0.01), 1.0 - exp(-12.0 * delta))
	_glass.visible = _glass.scale.x > 0.1


## Abgang: wirbelt davon.
func fly_away() -> void:
	_solid.queue_free()
	var t := create_tween()
	t.tween_property(_turn, "position", Vector3(0, 1.5, 0), 0.8)
	t.tween_property(_turn, "position", Vector3(-30, 45, -70), 2.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(_turn, "rotation:z", TAU * 4.0, 2.6)
	t.tween_callback(queue_free)
