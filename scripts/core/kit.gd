class_name Kit
## Kleine Helfer zum Bauen von Meshes, Materialien und Partikeln im Code.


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


static func sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m


static func cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	return m


static func capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	return m


static func particles(color: Color, amount: int, speed: float, size := 0.12) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := sphere(size)
	mesh.radial_segments = 10
	mesh.rings = 5
	mesh.material = mat(color, 0.2, 0.0)
	p.mesh = mesh
	p.amount = amount
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -14, 0)
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(0.6, 0.8))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	p.scale_amount_min = 0.4
	p.lifetime = 0.8
	return p


static func burst(parent: Node, pos: Vector3, color: Color, amount := 18, speed := 7.0, size := 0.12) -> void:
	var p := particles(color, amount, speed, size)
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


## Zylinder mit runden Kanten, Unterseite bei y = 0.
static func pillow(r: float, h: float, bevel: float) -> ArrayMesh:
	var prof: Array[Vector2] = [Vector2(0.001, h)]
	for i in 9:
		var a := PI * 0.5 * i / 8.0
		prof.append(Vector2(r - bevel + sin(a) * bevel, h - bevel + cos(a) * bevel))
	for i in 9:
		var a := PI * 0.5 * i / 8.0
		prof.append(Vector2(r - bevel + cos(a) * bevel, bevel - sin(a) * bevel))
	prof.append(Vector2(0.001, 0))
	return lathe(prof)


## Dreht ein Profil (Radius, Höhe; von oben nach unten) um die Y-Achse.
static func lathe(prof: Array[Vector2], segs := 48) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in prof.size():
		var a := prof[maxi(i - 1, 0)]
		var b := prof[mini(i + 1, prof.size() - 1)]
		var n := Vector2(a.y - b.y, b.x - a.x).normalized()
		for s in segs + 1:
			var ang := TAU * s / segs
			var dir := Vector3(cos(ang), 0, sin(ang))
			st.set_uv(Vector2(float(s) / segs, float(i) / (prof.size() - 1)))
			st.set_normal((dir * n.x + Vector3.UP * n.y).normalized())
			st.add_vertex(dir * prof[i].x + Vector3.UP * prof[i].y)
	for i in prof.size() - 1:
		for s in segs:
			var p := i * (segs + 1) + s
			var q := p + segs + 1
			for idx: int in [p, q, p + 1, p + 1, q, q + 1]:
				st.add_index(idx)
	return st.commit()


## Kurz aufleuchtender, wachsender Ring.
static func ring(parent: Node, pos: Vector3, color: Color, size: float, time := 0.4) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.86
	torus.outer_radius = 1.0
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
