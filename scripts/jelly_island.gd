class_name JellyIsland
extends Node3D
## Runde Gelee-Insel. Die Oberfläche ist analytisch: height() liefert dieselbe
## Höhe, die shaders/jelly.gdshader anzeigt. Es gibt daher keinen Physik-Collider.

const MAX_WAVES := 8
const SPEED := 6.0
const LIFE := 5.0

var radius := 20.0
var top_color := Color(1.0, 0.25, 0.45)
var deep_color := Color(0.6, 0.02, 0.2)
var now := 0.0
var waves := PackedVector4Array()
var by_player: Array[bool] = []
var material: ShaderMaterial
var _next := 0


func _init(r := 20.0, top := Color(1.0, 0.25, 0.45), deep := Color(0.6, 0.02, 0.2)) -> void:
	radius = r
	top_color = top
	deep_color = deep
	waves.resize(MAX_WAVES)
	by_player.resize(MAX_WAVES)


func _ready() -> void:
	add_to_group("jelly")
	process_physics_priority = -10
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/jelly.gdshader")
	material.set_shader_parameter("color_top", top_color)
	material.set_shader_parameter("color_deep", deep_color)
	var mi := MeshInstance3D.new()
	mi.mesh = _build_mesh()
	mi.material_override = material
	mi.extra_cull_margin = 4.0
	add_child(mi)


func _physics_process(delta: float) -> void:
	now += delta
	material.set_shader_parameter("now", now)
	material.set_shader_parameter("waves", waves)


func add_wave(pos: Vector3, amplitude: float, from_player: bool) -> void:
	waves[_next] = Vector4(pos.x, pos.z, now, amplitude)
	by_player[_next] = from_player
	_next = (_next + 1) % MAX_WAVES


func contains(pos: Vector3) -> bool:
	return Vector2(pos.x - global_position.x, pos.z - global_position.z).length() < radius - 0.3


## Höhe nur durch Wellen; only_player ignoriert Wellen von Gegnern.
func lift(pos: Vector3, only_player := false) -> float:
	var h := 0.0
	for i in MAX_WAVES:
		var w := waves[i]
		var t := now - w.z
		if w.w <= 0.0 or t < 0.0 or t > LIFE or (only_player and not by_player[i]):
			continue
		var x := Vector2(pos.x - w.x, pos.z - w.y).length() - t * SPEED
		h += w.w * exp(-(x * x) / 2.56) * cos(x * 1.2) * smoothstep(0.0, 0.2, t) * exp(-t * 0.25)
	return h


## Absolute Oberflächenhöhe in Weltkoordinaten.
func height(pos: Vector3) -> float:
	var idle := 0.05 * sin(pos.x * 0.9 + now * 1.7) * sin(pos.z * 0.8 + now * 1.3)
	return global_position.y + idle + lift(pos)


func slope(pos: Vector3) -> Vector3:
	var h := height(pos)
	var e := 0.1
	return Vector3(height(pos + Vector3(e, 0, 0)) - h, 0, height(pos + Vector3(0, 0, e)) - h) / e


func set_dent(pos: Vector3, depth: float) -> void:
	material.set_shader_parameter("dent", Vector4(pos.x, pos.z, depth, 0))


func _build_mesh() -> ArrayMesh:
	# Profil (Radius, Höhe, Beweglichkeit), um die Y-Achse rotiert.
	var prof: Array[Vector3] = []
	var flat := radius - 1.4
	var steps := int(flat / 0.32)
	for i in steps + 1:
		prof.append(Vector3(flat * i / steps, 0, 1))
	for i in range(1, 11):
		var a := PI * 0.5 * i / 10.0
		prof.append(Vector3(flat + sin(a) * 1.4, (cos(a) - 1.0) * 1.4, 1.0 - 0.3 * i / 10.0))
	for i in range(1, 11):
		var k := i / 10.0
		prof.append(Vector3(radius + sin(k * PI) * 0.5 + k * 0.8, -1.4 - k * 6.0, 0.7 * (1.0 - k)))
	var segs := 192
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
