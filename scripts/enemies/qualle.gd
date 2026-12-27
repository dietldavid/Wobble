class_name Qualle
extends Enemy
## Brausequalle: schwebt unter Wasser auf Klecks zu, bläht sich auf und entlädt prickelnde
## Brause. Eine Druckwelle schiebt sie weg - am besten in Stacheln. Benommen platzt sie beim Schub.

enum State { DRIFT, SWELL, ZAP, STUNNED }

const ZAP := 3.4

var state := State.DRIFT
var _time := 1.5
var _v := Vector3.ZERO
var _arms: Array[MeshInstance3D] = []


func _build() -> void:
	kind = "brause"
	burst_color = Color(0.4, 0.95, 0.85)
	touch_radius = 1.0
	tall = 1.0
	add_to_group("pulse")
	skin = Kit.candy(body, Kit.cached("qualle", func() -> Mesh:
		var prof: Array[Vector2] = [Vector2(0.001, 0.95), Vector2(0.4, 0.86), Vector2(0.7, 0.55), Vector2(0.85, 0.1), Vector2(0.74, 0.0), Vector2(0.45, 0.12), Vector2(0.001, 0.2)]
		return Kit.lathe(prof, 40, Vector2(10, 0.03))), Color(0.3, 0.9, 0.8), Vector3.ZERO, {"rough": 0.08, "glow": 0.9})
	for x: float in [-0.24, 0.24]:
		Kit.candy(skin, Kit.sphere(0.12), Color(0.1, 0.03, 0.15), Vector3(x, 0.4, 0.74))
	for i in 7:
		var a := TAU * i / 7.0
		var line := PackedVector3Array()
		for k in 9:
			line.append(Vector3(sin(k * 0.9) * 0.1, -k * 0.15, 0))
		var arm := Kit.candy(body, Kit.cached("qualle_arm", func() -> Mesh: return Kit.tube(line, 0.06, 6)), Color(1, 0.6, 0.85), Vector3(cos(a) * 0.45, 0.1, sin(a) * 0.45), {"glow": 0.8})
		arm.rotation.y = a
		_arms.append(arm)


func _behave(delta: float, player: Player) -> void:
	_time -= delta
	var to := player.global_position + Vector3.UP * 0.6 - global_position
	var pool := Water.here(global_position)
	for i in _arms.size():
		_arms[i].rotation.x = sin(Waves.time * 4.0 + i) * 0.35
	var glow := 0.9
	match state:
		State.DRIFT:
			var want := to.normalized() * 2.4 * float(Balance.of("speed")) if to.length() < 14.0 else (_home - global_position).limit_length(1.0)
			_v = _v.lerp(want + Vector3.UP * sin(Waves.time * 2.5) * 0.6, 1.0 - exp(-1.5 * delta))
			body.scale = body.scale.lerp(Vector3(1 + sin(Waves.time * 5.0) * 0.08, 1 - sin(Waves.time * 5.0) * 0.08, 1 + sin(Waves.time * 5.0) * 0.08), 1.0 - exp(-8.0 * delta))
			if to.length() < 4.0 and _time <= 0.0 and Brawl.may(self, 1.6):
				_switch(State.SWELL, 0.9 * float(Balance.of("warn")))
				Sfx.at("windup", global_position, 1.3, -3.0)
		State.SWELL: # Ankündigung: bläht sich auf und glüht
			_v = _v.lerp(Vector3.ZERO, 1.0 - exp(-4.0 * delta))
			body.scale = body.scale.lerp(Vector3.ONE * 1.55, 1.0 - exp(-4.0 * delta))
			glow = 2.0 + 2.0 * sin(_time * 40.0)
			if _time <= 0.0:
				_switch(State.ZAP, 0.35)
				Kit.ring(get_parent(), global_position, Color(0.6, 1, 0.9), ZAP, 0.3)
				Kit.burst(get_parent(), global_position, Color(0.7, 1, 0.95), 50, 11.0, 0.11)
				Sfx.at("fizz", global_position, 1.0, 0.0)
				if to.length() < ZAP:
					player.hurt(global_position)
		State.ZAP:
			body.scale = body.scale.lerp(Vector3.ONE * 0.8, 1.0 - exp(-12.0 * delta))
			if _time <= 0.0:
				_switch(State.DRIFT, 2.0 * float(Balance.of("pause")))
		State.STUNNED:
			body.rotation.z += delta * 6.0
			_v = _v.lerp(Vector3.ZERO, 1.0 - exp(-0.9 * delta))
			if _time <= 0.0:
				body.rotation.z = 0.0
				_switch(State.DRIFT, 0.8)
	_shine(glow)
	global_position += _v * delta
	var zone := ViewZone.at(global_position)
	if zone:
		global_position = global_position.lerp(zone.hold(global_position), 1.0 - exp(-5.0 * delta))
	if state == State.STUNNED and _v.length() > 6.0 and _knock():
		return
	if pool:
		global_position.y = minf(global_position.y, pool.global_position.y - 1.6)
	global_position.y = maxf(global_position.y, island.height(global_position) + 1.0)
	if _v.length() > 4.0:
		for s: Node3D in get_tree().get_nodes_in_group("spikes"):
			if s.global_position.distance_to(global_position) < 2.8:
				Juice.freeze(0.05)
				pop()
				return


func _shine(glow: float) -> void:
	skin.set_instance_shader_parameter("glow", glow)


## Angestoßene Qualle trifft eine andere: beide platzen, eine starke steckt es einmal weg.
func _knock() -> bool:
	for o: Node in get_tree().get_nodes_in_group("enemy"):
		var q := o as Qualle
		if q == null or q == self or q.is_queued_for_deletion() or q.global_position.distance_to(global_position) > 2.1:
			continue
		Juice.freeze(0.06)
		Juice.add_shake(0.2)
		if q.strong:
			q.strong = false
			q.pulsed(global_position, 0.6)
		else:
			q.pop()
		pop()
		return true
	return false


func _switch(next: State, time: float) -> void:
	state = next
	_time = time


func pulsed(from: Vector3, strength: float) -> void:
	_v = (global_position - from).normalized() * (6.0 + 13.0 * strength) * (0.65 if strong else 1.0)
	_switch(State.STUNNED, 2.2)
	Brawl.done(self)
	Sfx.at("bubble", global_position, 0.7, -4.0)


func _contact(player: Player) -> void:
	if (player.global_position + Vector3.UP * 0.6).distance_to(global_position + Vector3.UP * 0.4) > 1.5:
		return
	if player.whirl_left > 0.0 or player.surfing:
		if state == State.STUNNED or player.surfing:
			Juice.freeze(0.05)
			pop()
		else: # abgeprallt
			_v = (global_position - player.global_position).normalized() * 6.0
			Sfx.play("bonk", 1.5, -10.0)
	elif state != State.STUNNED:
		player.hurt(global_position)


func whirled(_from: Vector3) -> void:
	pass


func stomped_at(_pos: Vector3) -> void:
	pass
