extends Abschnitt
## Einbruch: Der Ofen gibt Klecks die Taucherglocke, die Haut reißt, er sinkt in die Lagune. Der Wal
## macht das Kippen vor, dann zwei Schlösser: Gegenstrom (fest) und Waffelwand (flüssig).

const OVEN := Vector3(0, 91, -107)
const BREAK := Vector3(0, 90, -122) ## hier reißt die Haut
const BREAK_R := 8.5
const STREAM := Vector3(0, 78, -163)
const GATE_Z := -196.0 ## Waffelwand

enum { BAKE, FLY, SCENE, SWIM }

var wal: Wal
var schwarm: Schwarm
var _stage := BAKE
var _learned := false ## hat selbst gekippt
var _by_whale := false
var _lesson := 0.0 ## Uhr der Vorführung, 0 = läuft nicht
var _patience := 0.0
var _stream: DiveThings.Current
var _spot := -1 ## Platz in thin


func build() -> void:
	song = "becken"
	lay_path([Vector3(0, 91, -101), Vector3(0, 91, -113), Vector3(0, 88, -124), Vector3(0, 82, -134), Vector3(-4, 80, -146), Vector3(0, 86, -155), Vector3(0, 90, -164), Vector3(0, 90, -177), Vector3(0, 82, -186), Vector3(0, 76, -196), Vector3(0, 79, -206), Vector3(0, 84, -218)])
	_isle()
	_lagoon()
	_lock_one()
	_lock_two()
	_cave()
	_toys()
	schwarm = Schwarm.new(path, level.sea_high)
	add_child(schwarm)
	wal = Wal.new(1.0)
	wal.position = Vector3(-60, 74, -160)
	add_child(wal)
	wal.flapped.connect(_whale_tips)
	level.tipped.connect(_tipped)


# --- Bauten ---

func _isle() -> void:
	var at := Vector3(0, 90, -105)
	Konfekt.model(fern, "lagune_insel", at).name = "insel"
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
	var col := CollisionShape3D.new()
	var disc := CylinderShape3D.new()
	disc.radius = 7.2
	disc.height = 3.0
	col.shape = disc
	body.add_child(col)
	body.position = at + Vector3(0, -0.5, 0)
	add_child(body)
	var rim: Array[Transform3D] = []
	var cherries: Array[Transform3D] = []
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0
		var on_rim := at + Vector3(cos(a) * 6.55, 1.0, sin(a) * 6.55)
		if i % 2:
			cherries.append(Transform3D(Basis(Vector3.UP, i * 2.0).scaled(Vector3.ONE * 0.95), on_rim))
		else:
			rim.append(Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3.ONE * 0.95), on_rim))
	Konfekt.scatter(fern, "sahne_tupfen", rim, {"shadow": true})
	Konfekt.scatter(fern, "kirsche", cherries, {"shadow": true})
	Konfekt.model(fern, "lagune_keks", at + Vector3(0, 0, 7.9)).name = "stufe"
	var step := wall(at + Vector3(0, 0.1, 7.9), Vector3(3.6, 0.7, 2.2))
	step.collision_layer = Walkable.LAYER_SOLID
	var oven := Oven.new(DiveForm, Color(0.2, 0.75, 0.8))
	oven.position = OVEN
	add_child(oven)
	coins(OVEN + Vector3(0, 4.4, -1.0), BREAK + Vector3(0, 3.0, 2.0), 6, 1.6)
	rast(Vector3(4.6, 91, -102), Vector3(2.0, 91.4, -101), 0.0, Karte.SOLID)
	level.sea_high.thin.append(Vector4(BREAK.x, BREAK.z, BREAK_R, 0.05))


func _floor(x: float, z: float) -> float:
	var h := 69.0 + 1.6 * sin(x * 0.17 + 1.0) * cos(z * 0.13) + 0.6 * sin(x * 0.5 + z * 0.33)
	h += 12.0 * pow(clampf((absf(x) - 17.0) / 11.0, 0.0, 1.0), 2.0)
	h += 9.0 * smoothstep(-205.0, -222.0, z) - 3.5 * smoothstep(-222.5, -226.0, z)
	return h


func _lagoon() -> void:
	var ground := Grund.new(Rect2(-32, -226, 64, 124), _floor)
	add_child(ground)
	for part in ground.get_children(): # zu sehen ist das gebackene Gelände, der Grund trägt nur
		if part is MeshInstance3D:
			(part as MeshInstance3D).visible = false
	Riff.soak(Konfekt.land(self, "lagune", {"solid": false, "shadow": false}))
	_garden()
	for side: float in [-1.0, 1.0]:
		wall(Vector3(side * 30.0, 84, -166), Vector3(4, 40, 116))
		# Riesencupcakes verdecken die Naht zum Ufer von Abschnitt 1
		Konfekt.model(fern, "haut_cupcake", Vector3(side * 28.6, 89.5, -122.0), {"scale": 2.1, "turn": side, "tint": Color("#7a5cff") if side < 0.0 else Color("#35c7a6")})
		Konfekt.model(fern, "macaron", Vector3(side * 28.2, 89.9, -118.6), {"scale": 1.6, "turn": Vector3(0.5, side, 0.2), "tint": Color("#ffd36b")})
		wall(Vector3(side * 28.6, 92.0, -122.0), Vector3(3.6, 7.0, 3.6))
	wall(Vector3(0, 78, -100.5), Vector3(64, 23, 3), 0.0, Walkable.LAYER_SOLID)


## Bepflanzung: Korallen und Tang in den Beeten, Kandis an den Riffwänden, eine Perlenkette am Weg zum Tor.
func _garden() -> void:
	var coral: Array = [Color("#ff6f86"), Color("#ffb03a"), Color("#b58cff"), Color("#ff8f5a")]
	var weed: Array = [Color("#35c7a6"), Color("#7fd94f"), Color("#2fb8d0")]
	Konfekt.scatter(self, "koralle_faecher", Konfekt.spots("lagune", "faecher"), {"tints": coral, "sway": 0.12, "far": 75.0})
	Konfekt.scatter(self, "koralle_ast", Konfekt.spots("lagune", "aeste"), {"tints": coral, "far": 75.0})
	Konfekt.scatter(self, "koralle_roehre", Konfekt.spots("lagune", "roehren"), {"tints": coral, "far": 75.0})
	Konfekt.scatter(self, "saitentang", Konfekt.spots("lagune", "tang"), {"tints": weed, "sway": 0.35, "far": 75.0})
	Konfekt.scatter(self, "koralle_faecher", Konfekt.spots("lagune", "wandfaecher"), {"tints": coral, "sway": 0.12, "far": 80.0})
	Konfekt.scatter(self, "kandis_gross", Konfekt.spots("lagune", "kristalle"), {"tints": [Color("#ffb04a"), Color("#ff7fb0"), Color("#8fd8ff")], "far": 75.0})
	Konfekt.scatter(self, "kandis_klein", Konfekt.spots("lagune", "kiesel"), {"tints": [Color("#ffd98a"), Color("#ff9fc0"), Color("#c9a8ff")], "far": 70.0})
	Konfekt.scatter(self, "lagune_licht", Konfekt.spots("lagune", "perlen"), {"glow": 2.6})
	Konfekt.scatter(self, "sahne_tupfen", Konfekt.spots("lagune", "tupfen"))
	Konfekt.scatter(self, "kirsche", Konfekt.spots("lagune", "kirschen"))
	Konfekt.scatter(self, "donut", Konfekt.spots("lagune", "donuts"), {"tints": [Color("#f0386b"), Color("#35c7a6")]})
	Konfekt.scatter(self, "macaron", Konfekt.spots("lagune", "macarons"), {"tints": [Color("#ff8fb0"), Color("#b58cff"), Color("#ffd36b")]})
	Konfekt.scatter(self, "streusel", Konfekt.spots("lagune", "streusel"), {"tints": [Color("#f0386b"), Color("#35c7a6"), Color("#ffd36b"), Color("#7a5cff")], "far": 60.0})


## Gegenstrom: im Flüssigen kein Durchkommen.
func _lock_one() -> void:
	_stream = DiveThings.Current.new(Vector3(56, 27, 17), Vector3(0, 0, 80))
	_stream.position = STREAM
	_stream.most = 27.0
	add_child(_stream)
	Konfekt.model(self, "lagune_bogen", Vector3(0, 90, STREAM.z), {"glow": 0.1}) # ein Bogen aus Waffeln steht darüber
	coins(Vector3(0, 90.9, -156), Vector3(0, 90.9, -171), 6)
	var r := rast(Vector3(5.0, 90.2, -178), Vector3(1.0, 90.4, -178), 0.0, Karte.SOLID)
	r.wide = 27.0


## Waffelwand: Staumauer zwischen zwei Tortentürmen. Oben zu hoch, tief unten ein breites Tor. Links und rechts geht sie
## in hohe Schichttorte über, die sich an die Kandisküste von Abschnitt 3 lehnt.
func _lock_two() -> void:
	Riff.soak(Konfekt.land(self, "waffelwand", {"solid": false, "glow": 0.16}))
	Konfekt.scatter(self, "lagune_licht", Konfekt.spots("waffelwand", "lichter"), {"glow": 2.6})
	var coral: Array = [Color("#ff6f86"), Color("#ffb03a"), Color("#b58cff"), Color("#ff8f5a")]
	Konfekt.scatter(self, "koralle_faecher", Konfekt.spots("waffelwand", "faecher"), {"tints": coral, "sway": 0.12, "far": 80.0})
	Konfekt.scatter(self, "koralle_ast", Konfekt.spots("waffelwand", "aeste"), {"tints": coral, "far": 75.0})
	Konfekt.scatter(self, "kandis_mittel", Konfekt.spots("waffelwand", "kristalle"), {"tints": [Color("#ffb04a"), Color("#ff7fb0"), Color("#8fd8ff")], "far": 75.0})
	Konfekt.scatter(self, "kirsche", Konfekt.spots("waffelwand", "kirschen"))
	Konfekt.scatter(self, "sahne_tupfen", Konfekt.spots("waffelwand", "tupfen"))
	for side: float in [-1.0, 1.0]:
		Konfekt.model(self, "lagune_turm", Vector3(side * 33.4, 90, GATE_Z), {"turn": Vector3(0, side * 0.25, 0), "glow": 0.1})
	fern.add_child(Tortenwand.new([Vector3(-104, 96, -186), Vector3(-78, 100, -193), Vector3(-52, 104, -196), Vector3(-34, 106, -196)], {"seed": 3, "sea": Karte.HIGH, "wide": 14.0, "icing": Color(1.0, 0.8, 0.86)}))
	fern.add_child(Tortenwand.new([Vector3(34, 106, -196), Vector3(52, 104, -196), Vector3(78, 100, -193), Vector3(104, 96, -186)], {"seed": 8, "sea": Karte.HIGH, "wide": 14.0, "icing": Color(1.0, 0.8, 0.86)}))
	for part: Array in [[Vector3(0, 95.0, GATE_Z), Vector3(60, 26, 3)], [Vector3(-20.0, 75.0, GATE_Z), Vector3(20, 18, 3)], [Vector3(20.0, 75.0, GATE_Z), Vector3(20, 18, 3)]]:
		wall(part[0], part[1])
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 76, GATE_Z - 5)
	lamp.light_color = Color(1, 0.9, 0.6)
	lamp.omni_range = 26.0
	lamp.light_energy = 3.0
	add_child(lamp)
	coins(Vector3(0, 83, -184), Vector3(0, 76, GATE_Z + 3), 5)
	coins(Vector3(0, 75.5, GATE_Z - 3), Vector3(0, 82, -214), 5)
	level.sea_high.thin.append(Vector4(0, GATE_Z + 7.0, 4.5, 0.0))


## Versteck 2: Höhle unter der Ofeninsel, also rückwärts.
func _cave() -> void:
	for part: Array in [[Vector3(-6.5, 79, -106), Vector3(6, 21, 12)], [Vector3(6.5, 79, -106), Vector3(6, 21, 12)], [Vector3(0, 85.2, -106), Vector3(7, 8.5, 12)], [Vector3(0, 71, -106), Vector3(7, 6, 12)]]:
		wall(part[0], part[1])
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 77.5, -104)
	glow.light_color = Color(1, 0.7, 0.9)
	glow.omni_range = 12.0
	glow.light_energy = 2.5
	add_child(glow)
	coins(Vector3(0, 78.0, -120), Vector3(0, 77.4, -110), 5)
	konditor(1, Vector3(0, 76.6, -103.8))


func _toys() -> void:
	for spot: Vector3 in [Vector3(-13, 0, -132), Vector3(12, 0, -140), Vector3(-9, 0, -148), Vector3(15, 0, -183), Vector3(-15, 0, -186)]:
		var shell := Shell.new()
		shell.position = Vector3(spot.x, _floor(spot.x, spot.z), spot.z)
		shell.rotation.y = spot.x * 0.1
		add_child(shell)
		level.total += 4
		shell.opened.connect(func() -> void: _coins_from(shell.position + Vector3.UP * 1.4))
	for spot: Vector3 in [Vector3(-7, 76, -138), Vector3(8, 75, -131), Vector3(17, 77, -150)]:
		var b := DiveThings.Bubble.new()
		b.position = spot
		add_child(b)
	var notes := [0, 3, 5, 7, 10, 12, 15, 17]
	for i in 8: # Saitentang: eine Harfe
		var x := -21.0 + i * 1.5
		var z := -139.0 - i * 0.9
		var w := Spielerei.Wackel.new()
		w.position = Vector3(x, _floor(x, z), z)
		w.reach = 0.9
		w.tall = 9.0
		w.sound = "thread"
		w.pitch = pow(2.0, notes[i] / 12.0) * 0.6
		w.volume = -4.0
		w.stiff = 40.0
		add_child(w)
		Konfekt.model(w.skin, "lagune_saite", Vector3.ZERO, {"tint": Color.from_hsv(0.28 + i * 0.035, 0.7, 0.95), "glow": 0.3, "turn": i * 1.1})
	for i in 12:
		var a := i * 2.4
		var at := Vector3(cos(a) * (6.0 + i * 1.1), 0, -134.0 - i * 6.0)
		_anemone(Vector3(at.x, _floor(at.x, at.z), at.z), i)


## Anemone: zieht sich zurück, wenn man ihr nahe kommt, und kommt neugierig wieder heraus.
func _anemone(at: Vector3, i: int) -> void:
	var a := Anemone.new()
	a.position = at
	a.tone = [Color(1, 0.4, 0.55), Color(1, 0.75, 0.2), Color(0.65, 0.45, 1), Color(0.3, 0.9, 0.75)][i % 4]
	add_child(a)


class Anemone extends Node3D:
	var tone := Color.WHITE
	var _arms := Node3D.new()
	var _in := 0.0
	var _shy := false

	func _ready() -> void:
		Konfekt.model(self, "lagune_anemone", Vector3.ZERO, {"tint": tone})
		add_child(_arms)
		_arms.position.y = 0.5
		Konfekt.model(_arms, "lagune_anemone_arme", Vector3.ZERO, {"tint": tone, "glow": 0.25, "turn": position.x})

	func _physics_process(delta: float) -> void:
		var p := Player.current
		if p == null:
			return
		var d := p.global_position.distance_to(global_position)
		if d > 40.0:
			return
		var shy := d < 3.2
		if shy and not _shy:
			Sfx.at("squeak", global_position, 1.7, -14.0)
		_shy = shy
		_in = move_toward(_in, 1.0 if shy else 0.0, delta * (7.0 if shy else 0.7))
		var k := 1.0 - ease(_in, 0.4) * 0.92
		_arms.scale = Vector3(k * (1.0 + 0.05 * sin(Waves.time * 2.0 + position.x)), k, k * (1.0 + 0.05 * cos(Waves.time * 1.7)))


## Klappmuschel mit Perle, öffnet sich bei einer Druckwelle.
class Shell extends DiveThings.Clam:
	func _ready() -> void:
		add_to_group("pulse")
		var tone := {"scale": 2.3, "tint": Color("#ff8fa8") if position.x < 0.0 else Color("#b58cff")}
		Konfekt.model(self, "muschel_unten", Vector3(0, 0.75, -1.1), tone)
		Konfekt.model(self, "perle", Vector3(0, 0.75, -1.1) + Konfekt.point("muschel_unten", "perle").origin * 2.3, {"scale": 2.0, "glow": 0.6})
		_lid = Node3D.new()
		_lid.position = Vector3(0, 0.75, -1.1)
		_lid.rotation.x = -0.12
		add_child(_lid)
		Konfekt.model(_lid, "muschel_oben", Vector3.ZERO, tone)


func _coins_from(at: Vector3) -> void:
	for i in 4:
		var c := Coin.new()
		c.position = at + Vector3(cos(i * PI / 2) * 0.9, 0.3, sin(i * PI / 2) * 0.9)
		add_child(c)


# --- Ablauf ---

func _physics_process(delta: float) -> void:
	var p := player()
	_stream.visible = not level.is_solid()
	if p == null or level.here != nr or p.dead:
		return
	match _stage:
		BAKE:
			if p.form is DiveForm and not p.frozen:
				_stage = FLY
				if p.global_position.distance_to(OVEN) < 6.0 and level.is_solid():
					p.place(OVEN + Vector3.UP * 2.0)
					Wurf.fling(p, Vector3(0, 13.5, -12.0))
		FLY:
			var d := p.global_position - BREAK
			if p.grounded and p.surface == level.sea_high.skin and Vector2(d.x, d.z).length() < BREAK_R - 1.0:
				_break_in()
		SWIM:
			_teach(delta, p)


func _tipped(solid: bool) -> void:
	if not solid and _stage < SCENE: # wer es schon kann, braucht die Szene nicht
		_stage = SWIM
		_clear_spot()
		_wait_for_lesson()
	if _stage == SWIM and not _by_whale and level.here == nr and player().form is DiveForm:
		_learned = true


func _clear_spot() -> void:
	var list := level.sea_high.thin
	for i in range(list.size() - 1, -1, -1):
		if absf(list[i].y - BREAK.z) < 0.1:
			list.remove_at(i)


## Risse, Stille, Einbruch, der Wal zieht vorbei.
func _break_in() -> void:
	_stage = SCENE
	_by_whale = true
	var p := player()
	var thin := level.sea_high.thin
	for i in thin.size():
		if absf(thin[i].y - BREAK.z) < 0.1:
			_spot = i
	var marks := [0.1, 0.5, 0.8, 1.05, 1.25]
	var state := {"broke": false, "sung": false}
	p.velocity = Vector3.ZERO
	var from := p.global_position
	var skipped := await level.play_scene(7.4, func(t: float) -> Transform3D:
		while marks.size() and t > marks[0]:
			Sfx.play("crack", 1.3 - t * 0.35, -3.0)
			Juice.add_shake(0.08 + t * 0.06)
			marks.pop_front()
		if t < 2.3:
			thin[_spot].w = clampf(t / 1.4, 0.05, 0.95)
		elif not state.broke:
			state.broke = true
			_tear(p)
		if state.broke:
			p.velocity = Vector3(0, -7.0 if t < 2.8 else -1.7, 0)
			if t > 4.6 and not state.sung:
				state.sung = true
				wal.sing(1)
				wal.wink()
		if t < 2.3:
			var near := Transform3D(Basis.IDENTITY, from + Vector3(1.6, 1.5, -4.2)).looking_at(from + Vector3(0, 0.9, 0))
			var high := Transform3D(Basis.IDENTITY, from + Vector3(2.2, 7.5, -5.5)).looking_at(from)
			return near.interpolate_with(high, smoothstep(0.2, 1.7, t))
		var eye := BREAK + Vector3(8.5, -12.0 - 1.5 * smoothstep(3.0, 7.0, t), 5.0)
		return Transform3D(Basis.IDENTITY, eye).looking_at(p.global_position + Vector3(-1.5, 1.0, 0) + Vector3(-1, 0, -6) * smoothstep(3.6, 6.4, t)), {"fov": 62.0})
	if not state.broke:
		_tear(p)
	if skipped:
		p.velocity = Vector3(0, -6, 0)
	_stage = SWIM
	_by_whale = false
	level.camera.yaw = 0.0
	level.camera.pitch = -0.1
	level.camera.snap()
	_wait_for_lesson()


func _tear(p: Player) -> void:
	Sfx.play("glass", 0.6, 0.0)
	Sfx.play("boom", 0.8, -6.0)
	Sfx.play("splash", 0.7, -3.0)
	Juice.add_shake(0.7)
	Juice.rumble(1.0, 1.0, 0.5)
	Kit.burst(self, BREAK, Color(1, 0.9, 0.5), 70, 12.0, 0.4)
	_clear_spot()
	Meer.tip_world(false, BREAK)
	p.velocity.y = -7.0
	p._leave_ground()
	var glide := Curve3D.new()
	for at: Vector3 in [Vector3(-38, 76, -92), Vector3(-15, 81, -112), Vector3(-9, 83, -130), Vector3(2, 84, -146), Vector3(13, 85, -156)]:
		glide.add_point(at, Vector3(-4, 0, 6), Vector3(4, 0, -6))
	wal.swim(glide, 11.0)


func _wait_for_lesson() -> void:
	if wal.global_position.x < -55.0: # Szene übersprungen
		wal.global_position = Vector3(14, 85, -152)


# --- Der Wal macht es vor ---

func _teach(delta: float, p: Player) -> void:
	var z := p.global_position.z
	if _lesson > 0.0:
		_lesson += delta
		if _lesson > 4.6 and _lesson - delta <= 4.6:
			wal.flap()
		if _lesson > 6.2:
			_lesson = 0.0
			_patience = 0.0
		return
	if _learned or z < -172.0 or z > -138.0 or level.is_solid():
		return
	if _patience == 0.0 and _taught == 0 or _patience > 15.0: # vormachen, nach 15 s noch einmal
		_taught += 1
		_lesson = 0.001
		wal.look_at_from_position(Vector3(clampf(p.global_position.x + 12.0, -14, 16), 85.8, z - 7.0), Vector3(p.global_position.x, 84, z - 14.0))
		wal.sing(2)
		wal.flap()
		return
	_patience += delta
	var form := p.form as DiveForm
	if form and form.swimming:
		level.show_key("stomp", "release" if form.armed else "hold")


var _taught := 0


func _whale_tips() -> void:
	if _stage != SWIM or _lesson <= 0.0:
		return
	_by_whale = true
	var tail := wal.back(1.0)
	Kit.burst(self, Vector3(tail.x, 90, tail.z), Color(0.8, 1, 1), 60, 12.0, 0.25)
	Sfx.at("splash", tail, 0.6, 0.0)
	Juice.add_shake(0.35)
	Sfx.play("set" if not level.is_solid() else "melt", 0.9, -2.0)
	Meer.tip_world(not level.is_solid(), tail)
	_by_whale = false


func restart() -> void:
	_lesson = 0.0
	_patience = 0.0
	if not level.is_solid() and _stage < SCENE:
		_stage = SWIM
