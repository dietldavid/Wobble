class_name Strudel
extends Node3D
## Das Becken läuft ab: Klecks surft im Trichter die Spirale hinunter, mitten zwischen allem, was
## mit abfließt. Liegt weit abseits des Beckens.

signal ended

const O := Vector3(4000, 0, 0)
const HIGH := 150.0
const DEEP := 72.0
const TURNS := 3.6

var fluss: Fluss
var track: Bahn
var _fall: Bahn
var coins: Array[Coin] = []
var _level: Becken
var _swim: MultiMesh ## Bärchen in Donutringen
var _rings: MultiMesh
var _funnel: MeshInstance3D
var _hat: Node3D


func _init(of: Becken) -> void:
	_level = of
	var stops := []
	var n := int(TURNS * 10)
	for i in n + 1:
		var k := float(i) / n
		var a := k * TURNS * TAU
		var r := lerpf(46.0, 11.0, k ** 0.9)
		stops.append([O + Vector3(cos(a) * r, lerpf(HIGH, DEEP, k ** 1.15), sin(a) * r), lerpf(6.5, 5.0, k), lerpf(16.0, 30.0, k)])
	track = Bahn.new(stops, 6.0)
	for i in 7: # nur fürs Auge: Am Ende stürzt der Strom in den Abfluss
		var a := (TURNS + 0.055 * (i + 1)) * TAU
		var r := 11.0 - 0.75 * i
		stops.append([O + Vector3(cos(a) * r, DEEP - 1.3 * (i + 1) ** 1.9, sin(a) * r), 5.0 - 0.3 * i, 30.0])
	_fall = Bahn.new(stops, 6.0)


func build(home: Abschnitt) -> void:
	fluss = Fluss.new(_level, track)
	fluss.can_flip = false
	fluss.surf = true
	fluss.gentle = true
	fluss.pace = 25.0
	fluss.wide = 78.0
	fluss.land_y = -1000.0 # nach dem Ende fällt Klecks weiter in den Abfluss, bis die Blende zu ist
	add_child(fluss)
	fluss.arrived.connect(func() -> void: ended.emit())
	Meer.flow_band(self, _fall.ribbon(func(k: float, s: float) -> Vector2: return Vector2(k * (_fall.half(s) + 1.2), 0.55 * k * k * k * k), 10), 24.0, 6.5)
	_cone()
	var rng := RandomNumberGenerator.new()
	rng.seed = 10
	var s := 60.0
	var turn := 0
	while s < track.length - 40.0: # Hindernisse im Wechsel, dazwischen Taler auf der freien Spur
		var side := -1.0 if turn % 2 else 1.0
		var w := track.half(s)
		match turn % 4:
			0, 1: _block(s, side * w * 0.45, w * 0.55, 3.0, ["macaron", "muffin"][turn % 2])
			2: _bar(s, w)
			3:
				_block(s, -w * 0.72, w * 0.3, 3.4, "toertchen")
				_block(s, w * 0.72, w * 0.3, 3.4, "toertchen")
		for i in 6:
			var c := home.coin(track.at(s - 9.0 + i * 3.4, -side * w * 0.5 if turn % 4 < 2 else 0.0, 0.9 + (2.2 * sin(PI * i / 5.0) if turn % 4 == 2 else 0.0)))
			coins.append(c)
		s += rng.randf_range(34.0, 42.0) * 1.15
		turn += 1
	_company()


## Hindernis, das nachgibt: from, to in Bahnkoordinaten.
func _block(s: float, x: float, half: float, tall: float, kind: String) -> void:
	var node := Konfekt.model(self, kind, track.at(s, x, -0.4), {"scale": Teig.fit(kind, half * 2.3), "glow": 0.15})
	node.basis = track.frame(s).scaled(Vector3.ONE * Teig.fit(kind, half * 2.3))
	_hurdle(Vector3(s - half * 0.7, x - half, -1.0), Vector3(s + half * 0.7, x + half, tall * 0.72), node)


## Niedriges Waffelröllchen quer: drüberspringen.
func _bar(s: float, w: float) -> void:
	var m := Teig.Masse.new()
	m.add(Kit.cyl(0.6, 0.6, w * 2.1), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), Teig.WAFER, Teig.WAFFEL)
	for side: float in [-1.0, 1.0]:
		m.add(Kit.cyl(0.66, 0.66, 1.6), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(side * w * 0.9, 0, 0)), Teig.COCOA, Teig.SCHOKO)
	var node := Teig.show(self, m.mesh(), track.at(s, 0, 0.5))
	node.basis = track.frame(s)
	_hurdle(Vector3(s - 0.4, -w, 0.0), Vector3(s + 0.4, w, 1.0), node)


func _hurdle(from: Vector3, to: Vector3, node: Node3D) -> void:
	var o := Fluss.Hurdle.new(from, to, node)
	o.broke = func() -> void:
		node.visible = false
		Kit.burst(self, node.global_position, Color(1, 0.8, 0.6), 40, 11.0, 0.3)
		Sfx.play("crumble", 1.1, -3.0)
	fluss.hurdles.append(o)


## Trichter aus wirbelnder Limonade hinter der Bahn.
func _cone() -> void:
	var skin := Kit.surface(96, 64, func(u: float, v: float) -> Vector3:
		var a := -u * TAU
		var y := lerpf(HIGH + 16.0, DEEP - 82.0, v)
		var k := clampf((HIGH + 16.0 - y) / (HIGH - DEEP + 32.0), 0.0, 1.0)
		var r := lerpf(66.0, 24.0, k ** 0.8) * (1.0 - 0.94 * smoothstep(DEEP - 14.0, DEEP - 82.0, y)) + 1.1 * sin(a * 3.0 + k * 22.0) * smoothstep(1.0, 0.92, v)
		return O + Vector3(cos(a) * r, y, sin(a) * r))
	_funnel = MeshInstance3D.new()
	_funnel.mesh = skin
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/becken/strudel.gdshader")
	m.set_shader_parameter("mitte", O)
	m.set_shader_parameter("hoch", HIGH + 16.0)
	m.set_shader_parameter("lang", HIGH - DEEP + 98.0)
	_funnel.material_override = m
	_funnel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_funnel)
	var eye := OmniLight3D.new() # Licht vom Abfluss
	eye.position = O + Vector3.UP * (DEEP - 4.0)
	eye.light_color = Color(0.55, 1.0, 0.9)
	eye.light_energy = 6.0
	eye.omni_range = 60.0
	add_child(eye)


## Bärchen in Donutringen und der Zylinder des Barons treiben mit.
func _company() -> void:
	_swim = MultiMesh.new()
	_swim.transform_format = MultiMesh.TRANSFORM_3D
	_swim.use_colors = true
	_swim.mesh = Publikum.bear()
	_swim.instance_count = 16
	_rings = MultiMesh.new()
	_rings.transform_format = MultiMesh.TRANSFORM_3D
	_rings.mesh = Konfekt.mesh("donut")
	_rings.instance_count = 16
	for i in 16:
		_swim.set_instance_color(i, Publikum.TONES[i % 5])
	for k in 2:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _swim if k == 0 else _rings
		if k == 0:
			mi.material_override = Publikum.skin()
		else:
			Konfekt.look(mi, {"glow": 0.2})
		mi.custom_aabb = AABB(O + Vector3(-60, DEEP - 20, -60), Vector3(120, HIGH - DEEP + 40, 120))
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(mi)


func start(p: Player) -> void:
	for o in fluss.hurdles:
		o.done = false
		o.node.visible = true
	p.place(track.at(3.0, 0, 0.6))
	p.velocity = track.dir(3.0) * 18.0
	fluss.begin(p)


func _process(_delta: float) -> void:
	if fluss == null or not fluss.on:
		return
	var size := Teig.fit("donut", 2.6)
	for i in 16:
		var s := fposmod(fluss.s * 0.8 + 14.0 + i * track.length / 16.0, track.length - 4.0)
		var x := track.half(s) * (0.96 if i % 2 else -0.96)
		var f := track.frame(s) * Basis(Vector3.UP, Waves.time * 1.4 + i)
		var at := track.at(s, x, 0.35 + 0.15 * sin(Waves.time * 4.0 + i))
		_rings.set_instance_transform(i, Transform3D(f.scaled(Vector3.ONE * size), at))
		_swim.set_instance_transform(i, Transform3D(f.scaled(Vector3.ONE * 1.25), at))
