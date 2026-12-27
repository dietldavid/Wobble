class_name Publikum
extends MultiMeshInstance3D
## Gummibärchen, die zuschauen: wippen im Takt und springen, wenn cheer() kommt.

const TONES := [Color(1, 0.25, 0.3), Color(1, 0.75, 0.15), Color(0.35, 0.85, 0.35), Color(1, 0.5, 0.15), Color(0.95, 0.95, 0.85)]

static var _bear: ArrayMesh

var seats: Array[Transform3D] = []
var _joy := 0.0
var _mm := MultiMesh.new()


static func bear() -> ArrayMesh:
	if _bear == null:
		var m := Teig.Masse.new()
		m.add(Kit.sphere(0.42), Transform3D(Basis.from_scale(Vector3(1, 1.15, 0.85)), Vector3(0, 0.45, 0)), Color.WHITE, Teig.GUMMI, 0.9)
		m.add(Kit.sphere(0.34), Transform3D(Basis.IDENTITY, Vector3(0, 1.08, 0)), Color.WHITE, Teig.GUMMI, 0.9)
		for side: float in [-1.0, 1.0]:
			m.add(Kit.sphere(0.13), Transform3D(Basis.IDENTITY, Vector3(side * 0.24, 1.38, 0)), Color.WHITE, Teig.GUMMI, 0.9)
			m.add(Kit.sphere(0.15), Transform3D(Basis.from_scale(Vector3(1, 1.7, 1)), Vector3(side * 0.42, 0.75, 0.05)), Color.WHITE, Teig.GUMMI, 0.9)
			m.add(Kit.sphere(0.06), Transform3D(Basis.IDENTITY, Vector3(side * 0.13, 1.14, 0.3)), Color(0.05, 0.02, 0.05), Teig.SCHOKO)
		_bear = m.mesh()
	return _bear


static func skin() -> StandardMaterial3D:
	var m := Kit.mat(Color.WHITE, 0.12, 0.9)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.emission_enabled = true
	m.emission = Color(0.12, 0.08, 0.1)
	return m


func _ready() -> void:
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = bear()
	_mm.instance_count = seats.size()
	for i in seats.size():
		_mm.set_instance_transform(i, seats[i])
		_mm.set_instance_color(i, TONES[(i * 7) % 5])
	multimesh = _mm
	material_override = skin()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func cheer(much := 1.0) -> void:
	_joy = maxf(_joy, much)
	Sfx.play("cheer", 1.0, -4.0)


func _process(delta: float) -> void:
	_joy = move_toward(_joy, 0.0, delta * 0.35)
	var beat := Music.beat() * PI
	for i in seats.size():
		var hop := absf(sin(beat + i * 0.35)) * (0.12 + _joy * 1.3)
		_mm.set_instance_transform(i, Transform3D(seats[i].basis * Basis(Vector3.BACK, sin(beat + i) * 0.12), seats[i].origin + Vector3.UP * hop))
