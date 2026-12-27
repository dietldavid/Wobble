class_name Riff
## Material der großen Wände unter Wasser (Terrassen, Schlucht): wie das von Konfekt, aber auch die Schattenseite hat
## Lichtlinien und helle Flanken. Sonst stünde sie als graue Fläche da.

static var _mat: ShaderMaterial


static func wet(node: GeometryInstance3D) -> GeometryInstance3D:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://shaders/becken/konfekt_riff.gdshader")
		_mat.set_shader_parameter("struktur", Konfekt.material().get_shader_parameter("struktur"))
	node.material_override = _mat
	return node


## Dasselbe für ein gebackenes Gelände aus Konfekt.land.
static func soak(land: Node) -> void:
	for part in land.find_children("*", "MeshInstance3D", true, false):
		wet(part as MeshInstance3D)
