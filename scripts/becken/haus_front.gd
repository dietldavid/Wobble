class_name HausFront
extends Node3D
## Vorderseite der versunkenen Konditorei. Von draußen ein bewohntes Haus: warme Fenster, Markise, Ladenschild,
## Lauflicht um den Eingang, davor ein Lichterweg und eine Boje mit Pfeil. Sobald Klecks drin ist, rollen die
## Wände wie Rollläden hoch, und das Puppenhaus liegt offen.

const Z := -1025.0 ## Vorderkante der Mauer
const DOOR := Rect2(-37, 24, 14, 10) ## Eingang: x, y, Breite, Höhe
const PLASTER := [Color(0.98, 0.72, 0.76), Color(0.62, 0.84, 0.8), Color(0.74, 0.64, 0.9), Color(0.98, 0.84, 0.58)]
const WARM := Color(1.0, 0.74, 0.36)
const BUOY := Vector3(-30, Karte.LOW, -1016)

var sea: Meer
var _ground: Callable ## Sandhöhe an (x, z)
var _walls: Array[Node3D] = [] ## je Zimmer ein Rollladen, Ursprung an seiner Oberkante
var _yard := Node3D.new() ## Laternen, Boje, Rahmen: stünden drinnen vor der Kamera
var _open := false
var _roll: Tween
var _bulbs: Array[MeshInstance3D] = [] ## drei Gruppen für das Lauflicht
var _arrow: Node3D
var _buoy: Spielerei.Wackel
var _line: MeshInstance3D
var _glow: OmniLight3D


func _init(of: Meer, ground: Callable) -> void:
	sea = of
	_ground = ground


func _ready() -> void:
	add_child(_yard)
	_wall(-42.2, -17.6, 34.2, 47.8, PLASTER[0], [Vector4(-38.6, 41.4, 3.6, 4.6), Vector4(-32.8, 41.4, 3.6, 4.6), Vector4(-27.0, 41.4, 3.6, 4.6), Vector4(-21.2, 41.4, 3.6, 4.6)])
	_piers()
	_wall(-17.6, 7.0, 22.4, 52.8, PLASTER[1], [Vector4(-12.6, 27.0, 4.4, 6.4), Vector4(2.0, 27.0, 4.4, 6.4), Vector4(-12.6, 42.6, 4.4, 5.6), Vector4(-5.3, 42.6, 4.4, 5.6), Vector4(2.0, 42.6, 4.4, 5.6), Vector4(-5.3, 27.0, 4.4, 6.4), Vector4(-5.3, 36.0, 3.6, 3.2)])
	_wall(7.0, 31.6, 22.4, 56.8, PLASTER[2], [Vector4(13.0, 27.0, 4.4, 6.4), Vector4(24.6, 27.0, 4.4, 6.4), Vector4(13.0, 45.8, 4.4, 6.0), Vector4(24.6, 45.8, 4.4, 6.0), Vector4(18.8, 36.0, 5.0, 4.2)])
	_sign()
	_doorway()
	_lamps()
	_mark()


## Eine Hauswand mit Bogenfenstern. windows: Mitte x, Unterkante y, Breite, Höhe
func _wall(x0: float, x1: float, y0: float, y1: float, tone: Color, windows: Array) -> void:
	var node := Node3D.new()
	node.position = Vector3(0, y1, Z)
	add_child(node)
	_walls.append(node)
	var m := Teig.Masse.new()
	var light := Teig.Masse.new()
	var mid := (x0 + x1) / 2
	var rows := maxi(roundi((y1 - y0) / 1.5), 1)
	var h := (y1 - y0) / rows
	for i in rows: # Löffelbiskuit-Planken, leicht versetzt
		m.add(Teig.brick(Vector3(x1 - x0 + 0.1 * (i % 2), h * 0.98, 0.7), 0.2), Transform3D(Basis.IDENTITY, Vector3(mid, y0 + h * (i + 0.5) - y1, 0)), tone.lerp(Color.WHITE, 0.13 * (i % 2)), Teig.BAISER)
	for x: float in [x0 + 0.55, x1 - 0.55]: # Ecksteine
		for i in int((y1 - y0) / 1.7):
			m.add(Teig.brick(Vector3(1.5 if i % 2 else 1.1, 1.5, 1.1), 0.22), Transform3D(Basis.IDENTITY, Vector3(x, y0 + 0.95 + i * 1.7 - y1, 0.1)), Teig.CREAM, Teig.GUSS)
	for w: Vector4 in windows:
		window(m, light, Vector3(w.x, w.y - y1, 0.45), w.z, w.w)
	Teig.show(node, m.mesh())
	Teig.show(node, light.mesh(), Vector3.ZERO, {"glow": 1.5, "shadow": false})


## Bogenfenster mit Sahnerahmen, Sprossen, Vorhang und Fensterbrett.
static func window(m: Teig.Masse, light: Teig.Masse, at: Vector3, wide: float, tall: float, tone := WARM) -> void:
	var r := wide / 2
	var arc := PackedVector3Array([at + Vector3(-r, 0, 0.1)])
	for k in 13:
		var a := PI - PI * k / 12.0
		arc.append(at + Vector3(cos(a) * r, tall - r + sin(a) * r, 0.1))
	arc.append(at + Vector3(r, 0, 0.1))
	light.sheet(1, 14, func(i: int, j: int) -> Vector3: return Vector3(arc[j].x, arc[j].y if i else at.y, at.z - 0.04), tone, Teig.LICHT, Callable(), true, func(i: int, _j: int) -> Color: return tone.darkened(0.12) if i else tone.lerp(Color(1.0, 0.95, 0.8), 0.45))
	m.add(Kit.tube(arc, 0.26, 10), Transform3D.IDENTITY, Teig.CREAM, Teig.SAHNE)
	m.add(Teig.brick(Vector3(0.18, tall - 0.2, 0.2), 0.08), Transform3D(Basis.IDENTITY, at + Vector3(0, tall / 2, 0.05)), Teig.WAFER, Teig.WAFFEL)
	m.add(Teig.brick(Vector3(wide, 0.18, 0.2), 0.08), Transform3D(Basis.IDENTITY, at + Vector3(0, tall * 0.5, 0.05)), Teig.WAFER, Teig.WAFFEL)
	for s: float in [-1.0, 1.0]: # Vorhang
		m.sheet(5, 4, func(i: int, j: int) -> Vector3:
			var f := j / 4.0
			return at + Vector3(s * (r - 0.12 - i / 5.0 * r * (0.62 - 0.4 * sin(f * PI * 0.55))), (tall - r * 0.55) * (1.0 - f) + 0.1, 0.03 + 0.05 * sin(i * 2.5)), Color(0.95, 0.4, 0.5), Teig.GUMMI, Callable(), s < 0.0)
	m.add(Teig.brick(Vector3(wide + 1.0, 0.4, 1.0), 0.16), Transform3D(Basis.IDENTITY, at + Vector3(0, -0.25, 0.35)), Teig.COCOA, Teig.SCHOKO)
	for i in 3: # Blumenkasten aus Tupfen
		m.add(Kit.sphere(0.34), Transform3D(Basis.IDENTITY, at + Vector3((i - 1) * wide * 0.3, 0.12, 0.55)), [Color(1, 0.35, 0.5), Color(1, 0.82, 0.3), Color(0.55, 0.85, 1.0)][i], Teig.GUMMI)


## Pfeiler links und rechts vom Eingang; sie gehören zum ersten Rollladen.
func _piers() -> void:
	var m := Teig.Masse.new()
	var top := 47.8
	for span: Vector2 in [Vector2(-42.2, DOOR.position.x), Vector2(DOOR.end.x, -17.6)]:
		for i in 8:
			m.add(Teig.brick(Vector3(span.y - span.x, 1.42, 0.9), 0.2), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2, 23.1 + i * 1.5 - top, 0)), [Color(0.93, 0.74, 0.5), Teig.CREAM][i % 2], [Teig.BISKUIT, Teig.GUSS][i % 2])
	Teig.show(_walls[0], m.mesh())


func _sign() -> void:
	var node := _walls[0]
	var m := Teig.Masse.new()
	for i in 14: # Markise über dem Eingang
		var x := DOOR.position.x - 0.7 + (i + 0.5) * (DOOR.size.x + 1.4) / 14.0
		var turn := Basis(Vector3.RIGHT, 0.62)
		m.add(Teig.brick(Vector3((DOOR.size.x + 1.4) / 14.0 * 0.99, 0.22, 3.6), 0.09), Transform3D(turn, Vector3(x, 35.1 - 47.8, 1.7)), Color(0.95, 0.22, 0.34) if i % 2 else Teig.CREAM, Teig.GUMMI)
		m.add(Kit.sphere(0.56), Transform3D(Basis.from_scale(Vector3(0.95, 0.9, 0.35)), Vector3(x, 33.95 - 47.8, 3.15)), Color(0.95, 0.22, 0.34) if i % 2 else Teig.CREAM, Teig.GUMMI)
	Teig.show(node, m.mesh())
	var roof := Node3D.new() # Leuchtschrift auf dem Dach; sie bleibt stehen, wenn die Wände aufgehen
	roof.position = Vector3(-29.2, 49.6, Z + 0.3)
	add_child(roof)
	Schrift.word(roof, "Konditorei", 4.2, Color(1.0, 0.74, 0.3), {"glow": 1.0, "rough": 0.2}, 0.15)
	var poles := Teig.Masse.new()
	for x: float in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		poles.add(Kit.cyl(0.14, 0.14, 2.6), Transform3D(Basis.IDENTITY, Vector3(x, 0.0, -0.5)), Color(1.0, 0.8, 0.35), Teig.METALL)
	poles.add(Teig.brick(Vector3(21.0, 0.3, 0.3), 0.1), Transform3D(Basis.IDENTITY, Vector3(0, 1.3, -0.5)), Color(1.0, 0.8, 0.35), Teig.METALL)
	Teig.show(roof, poles.mesh())


## Sahnerahmen mit Lauflicht um den Eingang, dahinter Licht: dieselbe Sprache wie am Tor der Waffelwand.
func _doorway() -> void:
	var a := DOOR.position
	var b := DOOR.end
	var frame := PackedVector3Array()
	var lights := PackedVector3Array()
	for leg: Array in [[Vector2(a.x, a.y - 1.0), Vector2(a.x, b.y)], [Vector2(a.x, b.y), Vector2(b.x, b.y)], [Vector2(b.x, b.y), Vector2(b.x, a.y - 1.0)]]:
		var n := int((leg[1] as Vector2).distance_to(leg[0]) / 0.35)
		for i in n:
			var p: Vector2 = (leg[0] as Vector2).lerp(leg[1], float(i) / n)
			frame.append(Vector3(p.x + 0.12 * sin(frame.size() * 1.1), p.y + 0.12 * cos(frame.size() * 1.1), Z + 0.55))
		n = int((leg[1] as Vector2).distance_to(leg[0]) / 1.0)
		for i in n:
			var p: Vector2 = (leg[0] as Vector2).lerp(leg[1], float(i) / n)
			var out := Vector2(-1.0 if leg[0].x == a.x and leg[1].x == a.x else 1.0 if leg[0].x == b.x else 0.0, 1.0 if leg[0].y == leg[1].y else 0.0)
			lights.append(Vector3(p.x + out.x * 0.75, p.y + out.y * 0.15, Z + 0.95))
	Teig.part(_yard, Kit.tube(frame, 0.5, 12), Teig.CREAM, Teig.SAHNE)
	for g in 3:
		var m := Teig.Masse.new()
		for i in range(g, lights.size(), 3):
			m.add(Kit.sphere(0.3), Transform3D(Basis.IDENTITY, lights[i]), Color(1.0, 0.82, 0.4), Teig.LICHT)
		_bulbs.append(Teig.show(_yard, m.mesh(), Vector3.ZERO, {"glow": 1.0, "shadow": false}))
	var shine := MeshInstance3D.new() # im Haus brennt Licht: Der Eingang ist das Hellste weit und breit
	var pane := QuadMesh.new()
	pane.size = DOOR.size + Vector2(0.4, 1.4)
	shine.mesh = pane
	shine.position = Vector3(DOOR.get_center().x, DOOR.get_center().y - 0.5, Z - 0.75)
	var warm := ShaderMaterial.new()
	warm.shader = preload("res://shaders/becken/hausglut.gdshader")
	shine.material_override = warm
	shine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_yard.add_child(shine)
	var beam := SpotLight3D.new() # Lichtteppich auf dem Sand
	beam.position = Vector3(-30, 32.5, Z - 0.5)
	beam.light_color = Color(1.0, 0.74, 0.42)
	beam.light_energy = 14.0
	beam.spot_range = 34.0
	beam.spot_angle = 52.0
	beam.spot_attenuation = 0.7
	_yard.add_child(beam)
	beam.look_at_from_position(beam.position, Vector3(-28, 23.0, Z + 13.0))
	_glow = OmniLight3D.new()
	_glow.position = Vector3(-30, 29.5, Z + 4.0)
	_glow.light_color = Color(1.0, 0.72, 0.4)
	_glow.light_energy = 6.5
	_glow.omni_range = 24.0
	_glow.omni_attenuation = 0.9
	add_child(_glow)


## Bonbonlaternen säumen den Weg vom Wasserfall zur Tür.
func _lamps() -> void:
	var way := [Vector3(-3, 0, -972), Vector3(-9, 0, -983), Vector3(-15.5, 0, -994), Vector3(-22, 0, -1005), Vector3(-27.5, 0, -1015.5)]
	var m := Teig.Masse.new()
	var glow := Teig.Masse.new()
	for i in way.size():
		var next: Vector3 = way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]
		var side := Vector3(-next.z, 0, next.x).normalized() * 5.2
		for s: float in [-1.0, 1.0]:
			var at: Vector3 = way[i] + side * s
			at.y = _ground.call(at.x, at.z)
			m.add(Zuckerstange.mesh(4.6, 0.2, 0.9), Transform3D(Basis.IDENTITY, at), Color(0, 0, 0, 0), Teig.ZUCKER)
			m.add(Kit.pillow(0.8, 0.5, 0.18), Transform3D(Basis.IDENTITY, at - Vector3.UP * 0.14), Teig.CREAM, Teig.GUSS)
			m.add(Kit.lathe([Vector2(0.0, 0.5), Vector2(0.55, 0.3), Vector2(0.8, -0.05), Vector2(0.0, 0.0)] as Array[Vector2], 20), Transform3D(Basis.IDENTITY, at + Vector3.UP * 5.6), Color(0.95, 0.3, 0.45), Teig.GUSS)
			glow.add(Kit.sphere(0.6), Transform3D(Basis.IDENTITY, at + Vector3.UP * 5.05), Color(1.0, 0.8, 0.42), Teig.LICHT)
		var light := OmniLight3D.new()
		light.position = way[i] + Vector3.UP * 29.0
		light.light_color = Color(1.0, 0.75, 0.42)
		light.light_energy = 3.4
		light.omni_range = 15.0
		_yard.add_child(light)
	Teig.show(_yard, m.mesh())
	Teig.show(_yard, glow.mesh(), Vector3.ZERO, {"glow": 0.9, "shadow": false})


## Boje über dem Eingang: Der Pfeil zeigt hinab, auch wenn der Pudding fest ist. Darunter hängt eine Lichterkette bis zur Tür.
func _mark() -> void:
	_buoy = Spielerei.Wackel.new()
	_buoy.position = BUOY
	_buoy.on = sea.skin
	_buoy.sound = "boing"
	_buoy.stiff = 40.0
	_buoy.reach = 3.0
	_yard.add_child(_buoy)
	var m := Teig.Masse.new()
	var ring := PackedVector3Array()
	for i in 40:
		ring.append(Vector3(cos(TAU * i / 40.0), 0, sin(TAU * i / 40.0)) * 3.0)
	m.add(Kit.tube(ring, 0.62, 14, true, func(t: float, _u: float) -> Color: return Color(0.95, 0.22, 0.34) if fmod(t * 6.0, 1.0) < 0.5 else Teig.CREAM), Transform3D.IDENTITY, Color(0, 0, 0, 0), Teig.GUSS)
	Teig.show(_buoy.skin, m.mesh())
	_arrow = Node3D.new()
	_buoy.skin.add_child(_arrow)
	var a := Teig.Masse.new()
	a.add(Teig.brick(Vector3(1.3, 2.6, 0.8), 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 3.0, 0)), Color(1.0, 0.8, 0.3), Teig.LICHT)
	a.add(Kit.cyl(1.9, 0.12, 2.4), Transform3D(Basis.from_scale(Vector3(1, 1, 0.45)), Vector3(0, 0.6, 0)), Color(1.0, 0.8, 0.3), Teig.LICHT)
	Teig.show(_arrow, a.mesh(), Vector3.ZERO, {"glow": 1.1, "shadow": true})
	var chain := Teig.Masse.new()
	var to := Vector3(-30, 35.4, Z + 3.2)
	for i in 12:
		var k := (i + 0.5) / 12.0
		var at := (BUOY + Vector3.DOWN * 0.8).lerp(to, k) + Vector3.DOWN * 5.0 * k * (1.0 - k)
		chain.add(Kit.sphere(0.32), Transform3D(Basis.IDENTITY, at), [Color(1, 0.82, 0.4), Color(1, 0.5, 0.6), Color(0.5, 0.95, 1.0)][i % 3], Teig.LICHT)
	_line = Teig.show(_yard, chain.mesh(), Vector3.ZERO, {"glow": 2.0, "shadow": false})


## Rollläden hoch, sobald Klecks im Haus ist, und wieder herunter.
func open(on: bool) -> void:
	if on == _open:
		return
	_open = on
	_glow.visible = not on
	_yard.visible = not on
	if _roll:
		_roll.kill()
	_roll = create_tween().set_parallel()
	for i in _walls.size():
		var w := _walls[i]
		w.visible = true
		var wait := 0.12 * i if on else 0.0
		_roll.tween_property(w, "scale:y", 0.02 if on else 1.0, 0.45 if on else 0.3).set_delay(wait).set_trans(Tween.TRANS_BACK if on else Tween.TRANS_BOUNCE).set_ease(Tween.EASE_IN if on else Tween.EASE_OUT)
		if on:
			_roll.tween_callback(w.hide).set_delay(wait + 0.45)
	if on:
		Sfx.at("zahnrad", Vector3(-30, 40, Z), 1.4, -4.0)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	for g in 3:
		_bulbs[g].set_instance_shader_parameter("glow", 0.5 + 3.0 * pow(maxf(0.0, sin(Waves.time * 5.0 - g * TAU / 3.0)), 3.0))
	_arrow.position.y = 1.1 + 0.7 * absf(sin(Waves.time * 2.6))
	_arrow.rotation.y = 0.35 * sin(Waves.time * 1.3)
	_line.visible = not sea.solid
