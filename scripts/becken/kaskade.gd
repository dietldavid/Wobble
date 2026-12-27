class_name Kaskade
## Kleine Limonadenfälle, Sinterbecken und der Stoff der Fontänen. Alles stockt mit, wenn die Welt fest wird.

static var _noise: Texture2D
static var _jet: Array[ShaderMaterial] = []


static func rausch() -> Texture2D:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.018
		n.fractal_octaves = 4
		var img := n.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise


## Gemeinsamer Stoff aller Fontänen, flüssig oder fest.
static func strahl(solid := false) -> ShaderMaterial:
	if _jet.is_empty():
		for shader: Shader in [preload("res://shaders/becken/fontaene.gdshader"), preload("res://shaders/becken/fontaene_fest.gdshader")]:
			var m := ShaderMaterial.new()
			m.shader = shader
			m.set_shader_parameter("rausch", rausch())
			Waves.register(m)
			_jet.append(m)
	return _jet[1 if solid else 0]


static func _mat(opt: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/becken/kaskade.gdshader")
	m.set_shader_parameter("rausch", rausch())
	for key: String in opt:
		m.set_shader_parameter(key, opt[key])
	return m


## Läuft von from waagrecht bis zur Kante (z = edge) und fällt dann bis y = low. out = +1 fällt nach +z.
static func fall(parent: Node3D, from: Vector3, edge: float, low: float, width: float, out := 1.0) -> void:
	var line: Array[Vector2] = [] # z, y
	var run := absf(edge - from.z)
	for i in 4:
		line.append(Vector2(lerpf(from.z, edge + out * 0.3, i / 3.0), from.y + 0.06))
	var deep := from.y - low
	for i in range(1, 13):
		var t := i / 12.0
		line.append(Vector2(edge + out * (0.3 + 0.34 * (1.0 - exp(-t * 6.0))), from.y + 0.06 - deep * t * (0.35 + 0.65 * t)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	const N := 8
	for i in line.size():
		if i:
			along += line[i].distance_to(line[i - 1])
		var wide := width * (1.0 + 0.22 * smoothstep(0.0, 1.0, along / (run + deep)))
		for k in N + 1:
			var u := k / float(N)
			st.set_uv(Vector2(u, along))
			var dir := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
			st.set_normal(Vector3((u - 0.5) * 0.9, dir.x * out, -dir.y * out).normalized())
			st.add_vertex(Vector3(from.x + (u - 0.5) * wide, line[i].y, line[i].x + out * 0.1 * sin(u * PI)))
	for i in line.size() - 1:
		for k in N:
			var a := i * (N + 1) + k
			for q: int in [a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1]:
				st.add_index(q)
	Kit.part(parent, st.commit(), _mat({"lang": along}))
	var foam := Kit.particles(Color(0.95, 1, 1), 16, 2.4, 0.2)
	foam.position = Vector3(from.x, low + 0.1, edge + out * 0.7)
	foam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	foam.emission_box_extents = Vector3(width * 0.5, 0.05, 0.2)
	foam.lifetime = 0.7
	foam.visibility_range_end = 60.0
	foam.add_to_group("schaum")
	parent.add_child(foam)


## Flaches Sinterbecken: gewellter Kandisrand, darin Limonade.
static func pool(parent: Node3D, at: Vector3, r: float, tone: Color) -> void:
	var m := Teig.Masse.new()
	var prof := [[1.12, 0.0], [1.14, 0.2], [1.06, 0.36], [0.97, 0.36], [0.92, 0.2], [0.9, 0.0]]
	m.sheet(prof.size() - 1, 56, func(i: int, j: int) -> Vector3:
		var a := -TAU * j / 56.0
		var w := 1.0 + 0.035 * sin(a * 9.0) + 0.03 * sin(a * 4.0 + 1.0)
		return at + Vector3(cos(a) * r * prof[i][0] * w, prof[i][1], sin(a) * r * prof[i][0] * w), tone, Teig.KANDIS, Callable(), false, func(i: int, _j: int) -> Color:
			return tone.lerp(Color.WHITE, 0.55 if i in [2, 3] else 0.1))
	Teig.show(parent, m.mesh())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 40:
		for q: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * j / 40.0) * r * 0.98, Vector2.from_angle(TAU * (j + 1) / 40.0) * r * 0.98]:
			st.set_uv(q)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q.x, 0, q.y))
	Kit.part(parent, st.commit(), _mat({"eben": true, "radius": r * 0.95}), at + Vector3.UP * 0.2)


## Schaumkrone einer Fontäne: ein Kranz aus Blasen.
static func krone() -> Mesh:
	return Kit.cached("schaumkrone", func() -> Mesh:
		var st := SurfaceTool.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for i in 26:
			var a := i * 2.4
			var far := 1.45 * sqrt(i / 25.0)
			var r := rng.randf_range(0.34, 0.52)
			st.append_from(Kit.sphere(r), 0, Transform3D(Basis.IDENTITY, Vector3(cos(a) * far, -r * 0.62 - 0.1 * far, sin(a) * far)))
		return st.commit())


## Erstarrte Krone: eine glatte Sahnekappe mit geschwungenen Rippen und Tropfnasen. Oben eben, dort steht Klecks.
static func kappe() -> Mesh:
	return Kit.cached("sahnekappe", func() -> Mesh:
		var line: Array[Vector2] = [Vector2(1.2, -0.62), Vector2(1.58, -0.6), Vector2(1.8, -0.38), Vector2(1.73, -0.12), Vector2(1.42, -0.01), Vector2(0.8, 0.0), Vector2(0.0, 0.0)] # Halbmesser, Höhe
		return Kit.surface(120, 30, func(u: float, v: float) -> Vector3:
			var at := clampf(v, 0.0, 1.0) * (line.size() - 1)
			var k := mini(int(at), line.size() - 2)
			var q := line[k].cubic_interpolate(line[k + 1], line[maxi(k - 1, 0)], line[mini(k + 2, line.size() - 1)], at - k)
			var a := -u * TAU
			var rib := sin(a * 9.0 + q.x * 2.4) * smoothstep(0.25, 1.3, q.x)
			var drip := pow(0.5 + 0.5 * sin(a * 5.0 + sin(a * 2.0)), 2.0) * smoothstep(0.45, 0.1, v)
			var far := maxf(q.x, 0.0) * (1.0 + 0.04 * rib)
			return Vector3(cos(a) * far, q.y + 0.04 * rib - 0.3 * drip, sin(a) * far)))
