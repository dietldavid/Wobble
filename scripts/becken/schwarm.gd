class_name Schwarm
extends Node3D
## Fischschwarm, der Klecks durchs Wasser begleitet: zieht vor ihm her, weicht aus, stiebt bei einem
## Stoß auseinander. Kommt Klecks lange nicht voran, wird er zum Pfeil in Richtung des Wegs.

const N := 54
const PATIENCE := 10.0

var way: Curve3D
var sea: Sea
var _mm := MultiMesh.new()
var _at := PackedVector3Array()
var _v := PackedVector3Array()
var _best := 0.0 ## weitester Punkt auf dem Weg
var _stuck := 0.0
var _scare := 0.0
var _from := Vector3.ZERO
var _hub := Vector3.ZERO
var _body: MultiMeshInstance3D


func _init(along: Curve3D, water: Sea) -> void:
	way = along
	sea = water


func _ready() -> void:
	add_to_group("pulse")
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = Kit.surface(12, 12, func(u: float, v: float) -> Vector3:
		var a := -u * TAU
		var fat := sin(minf(v * 1.22, 1.0) * PI) * 0.2 + smoothstep(0.78, 1.0, v) * 0.24
		return Vector3(cos(a) * fat * (0.55 if v < 0.75 else 0.15), sin(a) * fat, (v - 0.5) * 0.95))
	var m := Kit.mat(Color.WHITE, 0.12, 0.8)
	m.vertex_color_use_as_albedo = true
	m.emission_enabled = true
	m.emission = Color(0.25, 0.12, 0.05)
	_mm.instance_count = N
	_hub = way.sample_baked(12.0)
	for i in N:
		_at.append(_hub + Vector3(randfn(0, 2.0), randfn(0, 1.0), randfn(0, 2.0)))
		_v.append(Vector3.FORWARD)
		_mm.set_instance_color(i, [Color(1, 0.45, 0.3), Color(1, 0.75, 0.15), Color(1, 0.35, 0.55)][i % 3])
	_body = MultiMeshInstance3D.new()
	_body.multimesh = _mm
	_body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_body.material_override = m
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.top_level = true
	add_child(_body)


func pulsed(from: Vector3, _strength: float) -> void:
	if from.distance_to(_hub) < 14.0:
		_scare = 2.0
		_from = from
		Sfx.at("bubble", _hub, 2.0, -8.0)


func is_arrow() -> bool:
	return _stuck > PATIENCE


func _process(delta: float) -> void:
	var p := Player.current
	if p == null or delta <= 0.0:
		return
	visible = not sea.solid
	if sea.solid:
		_stuck = 0.0
		return
	var me := p.get_global_transform_interpolated().origin + Vector3.UP * 0.9
	var s := way.get_closest_offset(me)
	if s > _best + 2.0:
		_best = s
		_stuck = 0.0
	else:
		_stuck += delta
	_scare -= delta
	var arrow := is_arrow() and _scare <= 0.0
	var t := Waves.time
	var ahead := way.sample_baked(minf(s + (7.0 if arrow else 9.0), way.get_baked_length()))
	var dir := (way.sample_baked(minf(s + 10.0, way.get_baked_length())) - way.sample_baked(minf(s + 6.0, way.get_baked_length() - 3.0))).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var top := sea.level(ahead) - 1.6
	ahead.y = minf(ahead.y, top)
	if not arrow:
		ahead += side * sin(t * 0.5) * 3.5 + Vector3.UP * sin(t * 0.7) * 0.8
	else:
		ahead += dir * (fmod(t, 1.0) * 1.6 - 0.8)
	_hub = _hub.lerp(ahead, 1.0 - exp(-1.6 * delta))
	var up := side.cross(dir)
	for i in N:
		var goal := _hub
		var pace := 5.0
		if arrow:
			var k := i / float(N)
			if k < 0.5: # Schaft, dann die beiden Schenkel der Spitze
				goal += -dir * (k * 2.0) * 5.0 + up * (0.35 if i % 2 else -0.35)
			else:
				var arm := (k - 0.5) * 2.0
				goal += -dir * arm * 2.6 + side * arm * 2.6 * (1.0 if i % 2 else -1.0)
			goal += dir * 1.5
			pace = 9.0
		else:
			var a := i * 2.4 + t * (0.9 + 0.2 * sin(i * 1.7))
			var r := 1.2 + 1.5 * fposmod(i * 0.618, 1.0)
			goal += side * cos(a) * r + up * sin(a) * r * 0.5 + dir * sin(a * 0.7 + i) * 2.0
		var want := ((goal - _at[i]) * 2.6).limit_length(pace)
		if _scare > 1.0:
			want = (_at[i] - _from).normalized() * 16.0
		var off := _at[i] - me
		if off.length_squared() < 5.0:
			want += off.normalized() * 11.0
		_v[i] = _v[i].lerp(want, minf(4.0 * delta, 1.0))
		_at[i] += _v[i] * delta
		if _v[i].length_squared() > 0.04:
			var face := dir if arrow and _v[i].length() < 2.0 else _v[i].normalized()
			var wag := Basis(Vector3.UP, sin(t * 11.0 + i) * 0.25)
			_mm.set_instance_transform(i, Transform3D(Basis.looking_at(face, Vector3(0.01, 1, 0)) * wag, _at[i]))
	_body.custom_aabb = AABB(_hub - Vector3.ONE * 24.0, Vector3.ONE * 48.0)
