extends Abschnitt
## Im Gummiwal: Er gähnt und verschluckt Klecks. Im Bauch springt der Stoß weiter: Perlen im festen
## Pudding geben jede Stampfwelle an die nächste ab. Hat die ganze Kette geklungen, muss der Wal lachen.
##   1 Kette · 2 eine Perle treibt · 3 Magenbitter verschlucken Wellen · 4 die Welle wächst zur Riesenwelle
##   5 Herzschacht: Ha … haa … HATSCHI, hinaus durchs Blasloch.

const X := 2000.0
const SEA := Karte.LOW
const WHALE := Vector3(8, SEA + 0.9, -1146) ## hier döst er draußen
const WHALE_SIZE := 1.5
## Tortenwand um Arena und Walbucht: x, Oberkante, z. Die Arena sitzt genau darin, hinten bleibt der Blick aufs Meer.
const CLIFF := [Vector3(34, 47, -1178), Vector3(38, 51, -1160), Vector3(37, 54, -1140), Vector3(37, 55, -1122), Vector3(41.5, 54, -1109), Vector3(50, 53, -1103), Vector3(60, 53, -1098), Vector3(68, 53, -1086), Vector3(69, 54, -1074), Vector3(63.5, 56, -1061), Vector3(54, 58, -1054.5), Vector3(43, 59, -1052.6), Vector3(31, 58, -1056), Vector3(22, 56, -1065), Vector3(18.4, 55, -1077), Vector3(20, 54, -1088),
	Vector3(20.5, 53, -1097), Vector3(14, 54, -1107), Vector3(2, 55, -1115), Vector3(-13, 54, -1125), Vector3(-23, 52, -1140), Vector3(-26, 50, -1158), Vector3(-22, 46, -1178)]
const DOORS := [-44.0, -84.0, -126.0]
const END := -176.0
const LEDGE := 46.2 ## Magenfalte: nur mit der Riesenwelle zu erreichen
const LEDGE_Z := -164.0
const HEART := Vector3(X, 0, -190)
const SHAFT_R := 14.5
const RISE := 8.0

var whale: Wal
var sea: Meer
var shaft: Meer
var rows: Array[WalTeile.Kette] = []
var doors: Array[WalTeile.Klappe] = []
var round_nr := 0 ## im Herzschacht 0, 1, 2
var inside := false
var sneezed := false
var slide: WalTeile.Rutsche
var _busy := false
var _back: StaticBody3D
var _heart: Node3D
var _flesh: MeshInstance3D
var _beat := 0.0
var _veins: StandardMaterial3D
var _lamps: Array[OmniLight3D] = []
var _rise := 0.0 ## so viel steigt der Schacht noch
var _snore := 0.0
var _excited := 0.0


func build() -> void:
	song = "becken"
	mood = "6"
	lay_path([Vector3(33, 41, -1099), Vector3(26, 41, -1113), Vector3(16, 41, -1130), Vector3(8, 41, -1144)])
	_outside()
	sea = Meer.room(Vector3(36, 12, 171), true, 26.0)
	sea.position = Vector3(X, SEA, -79.6)
	add_child(sea)
	shaft = Meer.room(Vector3(33, 40, 36), true, 60.0)
	shaft.position = Vector3(HEART.x, LEDGE - 0.1, HEART.z)
	add_child(shaft)
	_veins = StandardMaterial3D.new()
	_veins.roughness = 0.25 # rund und von innen leuchtend; nah an der Kamera lösen sie sich auf
	_veins.emission_enabled = true
	_veins.rim_enabled = true
	_veins.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_veins.distance_fade_min_distance = 2.5
	_veins.distance_fade_max_distance = 7.0
	_throat()
	_tunnel()
	_shaft_walls()
	_chains()
	_things()
	level.total += 6


# --- Draußen: der Wal döst ---

func _outside() -> void:
	whale = Wal.new(WHALE_SIZE)
	add_child(whale)
	whale.lead(Transform3D(Basis.looking_at(Vector3(36, 0, 68)), WHALE))
	whale.mood("schlaeft")
	coins(Vector3(31, 41.2, -1102), Vector3(17, 41.2, -1129), 7)
	fern.add_child(Tortenwand.new(CLIFF, {"seed": 7, "wide": 11.0, "icing": Color(1.0, 0.93, 0.84)}))
	var bed := func(x: float, z: float) -> float: return 27.0 + 1.6 * sin(x * 0.13) * sin(z * 0.11) + 0.5 * sin(x * 0.4 + z * 0.3)
	var pit := Grund.new(Rect2(-40, -1186, 126, 100), bed, Color(0.86, 0.66, 0.8), Color(0.5, 0.35, 0.72), 2.4)
	add_child(pit)
	wall(Vector3(4, 65, -1172), Vector3(70, 110, 2)) # hinter dem Wal ist Schluss
	for i in 5: # Glockenbojen spielen eine kleine Melodie
		var k := Spielerei.Wackel.new()
		k.position = Vector3(29.5 - i * 3.0, SEA, -1105 - i * 5.0) + Vector3(4.6 if i % 2 else -4.6, 0, 0)
		k.on = level.sea_low.skin
		k.sound = ""
		k.stiff = 40.0
		k.reach = 1.3
		add_child(k)
		var m := Teig.Masse.new()
		Konfekt.model(k.skin, "strom_donut", Vector3.UP * 0.1, {"scale": Teig.fit("strom_donut", 3.1), "turn": i * 1.3})
		Konfekt.model(k.skin, "sahne_tupfen", Vector3.UP * 0.15, {"scale": Teig.fit("sahne_tupfen", 1.5), "turn": i * 2.1})
		m.add(Kit.cane(2.6, 0.13, 0.55, [Color(1, 0.3, 0.4), Color(0.2, 0.75, 0.7), Color(1, 0.65, 0.2)][i % 3], Teig.CREAM), Transform3D(Basis.IDENTITY, Vector3(-0.4, 0.7, 0)), Color(0, 0, 0, 0), Teig.ZUCKER)
		m.add(Kit.lathe([Vector2(0.0, 0.62), Vector2(0.2, 0.58), Vector2(0.32, 0.2), Vector2(0.48, 0.0), Vector2(0.0, 0.02)] as Array[Vector2], 24), Transform3D(Basis.IDENTITY, Vector3(0.6, 2.3, 0)), Color(1, 0.78, 0.3), Teig.METALL)
		Teig.show(k.skin, m.mesh())
		k.poked.connect(func(_s: float) -> void: Sfx.note("perle", 67 + [0, 2, 4, 7, 9][i], -5.0))


## Der Wal gähnt, Klecks fliegt hinein.
func _swallow() -> void:
	_busy = true
	var p := player()
	whale.mood("staunend")
	whale.mouth(1.0)
	Sfx.play("wal_haa", 0.75, 0.0)
	Sfx.play("puff", 0.5, -4.0)
	var pull := WalTeile.Sog.new()
	add_child(pull)
	pull.goal = whale.throat
	pull.begin(p)
	create_tween().tween_method(_rear_up, 0.0, 1.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var from := p.global_position
	var side := (from - WHALE).cross(Vector3.UP).normalized()
	var wind := Kit.particles(Color(0.85, 1, 1), 60, 16.0, 0.14)
	wind.position = from.lerp(whale.throat(), 0.4) + Vector3.UP * 2.0
	wind.emitting = true
	add_child(wind)
	await level.play_scene(2.7, func(t: float) -> Transform3D:
		var eye := from.lerp(WHALE, 0.35) + side * 21.0 + Vector3.UP * (7.0 - t)
		return Transform3D(Basis.IDENTITY, eye).looking_at(p.global_position.lerp(whale.throat(), 0.6), Vector3.UP), {"fov": 58.0})
	p.frozen = true
	await Game.veil(false, 0.25)
	wind.queue_free()
	pull.finish(p)
	pull.queue_free()
	_rear_up(0.0)
	whale.mouth(0.0)
	whale.mood("neugierig")
	arrive()
	await Game.veil(true, 0.35)


## Der Kopf hebt sich aus dem Pudding.
func _rear_up(k: float) -> void:
	var face := Basis.looking_at(Vector3(36, 0, 68))
	whale.lead(Transform3D(face * Basis(Vector3.RIGHT, 0.34 * k), WHALE + Vector3.UP * 4.2 * k))


## Ab in die Rutsche (auch für Testläufe).
func arrive() -> void:
	var p := player()
	inside = true
	level.settle(false)
	slide.start(p, level)
	slide.ended.connect(func() -> void:
		_back.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
		level.camera.yaw = 0.0
		level.camera.snap(), CONNECT_ONE_SHOT)
	p.frozen = false
	level.camera.snap()
	_go_in()
	_busy = false


# --- Schlund und Bauch ---

func _throat() -> void:
	slide = WalTeile.Rutsche.new()
	slide.way = Bahn.new([[Vector3(X, 84, 66)], [Vector3(X + 10, 77, 48)], [Vector3(X - 5, 67, 32)], [Vector3(X + 5, 55, 17)], [Vector3(X, 45, 3)], [Vector3(X, 42.5, -5)]], 4.0)
	add_child(slide)
	var r := slide.r
	var tube := slide.way.ribbon(func(k: float, s: float) -> Vector2:
		var a := PI * k
		var rr := r * (1.0 + 0.07 * pow(maxf(0.0, cos(s * 1.25)), 3.0) * (0.3 - 0.7 * cos(a)) + 0.035 * (1.0 - _pad(a * 3.0, s * 0.5)))
		return Vector2(sin(a) * rr, r - cos(a) * rr), 28, 0.0, INF, 0.5)
	Teig.part(self, tube, Color(0.88, 0.2, 0.46), Teig.GUMMI, Vector3.ZERO, {"thick": 0.9}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	for i in 5: # leuchtende Adern in der Röhre
		var line := PackedVector3Array()
		for j in int(slide.way.length):
			var a := TAU * i / 5.0 + 0.6 + sin(j * 0.12 + i) * 0.35
			line.append(slide.way.at(j, sin(a) * (r - 0.05), r - cos(a) * (r - 0.05)))
		Kit.part(self, Kit.tube(line, 0.09, 6), _veins).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := int(slide.way.length / 3.4)
	for i in range(2, n):
		var a := sin(i * 0.55) * 0.9
		coin(slide.way.at(i * 3.4, sin(a) * (r - 1.0), r - cos(a) * (r - 1.0)))
	for k in 3:
		_lamp(slide.way.at(12.0 + k * 24.0, 0, r * 1.2), [WalTeile.CYAN, Color(1, 0.45, 0.7), WalTeile.CYAN][k], 13.0)
	_back = wall(Vector3(X, 46, 1.0), Vector3(16, 16, 1.0), 0.0, 0)


## Querschnitt des Bauchs: Mitte, halbe Breite, halbe Höhe.
func _girth(z: float) -> Vector3:
	var narrow := 0.0
	for d: float in DOORS:
		narrow = maxf(narrow, 1.0 - smoothstep(1.0, 8.0, absf(z - d)))
	narrow = maxf(narrow, 1.0 - smoothstep(0.0, 9.0, -z))
	var rib := pow(maxf(0.0, cos(TAU * (z + 4.0) / 8.0)), 4.0)
	var tail := smoothstep(LEDGE_Z + 6.0, LEDGE_Z - 4.0, z)
	return Vector3(lerpf(43.0, 48.5, tail), lerpf(14.4, 7.9, maxf(narrow, tail)) - 0.7 * rib, lerpf(12.4, 7.9, maxf(narrow, tail)) - 0.7 * rib)


## Unten violett, zu den Seiten magenta, dazwischen Flecken.
func _tone(a: float, z: float) -> Color:
	var up := 0.5 - 0.5 * cos(a)
	var blot := 0.5 + 0.5 * sin(a * 5.0 + z * 0.35) * sin(z * 0.5 - a * 3.0)
	return Color(0.5, 0.12, 0.56).lerp(Color(0.96, 0.26, 0.5), smoothstep(0.1, 0.8, up)).lerp(Color(0.72, 0.16, 0.6), blot * 0.55)


## Gesteppte Schleimhaut: 1 mitten im Polster, 0 in der Naht. u und v in Polstern gezählt.
func _pad(u: float, v: float) -> float:
	return sqrt(absf(sin(PI * u)) * absf(sin(PI * (v + 0.5 * floorf(u)))))


func _hull(z: float, a: float) -> Vector3:
	var g := _girth(z)
	return Vector3(X + sin(a) * g.y, g.x - cos(a) * g.z, z)


func _tunnel() -> void:
	var rows_n := int(-END) + 3 # ragt als Kragen in den Schacht
	var m := Teig.Masse.new()
	m.sheet(44, rows_n, func(i: int, j: int) -> Vector3:
		var z := -j * 1.0
		var at := _hull(z, TAU * i / 44.0)
		return at + Vector3(0, 0.22 * sin(z * 0.9 + i), 0), Color.WHITE, Teig.GUMMI, Callable(), false, func(i: int, j: int) -> Color: return _tone(TAU * i / 44.0, -j))
	var mesh := m.mesh()
	var fine := Teig.Masse.new() # sichtbar ist eine feinere Haut: gepolstert, die Nähte liegen hinter der festen Form
	fine.sheet(144, rows_n * 2, func(i: int, j: int) -> Vector3:
		var z := j * -0.5
		var a := TAU * i / 144.0
		var at := _hull(z, a)
		return at + (at - Vector3(X, _girth(z).x, z)).normalized() * 0.55 * (1.0 - _pad(i / 8.0, z / 2.6)) + Vector3(0, 0.2 * sin(z * 0.9 + a * 7.0), 0), Color.WHITE, Teig.GUMMI, func(i: int, j: int) -> float: return 0.68 + 0.32 * _pad(i / 8.0, j * -0.5 / 2.6), false, func(i: int, j: int) -> Color: return _tone(TAU * i / 144.0, j * -0.5).lerp(Color(1.0, 0.62, 0.74), 0.22 * _pad(i / 8.0, j * -0.5 / 2.6)))
	Teig.show(self, fine.mesh()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED # drinnen scheint keine Sonne
	var arcs := Teig.Masse.new()
	for k in 21: # Rippen
		var z := -4.0 - k * 8.0
		if DOORS.any(func(d: float) -> bool: return absf(d - z) < 2.5):
			continue
		var arc := PackedVector3Array()
		for i in 48:
			var on := _hull(z, TAU * i / 48.0)
			arc.append(on.lerp(Vector3(X, _girth(z).x, z), 0.01))
		arcs.add(Kit.tube(arc, 0.8, 10, true), Transform3D.IDENTITY, Color(1.0, 0.42, 0.62), Teig.GUMMI, 0.9)
	Teig.show(self, arcs.mesh(), Vector3.ZERO, {"glow": 0.25, "shadow": false})
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	col.shape = shape
	body.add_child(col)
	add_child(body)
	for i in 7: # Adern
		var line := PackedVector3Array()
		for j in range(8, rows_n * 2):
			var z := j * -0.5
			var a := TAU * (i + 0.5) / 7.0 + 0.3 * sin(z * 0.09 + i * 2.0) + 0.07 * sin(z * 0.55 + i)
			line.append(_hull(z, a).lerp(Vector3(X, _girth(z).x, z), 0.018))
		Kit.part(self, Kit.tube(line, 0.13, 6), _veins).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for d: float in DOORS:
		var k := WalTeile.Klappe.new()
		k.position = Vector3(X, 43, d)
		doors.append(k)
	for i in 9:
		_lamp(Vector3(X + (7.0 if i % 2 else -7.0), 49, -14.0 - i * 18.0), WalTeile.CYAN if i % 2 else Color(1, 0.4, 0.75), 19.0)
	var fold := HausTeile.Boden.new(Vector3(X, LEDGE, (LEDGE_Z + END) / 2 + 1.5), Vector3(19, 9.0, LEDGE_Z - END - 3.0)) # Magenfalte
	add_child(fold)
	var f := Teig.Masse.new() # weiche Lippe: oben flach, vorn in Wülsten heruntergefaltet
	var front := [[LEDGE_Z - END - 3.0, 0.0], [6.0, 0.0], [2.0, 0.0], [0.9, -0.03], [0.35, -0.2], [0.02, -0.6]]
	for i in 25: # je Wulst vier Stützpunkte
		front.append([0.35 - 0.62 * sqrt(absf(sin(PI * (i + 1) / 4.0))), -0.75 - i * 0.33])
	f.sheet(front.size() - 1, 40, func(i: int, j: int) -> Vector3:
		var x := (j / 40.0 - 0.5) * 19.0
		var sag := 0.35 * sin(x * 0.45 + i * 0.12) if i > 5 else 0.0
		return Vector3(X + x, LEDGE + float(front[i][1]) + sag * 0.4, LEDGE_Z - float(front[i][0]) + sag * 0.5), Color.WHITE, Teig.GUMMI, func(i: int, _j: int) -> float: return 1.0 if i < 6 else 0.55 + 0.45 * sqrt(absf(sin(PI * (i - 5) / 4.0))), false, func(i: int, j: int) -> Color: return Color(1.0, 0.56, 0.7).lerp(Color(0.86, 0.24, 0.5), smoothstep(4.0, 16.0, i)).lerp(Color(1.0, 0.75, 0.8), 0.25 * sin(j * 0.7) * sin(i * 0.9)))
	Teig.show(self, f.mesh())


func _lamp(pos: Vector3, tone: Color, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = tone
	l.omni_range = reach
	l.light_energy = 1.6
	l.light_specular = 0.25
	add_child(l)
	_lamps.append(l)
	return l


# --- Ketten ---

func _pearl(row: WalTeile.Kette, at: Vector2, on: Meer = null) -> WalTeile.Perle:
	var m := on if on else sea
	return row.add(WalTeile.Perle.new(m, Vector3(at.x + X, m.position.y, at.y)))


func _chains() -> void:
	# 1 Kette
	var one := WalTeile.Kette.new()
	for at: Vector2 in [Vector2(-6, -15), Vector2(2, -21), Vector2(-5, -28.5), Vector2(3, -36)]:
		_pearl(one, at)
	# 2 eine Perle treibt quer
	var two := WalTeile.Kette.new()
	_pearl(two, Vector2(-1, -51.5))
	_pearl(two, Vector2(0, -62.5)).drift = func(t: float) -> Vector3: return Vector3(9.0 * sin(TAU * (t + 1.0) / 7.0), 0, 0)
	_pearl(two, Vector2(1, -73.5))
	# 3 Magenbitter
	var three := WalTeile.Kette.new()
	for at: Vector2 in [Vector2(7, -92), Vector2(-2, -97.5), Vector2(6, -104), Vector2(-3, -110.5), Vector2(4, -118)]:
		_pearl(three, at)
	# 4 die Welle wächst
	var four := WalTeile.Kette.new()
	four.base = 1.0
	four.grows = 0.28
	for at: Vector2 in [Vector2(-8.5, -156), Vector2(-9, -146), Vector2(-7, -136), Vector2(2, -133), Vector2(8, -139), Vector2(0, -145)]:
		_pearl(four, at)
	four.pearls[5].speed = Tuning.WAVE_SPEED
	# 5 Herz
	var five := WalTeile.Kette.new()
	five.closed = true
	for i in 6:
		var a := TAU * i / 6.0 + PI / 6.0
		var pearl := _pearl(five, Vector2(cos(a), sin(a)) * 10.4 + Vector2(0, HEART.z), shaft)
		pearl.drift = _heart_drift.bind(i)
	rows = [one, two, three, four, five]
	for i in rows.size():
		add_child(rows[i])
		if i < 3:
			var k := doors[i]
			k.lights = rows[i].pearls.size()
			add_child(k)
			rows[i].heard.connect(func(share: float) -> void:
				k.tickle(share)
				_giggle(share))
			rows[i].done.connect(func() -> void: _laugh(k))
	four.heard.connect(func(share: float) -> void: _giggle(share))
	four.done.connect(func() -> void: four.finished = false)
	five.heard.connect(func(share: float) -> void: _excited = share)
	five.done.connect(_breathe)
	_put_bitters()


func _put_bitters() -> void:
	var three := rows[2]
	for b in three.bitters + rows[4].bitters:
		if is_instance_valid(b):
			b.queue_free()
	three.bitters.clear()
	rows[4].bitters.clear()
	if rows[2].finished:
		return
	for k: int in [[0, 2], [0, 2, 3], [0, 1, 2, 3]][Balance.level]:
		_bitter(three, sea, three.pearls[k].home.lerp(three.pearls[k + 1].home, 0.5))


func _bitter(row: WalTeile.Kette, on: Meer, pos: Vector3) -> void:
	var b := WalTeile.Bitter.new(on, pos)
	add_child(b)
	row.bitters.append(b)
	b.popped.connect(func(at: Vector3) -> void: spill(at, 1, on.skin))
	

## Im Schacht: Runde 1 steht alles, Runde 2 pendeln zwei Perlen, Runde 3 drei im Gleichtakt. Eine Lücke
## verträgt der Ring, denn die Welle läuft in beide Richtungen.
func _heart_drift(t: float, i: int) -> Vector3:
	if not i in [[], [1, 4], [0, 2, 4]][round_nr]:
		return Vector3.ZERO
	var a := TAU * i / 6.0 + PI / 6.0
	var to := a + 0.62 * sin(TAU * (t + (i * 0.7 if round_nr == 1 else 0.0)) / 7.0)
	return Vector3(cos(to) - cos(a), 0, sin(to) - sin(a)) * 10.4


func _giggle(share: float) -> void:
	Juice.add_shake(0.08 + 0.12 * share)
	Sfx.play("wal_ha", 0.85 + 0.35 * share, -8.0 + 4.0 * share)


func _laugh(door: WalTeile.Klappe) -> void:
	Juice.add_shake(0.5)
	Juice.rumble(0.4, 0.5, 0.5)
	Music.jingle("becken_raetsel")
	for i in 4:
		get_tree().create_timer(0.16 * i).timeout.connect(func() -> void: Sfx.play("wal_ha", 1.15 + 0.08 * (i % 2), -3.0))
	door.set_open(true)


# --- Herzschacht ---

func _shaft_walls() -> void:
	var m := Teig.Masse.new()
	var gap := 0.5
	var skin := func(a: float, y: float) -> Vector3:
		var rib := pow(maxf(0.0, cos(TAU * y / 5.0)), 4.0)
		var dome := sqrt(maxf(1.0 - pow(clampf((y - 74.0) / 14.0, 0.0, 1.0), 2.0) * 0.93, 0.0))
		var r := (SHAFT_R - 0.7 * rib + 0.25 * sin(a * 9.0 + y)) * dome
		return Vector3(HEART.x + sin(a) * r, y, HEART.z + cos(a) * r)
	var puffy := func(a: float, y: float) -> Vector3:
		var at: Vector3 = skin.call(a, y)
		return at + (Vector3(at.x, 0, at.z) - Vector3(HEART.x, 0, HEART.z)).normalized() * 0.55 * (1.0 - _pad(a * 5.0, y / 2.5))
	var paint := func(a: float, y: float) -> Color: return _tone(PI * (0.3 + 0.7 * (y - 36.0) / 52.0) + 0.15 * sin(a * 6.0), -1.5 * y + 8.0 * sin(a)).lerp(Color(1.0, 0.62, 0.74), 0.22 * _pad(a * 5.0, y / 2.5))
	for part: Array in [[gap, TAU - gap, 36.0, 132, 104], [-gap, gap, 55.6, 24, 65]]:
		var at_a := func(i: int) -> float: return lerpf(part[0], part[1], float(i) / part[3])
		var at_y := func(j: int) -> float: return lerpf(part[2], 88.0, float(j) / part[4])
		m.sheet(part[3], part[4], func(i: int, j: int) -> Vector3: return puffy.call(at_a.call(i), at_y.call(j)), Color.WHITE, Teig.GUMMI, func(i: int, j: int) -> float: return 0.68 + 0.32 * _pad(float(at_a.call(i)) * 5.0, float(at_y.call(j)) / 2.5), true, func(i: int, j: int) -> Color: return paint.call(at_a.call(i), at_y.call(j)))
	var lip := PackedVector3Array() # Wulst um die Öffnung verdeckt die Naht zwischen Bauch und Schacht
	for i in 41:
		var w := PI * 1.3 * (i / 40.0 - 0.5)
		var x := sin(w) * 7.75
		lip.append(Vector3(X + x, 48.5 + cos(w) * 7.75, HEART.z + sqrt(SHAFT_R * SHAFT_R - x * x) - 0.1))
	m.add(Kit.tube(lip, 0.95, 12), Transform3D.IDENTITY, Color(1.0, 0.42, 0.62), Teig.GUMMI, 0.9)
	Teig.show(self, m.mesh()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	for i in 20:
		var a := gap + 0.12 + (TAU - 2 * gap - 0.24) * i / 19.0
		wall(Vector3(HEART.x + sin(a) * (SHAFT_R + 0.7), 64, HEART.z + cos(a) * (SHAFT_R + 0.7)), Vector3(5.2, 60, 2), a)
	for i in 3: # über dem Bauch schloss die Wand bisher nur im Bild: Die Kamera rutschte hinaus
		var a := (i - 1) * 0.34
		wall(Vector3(HEART.x + sin(a) * (SHAFT_R + 0.9), 73.0, HEART.z + cos(a) * (SHAFT_R + 0.9)), Vector3(5.6, 32.0, 2), a)
	for n in 3: # Spirale aus Adern hinauf zum Blasloch
		var line := PackedVector3Array()
		for k in 271:
			var y := 45.0 + k * 0.15
			var a: float = TAU * n / 3.0 + k * 0.0233 + 1.0 + 0.08 * sin(k * 0.12)
			if k == 270 or y < 56.5 and absf(angle_difference(a, 0.0)) < gap + 0.1: # in der Öffnung ist keine Wand
				if line.size() > 3:
					Kit.part(self, Kit.tube(line, 0.16, 6), _veins).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				line = PackedVector3Array()
				continue
			var at: Vector3 = skin.call(a, y)
			line.append(at.lerp(Vector3(HEART.x, y, HEART.z), 0.015))
	var sky := StandardMaterial3D.new() # Abendhimmel im Blasloch
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_color = Color(2.2, 1.35, 0.8)
	Kit.part(self, Kit.cyl(5.0, 5.0, 0.2), sky, Vector3(HEART.x, 87.6, HEART.z)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_heart = Node3D.new()
	_heart.position = Vector3(HEART.x, 52, HEART.z)
	add_child(_heart)
	_flesh = Konfekt.model(_heart, "bauch_herz", Vector3.ZERO, {"glow": 0.5})
	_lamp(Vector3(HEART.x, 58, HEART.z + 8), Color(1, 0.35, 0.45), 26.0)
	_lamp(Vector3(HEART.x, 82, HEART.z), Color(1, 0.75, 0.45), 24.0)


## Alle sechs haben geklungen: Der Wal holt Luft, der Pudding steigt. Beim dritten Mal niest er.
func _breathe() -> void:
	Juice.add_shake(0.45)
	Kit.ring(self, _heart.global_position, Color(1, 0.5, 0.6), 14.0, 0.8)
	if round_nr >= 2:
		_sneeze()
		return
	Sfx.play("wal_ha" if round_nr == 0 else "wal_haa", 0.8, 2.0)
	Music.jingle("becken_raetsel")
	_rise = RISE
	round_nr += 1


func _rising(delta: float) -> void:
	if _rise <= 0.0:
		return
	var step := minf(_rise, delta * 3.2)
	_rise -= step
	shaft.position.y += step
	Juice.rumble(0.1, 0.1, 0.05)
	if _rise <= 0.0:
		rows[4].reset()
		_excited = 0.0
		if round_nr == 2:
			for k: int in [[0], [0], [0, 5]][Balance.level]:
				var a := TAU * (k + 0.5) / 6.0 + PI / 6.0
				_bitter(rows[4], shaft, Vector3(HEART.x + cos(a) * 9.5, shaft.position.y + 0.5, HEART.z + sin(a) * 9.5))


func _sneeze() -> void:
	if _busy:
		return
	_busy = true
	sneezed = true
	var p := player()
	Sfx.play("wal_haa", 1.0, 2.0)
	Music.duck(2.5)
	p.frozen = true
	await get_tree().create_timer(0.9).timeout
	Sfx.play("wal_haa", 1.2, 4.0)
	Juice.add_shake(0.5)
	await get_tree().create_timer(0.8).timeout
	Sfx.play("wal_hatschi", 1.0, 5.0)
	Juice.add_shake(1.0)
	Juice.rumble(1.0, 1.0, 0.6)
	p.frozen = false
	p.bounce(34.0)
	await get_tree().create_timer(0.35).timeout
	await Game.veil(false, 0.2)
	inside = false
	var ride: Abschnitt = level.sections.get(8)
	if ride and ride.has_method("launch"):
		ride.call("launch")
	else:
		p.place(Karte.SEAMS[8][0])
	_busy = false
	await Game.veil(true, 0.3)


# --- Verschlucktes ---

func _things() -> void:
	rast(Vector3(X + 7.5, SEA + 0.1, -9), Vector3(X, SEA + 0.4, -9), 0.0, Karte.SOLID)
	rast(Vector3(X + 7.5, SEA + 0.1, -48.5), Vector3(X + 1, SEA + 0.4, -48), 0.0, Karte.SOLID)
	rast(Vector3(X - 7.5, SEA + 0.1, -88.5), Vector3(X, SEA + 0.4, -88), 0.0, Karte.SOLID)
	rast(Vector3(X + 7.0, SEA + 0.1, -130.5), Vector3(X, SEA + 0.4, -129.5), 0.0, Karte.SOLID)
	rast(Vector3(X + 6.0, LEDGE, -170), Vector3(X, LEDGE + 0.2, -170), 0.0, Karte.SOLID)
	coins(Vector3(X - 6, SEA + 1.2, -18), Vector3(X + 2, SEA + 1.2, -38), 6, 0.0, sea.skin)
	coins(Vector3(X - 8, SEA + 1.2, -62.5), Vector3(X + 8, SEA + 1.2, -62.5), 6, 0.0, sea.skin)
	coins(Vector3(X - 8, SEA - 3.0, -70), Vector3(X + 8, SEA - 3.0, -70), 5)
	coins(Vector3(X, SEA + 3.5, -156), Vector3(X, LEDGE + 2.0, -165), 4)
	# Teekanne: pfeift
	var pot := _thing(Vector3(X - 9.0, SEA, -24), "pfeife", 1.0, 1.7)
	var m := Teig.Masse.new()
	m.add(Kit.lathe([Vector2(0.0, 2.3), Vector2(0.18, 2.28), Vector2(0.24, 2.1), Vector2(0.12, 1.96), Vector2(0.62, 1.8), Vector2(0.75, 1.68), Vector2(1.15, 1.2), Vector2(1.28, 0.7), Vector2(1.0, 0.15), Vector2(0.7, 0.0), Vector2(0.0, 0.0)] as Array[Vector2], 40), Transform3D.IDENTITY, Color(0.95, 0.97, 1.0), Teig.PORZELLAN)
	m.add(Kit.tube(PackedVector3Array([Vector3(1.1, 0.7, 0), Vector3(1.75, 1.0, 0), Vector3(1.9, 1.6, 0), Vector3(2.3, 1.85, 0)]), 0.2, 12), Transform3D.IDENTITY, Color(0.95, 0.97, 1.0), Teig.PORZELLAN)
	m.add(Kit.tube(PackedVector3Array([Vector3(-1.05, 1.35, 0), Vector3(-1.75, 1.45, 0), Vector3(-1.9, 0.9, 0), Vector3(-1.15, 0.5, 0)]), 0.14, 10), Transform3D.IDENTITY, Color(0.3, 0.55, 0.95), Teig.PORZELLAN)
	for i in 7:
		var a := TAU * i / 7.0
		m.add(Kit.sphere(0.17), Transform3D(Basis.IDENTITY, Vector3(cos(a) * 1.24, 0.85, sin(a) * 1.24)), Color(0.3, 0.55, 0.95), Teig.PORZELLAN)
	Teig.show(pot.skin, m.mesh(), Vector3.DOWN * 0.3).rotation.z = 0.12
	# Gummistiefel: federn
	for i in 2:
		var boot := _thing(Vector3(X + 9.5 - i * 1.7, SEA, -31 - i), "boing", 1.2 - i * 0.2, 1.0)
		var g := Teig.Masse.new()
		g.add(Kit.lathe([Vector2(0.52, 2.0), Vector2(0.62, 2.0), Vector2(0.62, 1.8), Vector2(0.55, 1.75), Vector2(0.5, 0.4), Vector2(0.0, 0.3)] as Array[Vector2], 28), Transform3D.IDENTITY, Color(1, 0.75, 0.1), Teig.GUMMI)
		g.add(Kit.sphere(0.6), Transform3D(Basis.from_scale(Vector3(0.95, 0.72, 1.5)), Vector3(0, 0.35, 0.45)), Color(1, 0.75, 0.1), Teig.GUMMI)
		g.add(Teig.brick(Vector3(1.15, 0.22, 2.0), 0.1), Transform3D(Basis.IDENTITY, Vector3(0, -0.05, 0.4)), Color(0.55, 0.25, 0.12), Teig.SCHOKO)
		Teig.show(boot.skin, g.mesh(), Vector3.DOWN * 0.1).rotation.y = 0.6 + i
	# Rettungsring
	var buoy := _thing(Vector3(X + 8.5, SEA, -57), "squeak", 0.8, 1.6)
	var ring := PackedVector3Array()
	for k in 40:
		ring.append(Vector3(cos(TAU * k / 40.0), 0, sin(TAU * k / 40.0)) * 1.25)
	Teig.part(buoy.skin, Kit.tube(ring, 0.42, 14, true, func(_u: float, v: float) -> Color:
		return Color(1, 0.25, 0.2) if fmod(v * 4.0, 1.0) < 0.5 else Color(1, 1, 1)), Color(0, 0, 0, 0), Teig.GUMMI, Vector3(0, 0.3, 0)).rotation.x = 0.35
	# Straßenschild: dreht sich
	var post := _thing(Vector3(X - 9.0, SEA, -99), "tick", 1.0, 0.8)
	var s := Teig.Masse.new()
	s.add(Kit.cyl(0.1, 0.1, 4.0), Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0)), Color(0.75, 0.78, 0.85), Teig.METALL)
	s.add(Kit.cyl(1.0, 1.0, 0.12), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 3.4, 0.08)), Color(0.9, 0.1, 0.15), Teig.GUSS)
	s.add(Kit.cyl(0.78, 0.78, 0.14), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 3.4, 0.1)), Color(1, 1, 1), Teig.GUSS)
	Teig.show(post.skin, s.mesh()).rotation.z = 0.1
	var text := Label3D.new()
	text.text = "30"
	text.font_size = 150
	text.pixel_size = 0.007
	text.modulate = Color(0.12, 0.08, 0.15)
	text.outline_size = 0
	text.position = Vector3(-0.34, 3.4, 0.2)
	post.skin.add_child(text)
	post.poked.connect(func(_s: float) -> void: post.create_tween().tween_property(post, "rotation:y", post.rotation.y + TAU * 2, 1.6).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT))
	# Grammofon-Muschel: kitzlige Zotten an den Wänden
	var spots: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 130:
		var z := rng.randf_range(-6.0, END + 14.0)
		var a := rng.randf_range(0.55, 1.25) * (1.0 if i % 2 else -1.0)
		var on := _hull(z, a)
		var up := (Vector3(X, 45, z) - on).normalized()
		spots.append(Transform3D(Basis(Quaternion(Vector3.UP, up)).scaled(Vector3.ONE * rng.randf_range(1.0, 2.4)), on - up * 0.2))
	Konfekt.scatter(self, "koralle_roehre", spots, {"tints": [Color(1, 0.5, 0.75), Color(0.55, 0.35, 1.0), Color(0.3, 0.9, 0.95)], "glow": 0.5})
	_lining(rng)
	# Zäpfchen am Eingang: kitzeln bringt Taler
	var bell := Spielerei.Wackel.new()
	bell.position = Vector3(X, 42.4, -12)
	bell.reach = 1.4
	bell.tall = 3.0
	bell.stiff = 30.0
	bell.sound = "wal_ha"
	add_child(bell)
	bell.hang = 11.5
	Konfekt.model(bell.skin, "bauch_zapfen", Vector3.ZERO, {"glow": 0.2})
	var given := [6]
	bell.poked.connect(func(_s: float) -> void:
		if given[0] > 0:
			given[0] -= 2
			spill(bell.position + Vector3(0, -1.0, 1.5), 2, sea.skin))


func _thing(pos: Vector3, sound: String, pitch: float, reach: float) -> Spielerei.Wackel:
	var k := Spielerei.Wackel.new()
	k.position = pos
	k.on = sea.skin
	k.sound = sound
	k.pitch = pitch
	k.reach = reach
	k.stiff = 60.0
	add_child(k)
	return k


## Magenwand über dem Pudding: Zottenbüschel, Leuchtpolypen und Tropfen an der Decke. Sie weichen Klecks aus.
func _lining(rng: RandomNumberGenerator) -> void:
	var lists := {"bauch_zotten": [], "bauch_polyp": [], "bauch_tropfen": []}
	for i in 230:
		var z := rng.randf_range(-7.0, LEDGE_Z - 1.0)
		if DOORS.any(func(d: float) -> bool: return absf(d - z) < 3.6) or absf(fposmod(z, 8.0) - 4.0) < 1.5: # Klappen und Rippen frei lassen
			continue
		var kind: String = ["bauch_zotten", "bauch_polyp", "bauch_zotten", "bauch_tropfen"][i % 4]
		var a := (rng.randf_range(2.35, PI) if kind == "bauch_tropfen" else rng.randf_range(1.12, 1.9 if kind == "bauch_zotten" else 1.6)) * (1.0 if i % 8 < 4 else -1.0)
		var on := _hull(z, a)
		var up := (Vector3(X, 44.0, z) - on).normalized()
		if kind == "bauch_tropfen": # hängen senkrecht
			up = up.lerp(Vector3.DOWN, 0.7).normalized()
		elif kind == "bauch_polyp": # wachsen zum Licht
			up = up.lerp(Vector3.UP, 0.55).normalized()
		var size := rng.randf_range(1.0, 1.9) if kind != "bauch_tropfen" else rng.randf_range(0.8, 1.7)
		lists[kind].append(Transform3D((Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, rng.randf() * TAU)).scaled(Vector3.ONE * size), on - up * 0.15))
	for kind: String in lists:
		var list: Array[Transform3D] = []
		list.assign(lists[kind])
		Konfekt.scatter(self, kind, list, {"tints": [Color("#ff4f93"), Color("#d13bb0"), Color("#ff7a6a")], "sway": 0.12 if kind == "bauch_tropfen" else 0.28, "glow": 0.25, "far": 85.0})


# --- Ablauf ---

func enter() -> void:
	if player().global_position.x > 1000.0:
		inside = true
		_go_in()
		if player().ride == null:
			_back.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA


func _go_in() -> void:
	song = "becken_bauch"
	mood = "7"
	Music.play(song)
	(level.look as Lichtwelt).mood(mood, 0.0)


func leave() -> void:
	song = "becken"
	mood = "6"


func _physics_process(delta: float) -> void:
	_heartbeat(delta)
	_rising(delta)
	var p := player()
	if p == null or level.here != nr or p.dead or _busy or level.in_scene:
		return
	if not inside and p.global_position.x < 1000.0:
		_snore -= delta
		if _snore <= 0.0:
			_snore = 3.2
			Sfx.from("wal_1", whale.global_position, 0.7, -6.0)
			Kit.burst(self, whale.throat() + Vector3.UP * 3.0, Color(0.9, 1, 1), 10, 4.0, 0.25)
		if (p.global_position - whale.throat()).length() < 21.0 or p.global_position.z < -1128.0:
			_swallow()
		return
	_help(delta)


## Wer nichts tut, bekommt nach 9 s einen Tipp. Wer lange vergeblich probiert, bekommt ihn schneller, und wessen Wellen
## verschluckt werden, sobald er beim Magenbitter steht.
func _help(delta: float) -> void:
	var i := room()
	if i < 0 or p_ride():
		return
	var row := rows[i]
	if row.finished:
		return
	row.spent += delta
	var quiet := row.idle >= (9.0 if row.spent < 30.0 else 3.0)
	var foe := row.in_the_way() # erst muss der Magenbitter weg, vorher hilft kein Stampfen
	if foe:
		if not level.is_solid():
			if quiet:
				level.show_key("stomp", "hold")
		elif (quiet or row.gulps >= 2) and row.bitters.any(func(m: Variant) -> bool: return is_instance_valid(m) and (m.global_position - player().global_position).length() < 8.0):
			level.show_key("whirl", "tap")
		return
	if not quiet:
		return
	if level.is_solid():
		if row.linked():
			var near := INF
			for q in row.pearls:
				near = minf(near, (q.at - player().global_position).length())
			if near < 7.0:
				level.show_key("stomp", "tap")
		else:
			level.show_key("stomp", "hold")
	elif row.linked():
		level.show_key("stomp", "hold")


func p_ride() -> bool:
	return player().ride != null


## In welcher Kammer steht Klecks? 0 … 4, -1 = draußen
func room() -> int:
	var p := player().global_position
	if p.x < 1000.0:
		return -1
	for i in 3:
		if p.z > DOORS[i]:
			return i
	return 3 if p.z > END + 1.0 else 4


func _heartbeat(delta: float) -> void:
	_beat += delta * (1.2 + 1.3 * _excited)
	var f := fmod(_beat, 1.0)
	var thump := exp(-f * 7.0) + 0.7 * exp(-maxf(f - 0.28, 0.0) * 8.0) * (1.0 if f > 0.28 else 0.0)
	_veins.albedo_color = Color(0.2, 0.75, 0.9)
	_veins.emission = Color(0.12, 0.75, 0.92)
	_veins.emission_energy_multiplier = 0.55 + 1.1 * thump
	for i in _lamps.size():
		_lamps[i].light_energy = 2.3 + 1.6 * thump
	_heart.position.y = shaft.position.y + 6.6 + 0.25 * sin(Waves.time * 1.3)
	_heart.scale = Vector3.ONE * (1.0 + 0.09 * thump + 0.12 * _excited)
	_heart.rotation.y = 0.35 * sin(Waves.time * 0.5)
	_flesh.set_instance_shader_parameter("glow", 0.3 + 0.5 * thump)
	var p := player()
	if p and p.global_position.x > 1000.0 and p.global_position.y < shaft.position.y + 12.0: # das Herz selbst ist weich und schiebt weg
		var d := (p.global_position - _heart.position) * Vector3(1, 0, 1)
		if d.length() < 4.2 and room() == 4 and d.length() > 0.01:
			p.global_position += d.normalized() * (4.2 - d.length())
			if f < delta * 2.0:
				p.velocity += d.normalized() * 6.0


func restart() -> void:
	for i in rows.size():
		rows[i].idle = 0.0
	_put_bitters()
	if player().global_position.x > 1000.0 and round_nr > 0 and not sneezed: # Schacht neu aufstellen
		shaft.position.y = LEDGE - 0.1
		_rise = 0.0
		round_nr = 0
		rows[4].reset()
		_excited = 0.0
