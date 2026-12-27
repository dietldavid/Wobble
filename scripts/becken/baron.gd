class_name Baron
extends Node3D
## Baron Blubber, der aufgeblasene Kugelfisch. Ursprung = Körpermitte, Blick = -Z. Reine Figur: keine Kollision,
## keine Töne, keine Spiellogik. Modelle: tools/baecker/modelle/baron.cs, Verformung: shaders/becken/konfekt_baron.gdshader.
## Gerechnet wird im Maß des Netzes (Halbmesser 3); die wahre Größe steckt in der Skalierung von _leib.
## Lider, Brauen, Bart, Monokel, Fliege und Kettchen sind ein einziges Netz mit starren Teilen, siehe _join().

const R := 3.0 ## Halbmesser bei puff(0)
const SLACK := 2.0 ## bei puff(-1)
const HUGE := 7.5 ## bei puff(1)
const EYE_R := 0.95
const HAT_H := 2.2 ## Oberseite des Zylinders über der Krempe
const LIP := 0.32 ## Lippendicke im Netz
const LINKS := 18 ## Glieder des Kettchens
const CRUST := Color(1.0, 0.8, 0.42) ## wie der Gummiwal
const SKIN := Color("#ffbc24")

enum Part {LID_R, LOW_R, LID_L, LOW_L, BROW_R, BROW_L, BEARD_R, BEARD_L, MONOCLE, BOW, CHAIN}
## Zahlen je Stimmung, rechts = +X, links trägt er das Monokel. Winkel in Grad, Längen im Maß des Netzes.
enum F {LID_R, LID_L, LOW, TILT, BROW, BROW_TILT, BROW_ODD, CORNER, WIDE, OPEN, POUT, CHEEK, BEARD, EYE, NOD, SHAKE}
#                Lid r, l,   unten, Neig., Braue, Neig., schief, Winkel, breit, offen, Schnute, Backen, Bart, Auge, Nicken, Zittern
const MOODS := {
	"": [30.0, 40.0, -48.0, 6.0, 0.0, 4.0, 0.15, 0.06, 0.6, 0.0, 0.05, 0.0, 0.0, 1.0, 0.0, 0.0],
	"hochmut": [8.0, 34.0, -40.0, 5.0, 0.1, 0.0, 0.75, 0.1, 0.46, 0.0, 0.24, 0.0, 3.0, 1.0, 10.0, 0.0],
	"wut": [26.0, 28.0, -26.0, 27.0, -0.35, 27.0, 0.0, -0.26, 0.86, 0.24, 0.0, 0.25, -5.0, 1.04, -5.0, 0.6],
	"lachen": [27.0, 27.0, 29.0, -6.0, 0.55, -10.0, 0.0, 0.34, 0.92, 0.5, 0.0, 0.25, 5.0, 1.0, 9.0, 0.0],
	"schreck": [82.0, 82.0, -78.0, 0.0, 1.1, -14.0, 0.0, -0.04, 0.4, 0.3, 0.12, 0.0, 0.0, 1.13, 4.0, 0.35],
	"schwindlig": [46.0, 24.0, -38.0, -7.0, 0.3, -10.0, 0.5, -0.05, 0.66, 0.13, 0.0, 0.0, -8.0, 1.04, 0.0, 0.0],
	"traurig": [20.0, 24.0, -50.0, -24.0, 0.35, -27.0, 0.0, -0.26, 0.6, 0.0, 0.08, 0.0, -17.0, 1.0, -9.0, 0.0],
	"angestrengt": [4.0, 8.0, -14.0, 17.0, -0.3, 20.0, 0.0, -0.05, 0.4, 0.0, 0.16, 1.0, 5.0, 0.98, -3.0, 1.0],
}
const TINTS := {"wut": Color("#ff6a16"), "angestrengt": Color("#ff8a2a"), "schreck": Color("#ffd878"), "traurig": Color("#f0b04c"), "schwindlig": Color("#e6c84a")}

static var _joined: ArrayMesh
static var _dirs: PackedVector3Array = [] ## Richtungen der Stacheln

var stiff := false ## erstarrt, siehe harden()

var _leib := Node3D.new() ## trägt alles, was sich mit dem Körper dreht und bläht
var _body: MeshInstance3D
var _bits: MeshInstance3D ## die Teile aus Part
var _eyes := MultiMeshInstance3D.new()
var _thorns := MultiMeshInstance3D.new()
var _glass := MeshInstance3D.new()
var _hat: MeshInstance3D
var _loose: Node3D ## abgelöster Zylinder
var _mats: Array[ShaderMaterial] = [] ## Körper, Teile, Zylinder und Stacheln
var _rows: PackedVector4Array = [] ## drei Zeilen je Teil für den Shader
var _t := randf() * 20.0
var _face: Array[float] = []
var _mood := ""
var _size := Spring.new(R)
var _size_goal := R
var _quick := 6.0
var _spike := Spring.new(0.0)
var _spike_goal := 0.0
var _mouth := Spring.new(0.0)
var _mouth_goal := 0.0
var _squash := Spring.new(0.0)
var _sag := Spring.new(0.0) ## Kettchen und Hut schwingen nach
var _hop := 9.0 ## Zeit seit hat_pop()
var _target := Vector3.INF
var _turn := Vector2.ZERO ## Körper folgt dem Blick (seitlich, hoch)
var _look: Array[Vector3] = [Vector3.FORWARD, Vector3.FORWARD]
var _roll := Quaternion.IDENTITY ## im Raum des Barons
var _tint := SKIN
var _blink := 0.0
var _next_blink := 2.0
var _frost := 18.0 ## Grenze des Erstarrens: 18 = lebt, -15 = fest
var _drawn := Vector3.INF ## Stand, für den die Stacheln zuletzt gesetzt wurden
# Haltung dieses Bildes, im Maß des Netzes
var _full := 0.0 ## -1 schlaff … 1 prall
var _eye_at := Vector3(1.06, 1.05, -2.35)
var _eye_r := EYE_R
var _mid := -0.78 ## Höhe der Maulmitte
var _pout := 0.05


## Feder: läuft mit Tempo rate auf ihr Ziel zu, damp unter 1 schwingt über.
class Spring:
	var at := 0.0
	var speed := 0.0

	func _init(start: float) -> void:
		at = start

	func step(goal: float, rate: float, damp: float, delta: float) -> float:
		var n := maxi(ceili(delta * rate * 4.0), 1)
		var d := delta / n
		for i in n:
			speed += ((goal - at) * rate * rate - 2.0 * damp * rate * speed) * d
			at += speed * d
		return at


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for v: float in MOODS[""]:
		_face.append(v)
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/becken/konfekt_wal.gdshader") if i == 2 else preload("res://shaders/becken/konfekt_baron.gdshader")
		m.set_shader_parameter("struktur", Konfekt.material().get_shader_parameter("struktur"))
		m.set_shader_parameter("starr_farbe", CRUST)
		_mats.append(m)
	_mats[0].set_shader_parameter("leib", true)
	add_child(_leib)
	_body = _part(Konfekt.mesh("baron_koerper"), 0)
	if _joined == null:
		_joined = _join()
	_bits = _part(_joined, 1)
	_bits.custom_aabb = AABB(Vector3.ONE * -4.5, Vector3.ONE * 9.0)
	_rows.resize(84)
	_hat = _part(Konfekt.mesh("baron_hut"), 2)
	if _dirs.is_empty():
		_dirs = _places()
	_eyes.multimesh = _many("baron_auge", 2)
	Konfekt.look(_eyes, {"glow": 0.12})
	_leib.add_child(_eyes)
	_thorns.multimesh = _many("baron_dorn", _dirs.size())
	_thorns.material_override = _mats[2]
	_leib.add_child(_thorns)
	_glass.mesh = Kit.cached("baron_glas", _pane)
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leib.add_child(_glass)
	_live(0.0)
	_gaze(0.0)


func _part(mesh: Mesh, mat: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mats[mat]
	mi.extra_cull_margin = 3.0
	mi.set_instance_shader_parameter("tint", SKIN)
	mi.set_instance_shader_parameter("glow", 0.18)
	_leib.add_child(mi)
	return mi


static func _many(model: String, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Konfekt.mesh(model)
	mm.custom_aabb = AABB(Vector3.ONE * -5.0, Vector3.ONE * 10.0)
	mm.instance_count = count
	return mm


## Fügt die beweglichen Teile zu einem Netz zusammen (ein Zeichenaufruf). Die Nummer des Teils steht in UV.x,
## der Shader stellt es mit teile[nr] an seinen Platz. Linke Seiten entstehen durch Spiegeln.
static func _join() -> ArrayMesh:
	var list: Array[String] = ["lid", "lid", "lid", "lid", "braue", "-braue", "bart", "-bart", "-monokel", "fliege"]
	for i in LINKS:
		list.append("glied")
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var stuff := PackedByteArray()
	var numbers := PackedVector2Array()
	var corners := PackedInt32Array()
	for nr in list.size():
		var flip := list[nr].begins_with("-")
		var a := Konfekt.mesh("baron_" + list[nr].trim_prefix("-")).surface_get_arrays(0)
		var first := points.size()
		var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var mirror := Vector3(-1, 1, 1) if flip else Vector3.ONE
		for i in p.size():
			points.append(p[i] * mirror)
			normals.append(n[i] * mirror)
			numbers.append(Vector2(nr, 0))
		for i in range(0, ix.size(), 3):
			corners.append(first + ix[i])
			corners.append(first + ix[i + (2 if flip else 1)])
			corners.append(first + ix[i + (1 if flip else 2)])
		colors.append_array(a[Mesh.ARRAY_COLOR])
		stuff.append_array(a[Mesh.ARRAY_CUSTOM0])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_CUSTOM0] = stuff
	arrays[Mesh.ARRAY_TEX_UV] = numbers
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh


## Stachelrichtungen gleichmäßig auf der Kugel, ohne Gesicht, Hut und Flossen.
static func _places() -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 104:
		var y := 1.0 - (i + 0.5) / 52.0
		var a := i * 2.399963
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		if d.z < -0.42 and y > -0.86 or y > 0.8:
			continue
		if minf(d.angle_to(Vector3(0.98, -0.12, 0.15)), d.angle_to(Vector3(-0.98, -0.12, 0.15))) < 0.36 or minf(d.angle_to(Vector3(0, 0, 1)), d.angle_to(Vector3(0, 0.7, 0.7))) < 0.4:
			continue
		out.append(d)
	return out


## Monokelglas: flache Kuppel, blickt nach -Z.
static func _pane() -> Mesh:
	var dome := SphereMesh.new()
	dome.radius = 1.08
	dome.height = 1.08
	dome.is_hemisphere = true
	dome.radial_segments = 32
	dome.rings = 8
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/becken/baron_glas.gdshader")
	dome.material = m
	return dome


# --- Schnittstelle ---

## Zielgröße: -1 schlaff und faltig, 0 normal, 1 riesig und prall. quick = Tempo der Feder (rad/s).
func puff(k: float, quick := 6.0) -> void:
	k = clampf(k, -1.0, 1.0)
	_size_goal = R + k * (HUGE - R if k > 0.0 else R - SLACK)
	_quick = maxf(quick, 0.5)


## Halbmesser in diesem Augenblick (m).
func radius() -> float:
	return _size.at


## 0 eingezogen (kleine Zuckertupfen) … 1 ganz draußen.
func spikes(k: float) -> void:
	_spike_goal = clampf(k, 0.0, 1.0)


## Augen und etwas Körper folgen diesem Weltpunkt; Vector3.INF = geradeaus.
func look_to(target: Vector3) -> void:
	_target = target


## "hochmut", "wut", "lachen", "schreck", "schwindlig", "traurig", "angestrengt", "" = ruhig
func mood(to: String) -> void:
	if not MOODS.has(to):
		push_warning("Baron kennt die Stimmung %s nicht" % to)
		to = ""
	_mood = to


## 0 = zu … 1 = weit offen und rund.
func mouth(k: float) -> void:
	_mouth_goal = clampf(k, 0.0, 1.0)


## Mitte der Maulöffnung in der Welt.
func throat() -> Vector3:
	return _leib.global_transform * _skin(_front(0.0, _mid) - Vector3(0, 0, _pout + 0.2))


## Treffer von oben: staucht ihn, er schwingt gedämpft nach.
func squash(k: float) -> void:
	_squash.speed += k * 6.0
	_sag.speed -= k * 6.0
	_blink = maxf(_blink, 0.3)


## Mitte der Zylinder-Oberseite in der Welt, auch wenn er abgelöst ist.
func hat_top() -> Vector3:
	if not is_instance_valid(_hat): # der lose Zylinder wurde weggeräumt
		return _leib.global_transform * _skin(Vector3(0, R, 0))
	return _hat.global_transform * Vector3(0, HAT_H, 0)


## Der Zylinder hüpft hoch und setzt sich wieder.
func hat_pop() -> void:
	_hop = 0.0


## Löst den Zylinder ab: eigener Knoten beim Elternknoten des Barons, Krempe im Ursprung, ohne Skalierung.
func hat_off() -> Node3D:
	if is_instance_valid(_loose):
		return _loose
	if not is_instance_valid(_hat):
		hat_on()
	_loose = Node3D.new()
	_loose.name = "BaronHut"
	_loose.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var at := _hat.global_transform
	get_parent().add_child(_loose)
	_loose.global_transform = Transform3D(at.basis.orthonormalized(), at.origin)
	_leib.remove_child(_hat)
	_loose.add_child(_hat)
	_hat.transform = Transform3D(Basis.from_scale(Vector3.ONE * _hat_size()), Vector3.ZERO)
	if not stiff:
		_hat.material_override = Konfekt.material() # erstarrt nicht mehr mit
	return _loose


## Setzt den abgelösten Zylinder wieder auf und räumt seinen Knoten weg.
func hat_on() -> void:
	if is_instance_valid(_hat) and _hat.get_parent() == _leib:
		return
	if is_instance_valid(_hat):
		_hat.reparent(_leib, false)
		_hat.material_override = _mats[2]
	else:
		_hat = _part(Konfekt.mesh("baron_hut"), 2)
	if is_instance_valid(_loose):
		_loose.queue_free()
	_loose = null
	if not stiff:
		_place_hat()


## Erstarrt in der aktuellen Haltung zu Zuckerkruste (true) oder lebt weiter. Augen und Lider bleiben wach.
## Neue Ziele (puff, mouth, mood …) werden gemerkt und wirken erst danach.
func harden(on: bool) -> void:
	stiff = on


## Dreht nur den Körper samt Gesicht und Hut weiter, by in Weltachsen.
func roll(by: Quaternion) -> void:
	var own := global_basis.get_rotation_quaternion()
	_roll = (own.inverse() * by * own * _roll).normalized()
	_stand()


## Richtet ihn weich wieder auf, jedes Bild aufrufen.
func upright(delta: float) -> void:
	_roll = _roll.slerp(Quaternion.IDENTITY, 1.0 - exp(-5.0 * delta)).normalized()
	_stand()


# --- Bewegung ---

func _process(delta: float) -> void:
	var goal := -15.0 if stiff else 18.0
	if _frost != goal: # sichtbar ist nur der Bereich von -5 bis 6, der Rest wird übersprungen
		_frost = clampf(_frost, -5.0, 6.0) + (-1.0 if stiff else 1.0) * delta * 16.0
		if _frost < -5.0 or _frost > 6.0:
			_frost = goal
		for m in _mats:
			m.set_shader_parameter("starr_z", _frost)
	if not stiff:
		_live(delta)
	_gaze(delta)
	_mats[1].set_shader_parameter("teile", _rows)


## Alles, was beim Erstarren stehen bleibt.
func _live(delta: float) -> void:
	_t += delta
	var to: Array = MOODS[_mood]
	for i in _face.size():
		_face[i] = lerpf(_face[i], to[i], 1.0 - exp(-8.0 * delta))
	_size.step(_size_goal, _quick, 0.5, delta)
	_spike.step(_spike_goal, 17.0, 0.42, delta)
	_mouth.step(_mouth_goal, 13.0, 0.62, delta)
	_squash.step(0.0, 13.0, 0.2, delta)
	_sag.step(0.0, 8.0, 0.16, delta)
	_hop += delta
	_full = clampf((_size.at - R) / (HUGE - R) if _size.at > R else (_size.at - R) / (R - SLACK), -1.1, 1.0)
	_stand()

	# Gesicht: rückt beim Aufblasen zusammen und wird im Verhältnis kleiner
	var tight := maxf(_full, 0.0)
	var slack := maxf(-_full, 0.0)
	var small := 1.0 - 0.24 * tight
	var laugh := _share("lachen") * sin(_t * 17.0)
	var open := clampf(maxf(_mouth.at, _face[F.OPEN] + laugh * 0.12), 0.0, 1.15)
	_eye_r = EYE_R * _face[F.EYE] * (1.0 - 0.2 * tight + 0.08 * slack)
	_eye_at = Vector3(1.06, 1.05, -2.35).lerp(Vector3(0.88, 0.86, -2.5), tight) + Vector3(0, 0.24 * open + laugh * 0.02, 0)
	_mid = lerpf(-0.78, -1.0, open) * lerpf(1.0, 0.86, tight)
	_pout = _face[F.POUT] + 0.22 * open
	var thick := lerpf(0.95, 0.84, open) * small
	var wide := lerpf(_face[F.WIDE], 1.1, open) * small
	var high := lerpf(LIP * 0.6, 1.1, open) * small
	var body := _mats[0]
	body.set_shader_parameter("prall", _full)
	body.set_shader_parameter("maul_form", Vector4(wide, high, _face[F.CORNER] * (1.0 - open * 0.7), _pout))
	body.set_shader_parameter("maul_lage", Vector4(_mid, thick, 0.05 * _share("hochmut"), 0.07 * _share("schwindlig")))
	body.set_shader_parameter("auge", Vector4(_eye_at.x, _eye_at.y, _eye_at.z, _eye_r))
	body.set_shader_parameter("backen", _face[F.CHEEK] + 0.35 * slack)
	var beat := 5.0 + 9.0 * tight + 7.0 * _face[F.SHAKE]
	var flap := (0.3 + 0.12 * tight) * sin(_t * beat)
	body.set_shader_parameter("flossen", Vector4(pow(_size.at / R, -0.62), flap - 0.1, flap * 0.9 - 0.1, 0.4 * sin(_t * beat * 0.6)))

	# Bart, Fliege, Farbe
	var lip_top := _mid + high + LIP * thick + _face[F.CORNER] * 0.25
	for i in 2:
		var side := 1.0 - 2.0 * i
		var pivot := _front(0.0, minf(lip_top + 0.1, 0.0)) - Vector3(0, 0, 0.2 + _pout * 0.7)
		var tilt := deg_to_rad(_face[F.BEARD] + open * 5.0 + 1.5 * sin(_t * 2.1)) + _sag.at * 0.25
		_put(Part.BEARD_R + i, Transform3D(Basis(Vector3.BACK, tilt * side) * Basis(Vector3.RIGHT, -0.12) * Basis.from_scale(Vector3.ONE * small), _skin(pivot)))
	var knot := _front(0.0, minf(_mid - high - LIP * thick - 0.38, -1.85))
	_put(Part.BOW, Transform3D(Basis.looking_at(knot.normalized()) * Basis(Vector3.BACK, 0.06 * sin(_t * 1.7) + _sag.at * 0.3).scaled(Vector3.ONE * pow(_size.at / R, -0.25)), _skin(knot * 1.03)))
	var ton := (SKIN as Color).lerp(TINTS.get(_mood, SKIN) as Color, 1.0)
	_tint = _tint.lerp(ton, 1.0 - exp(-5.0 * delta))
	var shown := _tint.lerp(Color("#ffc940"), tight * 0.6).lerp(Color("#d99a4a"), slack * 0.55)
	for mi: MeshInstance3D in [_body, _bits]:
		mi.set_instance_shader_parameter("tint", shown)
	_body.set_instance_shader_parameter("glow", 0.18 + 0.1 * tight)
	if is_instance_valid(_hat) and _hat.get_parent() == _leib:
		_place_hat()
	_prickle()


## Anteil einer Stimmung am Gesicht: 1, sobald sie ganz da ist.
func _share(which: String) -> float:
	return clampf(1.0 - absf(_face[F.WIDE] - (MOODS[which] as Array)[F.WIDE]) * 6.0, 0.0, 1.0) if _mood == which else 0.0


## Lage von _leib: Rollen, Blickdrehung, Stimmung, Stauchen, Größe.
func _stand() -> void:
	var s := _size.at / R
	var laugh := _share("lachen")
	var dizzy := _share("schwindlig")
	var free := clampf(1.0 - _roll.get_angle() * 2.0, 0.0, 1.0) if absf(_roll.w) < 0.9999 else 1.0
	var tilt := Vector3(deg_to_rad(_face[F.NOD]) + _turn.y + 0.09 * dizzy * cos(_t * 3.2), _turn.x, 0.1 * dizzy * sin(_t * 3.2) + 0.03 * sin(_t * 1.1)) * free
	var press := clampf(_squash.at, -0.45, 0.55) + laugh * 0.05 * sin(_t * 17.0) + 0.012 * sin(_t * 1.9)
	var flat := Basis.from_scale(Vector3(1.0 + press * 0.5, 1.0 - press, 1.0 + press * 0.5))
	var shake := Vector3(sin(_t * 61.0), sin(_t * 53.0 + 1.0), 0) * 0.018 * _face[F.SHAKE] * s
	_leib.transform = Transform3D(flat * Basis(_roll) * Basis.from_euler(tilt) * Basis.from_scale(Vector3.ONE * s), shake + Vector3(0, 0.05 * laugh * absf(sin(_t * 8.5)) * s, 0))


## Größe des Zylinders in der Welt: wächst weniger als der Körper.
func _hat_size() -> float:
	return pow(_size.at / R, 0.62)


func _place_hat() -> void:
	var k := _hat_size() / (_size.at / R)
	var top := _skin(Vector3(0, R, 0))
	var sink := R - sqrt(R * R - 1.6 * k * k)
	var high := 0.0
	var spin := 0.0
	if _hop < 0.62: # Wurfbahn, danach federt der Körper kurz nach
		high = 1.5 * 4.0 * (_hop / 0.62) * (1.0 - _hop / 0.62) * k
		spin = sin(_hop / 0.62 * PI) * 0.35
	elif _hop < 9.0:
		_hop = 9.0
		_squash.speed += 1.4
	high += 0.3 * _share("schreck") * k
	var lean := Basis.from_euler(Vector3(0.06 + 0.12 * _share("traurig") * -1.0 + _sag.at * 0.2, 0.25, 0.13 + spin + _sag.at * 0.35 + 0.05 * _share("schwindlig") * sin(_t * 6.0)))
	_hat.transform = Transform3D(lean * Basis.from_scale(Vector3.ONE * k), top + Vector3(0, high - sink, 0.05))


## Setzt die Stacheln auf die Haut, nur wenn sich etwas geändert hat.
func _prickle() -> void:
	var now := Vector3(_size.at, _spike.at * 2.0, _full)
	if _drawn.is_finite() and _drawn.distance_to(now) < 0.004:
		return
	_drawn = now
	var out := maxf(_spike.at, 0.0)
	var k := pow(_size.at / R, -0.3)
	var wide := k * lerpf(0.75, 1.0, clampf(out * 1.5, 0.0, 1.0))
	var long := k * lerpf(0.2, 1.0, out)
	var slack := maxf(-_full, 0.0) * 0.45
	var data := PackedFloat32Array()
	data.resize(_dirs.size() * 12)
	for i in _dirs.size():
		var foot := _skin(_dirs[i] * (R - 0.02))
		var up := (_dirs[i] + Vector3(0, -slack, 0)).normalized()
		var x := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(up)
		for row in 3:
			var j := i * 12 + row * 4
			data[j] = x[row] * wide
			data[j + 1] = up[row] * long
			data[j + 2] = z[row] * wide
			data[j + 3] = foot[row]
	_thorns.multimesh.buffer = data


## Grundform der Haut, gleiche Rechnung wie haut() im Shader (ohne Falten).
func _skin(p: Vector3) -> Vector3:
	var y := p.y / R
	var slack := maxf(-_full, 0.0)
	var pear := (0.05 + 0.2 * slack) * (1.0 - clampf(_full, 0.0, 1.0))
	var g := 1.0 + pear * (smoothstep(0.45, -0.6, y) - 0.7 * smoothstep(0.0, 1.0, y))
	return Vector3(p.x * g, p.y * (1.0 - 0.2 * slack) - 0.12 * slack, p.z * g)


## Punkt vorn auf der Kugel.
func _front(x: float, y: float) -> Vector3:
	return Vector3(x, y, -sqrt(maxf(R * R - x * x - y * y, 0.8)))


## Stellt ein Teil des Netzes _joined an seinen Platz.
func _put(nr: int, at: Transform3D) -> void:
	for row in 3:
		_rows[nr * 3 + row] = Vector4(at.basis.x[row], at.basis.y[row], at.basis.z[row], at.origin[row])


# --- Augen, Lider, Brauen, Monokel ---

func _gaze(delta: float) -> void:
	_next_blink -= delta
	if _next_blink < 0.0:
		_next_blink = randf_range(2.4, 5.5) if randf() > 0.2 else 0.3 # manchmal doppelt
		_blink = maxf(_blink, 0.24)
	_blink = maxf(_blink - delta, 0.0)
	var closed := smoothstep(0.0, 0.1, _blink) * (smoothstep(0.24, 0.17, _blink) if _blink <= 0.24 else 1.0)
	var seen := _target.is_finite() and is_inside_tree()
	if not stiff:
		var want := Vector2.ZERO
		if seen:
			var d := to_local(_target).normalized()
			want = Vector2(clampf(atan2(-d.x, -d.z), -1.0, 1.0) * 0.45, clampf(d.y, -0.8, 0.8) * 0.3)
		_turn = _turn.lerp(want, 1.0 - exp(-3.0 * delta))
	var dizzy := _share("schwindlig")
	var big := _eye_r / EYE_R
	var eyes := PackedFloat32Array()
	eyes.resize(24)
	for i in 2:
		var side := 1.0 - 2.0 * i
		var rest := Vector3(side * 0.2, 0.04, -1.0).normalized()
		var at := _skin(Vector3(_eye_at.x * side, _eye_at.y, _eye_at.z))
		var aim := rest
		if seen: # höchstens 36 Grad aus der Mitte, sonst sähe man nur Weiß
			aim = (_leib.global_transform.affine_inverse() * _target - at).normalized()
			var off := rest.angle_to(aim)
			if off > 0.63:
				aim = rest.slerp(aim, 0.63 / off) if off < 3.1 else rest
		if dizzy > 0.0:
			var a := _t * 8.0 * side + i * 1.3
			aim = aim.lerp(rest + Vector3(cos(a), sin(a), 0) * 0.55, dizzy).normalized()
		_look[i] = _look[i].slerp(aim, 1.0 - exp(-(11.0 + 20.0 * dizzy) * delta)).normalized()
		var ball := Basis.looking_at(_look[i]).scaled(Vector3.ONE * big)
		for row in 3:
			for col in 3:
				eyes[i * 12 + row * 4 + col] = ball[col][row]
			eyes[i * 12 + row * 4 + 3] = at[row]
		var head := Transform3D(Basis.looking_at(rest).scaled(Vector3.ONE * big), at)
		var tilt := Basis(Vector3.BACK, deg_to_rad(_face[F.TILT]) * side)
		var lid := lerpf(_face[F.LID_R + i], -12.0, closed)
		_put(Part.LID_R + i * 2, head * Transform3D(tilt * Basis(Vector3.RIGHT, deg_to_rad(lid)), Vector3.ZERO))
		_put(Part.LOW_R + i * 2, head * Transform3D(tilt * Basis(Vector3.RIGHT, deg_to_rad(lerpf(_face[F.LOW], -12.0, closed))) * Basis(Vector3.BACK, PI), Vector3.ZERO))
		if stiff:
			continue
		var lift := _face[F.BROW] + (_face[F.BROW_ODD] if i == 1 else -0.3 * _face[F.BROW_ODD]) - closed * 0.12
		var rise := deg_to_rad(52.0 + 17.0 * lift)
		_put(Part.BROW_R + i, head * Transform3D(Basis(Vector3.BACK, deg_to_rad(_face[F.BROW_TILT]) * side) * Basis(Vector3.RIGHT, rise * 0.55), Basis(Vector3.RIGHT, rise) * Vector3(0, 0, -1.24 - 0.05 * absf(lift)) + Vector3(0.06 * side, 0, 0)))
		if i == 1:
			var ring := head * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.62))
			_put(Part.MONOCLE, ring)
			_glass.transform = head * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0, -0.62))
			_hang(ring * Vector3(-1.19, -0.56, 0))
	_eyes.multimesh.buffer = eyes


## Kettchen vom Monokel zur Fliege, liegt lose auf der Haut.
func _hang(from: Vector3) -> void:
	var to := _skin(_front(-0.35, -1.95) * 1.06)
	var low := (from + to) * 0.5 + Vector3(-0.95, -0.55 - _sag.at * 0.5, -0.25)
	var before := from
	var turn := 0.0
	for i in LINKS:
		var u := (i + 1.0) / LINKS
		var p := from.lerp(low, u).lerp(low.lerp(to, u), u)
		var floor_ := _skin(p.normalized() * R).length() + 0.12
		if p.length() < floor_:
			p = p.normalized() * floor_
		var y := (p - before).normalized()
		var x := y.cross(p.normalized()).normalized()
		var long := (p - before).length() / 0.118
		_put(Part.CHAIN + i, Transform3D((Basis(x, y, x.cross(y)) * Basis(Vector3.UP, turn)).scaled_local(Vector3(1.45, long, 1.45)), (p + before) * 0.5))
		before = p
		turn += PI * 0.5
