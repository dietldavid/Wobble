class_name Gummidrop
extends Enemy
## Hüpft auf Klecks zu. Jede Landung schickt eine kleine Welle los, die Klecks reiten kann.

const HOP_EVERY := 2.4
const WAVE := 0.75

var _timer := 1.2
var _air := false


func _init(on: JellyIsland = null, wait := 1.2) -> void:
	super(on)
	_timer = wait


func _build() -> void:
	skin = Kit.model(body, "gummidrop", Color.WHITE, Vector3.ZERO, {"glow": 0.5, "rough": 0.14, "coat": 1.0})
	burst_color = Color(0.45, 0.2, 1.0)


func _behave(delta: float, player: Player) -> void:
	if _air:
		_vy -= 24.0 * delta
		global_position += (_dir * 3.6 + Vector3.UP * _vy) * delta
		if _vy < 0.0 and island.edge_distance(global_position) > 0.0 and global_position.y <= island.height(global_position):
			_air = false
			Waves.add(global_position, WAVE, false)
			Sfx.at("land", global_position, 0.7, -8.0)
			body.scale = Vector3(1.35, 0.6, 1.35)
		elif global_position.y < Tuning.SEA_Y:
			pop()
	else:
		global_position.y = island.height(global_position)
		if feels_wave():
			toss()
			return
		_timer -= delta
		if _timer < 0.35: # Ankündigung: duckt sich vor dem Sprung
			body.scale = body.scale.lerp(Vector3(1.25, 0.7, 1.25), 1.0 - exp(-14.0 * delta))
		if _timer <= 0.0:
			_timer = HOP_EVERY
			_hop(player)
	if _air or _timer >= 0.35:
		body.scale = body.scale.lerp(Vector3.ONE, 1.0 - exp(-7.0 * delta))


func _hop(player: Player) -> void:
	var to := _to(player)
	_dir = to.normalized() if to.length() < 15.0 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	if island.edge_distance(global_position + _dir * 4.0) < 1.5:
		_dir = (island.global_position - global_position)
		_dir.y = 0
		_dir = _dir.normalized()
	body.rotation.y = atan2(_dir.x, _dir.z)
	_vy = 7.0
	_air = true
