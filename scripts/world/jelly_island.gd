class_name JellyIsland
extends Walkable
## Insel aus Gelee, Schokolade, Karamell oder Teig. Umriss: gestreckter Kreis mit Beulen.
## Mesh, Shader und height() benutzen dasselbe Randprofil und dieselbe Wellenformel -
## was man sieht, ist das, worauf Klecks steht.

enum Kind { JELLY, CHOCOLATE, CARAMEL }

const BEVEL := 0.9
const EDGE := 0.12 ## so weit außen kann man gerade noch stehen
const TABLE := 180 ## Stützstellen des Umrisses
const SHADERS := {
	Kind.JELLY: preload("res://shaders/jelly.gdshader"),
	Kind.CHOCOLATE: preload("res://shaders/choco_surface.gdshader"),
	Kind.CARAMEL: preload("res://shaders/caramel.gdshader"),
}

var radius := 20.0
var top_color := Color(1.0, 0.25, 0.45)
var deep_color := Color(0.6, 0.02, 0.2)
var kind := Kind.JELLY
var stretch := Vector2.ONE
var bumps := 0.0 ## 0 = rund, 0.1 = deutlich gewellter Umriss
var depth := 7.0
var bob := 0.0 ## schwimmt auf und ab (Meter)
var gain := 1.0
var material: ShaderMaterial

var _radii := PackedFloat32Array()
var _slope := PackedFloat32Array()
var _rest_y := 0.0


func _init(r := 20.0, top := Color(1.0, 0.25, 0.45), deep := Color(0.6, 0.02, 0.2)) -> void:
	radius = r
	top_color = top
	deep_color = deep


func _ready() -> void:
	_rest_y = global_position.y
	carries_waves = kind != Kind.CARAMEL
	match kind:
		Kind.CHOCOLATE:
			gain = 0.85
			speed_factor = Tuning.CHOCO_SPEED
			step_sound = "step_wet"
		Kind.CARAMEL:
			gain = 0.4
			speed_factor = Tuning.CARAMEL_SPEED
			jump_factor = Tuning.CARAMEL_JUMP
			step_sound = "step_wet"
	_build_outline()
	material = ShaderMaterial.new()
	material.shader = SHADERS[kind]
	material.set_shader_parameter("color_top", top_color)
	material.set_shader_parameter("color_deep", deep_color)
	material.set_shader_parameter("base_y", global_position.y)
	material.set_shader_parameter("gain", gain)
	Waves.register(material)
	var mi := MeshInstance3D.new()
	mi.mesh = _build_mesh()
	mi.material_override = material
	mi.extra_cull_margin = 4.0
	add_child(mi)
	# Der Körper liegt tiefer als jedes Wellental und dient nur als Seitenwand.
	add_body(_build_wall(), Vector3.ZERO, LAYER_SOLID | LAYER_CAMERA)


func _exit_tree() -> void:
	super()
	if material:
		Waves.unregister(material)


func _physics_process(_delta: float) -> void:
	if bob > 0.0:
		move_to(Vector3(global_position.x, _rest_y + sin(Waves.time * 0.9 + global_position.x) * bob, global_position.z))


func edge_distance(pos: Vector3) -> float:
	return _edge(pos.x - global_position.x, pos.z - global_position.z) - EDGE


func height(pos: Vector3) -> float:
	var y := global_position.y
	var p := profile(_edge(pos.x - global_position.x, pos.z - global_position.z))
	return y + p.x + (Waves.idle(pos.x, pos.z) + Waves.lift(pos.x, pos.z, _rest_y)) * gain * p.y


## Ruhehöhe für das Wellenfeld (schwimmende Inseln ändern sie nicht).
func wave_base() -> float:
	return _rest_y


func set_dent(pos: Vector3, amount: float) -> void:
	material.set_shader_parameter("dent", Vector4(pos.x, pos.z, amount, 0))


## Randprofil: x = Absenkung an der Rundung, y = Beweglichkeit (1 = volle Welle).
static func profile(edge: float) -> Vector2:
	var s := clampf((BEVEL - edge) / BEVEL, 0.0, 1.0)
	return Vector2((sqrt(1.0 - s * s) - 1.0) * BEVEL, 1.0 - 0.3 * s)


## Außenradius in einer Richtung (Winkel wie atan2(z, x)).
func outline(angle: float) -> float:
	var c := cos(angle)
	var s := sin(angle)
	var a := radius * stretch.x
	var b := radius * stretch.y
	var r := a * b / sqrt(b * b * c * c + a * a * s * s)
	var phase := position.x * 0.37 + position.z * 0.21
	return r * (1.0 + bumps * (sin(angle * 3.0 + phase) + 0.6 * sin(angle * 5.0 - phase * 1.7)) / 1.6)


func _build_outline() -> void:
	_radii.resize(TABLE + 1)
	_slope.resize(TABLE + 1)
	for i in TABLE + 1:
		var a := TAU * i / TABLE
		var r := outline(a)
		var dr := (outline(a + 0.01) - outline(a - 0.01)) / 0.02
		_radii[i] = r
		_slope[i] = 1.0 / sqrt(1.0 + dr * dr / (r * r))


func _edge(x: float, z: float) -> float:
	var t := fposmod(atan2(z, x), TAU) / TAU * TABLE
	var i := mini(int(t), TABLE - 1)
	var f := t - i
	return (lerpf(_radii[i], _radii[i + 1], f) - sqrt(x * x + z * z)) * lerpf(_slope[i], _slope[i + 1], f)


func _build_mesh() -> ArrayMesh:
	var big := radius * maxf(stretch.x, stretch.y)
	var rings := int(big / 0.3)
	var segs := clampi(int(big * 11.0), 96, 260)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	var rows := rings + 1 + 12 + 10
	for j in rows:
		for s in segs + 1:
			var ang := TAU * (s % segs) / segs
			var out := outline(ang)
			var dr := (outline(ang + 0.01) - outline(ang - 0.01)) / 0.02
			var tilt := 1.0 / sqrt(1.0 + dr * dr / (out * out))
			var dir := Vector3(cos(ang), 0, sin(ang))
			var side := (dir * out - Vector3(-dir.z, 0, dir.x) * dr).normalized()
			var bevel := BEVEL / tilt
			var pos: Vector3
			var n := Vector3.UP
			var move := 1.0
			var rim := 0.0
			if j <= rings:
				var f := float(j) / rings
				pos = dir * (out - bevel) * f
				rim = smoothstep(4.0, 0.0, (out - pos.length()) * tilt) * 0.6
			elif j <= rings + 12:
				var a := PI * 0.5 * (j - rings) / 12.0
				var p := profile(BEVEL * (1.0 - sin(a)))
				pos = dir * (out - bevel + sin(a) * bevel) + Vector3.UP * p.x
				n = side * sin(a) + Vector3.UP * cos(a)
				move = p.y
				rim = 0.6 + 0.4 * sin(a)
			else:
				var k := (j - rings - 12) / 10.0
				pos = dir * (out + sin(k * PI) * 0.35 - k * k * out * 0.14) + Vector3.UP * (-BEVEL - k * (depth - BEVEL))
				n = (side + Vector3.UP * (-0.25 - k * 0.3)).normalized()
				move = 0.7 * (1.0 - k)
				rim = 1.0 - k * 1.3
			verts.append(pos)
			normals.append(n)
			colors.append(Color(move, maxf(rim, 0.0), 0))
	for j in rows - 1:
		for s in segs:
			var p := j * (segs + 1) + s
			var q := p + segs + 1
			index.append_array([p, q, p + 1, p + 1, q, q + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_wall() -> ConcavePolygonShape3D:
	var faces := PackedVector3Array()
	var n := 56
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p := Vector3(cos(a), 0, sin(a)) * outline(a) + Vector3.DOWN * 1.3
		var q := Vector3(cos(b), 0, sin(b)) * outline(b) + Vector3.DOWN * 1.3
		var down := Vector3.DOWN * (depth - 1.3)
		faces.append_array([p, q, p + down, q, q + down, p + down, Vector3.DOWN * 1.3, q, p])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	return shape


# --- Bewuchs ---

## Zufälliger Punkt auf der Insel (lokal); edge = Mindestabstand zum Rand.
func random_spot(rng: RandomNumberGenerator, edge := 1.0) -> Vector3:
	for i in 20:
		var a := rng.randf() * TAU
		var r := outline(a) * sqrt(rng.randf())
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if _edge(p.x, p.z) > edge:
			return p
	return Vector3.ZERO


## Zuckergras in Büscheln, bevorzugt am Rand; die Mitte bleibt frei, damit man Wellen gut liest.
func add_grass(density: float, colors: Array[Color], clear := 0.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position) + 5
	var area := PI * radius * radius * stretch.x * stretch.y
	var spots: Array[Transform3D] = []
	var tones: Array[Color] = []
	for c in int(area * density * 0.11):
		var mid := random_spot(rng, 0.9)
		if mid.length() < clear or (_edge(mid.x, mid.z) > 5.0 and rng.randf() < 0.7):
			continue
		var tone := colors[rng.randi() % colors.size()]
		for i in rng.randi_range(9, 20):
			var p := mid + Vector3(rng.randfn(0, 0.42), 0, rng.randfn(0, 0.42))
			if _edge(p.x, p.z) < 0.8:
				continue
			var s := rng.randf_range(0.65, 1.25) * exp(-p.distance_to(mid) * 0.5)
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), p))
			tones.append(tone.lerp(Color.WHITE, rng.randf() * 0.18))
	_scatter(Kit.cached("blade", _blade), spots, tones, 1.0)


## Bunte Streusel, die auf der Oberfläche liegen.
func add_sprinkles(density: float, colors: Array[Color]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position) + 9
	var spots: Array[Transform3D] = []
	var tones: Array[Color] = []
	for i in int(PI * radius * radius * stretch.x * stretch.y * density):
		var p := random_spot(rng, 0.7)
		var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI / 2 + rng.randf_range(-0.25, 0.25))
		spots.append(Transform3D(basis.scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), p + Vector3.UP * 0.02))
		tones.append(colors[rng.randi() % colors.size()])
	var capsule := func() -> Mesh:
		var m := CapsuleMesh.new()
		m.radius = 0.055
		m.height = 0.34
		m.radial_segments = 8
		m.rings = 3
		return m
	_scatter(Kit.cached("sprinkle", capsule), spots, tones, 0.0)


func _scatter(mesh: Mesh, spots: Array[Transform3D], tones: Array[Color], bend: float) -> void:
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		mm.set_instance_custom_data(i, tones[i])
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/grass.gdshader")
	m.set_shader_parameter("base_y", global_position.y if is_inside_tree() else position.y)
	m.set_shader_parameter("bend", bend)
	Waves.register(m)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 4.0
	node.visibility_range_end = 75.0
	node.add_to_group("grass")
	node.tree_exiting.connect(func() -> void: Waves.unregister(m))
	add_child(node)


## Ein gebogener Halm, unten breit, oben rund.
static func _blade() -> Mesh:
	return Kit.surface(2, 5, func(u: float, v: float) -> Vector3:
		var w := 0.055 * (1.0 - v * v * 0.8)
		return Vector3((u - 0.5) * 2.0 * w, v * 0.52, v * v * 0.13 - absf(u - 0.5) * 0.05 * (1.0 - v)))
