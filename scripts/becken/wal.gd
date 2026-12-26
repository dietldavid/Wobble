class_name Wal
extends Node3D
## Der Gummiwal, der rote Faden des Puddingbeckens. Nase = -Z, Ursprung = Körpermitte,
## bei size = 1 etwa 28 m lang und 8 m breit. Modelle: tools/baecker/modelle/wal.cs.
## Der Körper hängt an einer Kette von Wirbeln, die hier berechnet und im Shader angewandt wird;
## Augen, Flossen, back() und die begehbare Form beim Erstarren folgen derselben Kette.

signal flapped ## Moment, in dem die Schwanzflosse aufschlägt
signal arrived ## Ende der Schwimmstrecke

const LONG := 26.0
const JAW := -5.4 ## z des Kiefergelenks (y = 0)
const JAW_BAKED := 16.0 ## Grad, um die das Maul im Netz offen steht
const JAW_WIDE := 50.0 ## Grad bei mouth(1)
const EYE := Vector3(2.72, 1.0, -9.2)
const FIN := Vector3(3.2, -1.35, -3.4)
const HOLE := Vector3(0, 3.3, -4.9) ## Blasloch
const NOSE := Vector3(0, -0.1, -12.4)
const FLAP := 1.4 ## Dauer eines Schwanzschlags, trifft nach der Hälfte
const STEP_RISE := 1.4 ## Höhe von Stufe zu Stufe, Klecks springt 1,9 m
const CRUST := Color(1.0, 0.8, 0.42)

## Augen je Stimmung: Oberlid, Unterlid (Grad über der Blickachse), Neigung, Maul, Schwung der Flossen
const MOODS := {
	"": [60.0, -56.0, -5.0, 0.0, 1.0],
	"froh": [54.0, -24.0, -10.0, 0.16, 1.5],
	"neugierig": [70.0, -54.0, -8.0, 0.05, 1.1],
	"staunend": [78.0, -72.0, 0.0, 0.34, 0.7],
	"muede": [9.0, -38.0, -10.0, 0.0, 0.5],
	"schlaeft": [-24.0, -26.0, -6.0, 0.03, 0.3],
	"angestrengt": [20.0, -16.0, 17.0, 0.06, 1.8],
	"krank": [16.0, -26.0, -16.0, 0.1, 0.5],
	"kitzlig": [2.0, 0.0, -6.0, 0.38, 2.2],
}
const ALIAS := {"müde": "muede", "schläft": "schlaeft", "staunt": "staunend", "kitzelt": "kitzlig"}

static var _grid: Array[PackedVector3Array] = [] ## Rückenpunkte in Ruhelage: Reihe = z, Spalte = quer
static var _nets := {} ## je Kollisionsform: [einzelne Punkte, Nummern der Dreiecksecken]

var gaze: Node3D ## dorthin schauen die Augen, null = Klecks
var size := 1.0
var stiff := false ## erstarrt: keine Bewegung, siehe harden()
var stone := CRUST ## Farbe der Skulptur, vor harden(true) setzen
var steps := PackedVector3Array() ## Trittpunkte der Zuckerstufen in der Welt, von unten nach oben

var _way: Curve3D
var _speed := 6.0
var _s := 0.0
var _loop := false
var _spine := Chain.new(15, -12.0, 2.0)
var _fins: Array[Chain] = []
var _fin_nodes: Array[MeshInstance3D] = []
var _body: MeshInstance3D
var _eyes: Array[Node3D] = []
var _lids: Array[MeshInstance3D] = [] ## je Auge oben, unten
var _mats: Array[ShaderMaterial] = [] ## Körper, Flosse rechts, Flosse links, Lider
var _flap := 0.0
var _mouth := 0.0
var _mouth_goal := 0.0
var _yawn := 0.0 ## Maul beim Singen und Lachen
var _face: Array[float] = [60.0, -56.0, -5.0, 0.0, 1.0]
var _mood := ""
var _phase := randf() * TAU
var _drive := 0.4 ## Kraft des Schwimmschlags
var _turn := Vector2.ZERO ## Biegung (seitlich, hoch) aus der Drehung
var _head := Vector2.ZERO ## Kopf wendet sich zum Blickziel
var _last := Basis.IDENTITY
var _blink := 0.0
var _next_blink := 2.0
var _wink := 0.0
var _wink_eye := 0
var _look: Array[Vector3] = [Vector3.FORWARD, Vector3.FORWARD]
var _frost := 18.0 ## Grenze des Erstarrens: 18 = lebt, -15 = ganz fest
var _stand: Node3D ## Kollision und Stufen der Skulptur

## Kette von Wirbeln entlang Z. Biegt Punkte genauso wie der Shader.
class Chain:
	var at: PackedVector3Array = []
	var turn: Array[Quaternion] = []
	var start: float
	var stride: float
	var _a: PackedVector4Array = []
	var _b: PackedVector4Array = []

	func _init(count: int, from: float, step: float) -> void:
		start = from
		stride = step
		for i in count:
			at.append(Vector3(0, 0, from + i * step))
			turn.append(Quaternion.IDENTITY)
			_a.append(Vector4(0, 0, from + i * step, 0))
			_b.append(Vector4(0, 0, 0, 1))

	## Reiht die Wirbel aneinander; fixed bleibt an seinem Platz (plus lift).
	func lay(angles: PackedVector2Array, fixed: int, lift := 0.0) -> void:
		for i in turn.size():
			turn[i] = Quaternion(Vector3.UP, angles[i].x) * Quaternion(Vector3.RIGHT, angles[i].y)
		at[fixed] = Vector3(0, lift, start + fixed * stride)
		for i in range(fixed + 1, turn.size()):
			at[i] = at[i - 1] + turn[i - 1].slerp(turn[i], 0.5) * Vector3(0, 0, stride)
		for i in range(fixed - 1, -1, -1):
			at[i] = at[i + 1] - turn[i + 1].slerp(turn[i], 0.5) * Vector3(0, 0, stride)

	func bend(p: Vector3, z: float) -> Vector3:
		var u := clampf((z - start) / stride, 0.0, turn.size() - 1.001)
		var i := int(u)
		var l := Vector3(p.x, p.y, p.z - start - i * stride)
		return (at[i] + turn[i] * l).lerp(at[i + 1] + turn[i + 1] * (l - Vector3(0, 0, stride)), u - i)

	func frame(z: float) -> Transform3D:
		var u := clampf((z - start) / stride, 0.0, turn.size() - 1.001)
		var i := int(u)
		return Transform3D(Basis(turn[i].slerp(turn[i + 1], u - i)), bend(Vector3(0, 0, z), z))

	func upload(m: ShaderMaterial) -> void:
		for i in turn.size():
			_a[i] = Vector4(at[i].x, at[i].y, at[i].z, 0)
			_b[i] = Vector4(turn[i].x, turn[i].y, turn[i].z, turn[i].w)
		m.set_shader_parameter("wirbel_ort", _a)
		m.set_shader_parameter("wirbel_dreh", _b)

func _init(scale_up := 1.0) -> void:
	size = scale_up

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	scale = Vector3.ONE * size
	for i in 4:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/becken/konfekt_wal.gdshader")
		m.set_shader_parameter("struktur", Konfekt.material().get_shader_parameter("struktur"))
		m.set_shader_parameter("starr_farbe", stone)
		m.set_shader_parameter("teil_z", [0.0, FIN.z, FIN.z, EYE.z][i])
		_mats.append(m)
	_body = _part(self, "wal_koerper", 0)
	_mats[0].set_shader_parameter("hat_maul", true)
	_mats[0].set_shader_parameter("wirbel_zahl", 15)
	for i in 2:
		var side := 1.0 - 2.0 * i
		var chain := Chain.new(5, 0.0, 1.6)
		_fins.append(chain)
		_fin_nodes.append(_part(self, "wal_flosse_rechts" if i == 0 else "wal_flosse_links", 1 + i))
		_mats[1 + i].set_shader_parameter("wirbel_zahl", 5)
		_mats[1 + i].set_shader_parameter("wirbel_start", 0.0)
		_mats[1 + i].set_shader_parameter("wirbel_schritt", 1.6)
		var socket := Node3D.new()
		add_child(socket)
		Konfekt.model(socket, "wal_auge")
		_eyes.append(socket)
		_look[i] = _eye_rest(side)
		for k in 2:
			_lids.append(_part(socket, "wal_lid", 3))
	if _grid.is_empty():
		_measure()
	_last = global_basis.orthonormalized()
	_pose(0.0)

func _part(parent: Node3D, model: String, mat: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Konfekt.mesh(model)
	mi.material_override = _mats[mat]
	mi.extra_cull_margin = 8.0
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(mi)
	return mi

# --- Schwimmen ---

## Folgt einer Kurve in Weltkoordinaten, der Körper biegt sich mit. opt: loop, start (Meter)
func swim(along: Curve3D, speed := 6.0, opt := {}) -> void:
	_way = along
	_speed = speed
	_loop = opt.get("loop", false)
	_s = opt.get("start", 0.0)

## Hält an und schwebt auf der Stelle.
func rest() -> void:
	_way = null

## 0 … 1 auf der Schwimmstrecke.
func progress() -> float:
	return _s / maxf(_way.get_baked_length(), 0.1) if _way else 1.0

## Direkte Führung (Walritt, Sprung): Lage in der Welt ohne Vergrößerung.
func lead(to: Transform3D) -> void:
	_way = null
	global_transform = Transform3D(to.basis.orthonormalized().scaled(Vector3.ONE * size), to.origin)

# --- Ausdruck ---

## Kräftiger Schwanzschlag mit Ausholen; flapped kommt nach etwa 0,7 s.
func flap() -> void:
	_flap = FLAP

## 0 = zu, 1 = weit offen.
func mouth(open: float) -> void:
	_mouth_goal = open

## Mitte des Mauls in der Welt, etwa zum Hineinschwimmen.
func throat() -> Vector3:
	return to_global(_spine.bend(Vector3(0, -0.9 - _mouth * 1.8, -8.0), -8.0))

## Zwinkert mit dem Auge, das man gerade besser sieht.
func wink() -> void:
	var eye := get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else _target()
	_wink_eye = 0 if to_local(eye).x > 0.0 else 1
	_wink = 0.75

## "froh", "neugierig", "staunend", "müde", "schlaeft", "angestrengt", "kitzlig", "krank", "" = ruhig
func mood(to: String) -> void:
	_mood = ALIAS.get(to, to)
	if not MOODS.has(_mood):
		push_warning("Wal kennt die Stimmung %s nicht" % to)
		_mood = ""

## 1 … 3: tief, mittel, hoch. Schallringe laufen aus dem Maul.
func sing(which := 1) -> void:
	Sfx.at("whale", global_position, [0.85, 1.0, 1.2][clampi(which, 1, 3) - 1])
	_yawn = 1.6
	if not is_inside_tree():
		return
	var from := global_transform * _spine.frame(-11.0)
	for i in 3 + which:
		var r := SongRing.new()
		r.wait = i * 0.24
		r.reach = size
		r.color = [Color(0.35, 0.95, 1.0), Color(1.0, 0.5, 0.8), Color(1.0, 0.85, 0.35)][clampi(which, 1, 3) - 1]
		get_parent().add_child(r)
		var b := from.basis.orthonormalized()
		r.dir = -b.z
		r.global_transform = Transform3D(Basis(b.x, b.z, -b.y), from * Vector3(0, -1.0, -2.5)) # der Ring steht quer zur Nase

## Fontäne aus dem Blasloch.
func spout(strength := 1.0) -> void:
	var f := Spout.new()
	f.whale = self
	f.strength = strength * size
	get_parent().add_child(f)
	Sfx.at("splash", to_global(HOLE), 1.5, -6.0)

# --- Körper ---

## Punkt auf dem Rücken in der Welt: f = 0 Nase … 1 Schwanzwurzel, side = -1 … 1 quer.
func back(f: float, side := 0.0) -> Vector3:
	return _surface(lerpf(-11.0, 9.0, f), side)

func _surface(z: float, side: float) -> Vector3:
	if _grid.is_empty():
		_measure()
	var v := clampf((z + 11.0) * 2.0, 0.0, _grid.size() - 1.001)
	var u := clampf(side * 4.0 + 4.0, 0.0, 7.999)
	var a := _grid[int(v)]
	var b := _grid[int(v) + 1]
	var i := int(u)
	var p := a[i].lerp(a[i + 1], u - i).lerp(b[i].lerp(b[i + 1], u - i), v - int(v))
	return to_global(_spine.bend(p, p.z))

## Tastet das Netz einmal ab: Zeilen z = -11 … 14, neun Punkte quer.
static func _measure() -> void:
	var tri := Konfekt.mesh("wal_koerper").generate_triangle_mesh()
	for row in 51:
		var z := row * 0.5 - 11.0
		var wide := 0.6
		var side_hit := tri.intersect_ray(Vector3(9, 0.4 + maxf(z - 6.0, 0.0) * 0.07, z), Vector3.LEFT)
		if side_hit:
			wide = (side_hit.position as Vector3).x * 0.72
		var line := PackedVector3Array()
		for i in 9:
			var x := (i / 4.0 - 1.0) * wide
			var hit := tri.intersect_ray(Vector3(x, 9, z), Vector3.DOWN)
			line.append(hit.position if hit else Vector3(x, 0.8, z))
		_grid.append(line)

## Erstarrt mit dem Meer (true) oder lebt weiter; erstarrt ist er überall begehbar, und wo er
## steil steht, wachsen Stufen aus Zuckerkruste (steps). Die Augen bleiben wach.
func harden(on: bool) -> void:
	if stiff == on:
		return
	stiff = on
	if _stand:
		var p := Player.current
		if is_instance_valid(p) and p.surface is Ledge and _stand.is_ancestor_of(p.surface): # der Boden verschwindet unter ihm
			p._leave_ground()
		_stand.queue_free()
		_stand = null
	steps.clear()
	for m in _mats:
		m.set_shader_parameter("starr_farbe", stone)
	if on:
		_stand = Node3D.new()
		_stand.top_level = true
		add_child(_stand)
		_stand.global_transform = Transform3D.IDENTITY
		_solid(Konfekt.shape("wal_koerper"), func(p: Vector3) -> Vector3: return to_global(_spine.bend(_jaw(p), p.z)))
		for i in 2:
			_solid(Konfekt.shape("wal_flosse_rechts" if i == 0 else "wal_flosse_links"), func(p: Vector3) -> Vector3: return _fin_nodes[i].to_global(_fins[i].bend(p, p.z)))
		_stairs()

## Kollision in genau der Haltung, in der er erstarrt ist.
func _solid(shape: Shape3D, pose: Callable) -> void:
	if not _nets.has(shape):
		var known := {}
		var own := PackedVector3Array()
		var corners := PackedInt32Array()
		for p in (shape as ConcavePolygonShape3D).get_faces():
			if not known.has(p):
				known[p] = own.size()
				own.append(p)
			corners.append(known[p])
		_nets[shape] = [own, corners]
	var points: PackedVector3Array = (_nets[shape][0] as PackedVector3Array).duplicate()
	for i in points.size():
		points[i] = pose.call(points[i])
	var faces := PackedVector3Array()
	for i: int in _nets[shape][1]:
		faces.append(points[i])
	var bent := ConcavePolygonShape3D.new()
	bent.set_faces(faces)
	bent.backface_collision = true
	var col := CollisionShape3D.new()
	col.shape = bent
	var hard := StaticBody3D.new()
	hard.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
	hard.collision_mask = 0
	hard.add_child(col)
	_stand.add_child(hard)

## Gleiche Rechnung wie kiefer() im Shader.
func _jaw(p: Vector3) -> Vector3:
	var z := p.z - JAW
	var y := p.y * 0.99027 - z * 0.13917
	var e := lerpf(0.03, 1.3, smoothstep(-1.6, 0.4, z))
	var t := maxf(-(p.y * 0.13917 + z * 0.99027), 0.0)
	var lip := exp(-t * 0.75) - 1.0 - 0.02 * t
	var w := (1.0 - smoothstep(-e, e, y - lip)) * (1.0 - smoothstep(-0.3, 2.6, z))
	return Vector3(0, 0, JAW) + (p - Vector3(0, 0, JAW)).rotated(Vector3.RIGHT, -_jaw_angle() * w)

func _jaw_angle() -> float:
	return deg_to_rad(lerpf(-JAW_BAKED, JAW_WIDE - JAW_BAKED, clampf(maxf(_mouth, _face[3]), 0.0, 1.0)))

## Stufen im Zickzack über den Rücken, wo er für die Füße zu steil ist.
func _stairs() -> void:
	var tall := _surface(-11.0, 0.0).y > _surface(14.0, 0.0).y
	var nose := to_global(_spine.bend(NOSE, NOSE.z))
	var z := 14.0 if tall else -11.0
	var foot := _ridge(z).y
	var top := nose.y + 0.12 if tall else _ridge(14.0).y
	var rise := (top - foot) / maxf(ceilf((top - foot) / STEP_RISE), 1.0)
	var next := foot
	var side := 1.0
	while z >= -11.0 and z <= 14.0:
		var p := _ridge(z)
		var up := global_basis.x.normalized().cross(_ridge(z + (-0.6 if tall else 0.6)) - _ridge(z + (0.6 if tall else -0.6))).normalized() * (1.0 if tall else -1.0)
		if p.y >= next:
			if (up.y < 0.79 or tall and z < -8.0 and steps.size()) and next < top - rise * 0.5:
				_step(z, side, up, next)
				side = -side
			next += rise
		z += -0.1 if tall else 0.1
	while tall and steps.size() and next < top - rise * 0.5: # über der letzten Messreihe bis zur Nasenspitze
		_step(-11.0, side, global_basis.y.normalized(), next)
		side = -side
		next += rise
	if tall and steps.size(): # Aussichtsplatz auf der Nasenspitze
		_ledge(Vector3(nose.x, top, nose.z), (nose - back(0.0)) * Vector3(1, 0, 1))


## Mittellinie des Rückens ohne die Finne.
func _ridge(z: float) -> Vector3:
	return (_surface(z, 0.45) + _surface(z, -0.45)) * 0.5


func _step(z: float, side: float, up: Vector3, y: float) -> void:
	var half := (_surface(z, 1.0) - _surface(z, 0.0)).length()
	var p := _surface(z, side * minf(1.3 * size / maxf(half, 0.1), 1.0))
	var out := (up * Vector3(1, 0, 1)).normalized()
	p += global_basis.x.normalized() * side * maxf(1.3 - half, 0.0)
	_ledge(Vector3(p.x, y, p.z) + out * 0.75, out)


func _ledge(at: Vector3, out: Vector3) -> void:
	var turn := Basis.looking_at(out if out.length() > 0.01 else Vector3.FORWARD)
	var ledge := Ledge.new()
	_stand.add_child(ledge)
	ledge.global_transform = Transform3D(turn, at)
	steps.append(at)
	var mi := Konfekt.model(ledge, "wal_stufe", Vector3.ZERO, {"scale": 0.05})
	create_tween().tween_property(mi, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.12 + steps.size() * 0.035)


# --- Bewegung ---

func _process(delta: float) -> void:
	var goal := -15.0 if stiff else 18.0
	if _frost != goal:
		_frost = move_toward(_frost, goal, delta * 60.0)
		for m in _mats:
			m.set_shader_parameter("starr_z", _frost)
	if not stiff:
		_travel(delta)
		var before := _flap
		_flap = maxf(_flap - delta, 0.0)
		if before > FLAP * 0.5 and _flap <= FLAP * 0.5:
			flapped.emit()
		_yawn = maxf(_yawn - delta, 0.0)
		var open := maxf(_mouth_goal, 0.3 * smoothstep(0.0, 0.4, _yawn))
		_mouth = lerpf(_mouth, open, 1.0 - exp(-3.5 * delta))
		_pose(delta)
	_faces(delta)

func _travel(delta: float) -> void:
	if not _way:
		return
	var length := _way.get_baked_length()
	_s += _speed * delta
	if _s >= length:
		_s = fmod(_s, length) if _loop else length
	var at := _way.sample_baked(_s, true)
	var to := _way.sample_baked(minf(_s + 3.0, length), true)
	if at.distance_to(to) > 0.5:
		global_transform = Transform3D(Basis.looking_at(to - at, Vector3.UP).scaled(Vector3.ONE * size), at)
	if _s >= length and not _loop:
		_way = null
		arrived.emit()

## Richtung der Schwimmstrecke am Wirbel z, im Wal: (seitlich, hoch).
func _way_bend(z: float) -> Vector2:
	var s := _s - z * size
	var length := _way.get_baked_length()
	if _loop:
		s = fposmod(s, length)
	s = clampf(s, 0.0, length - 1.5)
	var d := global_basis.orthonormalized().inverse() * (_way.sample_baked(s + 1.5, true) - _way.sample_baked(s, true)).normalized()
	return Vector2(clampf(atan2(-d.x, -d.z), -0.8, 0.8), clampf(asin(clampf(d.y, -1.0, 1.0)), -0.7, 0.7))

func _pose(delta: float) -> void:
	var now := global_basis.orthonormalized()
	var pace := clampf(_speed / 9.0, 0.6, 1.5) if _way else 0.55
	_drive = lerpf(_drive, pace, 1.0 - exp(-1.5 * delta))
	_phase += delta * (0.9 + 1.5 * _drive) * _face[4] ** 0.4
	if delta > 0.0: # ohne Kurve biegt er sich aus der eigenen Drehung
		var f := _last.inverse() * -now.z
		var rate := Vector2(atan2(-f.x, -f.z), asin(clampf(f.y, -1.0, 1.0))) / delta
		if rate.length() > 4.0: # umgesetzt, nicht gedreht
			rate = Vector2.ZERO
		_turn = _turn.lerp((rate * 0.55).limit_length(0.7), 1.0 - exp(-3.0 * delta))
		var d := to_local(_target()).normalized()
		var want := Vector2(clampf(atan2(-d.x, -d.z), -1.2, 1.2) * 0.24, clampf(d.y, -0.7, 0.7) * 0.2) if d.z < 0.3 else Vector2.ZERO
		_head = _head.lerp(want * (0.4 if _way else 1.0), 1.0 - exp(-1.6 * delta))
	_last = now

	# Schwanzschlag: weit nach oben ausholen, kurz stehen, dann schlagen und nachfedern
	var hit := 0.0
	var crouch := 0.0
	if _flap > 0.0:
		var t := (FLAP - _flap) / FLAP
		hit = -1.05 * smoothstep(0.0, 0.3, t) + 1.75 * smoothstep(0.4, 0.5, t) - 0.7 * smoothstep(0.55, 0.95, t) + sin(maxf(t - 0.5, 0.0) * 26.0) * 0.16 * (1.0 - t)
		crouch = 0.2 * (smoothstep(0.0, 0.3, t) - 1.6 * smoothstep(0.4, 0.5, t) + 0.6 * smoothstep(0.6, 1.0, t))
	var giggle := smoothstep(20.0, 5.0, _face[0]) * smoothstep(0.2, 0.35, _face[3]) # nur bei "kitzlig"
	var angles := PackedVector2Array()
	for i in 15:
		var z := -12.0 + i * 2.0
		var back_part := smoothstep(-5.0, 16.0, z)
		var a := (0.025 + 0.26 * back_part * back_part) * _drive * sin(_phase - z * 0.17)
		a += hit * smoothstep(1.0, 14.0, z) - crouch * smoothstep(2.0, -10.0, z)
		var bend := _way_bend(z) if _way else _turn * clampf(-z / 9.0, -1.4, 0.9)
		bend += _head * smoothstep(1.0, -9.0, z)
		bend.x += giggle * 0.09 * sin(Waves.time * 17.0 + z * 0.35)
		angles.append(bend + Vector2(0, a))
	_spine.lay(angles, 6, sin(_phase - 0.8) * 0.16 * _drive)
	_spine.upload(_mats[0])
	_mats[0].set_shader_parameter("maul", _jaw_angle())

	for i in 2:
		var side := 1.0 - 2.0 * i
		var root := _spine.frame(FIN.z)
		var out := Vector3(side * 0.82, -0.4 - 0.25 * _turn.x * side, 0.42).normalized()
		var x := Vector3.UP.cross(out).normalized()
		_fin_nodes[i].transform = root * Transform3D(Basis(x, out.cross(x), out), Vector3(FIN.x * side, FIN.y, 0))
		var beat := PackedVector2Array()
		for k in 5:
			var w := sin(_phase * 0.9 - k * 0.55 + (0.5 if i else 0.0)) * (0.1 + k * 0.075) * lerpf(0.7, 1.2, _drive) * _face[4] ** 0.5
			beat.append(Vector2(0, w - crouch * k * 0.5 + giggle * sin(Waves.time * 21.0) * 0.12 * k))
		_fins[i].lay(beat, 0)
		_fins[i].upload(_mats[1 + i])

# --- Gesicht ---

func _target() -> Vector3:
	if is_instance_valid(gaze):
		return gaze.global_position
	return Player.current.global_position + Vector3.UP * 0.8 if is_instance_valid(Player.current) else to_global(Vector3(0, 0, -40))

static func _eye_rest(side: float) -> Vector3:
	return Vector3(side * 0.8, 0.06, -0.6).normalized()

func _faces(delta: float) -> void:
	var to: Array = MOODS[_mood]
	for i in 5:
		_face[i] = lerpf(_face[i], to[i], 1.0 - exp(-7.0 * delta))
	_next_blink -= delta
	if _next_blink < 0.0:
		_next_blink = randf_range(2.2, 5.5) if randf() > 0.2 else 0.28 # manchmal doppelt
		_blink = 0.24
	_blink = maxf(_blink - delta, 0.0)
	_wink = maxf(_wink - delta, 0.0)
	var closed := smoothstep(0.0, 0.1, _blink) * smoothstep(0.24, 0.17, _blink)
	var head := _spine.frame(EYE.z)
	var aim := _target()
	for i in 2:
		var side := 1.0 - 2.0 * i
		var rest_dir := _eye_rest(side)
		var socket := _eyes[i]
		socket.transform = head * Transform3D(Basis.looking_at(rest_dir), Vector3(EYE.x * side, EYE.y, 0))
		# Blick: höchstens 38 Grad aus der Mitte, sonst sähe man nur Weiß
		var d := (head.affine_inverse() * to_local(aim) - Vector3(EYE.x * side, EYE.y, 0)).normalized()
		var off := rest_dir.angle_to(d)
		if off > 0.66:
			d = rest_dir.slerp(d, 0.66 / off) if off < 3.1 else rest_dir
		_look[i] = _look[i].slerp(d, 1.0 - exp(-9.0 * delta)).normalized()
		(socket.get_child(0) as Node3D).basis = Basis.looking_at(rest_dir).inverse() * Basis.looking_at(_look[i])
		var shut := closed
		if _wink > 0.0 and i == _wink_eye:
			shut = maxf(shut, smoothstep(0.0, 0.16, _wink) * smoothstep(0.75, 0.62, _wink))
		var tilt := Basis(Vector3.BACK, deg_to_rad(_face[2]) * side)
		_lids[i * 2].basis = tilt * Basis(Vector3.RIGHT, deg_to_rad(lerpf(_face[0], -14.0, shut)))
		_lids[i * 2 + 1].basis = tilt * Basis(Vector3.RIGHT, deg_to_rad(lerpf(_face[1], -14.0, shut))) * Basis(Vector3.BACK, PI)

## Trittfläche einer Zuckerstufe: trägt von oben, von unten springt man hindurch.
class Ledge:
	extends Walkable

	func edge_distance(pos: Vector3) -> float:
		return 1.55 - Vector2(pos.x - global_position.x, pos.z - global_position.z).length()


## Ein Schallring: wächst und läuft nach vorne aus.
class SongRing:
	extends MeshInstance3D

	var wait := 0.0
	var reach := 1.0
	var color := Color.WHITE
	var dir := Vector3.FORWARD
	var _t := 0.0
	var _mat := StandardMaterial3D.new()

	func _ready() -> void:
		mesh = Kit.cached("wal_ring", func() -> Mesh:
			var t := TorusMesh.new()
			t.inner_radius = 0.93
			t.outer_radius = 1.0
			t.rings = 64
			t.ring_segments = 10
			return t)
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.albedo_color = Color(color, 0.0)
		material_override = _mat
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		visible = false

	func _process(delta: float) -> void:
		_t += delta
		var k := (_t - wait) / 1.7
		if k <= 0.0:
			return
		if k >= 1.0:
			queue_free()
			return
		visible = true
		var r := lerpf(1.1, 6.5, 1.0 - (1.0 - k) * (1.0 - k)) * reach
		global_position += dir * delta * 9.0 * reach * (1.2 - k)
		scale = Vector3(r, r * 1.6, r)
		_mat.albedo_color = Color(color, 0.9 * smoothstep(0.0, 0.12, k) * (1.0 - k))



## Wasserpilz über dem Blasloch.
class Spout:
	extends Node3D

	var whale: Wal
	var strength := 1.0
	var _t := 0.0
	var _plume: MeshInstance3D
	var _drops: CPUParticles3D

	func _ready() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_plume = Konfekt.model(self, "wal_fontaene", Vector3.ZERO, {"glow": 0.25, "wobble": 0.5})
		_plume.scale = Vector3.ONE * 0.01
		_drops = Kit.particles(Color(0.85, 0.98, 1.0), 70, 13.0 * sqrt(strength), 0.16)
		_drops.spread = 22.0
		_drops.lifetime = 1.5
		add_child(_drops)
		_process(0.0)

	func _process(delta: float) -> void:
		_t += delta
		if is_instance_valid(whale):
			global_position = whale.to_global(whale._spine.bend(HOLE, HOLE.z))
		var up := smoothstep(0.0, 0.28, _t) + sin(minf(_t, 0.7) * 9.0) * 0.1
		var down := smoothstep(1.0, 1.45, _t)
		_plume.scale = Vector3(1.0 + down * 0.5, maxf(up * (1.0 - down), 0.01), 1.0 + down * 0.5) * strength
		_plume.rotation.y = _t * 1.4
		_drops.emitting = _t < 1.0
		if _t > 1.45:
			_plume.visible = false
		if _t > 2.8:
			queue_free()
