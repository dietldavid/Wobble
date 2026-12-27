class_name Grund
extends Walkable
## Weicher Meeresgrund aus einer Höhenformel: trägt Klecks beim Tauchen und hält die Kamera auf.

var area: Rect2 ## x, z
var _f: Callable ## (x, z) -> Höhe in der Welt


func _init(rect: Rect2, shape_at: Callable, tone := Color(0.98, 0.82, 0.6), low_tone := Color(0.35, 0.55, 0.75), cell := 1.6) -> void:
	area = rect
	_f = shape_at
	safe = false
	var mesh := Kit.surface(int(rect.size.x / cell), int(rect.size.y / cell), func(u: float, v: float) -> Vector3:
		var x := rect.position.x + u * rect.size.x
		var z := rect.end.y - v * rect.size.y # so zeigt die Fläche nach oben
		return Vector3(x, _f.call(x, z), z), func(u: float, v: float) -> Color:
		var x := rect.position.x + u * rect.size.x
		var z := rect.end.y - v * rect.size.y # so zeigt die Fläche nach oben
		return tone.lerp(low_tone, clampf(0.5 + 0.5 * sin(x * 0.4 + sin(z * 0.3) * 2.0), 0.0, 1.0) * 0.35))
	Teig.part(self, mesh, Color(0, 0, 0, 0), Teig.SAND)
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	add_body(shape, Vector3.ZERO, LAYER_CAMERA)


func edge_distance(pos: Vector3) -> float:
	return minf(minf(pos.x - area.position.x, area.end.x - pos.x), minf(pos.z - area.position.y, area.end.y - pos.z))


func height(pos: Vector3) -> float:
	return _f.call(pos.x, pos.z)
