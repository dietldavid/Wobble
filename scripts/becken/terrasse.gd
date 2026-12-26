class_name Terrasse
extends Walkable
## Rechteckiges Podest quer im Becken: oben begehbar (Gegner dürfen darauf stehen), an den Seiten fest.
## Vorn stehen Kandissäulen, oben liegt ein heller Rand.

var size: Vector3 ## Breite, Höhe, Tiefe


## top = Mitte der Oberseite (Welt)
func _init(top: Vector3, area: Vector3, tones: Array[Color], rim := Color(1, 0.96, 0.9)) -> void:
	position = top
	size = area
	step_sound = "step"
	var box := BoxShape3D.new()
	box.size = Vector3(area.x, area.y - 0.12, area.z)
	add_body(box, Vector3(0, -area.y / 2.0 - 0.06, 0), LAYER_SOLID | LAYER_CAMERA)
	var block := BoxMesh.new()
	block.size = Vector3(area.x, area.y - 0.3, area.z - 0.6)
	Kit.candy(self, Kit.uncolored(block), tones[0], Vector3(0, -area.y / 2.0 - 0.15, 0), {"rough": 0.3})
	var lid := BoxMesh.new()
	lid.size = Vector3(area.x, 0.34, area.z)
	Kit.candy(self, Kit.uncolored(lid), rim, Vector3(0, -0.17, 0), {"rough": 0.45, "sugar_amount": 0.8})
	var n := int(area.x / 2.6)
	for side: float in [1.0, -1.0]:
		for i in n:
			var x := -area.x / 2.0 + (i + 0.5) * area.x / n
			var low := 0.5 + 1.1 * absf(sin(i * 1.9 + position.z + side)) # Säulen enden verschieden hoch wie Orgelpfeifen
			var pole := Kit.candy(self, Kit.cached("kandissaeule", func() -> Mesh: return Kit.cyl(1.0, 1.0, 1.0)), tones[(i + int(side + 1.0)) % tones.size()],
					Vector3(x, (-area.y - low) / 2.0, side * (area.z / 2.0 - 0.35)), {"rough": 0.12, "coat": 1.0, "sugar_amount": 0.4})
			pole.scale = Vector3(area.x / n * 0.56, area.y - low, 0.75)


func edge_distance(pos: Vector3) -> float:
	var d := (pos - global_position).abs()
	return minf(size.x / 2.0 - d.x, size.z / 2.0 - d.z)


func height(_pos: Vector3) -> float:
	return global_position.y
