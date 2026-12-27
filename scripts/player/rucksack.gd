class_name Rucksack
extends Node3D
## Düsenrucksack: Glastank mit Erdbeersahne und zwei Spritztüllen. Der Tank zeigt, wie viel Schub noch da
## ist. Liest nur den Zustand des Players, hängt am Rumpf.

const TANK := Vector3(0, 0.585, -0.47)
const TIP := Vector3(0.255, 0.2, -0.465)
const FULL := Color(1.0, 0.36, 0.55)
const EMPTY := Color(1.0, 0.12, 0.1)

var _p: Player
var _cream: MeshInstance3D
var _level := 1.0
var _power := 0.0
var _jets: Array[ShaderMaterial] = []
var _puffs: Array[CPUParticles3D] = []
var _dust: CPUParticles3D
var _dry := false


func _init(player: Player) -> void:
	_p = player


func _ready() -> void:
	scale = Vector3.ONE * 1.14
	position = Vector3(0, -0.08, 0.05)
	Kit.model(self, "klecks_pack", Color.WHITE, Vector3.ZERO, {"rough": 0.2, "coat": 1.0})
	var inside := CylinderMesh.new()
	inside.top_radius = 0.098
	inside.bottom_radius = 0.098
	inside.height = 1.0
	inside.radial_segments = 20
	_cream = Kit.part(self, inside, Kit.mat(FULL, 0.25, 0.4), TANK)
	var film := StandardMaterial3D.new()
	film.albedo_color = Color(0.85, 0.97, 1.0, 0.2)
	film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	film.roughness = 0.03
	film.metallic_specular = 0.9
	film.rim_enabled = true
	film.rim = 0.7
	var hull := CylinderMesh.new()
	hull.top_radius = 0.126
	hull.bottom_radius = 0.126
	hull.height = 0.33
	hull.radial_segments = 28
	Kit.part(self, hull, film, TANK).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x: float in [1.0, -1.0]:
		_nozzle(TIP * Vector3(x, 1, 1))
	_dust = _cloud(Color(1.0, 0.97, 0.93), 26, 0.5)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_dust.emission_ring_axis = Vector3.UP
	_dust.emission_ring_radius = 0.7
	_dust.emission_ring_inner_radius = 0.4
	_dust.emission_ring_height = 0.05
	_dust.direction = Vector3.UP
	_dust.spread = 80.0
	_dust.initial_velocity_min = 1.0
	_dust.initial_velocity_max = 3.0
	_dust.radial_accel_min = 8.0
	_dust.radial_accel_max = 14.0
	_dust.top_level = true
	add_child(_dust)


func _nozzle(at: Vector3) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/duese.gdshader")
	var cone := Kit.cached("duese", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 8:
			for i in 16:
				for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var a := TAU * (i + c.x) / 16.0
					var v := (k + c.y) / 8.0
					var r := 0.075 * (1.0 + 0.5 * sin(PI * minf(v * 1.6, 1.0))) * pow(1.0 - v, 0.55)
					st.set_uv(Vector2(0, v))
					st.set_normal(Vector3(cos(a), 0.15, sin(a)))
					st.add_vertex(Vector3(cos(a) * r, -v * 0.95, sin(a) * r))
		return st.commit())
	var jet := Kit.part(self, cone, m, at)
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jets.append(m)
	var puff := _cloud(Color(1.0, 0.9, 0.92), 18, 0.42)
	puff.position = at + Vector3.DOWN * 0.25
	puff.direction = Vector3.DOWN
	puff.spread = 12.0
	puff.initial_velocity_min = 5.0
	puff.initial_velocity_max = 8.0
	add_child(puff)
	_puffs.append(puff)


## Sahnewölkchen: weich, wachsen erst und lösen sich dann auf.
static func _cloud(tone: Color, amount: int, life: float) -> CPUParticles3D:
	var c := Kit.particles(tone, amount, 4.0, 0.1)
	c.gravity = Vector3(0, 1.5, 0)
	c.lifetime = life
	c.damping_min = 6.0
	c.damping_max = 11.0
	var size := Curve.new()
	size.add_point(Vector2(0, 0.35))
	size.add_point(Vector2(0.45, 1.0))
	size.add_point(Vector2(1, 0))
	c.scale_amount_curve = size
	c.scale_amount_min = 0.6
	c.scale_amount_max = 1.5
	var soft := StandardMaterial3D.new() # leuchtet leicht, sonst wirkt Sahne im Schatten grau
	soft.albedo_color = tone
	soft.roughness = 0.9
	soft.emission_enabled = true
	soft.emission = tone
	soft.emission_energy_multiplier = 0.45
	c.material_override = soft
	c.emitting = false
	return c


func _process(delta: float) -> void:
	var on := _p.hovering or _p.dash_left > 0.0
	var fuel := clampf(_p._hover / Tuning.HOVER_TIME, 0.0, 1.0)
	_level = lerpf(_level, fuel, 1.0 - exp(-(20.0 if fuel < _level else 6.0) * delta))
	var tall := maxf(0.29 * _level, 0.005)
	_cream.scale.y = tall
	_cream.position.y = TANK.y - 0.145 + tall / 2.0
	var tone := FULL
	if _level < 0.3: # fast leer: blinkt rot
		tone = FULL.lerp(EMPTY, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.025))
	(_cream.material_override as StandardMaterial3D).albedo_color = tone
	var want := (1.0 if _p.dash_left > 0.0 else lerpf(0.55, 1.0, fuel)) if on else 0.0
	_power = lerpf(_power, want, 1.0 - exp(-(28.0 if on else 14.0) * delta))
	for m in _jets:
		m.set_shader_parameter("kraft", _power)
	for c in _puffs:
		c.emitting = on
	var gap := _p.global_position.y - _p.ground_y
	_dust.emitting = _p.hovering and _p.over_ground and gap < 3.4
	if _dust.emitting:
		_dust.global_position = Vector3(_p.global_position.x, _p.ground_y + 0.08, _p.global_position.z)
	var dry := _p._hover <= 0.0 and not _p.grounded
	if dry and not _dry: # die letzte Luft aus dem Tank
		for c in _puffs:
			Kit.burst(_p.get_parent(), c.global_position, Color(1, 0.92, 0.94), 4, 2.0, 0.07)
		_p.visual.life.say("puh", 0.6)
	_dry = dry
