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
