class_name LandingMarker
extends Node3D
## Ring und Schatten auf dem Boden unter Klecks. In der Luft zeigt er, wo man landet;
## über der Schokolade wird er rot.

var _player: Player
var _mesh: MeshInstance3D
var _mat: ShaderMaterial
var _strength := 0.0


func _init(player: Player) -> void:
	_player = player


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/marker.gdshader")
	Waves.register(_mat)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.4, 2.4)
	plane.subdivide_width = 14
	plane.subdivide_depth = 14
	_mesh = Kit.part(self, plane, _mat)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.extra_cull_margin = 4.0


func _exit_tree() -> void:
	Waves.unregister(_mat)


func _process(delta: float) -> void:
	var at := _player.get_global_transform_interpolated().origin
	var ground := _player.ground_y if _player.over_ground else Tuning.SEA_Y
	var high := clampf((at.y - ground) / 1.5, 0.0, 1.0)
	_strength = lerpf(_strength, high if not _player.grounded else 0.0, 1.0 - exp(-14.0 * delta))
	visible = not _player.dead
	var under := Walkable.below(at) if _player.over_ground else null
	var on_waves := under != null and under.carries_waves and under.wave_base() < Waves.TERRAIN and absf(under.height(at) - ground) < 0.5
	# Auf Gelee folgt der Ring der Wellenform, sonst liegt er flach auf.
	global_position = Vector3(at.x, under.wave_base() if on_waves else ground, at.z)
	_mat.set_shader_parameter("base_y", global_position.y)
	_mat.set_shader_parameter("follow", 1.0 if on_waves else 0.0)
	_mat.set_shader_parameter("strength", _strength)
	_mat.set_shader_parameter("danger", 0.0 if _player.over_ground else 1.0)
	_mat.set_shader_parameter("spread", 1.0 + minf(at.y - ground, 10.0) * 0.04)
