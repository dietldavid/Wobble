class_name Prop
extends Node3D
## Dekoration, die auf Berührung wackelt: Lutscher, Zuckerstangen, Gummibären, Törtchen ...
## Steht sie auf Gelee, reitet sie im Shader auf den Wellen mit.

const LOOK := {"rough": 0.22, "coat": 1.0}

var kind := "lolly"
var tone := Color(1, 0.2, 0.4)
var size := 1.0
var _on: JellyIsland
var _parts: Array[MeshInstance3D] = []
var _tall := 2.0
var _reach := 1.0
var _sway := Vector2.ZERO
var _speed := Vector2.ZERO
var _was_near := false
var _awake := false


func _init(what: String, color: Color, scale_by := 1.0, on: JellyIsland = null) -> void:
	kind = what
	tone = color
	size = scale_by
	_on = on


func _ready() -> void:
	scale = Vector3.ONE * size
	var white := Color(1, 0.97, 0.94)
	match kind:
		"lolly":
			_tall = 2.6
			_add(Kit.candy(self, Kit.cyl(0.07, 0.07, 2.0), white, Vector3(0, 1.0, 0)), 1.0)
			_add(Kit.candy(self, Kit.lolly(0.85, tone, white), white, Vector3(0, 2.6, 0)), 2.6)
		"cane":
			_tall = 2.6
			_add(Kit.candy(self, Kit.cane(2.8, 0.17, 0.55, tone, white), white), 0.0)
		"bear":
			_tall = 1.7
			_reach = 0.6
			_add(Kit.model(self, "bear", tone, Vector3.ZERO, {"glow": 0.7, "rough": 0.15}), 0.0)
		"cupcake":
			_tall = 2.6
			_reach = 0.95
			_add(Kit.model(self, "cupcake", tone), 0.0)
		"strawberry":
			_tall = 1.6
			_reach = 0.6
			_add(Kit.model(self, "strawberry", tone, Vector3(0, -0.15, 0)), 0.0)
		"cream":
			_tall = 1.2
			_reach = 0.6
			_add(Kit.candy(self, Kit.swirl(0.7, 1.15), tone, Vector3.ZERO, {"rough": 0.55, "coat": 0.2}), 0.0)
		"drop": # Baum aus Zuckerperlen-Fruchtgummi
			_tall = 3.0
			_add(Kit.candy(self, Kit.cane(1.6, 0.13, 0.02, Color(0.55, 0.25, 0.1), Color(0.95, 0.75, 0.5)), white), 0.0)
			for k in 3:
				var m := Kit.candy(self, Kit.pillow(1.05 - k * 0.27, 0.85, 0.36), tone.lightened(k * 0.1), Vector3(0, 1.15 + k * 0.62, 0),
						{"glow": 0.55, "sugar_amount": 1.0, "rough": 0.5, "coat": 0.0})
				_add(m, 1.15 + k * 0.62)
	if _on:
		for p in _parts:
			p.set_instance_shader_parameter("on_wave", 1.0)
			p.set_instance_shader_parameter("base_y", _on.wave_base())
			p.extra_cull_margin = 3.0
	if _reach < 1.0 or kind == "cupcake":
		var shape := CylinderShape3D.new()
		shape.radius = _reach * size * 0.85
		shape.height = _tall * size * 0.9 + 1.5
		var body := StaticBody3D.new()
		body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA if size > 0.9 else Walkable.LAYER_SOLID
		body.collision_mask = 0
		var col := CollisionShape3D.new()
		col.shape = shape
		body.add_child(col)
		add_child(body)
		body.top_level = true
		body.global_position = global_position + Vector3.UP * (shape.height / 2 - 1.5)


func _add(mi: MeshInstance3D, _at: float) -> void:
	for key: String in LOOK:
		if mi.get_instance_shader_parameter(key) == null:
			mi.set_instance_shader_parameter(key, LOOK[key])
	mi.set_instance_shader_parameter("tall", _tall)
	_parts.append(mi)


func _physics_process(delta: float) -> void:
	var p := Player.current
	if p == null:
		return
	var d := global_position - p.global_position
	var near := Vector2(d.x, d.z).length() < _reach * size + 0.75 and absf(d.y) < _tall * size + 0.5
	if near and (not _was_near or p.whirl_left > 0.3):
		var push := Vector2(d.x, d.z).normalized().rotated(global_rotation.y) * (2.0 + Vector2(p.velocity.x, p.velocity.z).length() * 0.35)
		_speed += push * (1.6 if p.whirl_left > 0.0 else 1.0)
		_awake = true
		Sfx.play("squeak", randf_range(0.8, 1.3), -20.0)
	_was_near = near
	if not _awake:
		return
	_speed += (-_sway * 90.0 - _speed * 3.6) * delta
	_sway += _speed * delta
	for m in _parts:
		m.set_instance_shader_parameter("sway", _sway * (m.position.y / _tall) if m.position.y > 1.5 else _sway)
	if _sway.length() < 0.004 and _speed.length() < 0.05:
		_awake = false
