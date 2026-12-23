class_name Brummer
extends Enemy
## Brummbonbon: kreist in der Luft und stürzt sich auf Klecks. Danach sitzt es kurz benommen
## am Boden. Von oben ist es ein Trampolin, ein Wellensprung spießt es von unten auf.

enum State { CIRCLE, AIM, DIVE, STUNNED, RISE }

const HIGH := 3.6

var state := State.CIRCLE
var _time := 1.5
var _angle := 0.0
var _wings: Array[Node3D] = []
var _target := Vector3.ZERO


func _build() -> void:
	skin = Kit.model(body, "brummer", Color.WHITE, Vector3.ZERO, {"rough": 0.2, "coat": 1.0})
	for x: float in [1.0, -1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(x * 0.12, 0.36, -0.1)
		hinge.rotation.y = 0.0 if x > 0 else PI
		body.add_child(hinge)
		Kit.model(hinge, "brummer_wing", Color.WHITE, Vector3.ZERO, {"glow": 0.8})
		_wings.append(hinge)
	burst_color = Color(1, 0.75, 0.1)
	kind = "honig"
	touch_radius = 0.95
	tall = 0.55
	bounce_power = 17.0
	_angle = global_position.x + global_position.z
	global_position.y = island.global_position.y + HIGH


func _behave(delta: float, player: Player) -> void:
	_time -= delta
	var to := _to(player)
	var floor_y := island.height(global_position) if island.edge_distance(global_position) > 0.0 else island.global_position.y
	var flap := 70.0 if state != State.STUNNED else 0.0
	for i in 2:
		_wings[i].rotation.z = sin(Waves.time * flap) * 0.7 * (1.0 if i == 0 else 1.0)
	match state:
		State.CIRCLE:
			_angle += delta * 0.9
			var goal := _home + Vector3(cos(_angle), 0, sin(_angle)) * 3.0
			goal.y = floor_y + HIGH + sin(Waves.time * 2.0) * 0.3
			global_position = global_position.lerp(goal, 1.0 - exp(-2.5 * delta))
			_face(to if to.length() < 14.0 else goal - global_position, delta)
			if _time <= 0.0 and to.length() < 10.0 and island.edge_distance(player.global_position) > 0.5:
				_switch(State.AIM, 0.7)
				Sfx.at("buzz", global_position, 1.0, -4.0)
		State.AIM: # Ankündigung: zittert und zieht hoch
			_face(to, delta, 14.0)
			global_position.y += delta * 0.9
			body.position.x = sin(_time * 70.0) * 0.06
			if _time <= 0.0:
				body.position.x = 0.0
				_target = player.global_position + Vector3.UP * 0.5
				_switch(State.DIVE, 0.8)
		State.DIVE:
			var step := _target - global_position
			global_position += step.normalized() * minf(15.0 * delta, step.length())
			skin.rotation.x = 0.7
			if step.length() < 0.3 or _time <= 0.0 or global_position.y < floor_y + 0.45:
				_switch(State.STUNNED, 1.5)
				Sfx.at("land", global_position, 1.0, -8.0)
		State.STUNNED:
			skin.rotation.x = lerpf(skin.rotation.x, 0.0, 0.1)
			global_position.y = lerpf(global_position.y, floor_y + 0.45, 1.0 - exp(-10.0 * delta))
			body.rotation.y += delta * 3.0
			if _time <= 0.0:
				_switch(State.RISE, 0.9)
		State.RISE:
			global_position.y = lerpf(global_position.y, floor_y + HIGH, 1.0 - exp(-3.0 * delta))
			if _time <= 0.0:
				_switch(State.CIRCLE, 1.4)


func _switch(next: State, time: float) -> void:
	state = next
	_time = time


func _contact(player: Player) -> void:
	var d := player.global_position - global_position
	if player.velocity.y > 7.0 and Vector2(d.x, d.z).length() < 1.2 and d.y < 0.2 and d.y > -2.0:
		pop() # von unten aufgespießt
	elif state != State.STUNNED or d.y > 0.0:
		super(player)
