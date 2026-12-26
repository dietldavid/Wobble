class_name Meer
extends Sea
## Das Meer einer ganzen Schüssel. Alle Meere und Zimmer des Puddingbeckens sind verbunden:
## Kippt eines, kippen alle, die Farbgrenze läuft bis zum Horizont. Gezeichnet wird ein Netz,
## das der Kamera folgt: in der Nähe fein, zum Schüsselrand hin grob.

const LAYER_CRUMB := 4 ## Ebene 3: darauf liegen Streusel, Perlen und anderer Kleinkram
const FINE := 0.45 ## feinste Netzzelle, auch in den Shadern
const NEAR := 28.0 ## so weit reicht das feine Netz

var radius := 230.0
var dry: Array[AABB] = [] ## hier ist kein Meer (Zimmer der Konditorei, Schächte)
var holes: Array[Rect2] = [] ## Öffnungen in der Oberfläche (x, z), dort trägt auch die Haut nicht
var _ground: CollisionShape3D ## Boden für Kleinkram, nur im festen Zustand


func _init(r: float, starts_solid := true) -> void:
	super(Vector3(r * 2.0, 44.0, r * 2.0), starts_solid)
	radius = r


func _ready() -> void:
	_front.w = 1.0 if solid else 0.0
	var mesh := _grid()
	for shader: Shader in [preload("res://shaders/becken/meer_fluessig.gdshader"), preload("res://shaders/becken/meer_fest.gdshader")]:
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("base_y", global_position.y)
		m.set_shader_parameter("swell_width", Tuning.SWELL_WIDTH)
		m.set_shader_parameter("bowl", Vector3(global_position.x, global_position.z, radius))
		_mats.append(m)
		var mi := Kit.part(self, mesh, m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-radius * 2, -6, -radius * 2), Vector3(radius * 4, 14, radius * 4))
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		Waves.bind(mi, m)
		_faces.append(mi)
	skin = Decke.new(self)
	add_child(skin)
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_CRUMB
	body.collision_mask = 0
	_ground = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(radius * 2, 2.0, radius * 2)
	_ground.shape = box
	_ground.position.y = -1.0
	_ground.disabled = not solid
	body.add_child(_ground)
	add_child(body)


## Die Haut dieser Schüssel, mit Löchern.
class Decke extends Sea.Haut:
	func edge_distance(pos: Vector3) -> float:
		var m := sea as Meer
		if not m.solid:
			return -1.0
		var d := m.radius - Vector2(pos.x - m.global_position.x, pos.z - m.global_position.z).length()
		for h in m.holes:
			if h.has_point(Vector2(pos.x, pos.z)):
				return -1.0
		return d


## Netz aus zwei Scharen von Linien: innen gleichmäßig, außen immer weiter auseinander.
func _grid() -> ArrayMesh:
	var line := PackedFloat32Array()
	var x := 0.0
	var step := FINE
	while x < radius * 2.0:
		line.append(x)
		if x > NEAR:
			step *= 1.2
		x += step
	line.append(radius * 2.0)
	var all_lines := PackedFloat32Array()
	for i in range(line.size() - 1, 0, -1):
		all_lines.append(-line[i])
	all_lines.append_array(line)
	var n := all_lines.size()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	verts.resize(n * n)
	normals.resize(n * n)
	normals.fill(Vector3.UP)
	for j in n:
		for i in n:
			verts[j * n + i] = Vector3(all_lines[i], 0, all_lines[j])
	for j in n - 1:
		for i in n - 1:
			var p := j * n + i
			index.append_array([p, p + 1, p + n, p + 1, p + n + 1, p + n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func covers(pos: Vector3) -> bool:
	var d := pos - global_position
	if d.y < -size.y - 2.0 or d.y > 20.0 or Vector2(d.x, d.z).length() > radius:
		return false
	for box in dry:
		if box.has_point(pos):
			return false
	return true


func depth(pos: Vector3) -> float:
	if solid or not covers(pos):
		return -1.0
	return level(pos) - pos.y


## Ein Schlag kippt die ganze Welt.
func tip(from: Vector3) -> void:
	tip_world(not solid, from)


## Alle verbundenen Meere auf einen Zustand bringen.
static func tip_world(to_solid: bool, from: Vector3) -> void:
	for w: Water in all.duplicate():
		var s := w as Sea
		if s and s.solid != to_solid:
			s.turn(to_solid, from)


func turn(to_solid: bool, from: Vector3) -> void:
	solid = to_solid
	aim = 0.0
	_front = Vector4(from.x, from.z, 0.0, 1.0 if solid else 0.0)
	_ground.set_deferred("disabled", not solid)
	for n: Node in get_tree().get_nodes_in_group("tippy"):
		if n.sea == self:
			n.tip(solid)
	tipped.emit(solid)


## Ohne Lauf der Farbgrenze, z. B. beim Neustart am Rückkehrpunkt.
func settle(to_solid: bool) -> void:
	if solid != to_solid:
		turn(to_solid, global_position)
	_front = Vector4(0, 0, 9999, 1.0 if solid else 0.0)
	swells.clear()


func _process(delta: float) -> void:
	_front.z = minf(_front.z + Tuning.TIP_FRONT * delta / maxf(Engine.time_scale, 0.05), 9999.0)
	var cam := get_viewport().get_camera_3d()
	if cam:
		var grid := FINE * 2.0
		for mi in _faces:
			mi.global_position = Vector3(snappedf(cam.global_position.x, grid), global_position.y, snappedf(cam.global_position.z, grid))
	upload()


func upload() -> void:
	var back := 0.0 if solid else (1.0 - Engine.get_physics_interpolation_fraction()) / Engine.physics_ticks_per_second * Engine.time_scale
	var list := PackedVector4Array()
	list.resize(SWELLS)
	for i in swells.size():
		var w := swells[i]
		var t := maxf(w.age - back, 0.0)
		list[i] = Vector4(w.origin.x, w.origin.z, w.radius_at(t), w.height_at(t))
	var still := _front.z > radius * 2.0 # die Farbgrenze ist durch: nur noch eine Fläche zeichnen
	_faces[0].visible = not (still and solid)
	_faces[1].visible = not (still and not solid)
	for m in _mats:
		m.set_shader_parameter("swell", list)
		m.set_shader_parameter("swell_count", swells.size())
		m.set_shader_parameter("front", _front)
		m.set_shader_parameter("aim", aim)
