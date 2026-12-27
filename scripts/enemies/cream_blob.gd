class_name CreamBlob
extends Node3D
## Sahneklecks auf Bogenbahn, mit Zielring am Boden.

const G := 16.0

var owner_enemy: Node3D
var harmless := false
var _velocity := Vector3.ZERO
var _goal := Vector3.ZERO
var _left := 1.0
var _total := 1.0
var _returned := false
var _mesh: MeshInstance3D
var _ring: MeshInstance3D
var tone := Color(1, 0.96, 0.92) ## Farbe der Spritzer


func _ready() -> void:
	add_to_group("hittable")
	_mesh = Kit.candy(self, Kit.swirl(0.42, 0.6), Color(1, 0.95, 0.92), Vector3(0, -0.25, 0), {"rough": 0.5})
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.9
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 0.15, 0.2)
	_ring = Kit.part(self, torus, m, Vector3.ZERO, Vector3(1, 0.25, 1))
	_ring.top_level = true
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func launch(from: Vector3, goal: Vector3, time: float) -> void:
	global_position = from
	_goal = goal
	_left = time
	_total = time
	_velocity = (goal - from) / time + Vector3.UP * G * time * 0.5
	_ring.global_position = goal + Vector3.UP * 0.08
	reset_physics_interpolation()
	_ring.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_left -= delta
	_velocity.y -= G * delta
	global_position += _velocity * delta
	_mesh.rotation += Vector3(7, 3, 0) * delta
	_ring.scale = Vector3(1, 0.25, 1) * (0.55 + 0.6 * maxf(_left / _total, 0.0))
	var p := Player.current
	if not _returned and p and not p.dead and global_position.distance_to(p.global_position + Vector3.UP * 0.7) < 0.85 and p.whirl_left <= 0.0:
		p.hurt(global_position)
		_splat()
	elif _left <= 0.0:
		if _returned and is_instance_valid(owner_enemy) and owner_enemy is Enemy:
			(owner_enemy as Enemy).pop()
		_splat()


func whirled(_from: Vector3) -> void:
	if _returned or not is_instance_valid(owner_enemy):
		return
	_returned = true
	_ring.visible = false
	Sfx.play("clang", 1.6, -8.0)
	Juice.freeze(0.05)
	launch(global_position, owner_enemy.global_position + Vector3.UP * 0.6, 0.55)


func stomped_at(_pos: Vector3) -> void:
	pass


func _splat() -> void:
	Kit.burst(get_parent(), global_position, tone, 16, 5.5, 0.13)
	Sfx.at("splat", global_position, 1.0, -8.0)
	queue_free()
