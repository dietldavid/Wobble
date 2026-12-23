class_name Munkel
extends Enemy
## Lakritzmunkel: lichtscheu. Schleicht im Dunkeln heran, nur die Augen verraten ihn. Licht
## treibt ihn vor sich her - am besten in eine Fallgrube. Ein Blitz mitten im Sprung erledigt ihn.

enum State { CREEP, WARN, POUNCE, FLEE, REST }

var state := State.CREEP
var _time := 1.0
var _eyes: Array[MeshInstance3D] = []
var _side := 1.0


func _build() -> void:
	kind = "lakritz"
	burst_color = Color(0.4, 0.2, 0.6)
	touch_radius = 0.95
	tall = 1.1
	skin = Kit.candy(body, Kit.swirl(0.75, 1.25), Color(0.05, 0.02, 0.07), Vector3.ZERO, {"rough": 0.12, "coat": 1.0})
	for x: float in [-0.2, 0.2]:
		var eye := Kit.candy(body, Kit.sphere(0.12), Color(1, 0.9, 0.4), Vector3(x, 0.62, 0.52), {"glow": 6.0})
		eye.scale.y = 1.4
		_eyes.append(eye)
	_side = 1.0 if randf() < 0.5 else -1.0


func _behave(delta: float, player: Player) -> void:
	_time -= delta
	var lamp := player.form as LampForm
	var to := _to(player)
	var lit := lamp != null and lamp.lights(global_position)
	var red := false
	var step := Vector3.ZERO
	match state:
		State.CREEP:
			_face(to, delta, 6.0)
			if lit:
				_switch(State.FLEE, 0.7)
				Sfx.at("squeak", global_position, 1.6, -8.0)
			elif to.length() < 16.0:
				# nicht frontal: seitlich um den Lichtkegel herum
				var around := to.normalized().cross(Vector3.UP) * _side
				step = (to.normalized() * (1.0 if to.length() > 4.5 else 0.0) + around * 0.7).normalized() * 3.4 * float(Balance.of("speed"))
				if _time <= 0.0 and to.length() < 5.5 and Brawl.may(self, 1.6):
					_switch(State.WARN, 0.7 * float(Balance.of("warn")))
					Sfx.at("growl", global_position, 1.5, -5.0)
		State.WARN: # Ankündigung: Augen glühen rot, er duckt sich
			red = true
			_face(to, delta, 12.0)
			body.scale = body.scale.lerp(Vector3(1.25, 0.65, 1.25), 1.0 - exp(-12.0 * delta))
			if lit:
				_switch(State.FLEE, 1.0)
				Brawl.done(self)
			elif _time <= 0.0:
				_dir = to.normalized()
				_vy = 6.5
				_switch(State.POUNCE, 1.5)
		State.POUNCE:
			red = true
			_vy -= 20.0 * delta
			global_position += (_dir * 8.5 + Vector3.UP * _vy) * delta
			if lamp and lamp.flash > 0.0 and to.length() < 5.0:
				Juice.freeze(0.06)
				pop()
				return
			if _vy < 0.0 and global_position.y <= island.height(global_position):
				_switch(State.REST, 0.9 * float(Balance.of("pause")))
		State.FLEE:
			step = -to.normalized() * 7.0
			_face(step, delta, 14.0)
			if lit:
				_time = maxf(_time, 0.5)
			if _time <= 0.0:
				_side = -_side
				_switch(State.CREEP, 1.4 * float(Balance.of("pause")))
		State.REST:
			if lit:
				_switch(State.FLEE, 0.8)
			elif _time <= 0.0:
				_switch(State.CREEP, 0.6)
	if state != State.WARN:
		body.scale = body.scale.lerp(Vector3.ONE, 1.0 - exp(-8.0 * delta))
	if step != Vector3.ZERO:
		var next := global_position + step * delta
		if island.edge_distance(next) > 0.8:
			global_position = next
	if state != State.POUNCE:
		global_position.y = island.height(global_position)
	for e in _eyes:
		e.set_instance_shader_parameter("tint", Color(1, 0.1, 0.05) if red else Color(1, 0.9, 0.4))


func _switch(next: State, time: float) -> void:
	state = next
	_time = time


## Schneebesen und Sprung: er zerfließt und sammelt sich woanders.
func whirled(from: Vector3) -> void:
	if state == State.FLEE:
		return
	global_position += _away(from) * 2.5
	_switch(State.FLEE, 0.9)
	Kit.burst(get_parent(), global_position, burst_color, 12, 4.0)


func jumped_on(player: Player) -> void:
	whirled(player.global_position)


func stomped_at(pos: Vector3) -> void:
	if pos.distance_to(global_position) < 2.0:
		whirled(pos)
