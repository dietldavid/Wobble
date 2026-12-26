extends Node3D
## Alles, was die Kamera im Wasser sieht: Nebelverlauf, Lichtstrahlen, Wasserlinie, Schwebeteilchen und
## die Tropfen auf der Linse beim Auftauchen. Gehört zu Lichtwelt, die follow() je Bild ruft.

const EDGE := 0.5 ## so nah am Pegel zeichnet das Vollbild Wasserlinie und Nebel je Bildpunkt
const WAVES := preload("res://models/becken/welt_wellen.res")
const COUNT := 520

var _veil := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _motes := MultiMeshInstance3D.new()
var _mote_mat := ShaderMaterial.new()
var _lens := CanvasLayer.new()
var _drops := ColorRect.new()
var _drop_mat := ShaderMaterial.new()
var _dry := 9.0 ## Sekunden seit dem Auftauchen
var _was_under := false
var _last_eye := Vector3.ZERO


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_mat.shader = preload("res://shaders/becken/tauchen.gdshader")
	_mat.render_priority = 90
	_mat.set_shader_parameter("t_water", WAVES)
	Lichtwelt.paint(_mat)
	_veil.mesh = quad
	_veil.material_override = _mat
	_veil.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil.visible = false
	add_child(_veil)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = COUNT
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	for i in COUNT:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(rng.randf(), rng.randf(), rng.randf())))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_mote_mat.shader = preload("res://shaders/becken/teilchen.gdshader")
	_mote_mat.render_priority = 95
	Lichtwelt.paint(_mote_mat)
	_motes.multimesh = mm
	_motes.material_override = _mote_mat
	_motes.custom_aabb = _veil.custom_aabb
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_motes.visible = false
	add_child(_motes)

	_lens.layer = 0
	_drop_mat.shader = preload("res://shaders/becken/linse.gdshader")
	_drops.material = _drop_mat
	_drops.set_anchors_preset(Control.PRESET_FULL_RECT)
	_drops.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lens.visible = false
	_lens.add_child(_drops)
	add_child(_lens)
	apply_quality(WorldLook.quality)


func apply_quality(q: int) -> void:
	_mat.set_shader_parameter("steps", [0, 7, 13][q])
	_motes.multimesh.visible_instance_count = [120, 320, COUNT][q]


## gone = Tiefe der Kamera unter der Oberfläche (m), negativ = darüber
func follow(cam: Camera3D, sea: Sea, gone: float, delta: float) -> void:
	var eye := cam.global_position
	var inside := gone > 0.0 and sea.solid # mitten im Pudding, kurz nach dem Kippen
	var line := absf(gone) <= EDGE and sea != null and not sea.solid
	var wet := gone > 0.0 and sea != null and not sea.solid
	_veil.visible = wet or line or inside
	if _veil.visible:
		var y := sea.level(eye)
		var dip := Vector2(sea.level(eye + Vector3(0.4, 0, 0)) - y, sea.level(eye + Vector3(0, 0, 0.4)) - y) / 0.4
		_mat.set_shader_parameter("plane", Vector4(y, dip.x, dip.y, 1.0 if gone <= EDGE or inside else 0.0))
		_mat.set_shader_parameter("inside", 1.0 if inside else 0.0)
		_mat.set_shader_parameter("wave_time", Waves.time)
		_mat.set_shader_parameter("dry", 0.0 if wet or line else 1.0)
	_motes.visible = wet
	if wet:
		_mote_mat.set_shader_parameter("wave_time", Waves.time)
		_mote_mat.set_shader_parameter("level", sea.level(eye))
	if _was_under and not wet and eye.distance_to(_last_eye) < 3.0: # kein Schnitt
		_dry = 0.0
		_drop_mat.set_shader_parameter("roll", randf() * 50.0)
	_was_under = wet
	_last_eye = eye
	_dry += delta / maxf(Engine.time_scale, 0.05)
	_lens.visible = _dry < 2.6 and not wet and WorldLook.quality > 0
	if _lens.visible:
		_drop_mat.set_shader_parameter("age", _dry)
