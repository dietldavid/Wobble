class_name Hills
extends Walkable
## Rechteckiges Gelände mit frei wählbarer Höhe: Hügel, Täler, Hallenböden, Eisflächen.
## Wellen folgen dem Boden bergauf und bergab. Logik und Netz benutzen dasselbe Raster.

const JELLY := preload("res://shaders/jelly.gdshader")

var size := Vector2(60, 60)
var shape_of: Callable ## (x, z) lokal -> Höhe
var step := 0.6
var shader: Shader = JELLY
var top := Color(1.0, 0.25, 0.45)
var deep := Color(0.6, 0.02, 0.2)
var material: ShaderMaterial

var _nx := 0
var _nz := 0
var _h := PackedFloat32Array()


func _init(area: Vector2, f: Callable, color_top := Color(0.35, 0.85, 0.12), color_deep := Color(0.03, 0.34, 0.06)) -> void:
	size = area
	shape_of = f
	top = color_top
	deep = color_deep
	carries_waves = true
	soft = true


func _ready() -> void:
	_nx = int(size.x / step)
	_nz = int(size.y / step)
	_h.resize((_nx + 1) * (_nz + 1))
	for j in _nz + 1:
		for i in _nx + 1:
			_h[j * (_nx + 1) + i] = shape_of.call(i * size.x / _nx - size.x / 2, j * size.y / _nz - size.y / 2)
	material = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("color_top", top)
	material.set_shader_parameter("color_deep", deep)
	material.set_shader_parameter("base_y", wave_base())
	material.set_shader_parameter("gain", gain)
	Waves.register(material)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh()
	mi.material_override = material
	mi.extra_cull_margin = 4.0
	add_child(mi)
	_ground_body()


func _exit_tree() -> void:
	super()
	if material:
		Waves.unregister(material)


func wave_base() -> float:
	return Waves.TERRAIN + 1.0


func set_dent(pos: Vector3, amount: float) -> void:
	material.set_shader_parameter("dent", Vector4(pos.x, pos.z, amount, 0))


func edge_distance(pos: Vector3) -> float:
	var x := size.x / 2 - absf(pos.x - global_position.x)
	var z := size.y / 2 - absf(pos.z - global_position.z)
	return minf(x, z)


func height(pos: Vector3) -> float:
	return rest(pos) + (Waves.idle(pos.x, pos.z) + Waves.lift(pos.x, pos.z, wave_base())) * gain


## Höhe ohne Wellen.
func rest(pos: Vector3) -> float:
	var fx := clampf((pos.x - global_position.x) / size.x + 0.5, 0.0, 0.99999) * _nx
	var fz := clampf((pos.z - global_position.z) / size.y + 0.5, 0.0, 0.99999) * _nz
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var row := _nx + 1
	var a := _h[j * row + i]
	var b := _h[j * row + i + 1]
	var c := _h[(j + 1) * row + i]
	var d := _h[(j + 1) * row + i + 1]
	# dieselben zwei Dreiecke wie im Netz
	var y := a + (b - a) * u + (c - a) * v if u + v <= 1.0 else d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)
	return global_position.y + y


func _mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	var row := _nx + 1
	var dx := size.x / _nx
	var dz := size.y / _nz
	for j in _nz + 1:
		for i in row:
			var h := _h[j * row + i]
			verts.append(Vector3(i * dx - size.x / 2, h, j * dz - size.y / 2))
			var sx := (_h[j * row + mini(i + 1, _nx)] - _h[j * row + maxi(i - 1, 0)]) / (2.0 * dx)
			var sz := (_h[mini(j + 1, _nz) * row + i] - _h[maxi(j - 1, 0) * row + i]) / (2.0 * dz)
			normals.append(Vector3(-sx, 1, -sz).normalized())
			colors.append(Color(1, 0, 0))
	for j in _nz:
		for i in _nx:
			var p := j * row + i
			var q := p + row
			index.append_array([p, p + 1, q, p + 1, q + 1, q])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Grober Körper knapp unter dem Boden, nur für die Kamera.
func _ground_body() -> void:
	var n := 3.0
	var cx := maxi(int(size.x / n), 2)
	var cz := maxi(int(size.y / n), 2)
	var faces := PackedVector3Array()
	var at := func(i: int, j: int) -> Vector3:
		var pos := Vector3(i * size.x / cx - size.x / 2, 0, j * size.y / cz - size.y / 2)
		pos.y = rest(global_position + pos) - global_position.y - 0.5
		return pos
	for j in cz:
		for i in cx:
			var a: Vector3 = at.call(i, j)
			var b: Vector3 = at.call(i + 1, j)
			var c: Vector3 = at.call(i, j + 1)
			var d: Vector3 = at.call(i + 1, j + 1)
			faces.append_array([a, b, c, b, d, c])
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(faces)
	add_body(s, Vector3.ZERO, LAYER_CAMERA)
