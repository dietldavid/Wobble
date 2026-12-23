class_name Gugelhupf
extends Walkable
## Wackelpudding-Trampolin: wirft Klecks hoch, nach einem Stampfer noch höher.

var radius := 1.3
var tall := 1.0
var color := Color(1.0, 0.75, 0.1)
var _wobble := Vector2.ZERO
var _mesh: MeshInstance3D
var _on: JellyIsland
var _rest_y := 0.0


func _init(power := 17.0, c := Color(1.0, 0.72, 0.08), on: JellyIsland = null) -> void:
	bounce = power
	color = c
	_on = on
	safe = false


func _ready() -> void:
	_rest_y = position.y
	var shape := Kit.cached("gugelhupf", func() -> Mesh:
		var prof: Array[Vector2] = [Vector2(0.001, 0.86), Vector2(0.45, 0.9), Vector2(0.75, 0.97), Vector2(0.95, 0.92), Vector2(1.07, 0.8),
				Vector2(1.15, 0.6), Vector2(1.24, 0.3), Vector2(1.3, 0.1), Vector2(1.28, 0.0), Vector2(0.001, 0.0)]
		return Kit.lathe(prof, 96, Vector2(12, 0.05)))
	_mesh = Kit.candy(self, shape, color, Vector3.ZERO, {"glow": 0.9, "rough": 0.12, "coat": 1.0})
	Kit.candy(_mesh, Kit.sphere(0.2), Color(0.85, 0.05, 0.15), Vector3(0, 0.95, 0))


func _physics_process(delta: float) -> void:
	if _on:
		position.y = _rest_y + Waves.lift(global_position.x, global_position.z, _on.wave_base())
	_wobble.y += (-_wobble.x * 260.0 - _wobble.y * 6.0) * delta
	_wobble.x += _wobble.y * delta
	_mesh.scale = Vector3(1 + _wobble.x * 0.6, 1 - _wobble.x, 1 + _wobble.x * 0.6)


func edge_distance(pos: Vector3) -> float:
	return radius - flat_distance(pos)


func height(_pos: Vector3) -> float:
	return global_position.y + tall


func touched(_pos: Vector3, _impact: float) -> void:
	_wobble.y += 9.0
	Sfx.play("boing", 1.0, -7.0)
