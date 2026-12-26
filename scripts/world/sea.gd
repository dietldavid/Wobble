class_name Sea
extends Water
## Kippbares Meer: flüssig zum Tauchen oder fest zum Darüberlaufen. Beim Festwerden bleibt
## alles stehen, was zum Meer gehört (Gruppe "tippy" mit sea == dieses Meer): Wogen,
## Fontänen, springende Fische. Gekippt wird immer ein ganzes Becken auf einmal.

signal tipped(now_solid: bool)

const SWELLS := 6 ## auch in swell.gdshaderinc


## Große, langsame Ringwoge. Altert nur, solange das Meer flüssig ist.
class Swell:
	var origin := Vector3.ZERO
	var amp := 1.0
	var age := 0.0

	func radius_at(t: float) -> float:
		return 1.0 + t * Tuning.SWELL_SPEED

	func height_at(t: float) -> float:
		return amp * smoothstep(0.0, 0.3, t) * exp(-t * 0.14) * (1.0 - smoothstep(Tuning.SWELL_LIFE - 1.5, Tuning.SWELL_LIFE, t))


## Die Puddinghaut: begehbar, solange das Meer fest ist. Trägt Wellen wie Gelee.
class Haut extends Walkable:
	var sea: Sea

	func _init(of: Sea) -> void:
		sea = of
		carries_waves = true
		soft = true
		step_sound = "step_wet"

	func edge_distance(pos: Vector3) -> float:
		if not sea.solid:
			return -1.0
		return minf(sea.size.x / 2 - absf(pos.x - sea.global_position.x), sea.size.z / 2 - absf(pos.z - sea.global_position.z))

	func height(pos: Vector3) -> float:
		return sea.level(pos) + Waves.idle(pos.x, pos.z) + Waves.lift(pos.x, pos.z, sea.global_position.y)

	func wave_origin(pos: Vector3) -> Vector3:
		return Vector3(pos.x, sea.global_position.y, pos.z)


var solid := false
var aim := 0.0 ## 0..1, während jemand das Kippen vorbereitet
var swells: Array[Swell] = []
var skin: Haut
var _front := Vector4(0, 0, 999, 0)
var _mats: Array[ShaderMaterial] = []
var _faces: Array[MeshInstance3D] = [] ## flüssig, fest
var _core: CollisionShape3D
var _fizz: CPUParticles3D


func _init(area: Vector3, starts_solid := false) -> void:
	super(area)
	solid = starts_solid
	tone = Color(0.15, 0.85, 0.8)
	murk = Color(0.12, 0.62, 0.72)
	haze = Vector3(12.0, 120.0, 0.8)


func _ready() -> void:
	_front.w = 1.0 if solid else 0.0
	var plane := PlaneMesh.new()
	plane.size = Vector2(size.x, size.z)
	var cell := 0.45 if size.x < 45.0 else 0.62
	plane.subdivide_width = int(size.x / cell)
	plane.subdivide_depth = int(size.z / cell)
	for shader: Shader in [preload("res://shaders/pudding_sea.gdshader"), preload("res://shaders/pudding_skin.gdshader")]:
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("base_y", global_position.y)
		m.set_shader_parameter("swell_width", Tuning.SWELL_WIDTH)
		_mats.append(m)
		var mi := Kit.part(self, plane, m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if _faces.is_empty() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.extra_cull_margin = 5.0
		Waves.bind(mi, m)
		_faces.append(mi)
	skin = Haut.new(self)
	add_child(skin)
	# Fester Kern: niemand schwimmt von der Seite in festen Pudding hinein.
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID
	body.collision_mask = 0
	_core = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y - 1.4, size.z)
	_core.shape = box
	_core.disabled = not solid
	body.position.y = -1.4 - box.size.y / 2
	body.add_child(_core)
	add_child(body)
	_fizz = Kit.particles(Color(0.9, 1, 1), 120, 1.4, 0.06)
	_fizz.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fizz.emission_box_extents = Vector3(size.x / 2, size.y / 2 - 0.5, size.z / 2)
	_fizz.position.y = -size.y / 2 - 0.5
	_fizz.gravity = Vector3(0, 0.5, 0)
	_fizz.spread = 20.0
	_fizz.lifetime = 4.0
	_fizz.preprocess = 4.0
	_fizz.visible = not solid
	add_child(_fizz)


## Das Meer, über, in oder auf dem sich ein Punkt befindet, oder null. Liegen zwei
## ineinander (Zimmer in der großen Schüssel), gilt das kleinere.
static func near(pos: Vector3) -> Sea:
	var best: Sea = null
	for w in all:
		var s := w as Sea
		if s and s.covers(pos) and (best == null or s.size.x * s.size.z < best.size.x * best.size.z):
			best = s
	return best


func covers(pos: Vector3) -> bool:
	var d := pos - global_position
	return absf(d.x) < size.x / 2 and absf(d.z) < size.z / 2 and d.y > -size.y - 2.0 and d.y < 20.0


func depth(pos: Vector3) -> float:
	var d := pos - global_position
	if solid or absf(d.x) > size.x / 2 or absf(d.z) > size.z / 2 or d.y < -size.y - 2.0: # Wogen reichen nicht über den Rand
		return -1.0
	return level(pos) - pos.y


func level(pos: Vector3) -> float:
	return global_position.y + swell_at(pos.x, pos.z)


func swell_at(x: float, z: float) -> float:
	var h := 0.0
	for w in swells:
		var dx := x - w.origin.x
		var dz := z - w.origin.z
		var k := (sqrt(dx * dx + dz * dz) - w.radius_at(w.age)) / Tuning.SWELL_WIDTH
		if absf(k) <= 4.0:
			h += w.height_at(w.age) * exp(-k * k) * cos(k * 1.9)
	return h


var swell_gain := 1.0 ## kleiner = ruhige See, etwa in der Arena


## Neue Woge, nur im flüssigen Meer.
func swell(pos: Vector3, amp: float) -> void:
	amp *= swell_gain
	if solid or amp < 0.3:
		return
	if swells.size() >= SWELLS:
		swells.remove_at(0)
	var w := Swell.new()
	w.origin = pos
	w.amp = amp
	swells.append(w)


func tip(from: Vector3) -> void:
	turn(not solid, from)


## Auf einen bestimmten Zustand kippen; die Farbgrenze läuft von from aus los.
func turn(to_solid: bool, from: Vector3) -> void:
	solid = to_solid
	aim = 0.0
	_front = Vector4(from.x, from.z, 0.0, 1.0 if solid else 0.0)
	_core.set_deferred("disabled", not solid)
	_fizz.visible = not solid
	for n: Node in get_tree().get_nodes_in_group("tippy"):
		if n.sea == self:
			n.tip(solid)
	tipped.emit(solid)


func _physics_process(delta: float) -> void:
	if solid:
		return
	for i in range(swells.size() - 1, -1, -1):
		swells[i].age += delta
		if swells[i].age >= Tuning.SWELL_LIFE:
			swells.remove_at(i)


func _process(delta: float) -> void:
	super(delta)
	_front.z = minf(_front.z + Tuning.TIP_FRONT * delta / maxf(Engine.time_scale, 0.05), 999.0) if _front.z < 200.0 else 999.0
	upload()


func upload() -> void:
	var back := 0.0 if solid else (1.0 - Engine.get_physics_interpolation_fraction()) / Engine.physics_ticks_per_second * Engine.time_scale
	var list := PackedVector4Array()
	list.resize(SWELLS)
	for i in swells.size():
		var w := swells[i]
		var t := maxf(w.age - back, 0.0)
		list[i] = Vector4(w.origin.x, w.origin.z, w.radius_at(t), w.height_at(t))
	var still := _front.z > 200.0 # die Farbgrenze ist durch: nur noch eine Fläche zeichnen
	_faces[0].visible = not (still and solid)
	_faces[1].visible = not (still and not solid)
	for m in _mats:
		m.set_shader_parameter("swell", list)
		m.set_shader_parameter("swell_count", swells.size())
		m.set_shader_parameter("front", _front)
		m.set_shader_parameter("aim", aim)
