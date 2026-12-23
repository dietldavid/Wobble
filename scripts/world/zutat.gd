class_name Zutat
extends Node3D
## Zutat, die ein besiegter Gegner hinterlässt. Hüpft heraus, wartet kurz und kommt dann zu Klecks.

var kind := ""
var _time := 0.0
var _vy := 7.0
var _drift := Vector3.ZERO
var _jar: Node3D


func _init(what: String) -> void:
	kind = what


func _ready() -> void:
	var color: Color = Balance.ZUTATEN[kind].color
	_jar = Node3D.new()
	add_child(_jar)
	Kit.candy(_jar, Kit.pillow(0.26, 0.42, 0.12), color, Vector3.ZERO, {"glow": 1.2, "rough": 0.1})
	Kit.candy(_jar, Kit.pillow(0.3, 0.14, 0.06), Color(1, 0.96, 0.9), Vector3(0, 0.42, 0), {"rough": 0.6})
	_drift = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 2.0


func _physics_process(delta: float) -> void:
	_time += delta
	_jar.rotation.y += delta * 4.0
	var p := Player.current
	if p == null:
		return
	if _time < 0.6:
		_vy -= 20.0 * delta
		global_position += (_drift + Vector3.UP * _vy) * delta
		return
	if p.dead:
		return
	var goal := p.global_position + Vector3.UP * 0.8
	global_position = global_position.move_toward(goal, (_time - 0.5) * 22.0 * delta)
	if global_position.distance_to(goal) < 0.7:
		Game.stock(kind)
		if Hud.current:
			Hud.current.got(kind)
		Sfx.play("ok", 1.25, -10.0)
		Kit.burst(get_parent(), global_position, Balance.ZUTATEN[kind].color, 10, 4.0, 0.08)
		queue_free()
