class_name Water
extends Node3D
## Becken zum Tauchen: Quader mit Oberfläche. Ursprung = Mitte der Oberfläche.
## Unter Wasser färbt sich die Sicht limonadengelb.

static var all: Array[Water] = []

var size := Vector3(40, 20, 40) ## Breite, Tiefe, Länge
var tone := Color(1.0, 0.86, 0.35)
var murk := Color(0.985, 0.818, 0.305) ## Farbe der Ferne unter Wasser
var haze := Vector3(10.0, 95.0, 0.85) ## Nebel: Beginn, Ende, Dichte
static var _under := false
static var _saved := {}


func _init(area: Vector3) -> void:
	size = area


func _enter_tree() -> void:
	if all.is_empty():
		_under = false
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/lemonade.gdshader")
	m.set_shader_parameter("tone", tone)
	Waves.register(m)
	var plane := PlaneMesh.new()
	plane.size = Vector2(size.x, size.z)
	plane.subdivide_width = int(size.x / 0.8)
	plane.subdivide_depth = int(size.z / 0.8)
	m.set_shader_parameter("base_y", global_position.y)
	var mi := Kit.part(self, plane, m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.tree_exiting.connect(func() -> void: Waves.unregister(m))
	var fizz := Kit.particles(Color(1, 1, 0.85), 220, 1.4, 0.07)
	fizz.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fizz.emission_box_extents = Vector3(size.x / 2, size.y / 2, size.z / 2)
	fizz.position.y = -size.y / 2
	fizz.gravity = Vector3(0, 0.7, 0)
	fizz.spread = 20.0
	fizz.lifetime = 4.0
	fizz.preprocess = 4.0
	add_child(fizz)


func depth(pos: Vector3) -> float:
	var d := pos - global_position
	if absf(d.x) > size.x / 2 or absf(d.z) > size.z / 2 or d.y < -size.y - 2.0:
		return -1.0
	return -d.y


## Höhe der Oberfläche an einer Stelle.
func level(_pos: Vector3) -> float:
	return global_position.y


## Das Becken an einer Stelle, oder null.
static func here(pos: Vector3, margin := 0.0) -> Water:
	for w in all:
		if w.depth(pos) > margin:
			return w
	return null


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var look := get_tree().get_first_node_in_group("world_look") as WorldLook
	if cam == null or look == null or all[0] != self:
		return
	var under := here(cam.global_position) != null
	if under == _under:
		return
	_under = under
	var env := look.env
	if under:
		_saved = {"fog_light_color": env.fog_light_color, "fog_depth_begin": env.fog_depth_begin, "fog_depth_end": env.fog_depth_end, "fog_density": env.fog_density, "fog_sky_affect": env.fog_sky_affect}
		env.fog_light_color = murk
		env.fog_depth_begin = haze.x
		env.fog_depth_end = haze.y
		env.fog_density = haze.z
		env.fog_sky_affect = 1.0
	else:
		for key: String in _saved:
			env.set(key, _saved[key])
	Music.dive(under)
