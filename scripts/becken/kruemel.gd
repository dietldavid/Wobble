class_name Kruemel
extends MultiMeshInstance3D
## Haufen aus Streuseln und Perlen zum Durchpflügen. Ein MultiMesh mit einfacher eigener Physik:
## Klecks schiebt, Schneebesen und Stampfer wirbeln hoch, Wellen lassen hüpfen. Ruht, wenn nichts los ist.

const TONES: Array[Color] = [Color(1, 0.25, 0.45), Color(1, 0.8, 0.2), Color(0.25, 0.75, 1), Color(0.35, 0.85, 0.45), Color(0.7, 0.45, 1), Color(1, 0.97, 0.9)]

var on: Walkable
var spread := 2.5
var _pos: PackedVector3Array = []
var _vel: PackedVector3Array = []
var _turn: PackedVector3Array = []
var _busy := 0.0 ## so lange wird noch gerechnet
var _size := 0.14
var _sound := 0.0


## amount höchstens 300. round = Perlen statt Streuseln.
func _init(floor_under: Walkable, amount := 120, wide := 2.5, round_ones := false, tones: Array[Color] = TONES) -> void:
	on = floor_under
	spread = wide
	_size = 0.17 if round_ones else 0.11
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _bead() if round_ones else _stick()
	mm.instance_count = amount
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in amount:
		mm.set_instance_color(i, tones[i % tones.size()])


static func _mat() -> StandardMaterial3D:
	var m := Kit.mat(Color.WHITE, 0.25, 0.6)
	m.vertex_color_use_as_albedo = true
	return m


static func _stick() -> Mesh:
	return Kit.cached("kruemel_stick", func() -> Mesh:
		var m := CapsuleMesh.new()
		m.radius = 0.075
		m.height = 0.42
		m.radial_segments = 7
		m.rings = 2
		m.material = _mat()
		return m)


static func _bead() -> Mesh:
	return Kit.cached("kruemel_bead", func() -> Mesh:
		var m := SphereMesh.new()
		m.radius = 0.17
		m.height = 0.34
		m.radial_segments = 10
		m.rings = 5
		m.material = _mat()
		return m)


func _ready() -> void:
	top_level = true
	var middle := position
	global_transform = Transform3D.IDENTITY
	for i in multimesh.instance_count:
		var a := randf() * TAU
		var r := sqrt(randf()) * spread
		var at := middle + Vector3(cos(a) * r, 0, sin(a) * r)
		_pos.append(at + Vector3.UP * (1.0 - r / spread) * 0.8 * randf())
		_vel.append(Vector3.ZERO)
		_turn.append(Vector3(randf() * TAU, randf() * TAU, randf() * TAU))
	custom_aabb = AABB(middle - Vector3(spread + 12, 4, spread + 12), Vector3(spread * 2 + 24, 14, spread * 2 + 24))
	_busy = 0.6
	set_meta("middle", middle)


func _physics_process(delta: float) -> void:
	var p := Player.current
	if p == null:
		return
	var middle: Vector3 = get_meta("middle")
	var me := p.global_position
	var near := Vector2(me.x - middle.x, me.z - middle.z).length() < spread + 9.0
	if near and (p.velocity.length() > 1.0 or p.whirl_left > 0.0) or not Waves.active.is_empty() and me.distance_to(middle) < 45.0:
		_busy = 1.2
	_busy -= delta
	_sound -= delta
	if _busy <= 0.0:
		return
	var whirl := p.whirl_left > 0.0
	var push := Vector3(p.velocity.x, 0, p.velocity.z)
	var touched := 0
	var calm := Waves.active.is_empty()
	var half := Engine.get_physics_frames() % 2 # je Schritt nur jeder zweite Krümel
	delta *= 2.0
	for i in range(half, _pos.size(), 2):
		var at := _pos[i]
		var v := _vel[i]
		var d := at - me
		var flat := Vector2(d.x, d.z).length()
		if calm and flat > 2.5 and v == Vector3.ZERO: # liegt still
			continue
		if flat < 0.75 and d.y > -0.5 and d.y < 1.5 and push.length() > 0.5:
			var out := Vector3(d.x, 0, d.z).normalized()
			v += (out * 5.0 + push * 0.55 + Vector3.UP * randf_range(1.0, 4.5)) * delta * 26.0
			touched += 1
		elif whirl and flat < 2.4 and absf(d.y) < 2.0:
			v += (Vector3(-d.z, 0, d.x).normalized() * 9.0 + Vector3(d.x, 0, d.z).normalized() * 5.0 + Vector3.UP * 7.0) * delta * 9.0
			touched += 1
		v.y -= 22.0 * delta
		at += v * delta
		var h := on.height(at) + _size
		if at.y <= h:
			if h - at.y > 0.05 and v.y > -6.0: # Welle von unten
				v.y = maxf(v.y, (h - at.y) / delta * 0.25)
			elif v.y < -1.5:
				v.y *= -0.35
			else:
				v.y = 0.0
			at.y = h
			v.x *= exp(-7.0 * delta)
			v.z *= exp(-7.0 * delta)
			if v.length_squared() < 0.02:
				v = Vector3.ZERO
		_vel[i] = v.limit_length(16.0)
		_pos[i] = at
		var speed := v.length()
		if speed > 0.3:
			_turn[i] += Vector3(v.z, speed * 0.3, -v.x) * delta * 3.0
		multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(_turn[i]), at))
	if touched > 2 and _sound <= 0.0:
		_sound = 0.09
		Sfx.at("crumble", me, randf_range(1.6, 2.2), -20.0 + minf(touched * 0.4, 6.0))
