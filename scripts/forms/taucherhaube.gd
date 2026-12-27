class_name Taucherhaube
extends Node3D
## Aussehen der Taucherglocke: Glashaube mit goldenem Bogenrand und Nieten, Kirsche obenauf, hinten
## ein Propeller, vorn eine Lampe, die im Dunkeln angeht. Rechnet nur Schmuck, kein Verhalten.

const GOLD := Color(1.0, 0.72, 0.16)

var _p: Player
var _glass: ShaderMaterial
var _pack: Node3D ## dreht sich mit Klecks: Propeller und Lampe
var _screw: MeshInstance3D
var _lamp: SpotLight3D
var _lens: MeshInstance3D
var _spin := 0.0
var _swing := Vector2.ZERO ## Feder: Auslenkung, Tempo
var _was := Vector3.ZERO

static var _shell: ArrayMesh
static var _blades: ArrayMesh
static var _gear: ArrayMesh


func _init(player: Player) -> void:
	_p = player


func _ready() -> void:
	_glass = ShaderMaterial.new()
	_glass.shader = preload("res://shaders/becken/glocke.gdshader")
	var dome := Kit.part(self, Kit.sphere(1.0), _glass, Vector3(0, 0.95, 0), Vector3(0.95, 1.0, 0.95))
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _shell == null:
		_shell = _make_shell()
		_blades = _make_blades()
		_gear = _make_gear()
	Teig.show(self, _shell)
	_pack = Node3D.new()
	_p.visual._turn.add_child(_pack)
	Teig.show(_pack, _gear)
	_screw = Teig.show(_pack, _blades, Vector3(0, 0.62, -1.16))
	_lens = Teig.part(_pack, Kit.sphere(0.11), Color(1.0, 0.93, 0.7), Teig.LICHT, Vector3(0, 1.56, 0.8), {"glow": 0.6})
	_lamp = SpotLight3D.new()
	_lamp.position = Vector3(0, 1.5, 0.85)
	_lamp.rotation = Vector3(-0.12, PI, 0)
	_lamp.light_color = Color(1.0, 0.86, 0.6)
	_lamp.spot_range = 17.0
	_lamp.spot_angle = 33.0
	_lamp.spot_attenuation = 1.3
	_lamp.light_energy = 0.0
	_lamp.visible = false
	_pack.add_child(_lamp)


func _exit_tree() -> void:
	if is_instance_valid(_pack):
		_pack.queue_free()


static func _make_shell() -> ArrayMesh:
	var m := Teig.Masse.new()
	var rim := PackedVector3Array()
	for k in 72: # Bogenrand wie an einer Tortenhaube
		var a := TAU * k / 72.0
		rim.append(Vector3(cos(a), 0.05 * absf(sin(a * 6.0)), sin(a)) * Vector3(0.66, 1, 0.66) + Vector3.UP * 0.17)
	m.add(Kit.tube(rim, 0.085, 10, true), Transform3D.IDENTITY, GOLD, Teig.METALL)
	var hoop := PackedVector3Array()
	for k in 48:
		hoop.append(Vector3(cos(TAU * k / 48.0) * 0.82, 0.44, sin(TAU * k / 48.0) * 0.82))
	m.add(Kit.tube(hoop, 0.035, 8, true), Transform3D.IDENTITY, GOLD, Teig.METALL)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		m.add(Kit.sphere(0.055), Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.845, 0.44, sin(a) * 0.845)), Color(1.0, 0.86, 0.45), Teig.METALL)
	for k in 4: # Bügel hinauf zum Knauf
		var a := TAU * (k + 0.5) / 4.0
		var strap := PackedVector3Array()
		for i in 13:
			var f := lerpf(-0.53, 1.38, i / 12.0)
			strap.append(Vector3(cos(a) * cos(f) * 0.965, 0.95 + sin(f) * 1.015, sin(a) * cos(f) * 0.965))
		m.add(Kit.tube(strap, 0.026, 7), Transform3D.IDENTITY, GOLD, Teig.METALL)
	m.add(Kit.sphere(0.2), Transform3D(Basis.from_scale(Vector3(1.1, 0.42, 1.1)), Vector3(0, 1.96, 0)), GOLD, Teig.METALL)
	m.add(Kit.sphere(0.15), Transform3D(Basis.IDENTITY, Vector3(0, 2.13, 0)), Color(0.95, 0.08, 0.2), Teig.GUSS)
	m.add(Kit.tube(PackedVector3Array([Vector3(0, 2.25, 0), Vector3(0.03, 2.36, 0.01), Vector3(0.12, 2.47, 0.03)]), 0.018, 6), Transform3D.IDENTITY, Color(0.35, 0.55, 0.15), Teig.GUMMI)
	return m.mesh()


static func _make_gear() -> ArrayMesh:
	var m := Teig.Masse.new()
	m.add(Kit.tube(PackedVector3Array([Vector3(0, 0.62, -0.84), Vector3(0, 0.62, -1.1)]), 0.12, 12), Transform3D.IDENTITY, GOLD, Teig.METALL)
	m.add(Kit.sphere(0.13), Transform3D(Basis.IDENTITY, Vector3(0, 0.62, -1.08)), GOLD, Teig.METALL)
	var guard := PackedVector3Array()
	for k in 28:
		guard.append(Vector3(cos(TAU * k / 28.0) * 0.4, 0.62 + sin(TAU * k / 28.0) * 0.4, -1.14))
	m.add(Kit.tube(guard, 0.035, 8, true), Transform3D.IDENTITY, GOLD, Teig.METALL)
	for k in 3:
		var a := TAU * k / 3.0 + PI / 2
		m.add(Kit.tube(PackedVector3Array([Vector3(0, 0.62, -1.0), Vector3(cos(a) * 0.4, 0.62 + sin(a) * 0.4, -1.14)]), 0.022, 6), Transform3D.IDENTITY, GOLD, Teig.METALL)
	m.add(Kit.tube(PackedVector3Array([Vector3(0, 1.58, 0.62), Vector3(0, 1.56, 0.8)]), 0.13, 14), Transform3D.IDENTITY, GOLD, Teig.METALL)
	return m.mesh()


static func _make_blades() -> ArrayMesh:
	var m := Teig.Masse.new()
	m.add(Kit.sphere(0.075), Transform3D.IDENTITY, Color(0.95, 0.08, 0.2), Teig.GUSS)
	for k in 3:
		var turn := Basis(Vector3.BACK, TAU * k / 3.0)
		m.add(Kit.sphere(1.0), Transform3D(turn * Basis(Vector3.UP, 0.6) * Basis.from_scale(Vector3(0.085, 0.16, 0.022)), turn * Vector3(0, 0.19, 0)), [Color(1, 0.35, 0.55), Color(1.0, 0.95, 0.88), Color(0.3, 0.8, 0.95)][k], Teig.GUSS)
	return m.mesh()


func _process(delta: float) -> void:
	visible = _p.visual.visible # blinkt mit, solange Klecks unverwundbar ist
	if not is_instance_valid(_pack):
		return
	var form := _p.form as DiveForm
	if form == null:
		return
	var v := _p.velocity
	var push := v.length()
	_spin = lerpf(_spin, (6.0 + push * 3.4 if form.swimming else 1.2), 1.0 - exp(-5.0 * delta))
	_screw.rotation.z += _spin * delta
	# Die Haube schwabbelt, wenn sich das Tempo ruckartig ändert
	var jolt := clampf((v - _was).length() * 0.35, 0.0, 6.0)
	_was = v
	_swing.y += (jolt * 9.0 * delta * 10.0 - _swing.x * 190.0 - _swing.y * 7.0) * minf(delta, 0.03)
	_swing.x = clampf(_swing.x + _swing.y * minf(delta, 0.03), -0.8, 0.8)
	_glass.set_shader_parameter("schwung", _swing.x)
	var dark := 0.0
	var b := _p.get_parent() as Becken
	if b and form.swimming:
		dark = {5: 1.0, 7: 0.6, 10: 0.8, 2: 0.35, 3: 0.2}.get(b.here, 0.0)
	_lamp.light_energy = move_toward(_lamp.light_energy, dark * 3.2, delta * 3.0)
	_lamp.visible = _lamp.light_energy > 0.02
	_lens.set_instance_shader_parameter("glow", 0.5 + _lamp.light_energy * 0.8)
