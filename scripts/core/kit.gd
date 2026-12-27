class_name Kit
## Kleine Helfer zum Bauen von Meshes, Materialien und Partikeln im Code.

static var _models := {}
static var _meshes := {}
static var _drop: ShaderMaterial


static func mat(color: Color, rough := 0.25, coat := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.clearcoat_enabled = coat > 0.0
	m.clearcoat = coat
	m.clearcoat_roughness = 0.08
	m.rim_enabled = true
	m.rim = 0.25
	return m


static func part(parent: Node3D, mesh: Mesh, material: Material, pos := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.scale = size
	parent.add_child(mi)
	return mi


## Teil mit dem gemeinsamen Lackmaterial. look: rough, coat, sugar_amount, glow, tall, on_wave, base_y
static func candy(parent: Node3D, mesh: Mesh, tint: Color, pos := Vector3.ZERO, look := {}) -> MeshInstance3D:
	var mi := part(parent, mesh, Waves.candy, pos)
	mi.set_instance_shader_parameter("tint", tint)
	for key: String in look:
		mi.set_instance_shader_parameter(key, look[key])
	return mi


## Gebackene Figur aus models/.
static func model(parent: Node3D, file: String, tint := Color.WHITE, pos := Vector3.ZERO, look := {}) -> MeshInstance3D:
	if not _models.has(file):
		_models[file] = load("res://models/%s.res" % file)
	return candy(parent, _models[file], tint, pos, look)


static func cached(key: String, build: Callable) -> Mesh:
	if not _meshes.has(key):
		_meshes[key] = build.call()
	return _meshes[key]


static func sphere(r: float) -> Mesh:
	return cached("sphere%.3f" % r, func() -> Mesh:
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		if r < 0.6: # kleine Kugeln: weniger Dreiecke, sieht man nicht
			m.radial_segments = 20
			m.rings = 9
		return uncolored(m))


## Vertexfarbe mit Alpha 0: das Mesh nimmt die Farbe tint an.
static func uncolored(m: PrimitiveMesh) -> ArrayMesh:
	var arrays := m.get_mesh_arrays()
	var colors := PackedColorArray()
	colors.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	colors.fill(Color(1, 1, 1, 0))
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


static func cyl(top: float, bottom: float, h: float) -> Mesh:
	return cached("cyl%.3f_%.3f_%.3f" % [top, bottom, h], func() -> Mesh:
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.radial_segments = 24
		m.rings = 1
		m.height = h
		return uncolored(m))


## Glänzende Tropfen, unter Wasser Seifenblasen (shaders/tropfen.gdshader). Danach dürfen alle Werte geändert werden.
static func particles(color: Color, amount: int, speed: float, size := 0.12) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = cached("dot_%.2f" % size, func() -> Mesh:
		var mesh := SphereMesh.new()
		mesh.radius = size
		mesh.height = size * 2.0
		mesh.radial_segments = 12
		mesh.rings = 6
		mesh.material = _drop_material()
		return mesh)
	p.color = color
	p.particle_flag_align_y = true # der Tropfen streckt sich in Flugrichtung
	p.draw_order = CPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	p.amount = amount
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -14, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(0.6, 0.8))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	p.scale_amount_min = 0.4
	p.lifetime = 0.8
	return p


static func _drop_material() -> ShaderMaterial:
	if _drop == null:
		_drop = ShaderMaterial.new()
		_drop.shader = preload("res://shaders/tropfen.gdshader")
	return _drop


static func burst(parent: Node, pos: Vector3, color: Color, amount := 18, speed := 7.0, size := 0.12) -> void:
	var p := particles(color, amount, speed, size)
	if Water.here(pos): # Blasen bremsen im Wasser ab und steigen auf
		p.set_instance_shader_parameter("blase", 1.0)
		p.gravity = Vector3(0, 4.0, 0)
		p.damping_min = speed
		p.damping_max = speed * 1.6
		p.lifetime = 1.3
	_once(parent, pos, p)


static func _once(parent: Node, pos: Vector3, p: CPUParticles3D) -> void:
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


## Bunter Streuselregen für Erfolge.
static func confetti(parent: Node, pos: Vector3, amount := 60) -> void:
	for c: Color in [Color(1, 0.2, 0.4), Color(1, 0.75, 0.1), Color(0.1, 0.8, 0.7), Color(0.55, 0.3, 1)]:
		var p := particles(c, int(amount / 4.0), 11.0, 0.09)
		p.mesh = cached("streusel", func() -> Mesh:
			var mesh := CapsuleMesh.new()
			mesh.radius = 0.045
			mesh.height = 0.2
			mesh.radial_segments = 10
			mesh.rings = 3
			var m := mat(Color.WHITE, 0.2)
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			mesh.material = m
			return mesh)
		_once(parent, pos, p)


## Kurz aufleuchtender, wachsender Ring.
static func ring(parent: Node, pos: Vector3, color: Color, size: float, time := 0.4) -> void:
	var torus := cached("ring", func() -> Mesh:
		var t := TorusMesh.new()
		t.inner_radius = 0.86
		t.outer_radius = 1.0
		return t)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	var mi := MeshInstance3D.new()
	mi.mesh = torus
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mi.scale = Vector3.ONE * 0.3
	parent.add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.2
	var t := mi.create_tween().set_parallel()
	t.tween_property(mi, "scale", Vector3(size, 0.5, size), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(m, "albedo_color:a", 0.0, time)
	t.chain().tween_callback(mi.queue_free)


# --- Formen ---

## Netz aus einer Funktion f(u, v) -> Vector3; color(u, v) -> Color (Alpha 0 = einfärbbar).
static func surface(nu: int, nv: int, f: Callable, color := Callable()) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var e := 0.002
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			var a: Vector3 = f.call(u + e, v) - f.call(u - e, v)
			var b: Vector3 = f.call(u, minf(v + e, 1.0)) - f.call(u, maxf(v - e, 0.0))
			var n := a.cross(b)
			st.set_color(color.call(u, v) if color.is_valid() else Color(1, 1, 1, 0))
			st.set_uv(Vector2(u, v))
			st.set_normal(n.normalized() if n.length_squared() > 1e-14 else Vector3.UP)
			st.add_vertex(f.call(u, v))
	for j in nv:
		for i in nu:
			var p := j * (nu + 1) + i
			var q := p + nu + 1
			for idx: int in [p, q, p + 1, p + 1, q, q + 1]:
				st.add_index(idx)
	return st.commit()


## Rohr entlang einer Punktliste, Enden abgerundet.
static func tube(points: PackedVector3Array, r: float, sides := 8, closed := false, color := Callable(), twist := 0.0) -> ArrayMesh:
	var n := points.size()
	var frames: Array[Basis] = []
	var up := Vector3.UP
	for i in n:
		var a := points[(i - 1 + n) % n] if closed else points[maxi(i - 1, 0)]
		var b := points[(i + 1) % n] if closed else points[mini(i + 1, n - 1)]
		var t := (b - a).normalized()
		if absf(t.dot(up)) > 0.95:
			up = Vector3.RIGHT if absf(t.x) < 0.9 else Vector3.FORWARD
		var side := t.cross(up).normalized()
		up = side.cross(t).normalized()
		frames.append(Basis(side, up, t))
	var rings := n if closed else n + 2
	var f := func(u: float, v: float) -> Vector3:
		var x := v * (rings if closed else rings - 1)
		var i := mini(int(x), rings - (1 if closed else 2))
		var w := x - i
		var pick := func(k: int) -> Vector3:
			var idx := k % n if closed else clampi(k - 1, 0, n - 1)
			var rad := r if closed or (k > 0 and k < rings - 1) else 0.0
			var ang := -(u - twist * v) * TAU # verdrehtes Netz: Streifen folgen den Kanten
			return points[idx] + (frames[idx].x * cos(ang) + frames[idx].y * sin(ang)) * rad
		return (pick.call(i) as Vector3).lerp(pick.call(i + 1), w)
	return surface(sides, rings if closed else rings - 1, f, color)


## Zylinder mit runden Kanten, Unterseite bei y = 0.
static func pillow(r: float, h: float, bevel: float) -> Mesh:
	return cached("pillow%.2f_%.2f_%.2f" % [r, h, bevel], func() -> Mesh:
		var prof: Array[Vector2] = [Vector2(0.001, h)]
		for i in 9:
			var a := PI * 0.5 * i / 8.0
			prof.append(Vector2(r - bevel + sin(a) * bevel, h - bevel + cos(a) * bevel))
		for i in 9:
			var a := PI * 0.5 * i / 8.0
			prof.append(Vector2(r - bevel + cos(a) * bevel, bevel - sin(a) * bevel))
		prof.append(Vector2(0.001, 0))
		return lathe(prof))


## Dreht ein Profil (Radius, Höhe; von oben nach unten) um die Y-Achse. wavy: Riffelung (Anzahl, Tiefe).
static func lathe(prof: Array[Vector2], segs := 48, wavy := Vector2.ZERO, colors: Array[Color] = []) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in prof.size():
		var a := prof[maxi(i - 1, 0)]
		var b := prof[mini(i + 1, prof.size() - 1)]
		var n := Vector2(a.y - b.y, b.x - a.x).normalized()
		for s in segs + 1:
			var ang := TAU * s / segs
			var dir := Vector3(cos(ang), 0, sin(ang))
			var side := Vector3(-sin(ang), 0, cos(ang))
			var w := 1.0 + wavy.y * cos(ang * wavy.x)
			var dw := -wavy.y * wavy.x * sin(ang * wavy.x)
			st.set_uv(Vector2(float(s) / segs, float(i) / (prof.size() - 1)))
			st.set_color(colors[i] if i < colors.size() else Color(1, 1, 1, 0))
			st.set_normal((dir * n.x - side * dw * n.x + Vector3.UP * n.y).normalized())
			st.add_vertex(dir * prof[i].x * w + Vector3.UP * prof[i].y)
	for i in prof.size() - 1:
		for s in segs:
			var p := i * (segs + 1) + s
			var q := p + segs + 1
			for idx: int in [p, q, p + 1, p + 1, q, q + 1]:
				st.add_index(idx)
	return st.commit()


## Gedrehte Sahnehaube wie aus dem Spritzbeutel, Grundfläche bei y = 0.
static func swirl(r: float, h: float, turns := 1.6) -> Mesh:
	return cached("swirl%.2f_%.2f" % [r, h], func() -> Mesh:
		return surface(72, 40, func(u: float, v: float) -> Vector3:
			var y := 1.0 - v
			var body := pow(v, 0.72) * (1.0 + 0.1 * sin(y * TAU * 3.0))
			var a := u * TAU
			var lobe := 1.0 + 0.13 * cos(a * 6.0 + y * TAU * turns * 3.0)
			if v > 0.96:
				body *= 1.0 - (v - 0.96) * 6.0
			return Vector3(cos(a) * body * lobe * r, y * h, sin(a) * body * lobe * r)))


## Lutscherscheibe mit Spirale, steht in der XY-Ebene.
static func lolly(r: float, a_color: Color, b_color: Color) -> Mesh:
	return cached("lolly%.2f%s%s" % [r, a_color.to_html(), b_color.to_html()], func() -> Mesh:
		return surface(96, 40, func(u: float, v: float) -> Vector3:
			var s := v * PI
			var rad := sin(s)
			var a := -(u - rad * 0.57) * TAU # Netz dreht sich mit der Spirale
			var d := signf(cos(s)) * pow(absf(cos(s)), 0.7) * 0.24
			return Vector3(cos(a) * rad, sin(a) * rad, d) * r,
			func(u: float, _v: float) -> Color:
				return a_color.lerp(b_color, smoothstep(-0.25, 0.25, sin(u * 3.0 * TAU)))))


## Zuckerstange: Bogen mit Streifen, Fuß bei y = 0.
static func cane(h: float, r: float, hook: float, a_color: Color, b_color: Color) -> Mesh:
	return cached("cane%.2f_%.2f_%s" % [h, r, a_color.to_html()], func() -> Mesh:
		var pts := PackedVector3Array()
		var turns := h * 1.1 if r < 0.5 else 4.0
		var straight := maxi(14, int(turns * 11.0))
		for i in straight + 1:
			pts.append(Vector3(0, (h - hook) * i / straight, 0))
		for i in range(1, 15):
			var a := PI * i / 14.0 * 1.1
			pts.append(Vector3(hook * (1.0 - cos(a)), h - hook + sin(a) * hook, 0))
		return tube(pts, r, 20, false, func(u: float, _v: float) -> Color:
			return a_color.lerp(b_color, smoothstep(-0.2, 0.2, sin(u * TAU))), turns))


## Zeigt jeden Effekt einmal hinter der geschlossenen Blende, damit später nichts ruckelt.
static func prewarm(scene: Node) -> void:
	var cam := scene.get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position - cam.global_basis.z * 6.0
	confetti(scene, at, 8)
	burst(scene, at, Color(1, 0.8, 0.85), 4, 3.0, 0.07)
	ring(scene, at, Color.WHITE, 1.0, 0.2)
	var lamp := OmniLight3D.new() # Kerzen: Materialien auch in der Variante mit Punktlicht übersetzen
	lamp.omni_range = 40.0
	lamp.light_energy = 0.05
	scene.add_child(lamp)
	lamp.global_position = at
	scene.get_tree().create_timer(0.12).timeout.connect(lamp.queue_free)
