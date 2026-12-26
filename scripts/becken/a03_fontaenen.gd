extends Abschnitt
## Fontänenriff: Kandisterrassen quer im Becken. Eine Fontäne trägt hinauf, drei werden zur Treppe, der
## Fischzug zur Brücke, die eigene Woge zur Rampe, zuletzt spielt die Orgel. Danach der Blick ins Tal.

const TOP := Karte.HIGH
const HALF := 29.0
const AMBER: Array[Color] = [Color(1.0, 0.62, 0.2), Color(1.0, 0.72, 0.36), Color(0.98, 0.5, 0.24)]
const PINK: Array[Color] = [Color(1.0, 0.5, 0.62), Color(1.0, 0.64, 0.72), Color(0.95, 0.4, 0.6)]
const MILK: Array[Color] = [Color(0.98, 0.86, 0.78), Color(1.0, 0.93, 0.86), Color(0.94, 0.78, 0.8)]
const WALLS := { # Mitte z, Tiefe, Höhe über dem Pegel
	1: [-247.5, 13.0, 6.0], 2: [-287.0, 6.0, 7.4], 3: [-317.5, 4.0, 9.1], 4: [-352.0, 6.0, 5.2], 5: [-387.0, 11.0, 11.7]}

var sea: Meer
var walls := {} ## Nummer -> Terrasse
var solo: TipThings.Geyser
var steps: Array[TipThings.Geyser] = []
var train: TipThings.Train
var organ: Orgel
var crab: Getier.Goldkrabbe
var schwarm: Schwarm
var ground: Grund
var _viewed := false
var _next := 1 ## Nummer der Mauer, die als Nächstes kommt
var _stuck := 0.0 ## Sekunden ohne Fortschritt
var _stairs := false ## die Treppe steht gerade
var _drop := 2.0 ## bis zur nächsten Riesenorange


func build() -> void:
	song = "pudding"
	sea = level.sea_high
	lay_path([Vector3(0, 83, -214), Vector3(0, 84, -228), Vector3(0, 89, -237), Vector3(0, 97, -247), Vector3(0, 88, -260), Vector3(-2, 88, -272), Vector3(0, 98, -287), Vector3(-3, 88, -297), Vector3(-1, 99, -317), Vector3(0, 88, -330), Vector3(0, 90, -345), Vector3(0, 96, -352), Vector3(-4, 88, -361), Vector3(1, 90, -372), Vector3(4, 102, -387), Vector3(0, 90, -402)])
	_basin()
	var tones := {1: AMBER, 2: PINK, 3: MILK, 4: AMBER, 5: PINK}
	for i: int in WALLS:
		var w: Array = WALLS[i]
		var t := Terrasse.new(Vector3(0, TOP + w[2], w[0]), Vector3(HALF * 2.0, 32.0 + w[2] - 6.0, w[1]), tones[i])
		add_child(t)
		walls[i] = t
	_one()
	_three()
	_fish()
	_swell()
	_organ()
	_spout()
	schwarm = Schwarm.new(path, sea)
	add_child(schwarm)


func _floor(x: float, z: float) -> float:
	var h := 77.0 + 1.4 * sin(x * 0.19 + 2.0) * cos(z * 0.15) + 0.5 * sin(x * 0.6 + z * 0.4)
	h += 9.0 * pow(clampf((absf(x) - 18.0) / 10.0, 0.0, 1.0), 2.0)
	return h


func _basin() -> void:
	ground = Grund.new(Rect2(-32, -398, 64, 178), _floor, Color(1.0, 0.86, 0.66), Color(0.95, 0.6, 0.62))
	add_child(ground)
	for side: float in [-1.0, 1.0]:
		wall(Vector3(side * 31.0, 88, -308), Vector3(4, 48, 182))
		for i in 24:
			var z := -221.0 - i * 7.4
			var x := side * (29.5 + 1.4 * sin(i * 2.1))
			var high := 15.0 + 3.5 * sin(i * 1.3) + 9.0 * smoothstep(-330.0, -380.0, z)
			var tone: Color = [AMBER[1], PINK[1], MILK[1]][i % 3]
			var rock := Kit.candy(fern, Kit.pillow(4.7, high + 22.0, 1.4), tone, Vector3(x, TOP - 22.0, z), {"rough": 0.25, "sugar_amount": 0.8, "coat": 1.0})
			rock.rotation.y = i * 0.7
			if i % 3 == 0: # Kandisspitzen
				for k in 3:
					var spike := Kit.candy(fern, Kit.cyl(0.0, 1.0, 4.4), MILK[0], Vector3(x + k * 1.6 - 1.6, TOP + high + 1.4, z + sin(k * 2.0)), {"rough": 0.05, "glow": 0.3})
					spike.rotation = Vector3(0.25 * (k - 1), k, 0.2 * (1 - k))


func _geyser(at: Vector3, low: float, high: float, beat: float, shift := 0.0) -> TipThings.Geyser:
	var g := TipThings.Geyser.new(sea)
	g.position = Vector3(at.x, TOP, at.z)
	g.low = low
	g.high = high
	g.beat = beat
	g.shift = shift
	add_child(g)
	return g


func _jelly(at: Vector3) -> void:
	var q := Getier.Brausequalle.new(sea, ground)
	q.position = at
	add_child(q)


## Schale voll Limonade auf einer Terrasse, wie im Sinterbecken.
func _bowl(at: Vector3, r: float, tone: Color) -> void:
	Kit.candy(self, Kit.pillow(r, 0.7, 0.3), tone, at, {"rough": 0.15, "coat": 1.0})
	Kit.candy(self, Kit.pillow(r * 0.82, 0.1, 0.04), Color(0.45, 0.95, 0.95), at + Vector3.UP * 0.66, {"rough": 0.03, "glow": 0.5})


# --- 1 Eine Fontäne ---

func _one() -> void:
	solo = _geyser(Vector3(0, 0, -238.4), 1.0, 7.6, 5.0)
	coins(Vector3(0, 83.5, -222), Vector3(0, 87, -233), 4)
	coins(Vector3(0, TOP + 2.5, -238.4), Vector3(0, TOP + 7.6, -239.4), 4)
	var t: Terrasse = walls[1]
	var y := t.position.y
	rast(Vector3(7.0, y, -250), Vector3(3.0, y + 0.4, -249), 0.0, Karte.LIQUID)
	for spot: Array in [[Vector3(-15, y, -248), 3.4, AMBER[2]], [Vector3(17, y, -246), 3.0, PINK[1]], [Vector3(20.5, y, -250), 2.0, MILK[1]]]:
		_bowl(spot[0], spot[1], spot[2])
	var notes := [0, 2, 4, 7, 9, 12, 14, 16] # Kristalle: wer daran entlangläuft, spielt eine Melodie
	for i in notes.size():
		var c := Spielerei.Wackel.new()
		c.position = Vector3(-10.5 + i * 1.35, y, -252.2 + 0.5 * sin(i * 0.9))
		c.sound = "glass"
		c.pitch = 0.5 * pow(2.0, notes[i] / 12.0)
		c.volume = -5.0
		c.reach = 0.95
		c.stiff = 420.0
		add_child(c)
		var tall := 2.6 - i * 0.2
		var tone := Color.from_hsv(0.03 + i * 0.115, 0.55, 1.0)
		Kit.candy(c.skin, Kit.cyl(0.26, 0.34, tall), tone, Vector3(0, tall / 2, 0), {"rough": 0.03, "glow": 0.7, "coat": 1.0})
		Kit.candy(c.skin, Kit.cyl(0.0, 0.26, 0.5), tone.lightened(0.3), Vector3(0, tall + 0.25, 0), {"rough": 0.03, "glow": 0.9})
	for x: float in [-6.0, 11.0]:
		var g := Gummidrop.new(t, 2.0)
		g.position = Vector3(x, y, -246)
		add_child(g)


# --- 2 Drei Fontänen im Wechsel ---

func _three() -> void:
	for i in 3:
		steps.append(_geyser([Vector3(-5.5, 0, -271.5), Vector3(-1.5, 0, -275.8), Vector3(3.0, 0, -279.8)][i], 0.6, [2.1, 4.0, 5.8][i], 6.5, -0.5 * i))
	coins(Vector3(-3, TOP + 8.0, -287), Vector3(8, TOP + 8.0, -287), 5)
	_jelly(Vector3(10, 85, -268))
	_jelly(Vector3(-13, 84, -277))
	var jet := _geyser(Vector3(16, 0, -263), 1.2, 3.4, 3.2)
	jet.scale = Vector3(0.8, 1, 0.8)
	add_child(Getier.Ente.new(sea, jet))
	for at: Vector3 in [Vector3(-16, 86, -262), Vector3(-12, 83, -264)]:
		_puffer(at, 3.0)
	_oranges([Vector3(9, 0, -260), Vector3(-8, 0, -262), Vector3(12, 0, -278)])
	var r := rast(Vector3(-9.0, TOP + 7.4, -287), Vector3(-5.0, TOP + 7.8, -287), 0.0, Karte.LIQUID)
	r.wide = HALF


func _puffer(at: Vector3, circle: float) -> void:
	var f := Getier.Kugelfisch.new(sea, circle, [Color(1, 0.75, 0.2), Color(1, 0.5, 0.45), Color(0.6, 0.8, 1.0)][int(absf(at.x + at.z)) % 3])
	f.position = at
	add_child(f)


func _oranges(spots: Array) -> void:
	for at: Vector3 in spots:
		var f := TipThings.Floater.new(sea, Color.from_hsv(randf_range(0.05, 0.11), 0.85, 1.0), 0.9)
		f.position = Vector3(at.x, TOP, at.z)
		add_child(f)


# --- 3 Fischzug ---

func _fish() -> void:
	train = TipThings.Train.new(sea, Vector3(-12, TOP, -300.5), Vector3(9, TOP, -334.5))
	train.pause = 0.7
	add_child(train)
	coins(Vector3(-6, TOP + 9.8, -317.5), Vector3(5, TOP + 9.8, -317.5), 5)
	for at: Vector3 in [Vector3(9, 86, -301), Vector3(14, 84, -306)]:
		_puffer(at, 3.4)
	for at: Vector3 in [Vector3(-2, 84.5, -303), Vector3(4, 81.5, -309), Vector3(-20, 85, -308)]: # Kandis-Igel im tiefen Wasser
		var s := DiveThings.Spikes.new()
		s.position = at
		add_child(s)
	_jelly(Vector3(16, 86, -297))


# --- 4 Die eigene Woge ---

func _swell() -> void:
	coins(Vector3(0, TOP + 0.4, -338), Vector3(0, TOP + 5.6, -349.5), 5, 1.0)
	_oranges([Vector3(-6, 0, -336), Vector3(5, 0, -340), Vector3(-9, 0, -343), Vector3(10, 0, -334)])
	crab = Getier.Goldkrabbe.new(sea, Rect2(-23, -346, 46, 24))
	crab.position = Vector3(12, TOP - 0.5, -332)
	add_child(crab)
	level.total += Getier.Goldkrabbe.WORTH
	rast(Vector3(8, TOP + 5.2, -352), Vector3(4, TOP + 5.6, -352), 0.0, Karte.LIQUID)
	for at: Vector3 in [Vector3(-17, TOP + 5.2, -352), Vector3(18, TOP + 5.2, -352)]:
		_bowl(at, 2.4, AMBER[1])


# --- 5 Die Fontänenorgel ---

func _organ() -> void:
	organ = Orgel.new(sea)
	add_child(organ)
	for at: Vector3 in [Vector3(-9, 0, -362.5), Vector3(-5.5, 0, -366.6), Vector3(-1.4, 0, -370.2), Vector3(3.0, 0, -373.6), Vector3(6.6, 0, -377.6)]:
		organ.add(Vector3(at.x, TOP, at.z))
	_jelly(Vector3(12, 85, -364))
	_jelly(Vector3(-14, 85, -374))
	for at: Vector3 in [Vector3(-18, 86, -362), Vector3(16, 86, -371)]:
		_puffer(at, 2.6)
	coins(Vector3(2, TOP + 12.4, -386), Vector3(12, TOP + 12.4, -386), 5)
	# Versteck 3: das Nest neben der höchsten Pfeife
	var pole := Kit.candy(self, Kit.cane(24.0, 0.5, 0.0, Color(1, 0.4, 0.55), Color(1, 0.97, 0.94)), Color.WHITE, Vector3(11.4, TOP - 10.4, -377.6), {"rough": 0.1})
	pole.name = "mast"
	var nest := Cookie.new(1.7)
	nest.position = Vector3(11.4, TOP + 14.2, -377.6)
	add_child(nest)
	for i in 16:
		var a := TAU * i / 16.0
		var straw := Kit.candy(self, Kit.cane(1.5, 0.1, 0.0, Color(1, 0.8, 0.4), Color(0.9, 0.6, 0.25)), Color.WHITE, nest.position + Vector3(cos(a) * 1.6, -0.3, sin(a) * 1.6), {"rough": 0.4})
		straw.rotation = Vector3(sin(a) * 0.5, a, 1.2)
	konditor(2, nest.position + Vector3(0, 0.1, 0))


# --- Der Ausguss ---

func _spout() -> void:
	var r := rast(Vector3(8.0, TOP + 11.7, -389), Vector3(4.0, TOP + 12.1, -388), 0.0, Karte.LIQUID)
	r.wide = HALF
	coins(Vector3(0, TOP + 11.0, -394.5), Vector3(0, TOP + 1.0, -399), 5, 0.6)


func _physics_process(delta: float) -> void:
	var p := player()
	if p == null or p.dead or level.here != nr or level.in_scene:
		return
	_draw_in(p, delta)
	_help(p, delta)
	_rain(p, delta)
	if not _viewed and p.grounded and p.global_position.z < -384.5 and p.global_position.y > TOP + 11.0:
		_view()


## Oben auf der letzten Terrasse: drei Sekunden Aussicht auf die ganze untere Schüssel.
func _view() -> void:
	_viewed = true
	var p := player()
	var from := p.global_position
	Sfx.play("cheer", 0.8, -14.0)
	await level.play_scene(4.2, func(t: float) -> Transform3D:
		var k := smoothstep(0.0, 3.4, t)
		var eye := from + Vector3(lerpf(4.0, 1.5, k), lerpf(2.6, 5.0, k), lerpf(6.5, 2.0, k))
		return Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(0, lerpf(70.0, 30.0, k), -760)), {"fov": 58.0})


func restart() -> void:
	_viewed = _viewed and player().global_position.z < -380.0


## Jede Fontäne zieht Schwimmer sanft in ihren Strahl.
func _draw_in(p: Player, delta: float) -> void:
	var form := p.form as DiveForm
	if sea.solid or form == null or not form.swimming:
		return
	for g: TipThings.Geyser in [solo] + steps + organ.pipes:
		var d := (g.global_position - p.global_position) * Vector3(1, 0, 1)
		if d.length() < 4.2 and d.length() > 0.3 and p.global_position.y > TOP - 9.0:
			p.velocity += d.normalized() * 13.0 * delta


## Passt die Treppe vom Meer bis auf die Mauer?
func _fits(list: Array, goal: float) -> bool:
	var at := 0.0
	for g: TipThings.Geyser in list:
		if g.tall - at > 2.2 or g.tall < at - 0.5:
			return false
		at = g.tall
	return goal - at < 2.2


## Steht die Treppe, klingt und blinkt sie golden. Wer lange festhängt, für den bleibt sie länger stehen.
func _help(p: Player, delta: float) -> void:
	while _next <= 5 and p.global_position.z < WALLS[_next][0] - WALLS[_next][1] / 2.0:
		_next += 1
		_stuck = 0.0
		_stairs = false
	_stuck += delta
	if sea.solid or not (_next == 2 or _next == 5):
		return
	var list: Array = steps if _next == 2 else organ.pipes
	var now := _fits(list, WALLS[_next][2])
	if now and not _stairs:
		for i in list.size():
			var g: TipThings.Geyser = list[i]
			Kit.ring(self, g.global_position + Vector3.UP * (g.tall + 0.1), Color(1, 0.85, 0.3), 3.0, 0.7)
			if _next == 2:
				Sfx.at("glass", g.global_position, 0.5 * pow(2.0, [0, 4, 7][i] / 12.0), -9.0)
	_stairs = now
	if now and _stuck > 25.0:
		var hold := delta * 0.7
		if _next == 5:
			organ.clock -= hold
		else:
			for g in steps:
				g.clock -= hold


## Riesenorangen plumpsen vor die vierte Mauer und zeigen, wie eine Woge entsteht.
func _rain(p: Player, delta: float) -> void:
	if sea.solid or p.global_position.z > -318.0 or p.global_position.z < -349.0:
		return
	_drop -= delta
	if _drop > 0.0:
		return
	_drop = 5.5
	var at := Vector3([-9.0, 8.0, -2.0][randi() % 3], TOP, -344.0)
	var fruit := Kit.candy(self, Kit.sphere(1.5), Color(1, 0.55, 0.08), at + Vector3.UP * 24.0, {"rough": 0.35})
	Kit.candy(fruit, Kit.sphere(0.35), Color(0.3, 0.7, 0.2), Vector3(0, 1.45, 0), {"rough": 0.4}).scale = Vector3(1.6, 0.4, 0.8)
	fruit.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Sfx.at("whistle", at, 1.3, -10.0)
	var fall := create_tween()
	fall.tween_property(fruit, "position:y", TOP - 0.5, 0.95).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.parallel().tween_property(fruit, "rotation", Vector3(3, 1, 4), 0.95)
	fall.tween_callback(func() -> void:
		if not sea.solid:
			sea.swell(at, Tuning.SWELL_HEIGHT)
		Sfx.at("splash", at, 0.7, -2.0)
		Kit.burst(self, at, Color(0.8, 1, 1), 50, 11.0, 0.2))
	fall.tween_property(fruit, "position:y", TOP - 9.0, 1.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	fall.tween_callback(fruit.queue_free)
