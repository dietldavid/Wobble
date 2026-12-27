extends Abschnitt
## Baron Blubber im Kessel hinter dem Zuckerwall, danach läuft das Becken ab: Strudel und Festinsel.

const SEA := Karte.LOW
const C := BaronKampf.C
const TIERS := [[37.0, 3.3], [46.0, 7.5], [55.0, 12.0], [64.0, 16.5]] ## Innenradius und Höhe der Ränge
const ISLE := Vector3(300, SEA + 1.4, -2020)
const PIPE := Vector3(268, SEA + 11.0, -2016)

var fight: BaronKampf
var strudel: Strudel
var crowd: Publikum
var party: Publikum
var _guests := Node3D.new()
var _sulker: Baron
var friend: Wal
var met := false
var over := false
var _plug: MeshInstance3D
var _links: Array[Node3D] = []
var _trophy: Node3D
var _home: Rast
var _isle := Node3D.new()
var _pull: MeshInstance3D ## Schaumspirale, wenn das Becken abläuft


func build() -> void:
	song = ""
	mood = "10"
	Music.prepare("becken_boss")
	Music.prepare("becken_strudel")
	lay_path([Vector3(0, 67, -1986), Vector3(0, 60, -1992), Vector3(0, SEA + 9, -2012), Vector3(0, SEA + 4, -2020), C + Vector3(0, 1, 20), C])
	_pot()
	_seats()
	fight = BaronKampf.new(level)
	add_child(fight)
	fight.beaten.connect(func() -> void: _finale.call_deferred())
	fight.hit.connect(func(_left: int) -> void: crowd.cheer(1.0))
	fight.begun.connect(func(_phase: int) -> void: _home.state = Karte.ANY)
	_home = rast(Vector3(4.5, SEA + 3.3, C.z + 41.0), Vector3(0, SEA + 3.5, C.z + 40.0), 0.0, Karte.ANY)
	_home.wide = 16.0
	strudel = Strudel.new(level)
	add_child(strudel)
	strudel.build(self)
	strudel.ended.connect(func() -> void: _out.call_deferred())
	strudel.visible = false
	_party()


# --- Kessel ---

func _pot() -> void:
	var prof: Array[Vector2] = [Vector2(0, -17), Vector2(20, -16.4), Vector2(30, -14), Vector2(35.5, -8), Vector2(37, -2)]
	for i in TIERS.size():
		var r: float = TIERS[i][0]
		var y: float = TIERS[i][1]
		var next: float = TIERS[i + 1][0] if i + 1 < TIERS.size() else 74.5
		prof.append_array([Vector2(r, y - 0.7), Vector2(r + 0.12, y - 0.25), Vector2(r + 0.6, y), Vector2(r + 1.2, y + 0.01), Vector2(next - 0.3, y), Vector2(next, y + 0.02)])
	var form := Kit.lathe(prof, 120)
	var m := Teig.Masse.new()
	m.add(form, Transform3D.IDENTITY, Color(1.0, 0.85, 0.58), Teig.BISKUIT)
	for i in TIERS.size(): # Sahnekante auf jedem Rang
		var r: float = TIERS[i][0]
		var y: float = TIERS[i][1]
		var tone: Color = [Color(1, 0.5, 0.65), Teig.CREAM, Color(0.6, 0.85, 0.95), Teig.CREAM][i]
		var n := int(r * TAU / 2.2) # so viele Nasen oder Muscheln passen rundum
		if i % 2 == 0: # Zuckerguss, der in runden Nasen herabläuft
			m.sheet(8, n * 7, func(k: int, j: int) -> Vector3:
				var a := TAU * j / (n * 7)
				var drop := 0.35 + 1.7 * Tortenwand.nose(j / 7.0, 1.0, i + 1.0)
				var row: Array = [[1.1, 0.04], [0.4, 0.33], [-0.2, 0.28], [-0.55, -0.05], [-0.62, -0.1 - drop * 0.5], [-0.74, -0.1 - drop * 0.9], [-0.62, -0.15 - drop], [-0.3, -0.25 - drop], [0.0, -0.1 - drop]][k]
				return Vector3(cos(a) * (r + float(row[0])), y + float(row[1]), sin(a) * (r + float(row[0]))), tone, Teig.GUSS, func(k: int, _j: int) -> float: return [1.0, 1.0, 1.0, 1.0, 1.0, 0.95, 0.75, 0.5, 0.4][k])
		else: # gespritzte Sahnemuscheln
			m.sheet(8, n * 8, func(k: int, j: int) -> Vector3:
				var a := TAU * j / (n * 8)
				var shell := sqrt(absf(sin(PI * j / 8.0)))
				var w := PI * (1.12 * k / 8.0 - 0.12)
				var big := 0.62 + 0.3 * shell
				return Vector3(cos(a) * (r + 0.1 - sin(w) * big), y - 0.28 + cos(w) * big * 0.8, sin(a) * (r + 0.1 - sin(w) * big)), tone, Teig.SAHNE, func(_k: int, j: int) -> float: return 0.6 + 0.4 * sqrt(absf(sin(PI * j / 8.0))))
	var line := prof.slice(5)
	m.sheet(6, line.size() - 1, func(i: int, j: int) -> Vector3: # roter Teppich vom Wall herunter
		var a: float = PI / 2 - (i / 3.0 - 1.0) * 3.4 / line[j].x
		return Vector3(cos(a) * (line[j].x - 0.06), line[j].y + 0.07, sin(a) * (line[j].x - 0.06)), Color(0.85, 0.08, 0.2), Teig.GUMMI)
	Teig.show(self, m.mesh(), C)
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID # die Kamera darf durch die Stufen, sonst klebt sie am Rand an Klecks
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	col.shape = form.create_trimesh_shape()
	body.add_child(col)
	body.position = C
	add_child(body)
	_plug = Konfekt.model(self, "baron_stoepsel", C + Vector3.DOWN * 16.6, {"glow": 0.5})
	for i in 16:
		_links.append(Konfekt.model(self, "baron_kette", C + Vector3(0, -14.2 + i * 0.43, 0), {"glow": 0.5, "turn": Vector3(0, PI / 2 * (i % 2), 0)}))
	var lists := {"sahne_tupfen": [], "kirsche": [], "zuckerstange": []}
	for i in 60:
		var a := TAU * (i + 0.5) / 60.0
		if absf(angle_difference(a, PI / 2)) < 0.1:
			continue
		var out := Vector3(cos(a), 0, sin(a))
		lists["zuckerstange" if i % 5 == 0 else "sahne_tupfen"].append(Transform3D(Basis(Vector3.UP, -a).scaled(Vector3.ONE * Teig.fit("zuckerstange" if i % 5 == 0 else "sahne_tupfen", 7.0 if i % 5 == 0 else 3.4)), C + out * 44.6 + Vector3.UP * 3.3))
		lists["kirsche"].append(Transform3D(Basis(Vector3.UP, a * 3.0).scaled(Vector3.ONE * Teig.fit("kirsche", 1.9)), C + out * 62.6 + Vector3.UP * 12.0))
	for kind: String in ["sahne_tupfen", "kirsche", "zuckerstange"]:
		var list: Array[Transform3D] = []
		list.assign(lists[kind])
		Konfekt.scatter(self, kind, list)
	var baked := {"stadt_erdbeere": [], "stadt_keks": [], "stadt_macaron": []} # in die Stufen eingebacken, bündig
	for t in TIERS.size() - 1:
		var r: float = TIERS[t + 1][0]
		var n := int(r * 0.62)
		for i in n:
			var a := TAU * (i + 0.5) / n
			if absf(angle_difference(a, PI / 2)) < 0.11:
				continue
			var out := Vector3(cos(a), 0, sin(a))
			var kind: String = ["stadt_erdbeere", "stadt_keks", "stadt_macaron"][(i + t) % 3]
			var face := Basis(Vector3.UP.cross(-out), Vector3.UP, -out)
			if kind != "stadt_erdbeere":
				face = face * Basis(Vector3.RIGHT, PI / 2)
			baked[kind].append(Transform3D(face.scaled(Vector3.ONE * Teig.fit(kind, 1.9)), C + out * (r + (0.12 if kind != "stadt_macaron" else 0.35)) + Vector3.UP * (float(TIERS[t + 1][1]) - 2.75)))
	for kind: String in baked:
		var list: Array[Transform3D] = []
		list.assign(baked[kind])
		Konfekt.scatter(self, kind, list, {"tints": [Color("#ff8fb0"), Color("#8fd8c8"), Color("#ffd36b"), Color("#b58cff")] if kind == "stadt_macaron" else []})
	_glitter()
	for i in 6: # bunte Lampions über den Rängen
		var a := TAU * i / 6.0 # keiner steht in der Einflugschneise, dort verdeckte er die Kamera
		var at := C + Vector3(cos(a) * 50.0, 17.0, sin(a) * 50.0)
		var tone: Color = [Color(1, 0.55, 0.3), Color(1, 0.35, 0.6), Color(0.4, 0.8, 1.0)][i % 3]
		Teig.part(self, Kit.lathe([Vector2(0, 1.7), Vector2(1.1, 1.5), Vector2(1.8, 0.6), Vector2(1.8, -0.6), Vector2(1.1, -1.5), Vector2(0, -1.7)] as Array[Vector2], 24, Vector2(8, 0.04)), tone, Teig.LICHT, at, {"glow": 1.4, "shadow": false})
		Teig.part(self, Kit.cane(16.0, 0.3, 0.0, tone, Teig.CREAM), Color(0, 0, 0, 0), Teig.ZUCKER, at + Vector3(cos(a) * 2.4, -10.0, sin(a) * 2.4))
		var lamp := OmniLight3D.new()
		lamp.position = at + Vector3(-cos(a) * 6.0, 1.0, -sin(a) * 6.0)
		lamp.light_color = tone.lerp(Color.WHITE, 0.35)
		lamp.light_energy = 5.0
		lamp.omni_range = 34.0
		lamp.omni_attenuation = 0.8
		add_child(lamp)


## Leuchtende Zuckerperlen auf jeder Kante, Wimpel zwischen den Masten und die Schaumspirale.
func _glitter() -> void:
	var pearls := Teig.Masse.new()
	for t in 4:
		var r: float = TIERS[t][0]
		var n := 48 + t * 12
		for i in n:
			var a := TAU * i / n
			pearls.add(Kit.sphere(0.3), Transform3D(Basis.IDENTITY, Vector3(cos(a) * (r + 0.1), float(TIERS[t][1]) + 0.42, sin(a) * (r + 0.1))), [Color(1, 0.75, 0.35), Color(1, 0.45, 0.65), Color(0.45, 0.85, 1.0)][i % 3], Teig.LICHT)
	Teig.show(self, pearls.mesh(), C, {"glow": 1.5, "shadow": false})
	var flags := Teig.Masse.new()
	for m in 6:
		var a := TAU * m / 6.0
		var b := TAU * (m + 1) / 6.0
		if m == 1: # über dem Eingang bleibt die Sicht frei
			continue
		for i in 22:
			var f := (i + 0.5) / 22.0
			var at := Vector3(cos(a), 0, sin(a)).lerp(Vector3(cos(b), 0, sin(b)), f) * 50.0 + Vector3.UP * (18.5 - 4.0 * 4.0 * f * (1.0 - f))
			var turn := Basis(Vector3.UP, -(a + b) / 2.0 + PI / 2)
			flags.sheet(1, 3, func(u: int, v: int) -> Vector3:
				var w := 1.0 - v / 3.0
				return at + turn * Vector3((u - 0.5) * 1.7 * w, -2.2 * v / 3.0, 0.25 * sin(v * 1.2 + i)), [Color(1, 0.3, 0.4), Color(1, 0.8, 0.25), Color(0.35, 0.8, 0.95), Color(1, 0.55, 0.75)][i % 4], Teig.GUSS)
	Teig.show(self, flags.mesh(), C)
	_pull = Kit.part(self, Kit.surface(96, 28, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU), 0, sin(u * TAU)) * 35.0 * maxf(v, 0.002)), ShaderMaterial.new(), C)
	(_pull.material_override as ShaderMaterial).shader = preload("res://shaders/becken/sog.gdshader")
	_pull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pull.custom_aabb = AABB(Vector3(-36, -18, -36), Vector3(72, 24, 72))
	_pull.visible = false


func _seats() -> void:
	crowd = Publikum.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 10
	for row in 3:
		var r: float = float(TIERS[row + 1][0]) + 3.6
		var n := 44 + row * 8
		for i in n:
			var a := PI / 2 + 0.2 + (TAU - 0.4) * (i + rng.randf() * 0.5) / n
			if rng.randf() < 0.15:
				continue
			crowd.seats.append(Transform3D(Basis(Vector3.UP, -a - PI / 2).scaled(Vector3.ONE * rng.randf_range(1.9, 2.6)), C + Vector3(cos(a) * r, TIERS[row + 1][1], sin(a) * r)))
	add_child(crowd)


# --- Auftritt ---

func _physics_process(_delta: float) -> void:
	var p := player()
	if over or level.in_scene or p.dead:
		_goal(p)
		return
	if not met:
		var off := p.global_position - C
		if Vector2(off.x, off.z).length() < 50.0 and off.y < 9.0 and (p.grounded or p.form is DiveForm and (p.form as DiveForm).swimming):
			met = true
			_meet()


func _meet() -> void:
	var p := player()
	Music.stop()
	level.settle(false)
	var baron := fight.baron
	baron.visible = true
	fight._put(C + Vector3.DOWN * 12.0)
	baron.global_position = fight._pos
	baron.spikes(0.0)
	baron.mood("hochmut")
	baron.look_to(C + Vector3(0, 4, 30))
	baron.rotation.y = PI # Gesicht zur Kamera
	Sfx.play("wal_1", 0.6, 2.0)
	var act := create_tween()
	act.tween_method(func(k: float) -> void:
		baron.global_position = C + Vector3(0, -9.0 + k * 11.0, 0), 0.0, 1.0, 1.3).set_delay(1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	act.parallel().tween_callback(func() -> void:
		Sfx.play("splash", 0.6, 4.0)
		Kit.burst(self, C + Vector3.UP, Color(0.9, 1, 0.95), 120, 17.0, 0.3)
		Juice.add_shake(0.5)
		level.sea_low.swell(C, 1.6)).set_delay(1.25)
	act.tween_callback(func() -> void:
		baron.hat_pop()
		Music.play("becken_boss")
		level.hud.announce("Baron Blubber", 2.4))
	act.tween_interval(0.5)
	act.tween_callback(func() -> void:
		baron.mood("lachen")
		Sfx.play("baron_lach", 1.0, 5.0))
	act.tween_interval(1.0)
	act.tween_callback(func() -> void:
		baron.spikes(1.0)
		baron.puff(0.4))
	await level.play_scene(5.4, func(t: float) -> Transform3D:
		var k := smoothstep(0.8, 3.6, t)
		var eye := (C + Vector3(5, 6.0, 26)).lerp(C + Vector3(-4, 3.6, 11.5), k)
		return Transform3D(Basis.IDENTITY, eye).looking_at(C + Vector3.UP * lerpf(0.5, 3.4, k), Vector3.UP), {"fov": 52.0})
	act.kill()
	if Music.song != "becken_boss":
		Music.play("becken_boss")
	level.camera.yaw = atan2(p.global_position.x - C.x, p.global_position.z - C.z)
	level.camera.snap()
	fight.start()


## Im Kampf dreht sich die Kamera sanft zum Baron, solange niemand sie anfasst.
func guide_yaw() -> float:
	if met and not over:
		var d := fight._pos - player().global_position
		return atan2(-d.x, -d.z) if Vector2(d.x, d.z).length() > 3.0 else INF
	return super()


func restart() -> void:
	if met and not over:
		fight.again()


# --- Abgang: Dem Baron geht die Luft aus, er reißt den Stöpsel mit ---

func _finale() -> void:
	over = true
	var p := player()
	var baron := fight.baron
	level.settle(false)
	Music.duck(6.0)
	level.hud.boss_bar("", 0, 1)
	_pull.visible = true
	Music.jingle("becken_sieg")
	crowd.cheer(3.0)
	baron.mood("schreck")
	baron.puff(-1.0, 1.1)
	baron.mouth(0.4)
	Sfx.play("luft_raus", 1.0, 4.0)
	var puffs := Kit.particles(Color(0.95, 1, 1), 60, 8.0, 0.3)
	puffs.emitting = true
	add_child(puffs)
	var from := baron.global_position
	var sound := [false, false, false]
	var middle := p.global_position
	var drag := Treiben.new()
	add_child(drag)
	drag.begin(p)
	p.frozen = true
	await level.play_scene(8.4, func(t: float) -> Transform3D:
		var at := from
		if t < 3.2: # zischt kreuz und quer durch den Kessel
			var way := C + Vector3(sin(t * 5.1) * 17.0, 9.0 + 5.0 * sin(t * 3.7), cos(t * 4.3) * 14.0)
			at = from.lerp(way, smoothstep(0.0, 0.6, t))
			baron.roll(Quaternion(Vector3(0.3, 1, 0.2).normalized(), 0.2))
		elif t < 3.7:
			at = (C + Vector3(-10, 13, 5)).lerp(C + Vector3.DOWN * 9.0, (t - 3.2) / 0.5)
		elif t < 4.7:
			at = C + Vector3.DOWN * 12.0
			if not sound[0]:
				sound[0] = true
				Sfx.play("splash", 0.7, 3.0)
				Kit.burst(self, C + Vector3.UP, Color(0.9, 1, 0.95), 90, 14.0, 0.3)
		else: # mitsamt Stöpsel und Kette zu den Sternen
			var u := t - 4.7
			at = C + Vector3(0, -12.0 + 26.0 * u * u + 8.0 * u, -10.0 * u * u)
			if not sound[1]:
				sound[1] = true
				Sfx.play("boom", 0.8, 2.0)
				Sfx.play("baron_ohje", 1.2, 4.0)
				Sfx.play("strudel", 1.0, 2.0)
				Juice.add_shake(0.8)
			for i in _links.size():
				_links[i].global_position = at + Vector3(0.4 * sin(t * 9.0 + i), -2.4 - i * 0.43, 0)
			_plug.global_position = at + Vector3(0.5 * sin(t * 7.0), -9.9, 0)
			_plug.rotation.z = 0.5 * sin(t * 6.0)
			if u > 2.2 and not sound[2]:
				sound[2] = true
				Sfx.play("coin", 0.5, 0.0)
				Kit.burst(self, at, Color(1, 1, 0.9), 40, 16.0, 0.6)
		baron.global_position = at
		puffs.global_position = at
		var sink := smoothstep(4.8, 8.2, t)
		level.sea_low.bumps = [Vector4(C.x, C.z, 35.0, -15.0 * sink)] as Array[Vector4]
		(_pull.material_override as ShaderMaterial).set_shader_parameter("tiefe", 15.0 * sink)
		level.sea_low.bump_speed = [Vector3.ZERO] as Array[Vector3]
		var off := middle - C
		var turn := sink * sink * TAU * 1.4
		var r := lerpf(minf(Vector2(off.x, off.z).length(), 34.0), 4.0, sink)
		var a := atan2(off.z, off.x) + turn
		var spot := C + Vector3(cos(a) * r, 0, sin(a) * r)
		if sink > 0.0:
			p.global_position = Vector3(spot.x, level.sea_low.level(spot) - 0.6, spot.z)
			p.visual.rotation.y = -a
		var eye := C + Vector3(0, lerpf(12.0, 21.0, sink), lerpf(35.0, 25.0, sink))
		return Transform3D(Basis.IDENTITY, eye).looking_at(C + Vector3.UP * lerpf(5.0, -8.0, sink) if t < 4.7 or t > 6.6 else at.lerp(C + Vector3.UP * 5.0, 0.55), Vector3.UP), {"fov": 66.0, "skip": false})
	p.frozen = true
	await Game.veil(false, 0.35)
	puffs.queue_free()
	drag.finish(p)
	drag.queue_free()
	baron.visible = false
	fight.visible = false
	fight.process_mode = Node.PROCESS_MODE_DISABLED
	level.sea_low.bumps.clear()
	_pull.visible = false
	ride_down()
	await Game.veil(true, 0.4)


## Hält Klecks, während die Szene ihn im Kreis treibt.
class Treiben extends Fahrt:
	func drive(p: Player, _delta: float) -> bool:
		p.velocity = Vector3.ZERO
		p.grounded = false
		return true


## Den Strudel hinunter (auch für Testläufe).
func ride_down() -> void:
	over = true
	var p := player()
	level.settle(false)
	strudel.visible = true
	Music.play("becken_strudel")
	strudel.start(p)
	p.frozen = false
	level.camera.snap()


func _out() -> void:
	var p := player()
	p.frozen = true
	await Game.veil(false, 0.25)
	strudel.fluss.finish(p)
	strudel.visible = false
	arrive()
	await Game.veil(true, 0.4)


# --- Festinsel ---

func _party() -> void:
	_isle.position = ISLE
	add_child(_isle)
	var prof: Array[Vector2] = [Vector2(0, 0), Vector2(8, 0), Vector2(14.2, -0.05), Vector2(15.2, -0.4), Vector2(15.8, -1.3), Vector2(15.4, -2.4), Vector2(17, -4.5), Vector2(15, -9)]
	var form := Kit.lathe(prof, 64)
	var m := Teig.Masse.new()
	m.add(form, Transform3D.IDENTITY, Color(0.62, 0.36, 0.22), Teig.KEKS)
	m.add(Kit.pillow(13.4, 0.5, 0.25), Transform3D(Basis.IDENTITY, Vector3(0, -0.42, 0)), Color(1, 0.72, 0.78), Teig.GUSS)
	for i in 26:
		var a := TAU * i / 26.0
		m.add(Kit.swirl(0.9, 1.3), Transform3D(Basis.IDENTITY, Vector3(cos(a) * 14.4, -0.1, sin(a) * 14.4)), Teig.CREAM, Teig.SAHNE)
	for i in 5: # Lichterkette im Bogen hinten herum, vorn steht die Kamera
		var a := 3.6 + i * 0.76
		m.add(Kit.cane(7.5, 0.25, 0.0, Color(1, 0.3, 0.4), Teig.CREAM), Transform3D(Basis.IDENTITY, Vector3(cos(a) * 13.0, 0, sin(a) * 13.0)), Color(0, 0, 0, 0), Teig.ZUCKER)
	Teig.show(_isle, m.mesh())
	var bulbs := Teig.Masse.new()
	for i in 4:
		var a := 3.6 + i * 0.76
		var b := a + 0.76
		for k in 9:
			var f := (k + 0.5) / 9.0
			var at := Vector3(cos(a), 0, sin(a)).lerp(Vector3(cos(b), 0, sin(b)), f) * 13.0 + Vector3.UP * (7.4 - 1.6 * 4.0 * f * (1.0 - f))
			bulbs.add(Kit.sphere(0.24), Transform3D(Basis.IDENTITY, at), [Color(1, 0.8, 0.4), Color(1, 0.45, 0.6), Color(0.5, 0.9, 1.0)][k % 3], Teig.LICHT)
	Teig.show(_isle, bulbs.mesh(), Vector3.ZERO, {"glow": 1.6, "shadow": false})
	Konfekt.model(_isle, "muffin", Vector3(-1, 0, -9.5), {"scale": Teig.fit("muffin", 7.0)})
	Konfekt.model(_isle, "toertchen", Vector3(7.5, 0, -7.5), {"scale": Teig.fit("toertchen", 4.5)})
	Konfekt.model(_isle, "donut", Vector3(-9.0, 2.2, -5.0), {"scale": Teig.fit("donut", 5.0), "turn": Vector3(PI / 2, 0.7, 0)})
	for i in 2:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(-6 + 12 * i, 6.5, 2)
		lamp.light_color = [Color(1, 0.75, 0.45), Color(1, 0.6, 0.75)][i]
		lamp.light_energy = 5.0
		lamp.omni_range = 22.0
		_isle.add_child(lamp)
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 15.2
	shape.height = 4.0
	col.shape = shape
	col.position.y = -2.0
	body.add_child(col)
	_isle.add_child(body)
	party = Publikum.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 34:
		var a := rng.randf_range(-0.2, PI + 0.2) + PI
		var r := rng.randf_range(7.0, 12.4)
		party.seats.append(Transform3D(Basis(Vector3.UP, PI / 2 - a + PI).scaled(Vector3.ONE * rng.randf_range(1.0, 1.7)), ISLE + Vector3(cos(a) * r, 0, sin(a) * r)))
	add_child(party)
	_trophy = Konfekt.model(_isle, "baron_stoepsel", Vector3(0, 0.9, 0), {"glow": 0.6, "scale": 0.55})
	var pipe := Teig.Masse.new() # Abflussrohr aus einer Riesenwaffel
	pipe.add(Kit.cyl(3.4, 3.4, 26.0), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-13.0, 0, 0)), Teig.WAFER, Teig.WAFFEL)
	pipe.add(Kit.cyl(3.7, 3.7, 3.0), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-1.4, 0, 0)), Teig.COCOA, Teig.SCHOKO)
	pipe.add(Kit.cyl(2.8, 2.8, 0.2), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.15, 0, 0)), Color(0.06, 0.03, 0.08), Teig.SCHOKO)
	for i in 2:
		pipe.add(Kit.cane(26.0, 0.9, 0.0, Color(1, 0.3, 0.4), Teig.CREAM), Transform3D(Basis.IDENTITY, Vector3(-6.0 - i * 13.0, -28.0, 0)), Color(0, 0, 0, 0), Teig.ZUCKER)
	Teig.show(self, pipe.mesh(), PIPE)
	var n := 18
	Meer.flow_band(self, Kit.surface(12, n, func(u: float, v: float) -> Vector3:
		var t := v * 1.5
		return PIPE + Vector3(0.2 + 7.0 * t, -1.6 - 5.0 * t * t, (u - 0.5) * 4.6)), 14.0)
	friend = Wal.new(1.0)
	add_child(friend)
	var loop := Curve3D.new()
	for i in 13:
		var a := TAU * i / 12.0
		loop.add_point(ISLE + Vector3(cos(a) * 34.0, -1.2, sin(a) * 30.0), Vector3(sin(a) * 9.0, 0, -cos(a) * 8.0), Vector3(-sin(a) * 9.0, 0, cos(a) * 8.0))
	friend.swim(loop, 6.0, {"loop": true})
	friend.mood("froh")
	_invite()


## Alle, die Klecks unterwegs getroffen hat, feiern mit. Der Baron schmollt daneben, bis es auch für ihn Kuchen gibt.
func _invite() -> void:
	_guests.process_mode = Node.PROCESS_MODE_DISABLED
	_isle.add_child(_guests)
	# alle auf der hinteren Hälfte: Die Kamera schaut am Ende von vorn auf Klecks
	var list := [["tier_ente", Vector3(5.2, 0, -2.4), 1.5, 0.45], ["tier_ente", Vector3(6.9, 0, -1.5), 0.8, 0.6], ["tier_ente", Vector3(7.4, 0, -2.9), 0.7, 0.4],
		["tier_krabbe", Vector3(-5.6, 0.32, -2.6), 1.25, -0.5], ["tier_kugelfisch", Vector3(-8.6, 1.1, -0.9), 1.7, -0.9], ["tier_kugelfisch", Vector3(-2.7, 0.8, -5.4), 1.1, -0.2],
		["tier_qualle", Vector3(3.4, 4.6, -5.4), 1.25, 0.2], ["tier_qualle", Vector3(-4.4, 5.4, -4.6), 0.95, -0.3]]
	for i in list.size():
		var g: Array = list[i]
		var node := Node3D.new()
		node.position = g[1]
		node.rotation.y = (g[3] as float) + (0.0 if g[0] == "tier_qualle" else PI) # Quallen schauen nach +Z
		node.set_meta("home", g[1])
		_guests.add_child(node)
		var opt := {"scale": g[2], "glow": 0.12}
		if g[0] == "tier_kugelfisch":
			opt.tint = [Color(1, 0.5, 0.45), Color(0.55, 0.75, 1.0)][i % 2]
		Konfekt.model(node, g[0], Vector3.ZERO, opt)
		if g[0] == "tier_krabbe":
			for x: float in [-1.0, 1.0]:
				var claw := Konfekt.model(node, "tier_krabbe_schere", Vector3(x * 1.02, 0.42, -0.42) * 1.25, {"scale": Vector3(x, 1, 1) * 1.25, "glow": 0.16})
				claw.set_meta("claw", x)
				for k in 3:
					Konfekt.model(node, "tier_krabbe_bein", Vector3(x * 0.84, 0.26, -0.18 + k * 0.32) * 1.25, {"scale": Vector3(x, 1, 1) * 1.25, "glow": 0.16})
	_sulker = Baron.new()
	_sulker.position = Vector3(9.8, 1.25, 1.4)
	_sulker.scale = Vector3.ONE * 0.4
	_sulker.rotation.y = PI / 2 + 0.6 # zur Mitte der Insel
	_guests.add_child(_sulker)
	_sulker.puff(-0.5)
	_sulker.mood("traurig")
	Konfekt.model(_isle, "toertchen", Vector3(8.2, 0, 2.9), {"scale": Teig.fit("toertchen", 1.3)})


func _process(_delta: float) -> void:
	if not over or _guests.process_mode == Node.PROCESS_MODE_DISABLED:
		return
	for i in _guests.get_child_count():
		var g := _guests.get_child(i) as Node3D
		if not g.has_meta("home"):
			continue
		var beat := absf(sin(Waves.time * 4.2 + i * 0.5))
		var floats: bool = (g.get_meta("home") as Vector3).y > 4.0
		g.position = (g.get_meta("home") as Vector3) + Vector3.UP * (0.5 * sin(Waves.time * 1.6 + i) if floats else 0.55 * beat)
		g.rotation.z = 0.16 * sin(Waves.time * 4.2 + i * 0.5)
		var flat := 0.12 * (1.0 - beat)
		g.scale = Vector3(1.0 + flat, 1.0 - flat, 1.0 + flat)
		for c in g.get_children():
			if c.has_meta("claw"):
				(c as Node3D).rotation.x = 0.7 + 0.5 * sin(Waves.time * 8.4 + (0.0 if float(c.get_meta("claw")) > 0.0 else PI))
	_sulker.look_to(player().global_position)



func arrive() -> void:
	var p := player()
	over = true
	_guests.process_mode = Node.PROCESS_MODE_INHERIT
	song = ""
	p.place(PIPE + Vector3(1.5, -1.0, 0))
	p.frozen = false
	level.camera.yaw = -PI / 2
	level.camera.snap()
	Wurf.fling(p, Vector3(18.0, 9.0, -1.5))
	Sfx.play("splash", 1.0, 0.0)
	Sfx.play("wal_2", 1.1, 0.0)
	party.cheer(2.0)


func _goal(p: Player) -> void:
	if not over or level.ending or p.global_position.distance_to(ISLE) > 5.0 or not p.grounded:
		return
	Music.jingle("becken_ziel")
	party.cheer(4.0)
	friend.sing(3)
	get_tree().create_timer(1.6).timeout.connect(func() -> void: # sogar der Baron lacht
		_sulker.mood("lachen")
		_sulker.hat_pop()
		Sfx.at("baron_lach", _sulker.global_position, 1.5, -4.0))
	for i in 10:
		get_tree().create_timer(0.2 + i * 0.35).timeout.connect(func() -> void:
			Kit.confetti(self, ISLE + Vector3(randf_range(-12, 12), randf_range(7, 14), randf_range(-12, 4)), 70)
			Sfx.play("pop", randf_range(0.7, 1.3), -4.0))
	level.complete()
