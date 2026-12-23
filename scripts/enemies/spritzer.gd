class_name Spritzer
extends Enemy
## Sahnespritzer: steht fest und schießt Sahnekleckse im Bogen. Ein Ring zeigt, wo sie landen.
## Mit dem Schneebesen lassen sie sich zurückschlagen.

const EVERY := 2.7
const RANGE := 19.0

var _time := 1.0
var _squeeze := 0.0


func _build() -> void:
	skin = Kit.model(body, "spritzer", Color.WHITE, Vector3.ZERO, {"rough": 0.4, "coat": 0.4})
	Kit.swirl(0.42, 0.6) # Netz der Kleckse schon beim Laden berechnen
	burst_color = Color(1, 0.95, 0.9)
	kind = "sahne"
	touch_radius = 1.05
	tall = 1.6


func _behave(delta: float, player: Player) -> void:
	global_position.y = island.height(global_position)
	var to := _to(player)
	_face(to, delta, 5.0)
	_squeeze = lerpf(_squeeze, 0.0, 1.0 - exp(-9.0 * delta))
	if to.length() < RANGE and absf(player.global_position.y - global_position.y) < 9.0:
		_time -= delta
	if _time < 0.5: # Ankündigung: zieht sich zusammen
		_squeeze = lerpf(_squeeze, 0.28, 1.0 - exp(-10.0 * delta))
	if _time <= 0.0:
		_time = EVERY
		_squeeze = -0.3
		_shoot(player)
	body.scale = Vector3(1 + _squeeze * 0.6, 1 - _squeeze, 1 + _squeeze * 0.6)


func _shoot(player: Player) -> void:
	var blob := CreamBlob.new()
	blob.owner_enemy = self
	get_parent().add_child(blob)
	var from := global_position + Vector3.UP * 0.9 + body.global_basis.z * 0.8
	var lead := Vector3(player.velocity.x, 0, player.velocity.z) * 0.55
	var goal := player.global_position + lead
	var under := Walkable.below(goal + Vector3.UP, 1.0)
	goal.y = under.height(goal) if under else player.global_position.y
	blob.launch(from, goal, 1.15)
	Sfx.at("squirt", global_position, 1.0, -4.0)
