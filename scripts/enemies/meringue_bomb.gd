class_name MeringueBomb
extends Node3D
## Riesenbaiser der Baronesse: ein Ring zeigt die Einschlagstelle, danach läuft eine
## starke goldene Welle los, die Klecks reiten kann.

const G := 14.0

var _island: JellyIsland
var _amp := 2.0
var _velocity := Vector3.ZERO
var _goal := Vector3.ZERO
var _left := 1.0
var _total := 1.0
var _mesh: MeshInstance3D
var _ring: MeshInstance3D


func _init(on: JellyIsland, amp: float) -> void:
	_island = on
	_amp = amp


func _ready() -> void:
	_mesh = Kit.candy(self, Kit.swirl(1.0, 1.4), Color(1, 0.85, 0.93), Vector3(0, -0.6, 0), {"rough": 0.5})
	var torus := TorusMesh.new()
	torus.inner_radius = 1.5
	torus.outer_radius = 1.75
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 0.75, 0.1)
	_ring = Kit.part(self, torus, m, Vector3.ZERO, Vector3(1, 0.3, 1))
	_ring.top_level = true
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func launch(from: Vector3, goal: Vector3, time: float) -> void:
	global_position = from
	_goal = goal
	_goal.y = _island.wave_base()
	_left = time
	_total = time
	_velocity = (_goal - from) / time + Vector3.UP * G * time * 0.5
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_left -= delta
	_velocity.y -= G * delta
	global_position += _velocity * delta
	_mesh.rotation += Vector3(4, 2, 0) * delta
	_ring.global_position = Vector3(_goal.x, _island.height(_goal) + 0.1, _goal.z)
	_ring.scale = Vector3(1, 0.3, 1) * (0.45 + 0.65 * maxf(_left / _total, 0.0))
	if _left > 0.0:
		return
	Waves.add(_goal, _amp, true)
	Kit.burst(get_parent(), _goal + Vector3.UP * 0.4, Color(1, 0.9, 0.95), 50, 11.0, 0.2)
	Sfx.at("boom", _goal, 1.0, -3.0)
	Juice.add_shake(0.35)
	var p := Player.current
	if p and not p.dead and p.global_position.distance_to(_goal) < 1.7:
		p.hurt(_goal)
	queue_free()
