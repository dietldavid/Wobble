class_name JellyIsland
extends Walkable
## Runde Gelee-Insel. Mesh, Shader und height() benutzen dasselbe Randprofil und
## dieselbe Wellenformel - was man sieht, ist das, worauf Klecks steht.

const BEVEL := 0.9
const EDGE := 0.12 ## so weit außen kann man gerade noch stehen
const DEPTH := 7.0

var radius := 20.0
var top_color := Color(1.0, 0.25, 0.45)
var deep_color := Color(0.6, 0.02, 0.2)
var material: ShaderMaterial


func _init(r := 20.0, top := Color(1.0, 0.25, 0.45), deep := Color(0.6, 0.02, 0.2)) -> void:
	radius = r
	top_color = top
	deep_color = deep
	carries_waves = true


func _ready() -> void:
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/jelly.gdshader")
	material.set_shader_parameter("color_top", top_color)
	material.set_shader_parameter("color_deep", deep_color)
	material.set_shader_parameter("base_y", global_position.y)
	Waves.register(material)
	var mi := MeshInstance3D.new()
	mi.mesh = _build_mesh()
	mi.material_override = material
	mi.extra_cull_margin = 4.0
	add_child(mi)
	# Der Körper liegt tiefer als jedes Wellental und dient nur als Seitenwand.
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = DEPTH - 1.3
	add_body(shape, Vector3.DOWN * (1.3 + shape.height / 2.0), LAYER_SOLID | LAYER_CAMERA)


func _exit_tree() -> void:
	super()
	Waves.unregister(material)


func edge_distance(pos: Vector3) -> float:
	return radius - EDGE - _dist(pos)


func height(pos: Vector3) -> float:
	var y := global_position.y
	var p := profile(_dist(pos))
	return y + p.x + (Waves.idle(pos.x, pos.z) + Waves.lift(pos.x, pos.z, y)) * p.y


func set_dent(pos: Vector3, depth: float) -> void:
	material.set_shader_parameter("dent", Vector4(pos.x, pos.z, depth, 0))


## Randprofil: x = Absenkung an der Rundung, y = Beweglichkeit (1 = volle Welle).
func profile(r: float) -> Vector2:
	var s := clampf((r - (radius - BEVEL)) / BEVEL, 0.0, 1.0)
	return Vector2((sqrt(1.0 - s * s) - 1.0) * BEVEL, 1.0 - 0.3 * s)


func _dist(pos: Vector3) -> float:
	return Vector2(pos.x - global_position.x, pos.z - global_position.z).length()


func _build_mesh() -> ArrayMesh:
	# Profil (Radius, Höhe, Beweglichkeit), um die Y-Achse gedreht.
	var prof: Array[Vector3] = []
	var flat := radius - BEVEL
	var steps := int(flat / 0.28)
	for i in steps + 1:
		prof.append(Vector3(flat * i / steps, 0, 1))
	for i in range(1, 13):
		var r := flat + sin(PI * 0.5 * i / 12.0) * BEVEL
		var p := profile(r)
		prof.append(Vector3(r, p.x, p.y))
	for i in range(1, 11):
		var k := i / 10.0
		prof.append(Vector3(radius + sin(k * PI) * 0.4 + k * 0.6, -BEVEL - k * (DEPTH - BEVEL), 0.7 * (1.0 - k)))
	var segs := clampi(int(radius * 11.0), 96, 256)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in prof.size():
		var a := prof[maxi(i - 1, 0)]
		var b := prof[mini(i + 1, prof.size() - 1)]
		var nr := Vector2(-(b.y - a.y), b.x - a.x).normalized()
		for s in segs + 1:
			var ang := TAU * s / segs
			var dir := Vector3(cos(ang), 0, sin(ang))
			st.set_color(Color(prof[i].z, 0, 0))
			st.set_normal((dir * nr.x + Vector3.UP * nr.y).normalized())
			st.add_vertex(dir * prof[i].x + Vector3.UP * prof[i].y)
	for i in prof.size() - 1:
		for s in segs:
			var p := i * (segs + 1) + s
			var q := p + segs + 1
			for idx: int in [p, q, p + 1, p + 1, q, q + 1]:
				st.add_index(idx)
	return st.commit()
