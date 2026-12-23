class_name Pustewolke
extends Enemy
## Pustewolke: holt tief Luft und pustet alles in ihrer Richtung von der Kante. Zusehen, wohin
## sie zielt, und seitlich ausweichen. Eine Bö, das Davonschießen oder ein Sprung von oben hilft.

enum State { DRIFT, INHALE, BLOW, TIRED }

var state := State.DRIFT
var _time := 1.6
var _stream: CPUParticles3D
var _cheeks: Array[MeshInstance3D] = []


func _build() -> void:
	kind = "sahne"
	burst_color = Color(0.92, 0.95, 1.0)
	touch_radius = 1.2
	tall = 1.5
	bounce_power = 15.0
	var look := {"rough": 1.0, "coat": 0.0, "glow": 0.6, "sugar_amount": 0.4}
	skin = Kit.candy(body, Kit.sphere(0.85), Color(0.72, 0.8, 1.0), Vector3(0, 0.8, 0), look)
	for i in 6:
		var a := TAU * i / 6.0
		Kit.candy(skin, Kit.sphere(0.5), Color(0.8, 0.87, 1.0), Vector3(cos(a) * 0.72, 0.1 + 0.2 * sin(a * 2.0), sin(a) * 0.6 - 0.1), look)
	for x: float in [-0.28, 0.28]:
		Kit.candy(skin, Kit.sphere(0.11), Color(0.1, 0.08, 0.25), Vector3(x, 0.22, 0.88))
		_cheeks.append(Kit.candy(skin, Kit.sphere(0.2), Color(1, 0.55, 0.7), Vector3(x * 1.7, -0.05, 0.8), look))
	Kit.candy(skin, Kit.sphere(0.13), Color(0.3, 0.1, 0.3), Vector3(0, -0.1, 0.95))
	_stream = Kit.particles(Color(1, 1, 1), 60, 17.0, 0.16)
	_stream.direction = Vector3(0, 0, 1)
	_stream.spread = 9.0
	_stream.gravity = Vector3.ZERO
	_stream.lifetime = 0.7
	_stream.position = Vector3(0, 0.8, 1.0)
	_stream.emitting = false
	body.add_child(_stream)


func _behave(delta: float, player: Player) -> void:
	_time -= delta
	var to := player.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var hover := island.height(global_position) if island.edge_distance(global_position) > 0.0 else _home.y
	global_position.y = lerpf(global_position.y, hover + 0.5 + sin(Waves.time * 2.0) * 0.2, 1.0 - exp(-4.0 * delta))
	var puffed := 1.0
	match state:
		State.DRIFT:
			_face(flat, delta, 5.0)
			if _time <= 0.0 and flat.length() < 13.0 and absf(to.y) < 6.0 and Brawl.may(self, 2.2):
				_switch(State.INHALE, 0.95 * float(Balance.of("warn")))
				Sfx.at("puff", global_position, 0.8, -3.0)
		State.INHALE: # Ankündigung: bläht die Backen und hält die Richtung fest
			puffed = 1.35
			if _time > 0.3:
				_face(flat, delta, 5.0)
			if _time <= 0.0:
				_switch(State.BLOW, 1.0)
				Sfx.at("jet", global_position, 0.7, -3.0)
		State.BLOW:
			puffed = 0.9
			var ahead := body.global_basis.z
			var side := flat - ahead * flat.dot(ahead)
			if flat.dot(ahead) > 0.0 and flat.length() < 13.0 and side.length() < 2.0 and absf(to.y) < 3.0:
				var force := 60.0 if player.grounded else 42.0
				player.velocity += ahead * force * float(Balance.of("speed")) * delta
			for e: Node3D in get_tree().get_nodes_in_group("enemy"): # trifft auch die eigenen Leute
				var d := e.global_position - global_position
				if e != self and d.length() < 9.0 and d.normalized().dot(ahead) > 0.92:
					(e as Enemy).blown(ahead, 13.0)
			if _time <= 0.0:
				_switch(State.TIRED, 1.4 * float(Balance.of("pause")))
				Brawl.done(self)
		State.TIRED:
			puffed = 0.8
			if _time <= 0.0:
				_switch(State.DRIFT, 0.6)
	_stream.emitting = state == State.BLOW
	body.scale = body.scale.lerp(Vector3.ONE * puffed, 1.0 - exp(-7.0 * delta))
	for c in _cheeks:
		c.scale = Vector3.ONE * (1.7 if state == State.INHALE else 1.0)


func _switch(next: State, time: float) -> void:
	state = next
	_time = time
