class_name LittleChef
extends Node3D
## Geretteter Mini-Konditor: läuft in der Backstube herum, hüpft über Wellen, winkt Klecks zu.

var home: JellyIsland
var tone := Color(1, 0.3, 0.4)
var dancing := false

var _figure: MeshInstance3D
var _goal := Vector3.ZERO
var _wait := 0.0
var _up := 0.0
var _vy := 0.0
var _rng := RandomNumberGenerator.new()
var _keep := 0.0


func _init(on: JellyIsland, color: Color, seed_value: int, keep_out := 4.5) -> void:
	home = on
	tone = color
	_rng.seed = seed_value
	_keep = keep_out


func _ready() -> void:
	_figure = Kit.model(self, "konditor", tone)
	_wait = _rng.randf() * 3.0
	_goal = position


func _physics_process(delta: float) -> void:
	var p := Player.current
	var to := _goal - position
	to.y = 0
	var moving := to.length() > 0.2 and not dancing
	if dancing:
		if _up <= 0.0:
			_vy = 3.0 + _rng.randf()
		rotation.y += delta * 3.0
	elif p and p.global_position.distance_to(global_position) < 3.0:
		moving = false
		var d := p.global_position - global_position
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 0.1)
		if _up <= 0.0 and _rng.randf() < 0.02:
			_vy = 3.2
	elif moving:
		position += to.normalized() * 1.7 * delta
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 0.1)
	else:
		_wait -= delta
		if _wait <= 0.0:
			_wait = _rng.randf_range(0.5, 4.0)
			var spot := home.random_spot(_rng, 2.5)
			_goal = Vector3(spot.x, 0, spot.z) + Vector3(home.position.x, 0, home.position.z) * float(spot.length() < home.radius)
			if Vector2(_goal.x - home.position.x, _goal.z - home.position.z).length() < _keep:
				_goal = position
	if _up <= 0.0 and Waves.lift(global_position.x, global_position.z, home.wave_base()) > 0.4:
		_vy = 6.0
	_vy -= 18.0 * delta
	_up = maxf(_up + _vy * delta, 0.0)
	if _up == 0.0:
		_vy = 0.0
	position.y = home.height(global_position) + _up
	var step := sin(Waves.time * 14.0) * float(moving)
	_figure.rotation.z = step * 0.12
	_figure.position.y = absf(step) * 0.07
