class_name Marshmallow
extends Walkable
## Weicher Block mit festen Wänden. Steht er auf Gelee, reitet er auf den Wellen mit.

var radius := 1.4
var tall := 1.3
var color := Color(1.0, 0.96, 0.95)
var _on: JellyIsland
var _rest_y := 0.0
var _squash := Vector2.ZERO
var _mesh: MeshInstance3D


func _init(r := 1.4, h := 1.3, c := Color(1.0, 0.96, 0.95), on: JellyIsland = null) -> void:
	radius = r
	tall = h
	color = c
	_on = on


func _ready() -> void:
	_rest_y = position.y
	_mesh = Kit.candy(self, Kit.pillow(radius, tall, minf(0.42, tall * 0.45)), color, Vector3.ZERO, {"rough": 0.75, "coat": 0.0, "glow": 0.25, "sugar_amount": 0.8})
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = tall + 0.4
	add_body(shape, Vector3(0, shape.height / 2 - 0.55, 0), LAYER_SOLID | LAYER_CAMERA)


func _physics_process(delta: float) -> void:
	if _on:
		position.y = _rest_y + Waves.lift(global_position.x, global_position.z, _on.wave_base()) * 0.7
	_squash.y += (-_squash.x * 220.0 - _squash.y * 11.0) * delta
	_squash.x += _squash.y * delta
	_mesh.scale = Vector3(1 + _squash.x * 0.5, 1 - _squash.x, 1 + _squash.x * 0.5)


func edge_distance(pos: Vector3) -> float:
	return radius - flat_distance(pos)


func height(_pos: Vector3) -> float:
	return global_position.y + tall * (1.0 - _squash.x)


func touched(_pos: Vector3, impact: float) -> void:
	_squash.y += 1.5 + impact * 3.0
	Sfx.play("squeak", 0.7, -20.0)
