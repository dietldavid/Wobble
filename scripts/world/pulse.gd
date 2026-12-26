class_name Pulse
extends Node3D
## Kugelförmige Druckwelle (Taucherglocke) oder Echo (Knisterlampe). Wer in der Gruppe "pulse"
## ist, bekommt pulsed(Ursprung, Stärke) in dem Moment, in dem die Front ihn erreicht.

static var active: Array[Pulse] = []

var speed := 11.0
var reach := 17.0
var age := 0.0
var tone := Color(0.7, 1.0, 1.0)
var _hit := {}
var _shell: MeshInstance3D
var _mat: ShaderMaterial


static func send(parent: Node, pos: Vector3, how_fast: float, how_far: float, color: Color) -> Pulse:
	var w := Pulse.new()
	w.speed = how_fast
	w.reach = how_far
	w.tone = color
	parent.add_child(w)
	w.global_position = pos
	return w


func _enter_tree() -> void:
	active.append(self)


func _exit_tree() -> void:
	active.erase(self)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/pulse.gdshader")
	_mat.set_shader_parameter("tone", tone)
	_shell = Kit.part(self, Kit.sphere(1.0), _mat)
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shell.scale = Vector3.ONE * 0.1


func radius() -> float:
	return age * speed


func strength() -> float:
	return clampf(1.0 - radius() / reach, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	age += delta
	var r := radius()
	if r >= reach:
		queue_free()
		return
	for n: Node3D in get_tree().get_nodes_in_group("pulse"):
		if _hit.has(n) or n.global_position.distance_to(global_position) > r:
			continue
		_hit[n] = true
		n.pulsed(global_position, strength())


func _process(_delta: float) -> void:
	_shell.scale = Vector3.ONE * maxf(radius(), 0.1)
	_shell.visible = Engine.time_scale > 0.5 # beim Zielen in Zeitlupe nicht im Bild
	_mat.set_shader_parameter("power", strength())
