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
var _firm := 0.0 ## s auf festem Pudding, ohne weiterzukommen
var _drop := 2.0 ## bis zur nächsten Riesenorange
var _pools: Array = [] ## Ort, Radius, Klecks steht darin


func build() -> void:
	song = "becken"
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
	h -= 3.5 * smoothstep(-225.0, -221.0, z) # beginnt unter dem Sand der Lagune, sonst stünde dort eine Kante
	return h


func _basin() -> void:
	ground = Grund.new(Rect2(-32, -398, 64, 178), _floor, Color(1.0, 0.86, 0.66), Color(0.95, 0.6, 0.62))
	add_child(ground)
	Riff.soak(ground)
	for side: float in [-1.0, 1.0]:
		wall(Vector3(side * 31.0, 88, -308), Vector3(4, 48, 182))
		_cliff(side)
	_garden()


## Steilufer: große Kandiskristalle, davor ein Sims aus Zuckerguss, der ins Becken tropft.
func _cliff(side: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + int(side)
	var m := Teig.Masse.new()
	for row in 3:
		var z := -219.0
		while z > -399.0:
			var r := rng.randf_range(1.5, 2.7) + row * 0.5
			z -= r * 0.8
			var high: float = [5.0, 11.0, 17.0][row] + rng.randf_range(-2.5, 4.0) + 7.0 * smoothstep(-330.0, -380.0, z)
			var share := (z + 219.0) / -180.0 * 4.0 + rng.randf_range(-0.6, 0.6) # die Farben wandern mit den Terrassen
			var tones: Array[Color] = [AMBER, PINK, MILK, AMBER, PINK][clampi(int(share + 0.5), 0, 4)]
			var at := Vector3(side * (29.6 + row * 2.7 + rng.randf_range(0.0, 0.8)), 70.0, z)
			var lean := Basis(Vector3.BACK, -side * (0.05 + 0.09 * row + rng.randf_range(0.0, 0.07))) * Basis(Vector3.RIGHT, rng.randf_range(-0.09, 0.09))
			m.add(Teig.kristall(r, TOP - 70.0 + high, tones[rng.randi() % 3].lerp(Color.WHITE, 0.12 * row), rng.randi(), 1.3), Transform3D(lean, at), Color(0, 0, 0, 0), Teig.KANDIS, 0.8)
			z -= r * 0.75
	Teig.show(fern, m.mesh())
	var ledge := Teig.Masse.new()
	var prof := [[4.6, 1.5], [2.0, 1.45], [0.9, 1.25], [0.35, 0.85], [0.3, 0.2], [0.42, -0.5]]
	ledge.sheet(prof.size() - 1, 420, func(i: int, j: int) -> Vector3:
		var z := -218.0 - 181.0 * j / 420.0
		var x := 27.9 + 0.9 * sin(z * 0.21 + side) + 0.5 * sin(z * 0.53)
		var y: float = prof[i][1]
		if i >= 3:
			y -= (i - 2) * (0.35 + 0.45 * sin(z * 1.3) * sin(z * 0.41 + 2.0) + 0.5 * pow(maxf(sin(z * 2.1 + side), 0.0), 5.0))
		return Vector3(side * (x + prof[i][0]), TOP + y, z), Teig.CREAM, Teig.GUSS, Callable(), side > 0.0, func(i: int, j: int) -> Color:
			return Teig.CREAM.lerp(PINK[1], 0.55 * smoothstep(0.2, 0.9, 0.5 + 0.5 * sin(j * 0.13 + i * 0.7))))
	Teig.show(fern, ledge.mesh())
	var sweets := {"toertchen": [], "macaron": [], "donut": [], "kirsche": [], "haut_lutscher": [], "sahne_tupfen": [], "kandis_mittel": [], "haut_cupcake": []}
	var names := sweets.keys()
	var z := -221.0
	while z > -396.0:
		z -= rng.randf_range(1.6, 3.4)
		var kind: String = names[rng.randi() % names.size()]
		var size: float = {"haut_lutscher": 0.9, "haut_cupcake": 0.8, "donut": 1.1, "macaron": 1.4, "toertchen": 1.3, "kandis_mittel": 1.6}.get(kind, 1.2) * rng.randf_range(0.85, 1.2)
		var x := side * (30.2 + 0.9 * sin(z * 0.21 + side) + rng.randf_range(0.0, 0.8))
		var turn := Basis(Vector3.UP, side * -PI / 2 + rng.randf_range(-0.6, 0.6)) * Basis.from_scale(Vector3.ONE * size)
		if kind == "donut":
			turn = turn * Basis(Vector3.RIGHT, 1.1)
		sweets[kind].append(Transform3D(turn, Vector3(x, TOP + 1.42, z)))
	var tints := {"macaron": [Color("#35c7a6"), Color("#ff8fb0"), Color("#b58cff"), Color("#ffd36b")], "donut": [Color("#f0386b"), Color("#35c7a6"), Color("#8a4a22")], "haut_lutscher": [Color("#f0386b"), Color("#ff9a4d"), Color("#5cc8ff")], "kandis_mittel": [Color("#ffb04a"), Color("#ff7fb0"), Color("#8fd8ff")], "haut_cupcake": [Color("#7a5cff"), Color("#35c7a6")]}
	for kind: String in sweets:
		var list: Array[Transform3D] = []
		list.assign(sweets[kind])
		Konfekt.scatter(fern, kind, list, {"shadow": true, "far": 170.0, "tints": tints.get(kind, [])})


## Korallengarten am Grund.
func _garden() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var coral: Array = [Color("#ff7f9c"), Color("#ffa25e"), Color("#b58cff"), Color("#ffd36b"), Color("#5fd6d0")]
	for kind: Array in [["koralle_faecher", 64, 1.5, 0.12], ["koralle_ast", 54, 1.4, 0.0], ["koralle_roehre", 40, 1.3, 0.0], ["saitentang", 70, 1.6, 0.35], ["kandis_mittel", 36, 1.5, 0.0], ["kandis_klein", 90, 1.6, 0.0], ["sahne_tupfen", 40, 0.8, 0.0], ["lagune_licht", 26, 0.8, 0.0]]:
		var list: Array[Transform3D] = []
		while list.size() < int(kind[1]):
			var at := Vector3(rng.randf_range(-28.0, 28.0), 0, rng.randf_range(-396.0, -226.0))
			if rng.randf() > 0.35 + absf(at.x) / 28.0 or WALLS.values().any(func(w: Array) -> bool: return absf(at.z - w[0]) < w[1] / 2.0 + 1.6):
				continue
			at.y = _floor(at.x, at.z) - 0.06
			list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * kind[2] * rng.randf_range(0.7, 1.35)), at))
		var opt := {"far": 70.0, "tints": coral}
		if kind[3] > 0.0:
			opt["sway"] = kind[3]
		if kind[0] == "saitentang":
			opt["tints"] = [Color("#2fae7a"), Color("#1f9c98"), Color("#7cc850")]
		elif kind[0] == "lagune_licht":
			opt = {"glow": 2.4, "far": 90.0}
		Konfekt.scatter(self, kind[0], list, opt)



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


## Sinterbecken auf einer Terrasse; mit edge läuft es über und fällt nach vorn ins Meer.
func _bowl(at: Vector3, r: float, tone: Color, edge := 0.0) -> void:
	Kaskade.pool(self, at, r, tone)
	_pools.append([at, r, false])
	if edge != 0.0:
		Kaskade.fall(self, Vector3(at.x, at.y + 0.1, at.z + r * 0.95), edge, TOP, r * 0.8)


## Wer durch ein Becken läuft, spritzt.
func _splash(p: Player) -> void:
	for pool: Array in _pools:
		var off: Vector3 = p.global_position - pool[0]
		var inside: bool = Vector2(off.x, off.z).length() < pool[1] and absf(off.y) < 0.5
		if inside != pool[2]:
			pool[2] = inside
			if not sea.solid:
				Sfx.at("splash", p.global_position, 1.7, -12.0)
				Kit.burst(self, p.global_position + Vector3.UP * 0.2, Color(0.8, 1, 1), 16, 5.0, 0.13)



# --- 1 Eine Fontäne ---

func _one() -> void:
	solo = _geyser(Vector3(0, 0, -238.4), 1.0, 7.6, 5.0)
	coins(Vector3(0, 83.5, -222), Vector3(0, 87, -233), 4)
	coins(Vector3(0, TOP + 2.5, -238.4), Vector3(0, TOP + 7.6, -239.4), 4)
	var t: Terrasse = walls[1]
	var y := t.position.y
	rast(Vector3(7.0, y, -250), Vector3(3.0, y + 0.4, -249), 0.0, Karte.LIQUID)
	for spot: Array in [[Vector3(-16, y, -246.4), 3.2, AMBER[2], -241.0], [Vector3(17, y, -245.4), 2.8, PINK[1], -241.0], [Vector3(21.5, y, -250.4), 2.0, MILK[1], 0.0], [Vector3(-21.5, y, -250.6), 1.8, AMBER[1], 0.0]]:
		_bowl(spot[0], spot[1], spot[2], spot[3])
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
		var tall := 3.0 - i * 0.22
		var tone := Color.from_hsv(0.03 + i * 0.115, 0.55, 1.0)
		var gem := Teig.Masse.new()
		gem.add(Teig.kristall(0.4, tall, tone, 90 + i, 1.5), Transform3D.IDENTITY, Color(0, 0, 0, 0), Teig.KANDIS, 0.9)
		for k in 3:
			var a := i + k * 2.1
			gem.add(Teig.kristall(0.2, 0.5 + 0.2 * k, tone, 200 + i * 3 + k, 1.4), Transform3D(Basis(Vector3(-sin(a), 0, cos(a)), -0.35), Vector3(cos(a), 0, sin(a)) * 0.34), Color(0, 0, 0, 0), Teig.KANDIS, 0.9)
		Teig.show(c.skin, gem.mesh(), Vector3.ZERO, {"glow": 0.55})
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
		_bowl(at, 1.9, AMBER[1], -349.0)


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
	var pole := Kit.candy(self, Zuckerstange.mesh(32.0, 0.5, 2.0, Color(1, 0.4, 0.55)), Color.WHITE, Vector3(11.4, TOP - 18.4, -377.6), {"rough": 0.1})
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
	_splash(p)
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


## Käme man jetzt mit Festmachen über die nächste Mauer?
func _ripe(p: Player) -> bool:
	if sea.solid:
		return false
	var wall_: Array = WALLS[_next]
	var at := p.global_position
	match _next:
		1:
			return at.y > TOP + solo.tall - 1.2 and solo.tall > wall_[2] - 1.9 and Vector2(at.x - solo.global_position.x, at.z - solo.global_position.z).length() < 3.0
		2:
			return _fits(steps, wall_[2])
		3:
			return train.fish.filter(func(f: Node3D) -> bool: return f.visible).size() > 14
		4:
			var edge := Vector3(at.x, 0, wall_[0] + wall_[1] / 2.0 + 0.8)
			return sea.level(edge) > TOP + wall_[2] - 2.6
		5:
			return _fits(organ.pipes, wall_[2])
	return false


## Steht die Treppe, klingt und blinkt sie golden. Wer lange festhängt, für den bleibt sie länger stehen.
func _help(p: Player, delta: float) -> void:
	while _next <= 5 and p.global_position.z < WALLS[_next][0] - WALLS[_next][1] / 2.0:
		_next += 1
		_stuck = 0.0
		_firm = 0.0
		_stairs = false
	_stuck += delta
	if not sea.solid:
		_firm = 0.0
	elif p.global_position.y < TOP + 4.0: # ein hoher Sprung hält die Uhr nur an
		_firm += delta
	if _next <= 5 and (_firm > 9.0 or _stuck > (6.0 if _next == 1 else 18.0) and _ripe(p)):
		level.show_key("stomp", "hold")
	if _next == 1 and not sea.solid and _stuck > 15.0: # die erste Fontäne ruft
		var full := solo.tall > 6.9
		if full and not _stairs:
			Kit.ring(self, solo.global_position + Vector3.UP * (solo.tall + 0.1), Color(1, 0.85, 0.3), 4.0, 0.8)
			Sfx.note("perle", Music.tone(4), -9.0)
		_stairs = full
		if _ripe(p):
			solo.clock -= delta * 0.7
	if sea.solid or not (_next == 2 or _next == 5):
		return
	var list: Array = steps if _next == 2 else organ.pipes
	var now := _fits(list, WALLS[_next][2])
	if now and not _stairs:
		for i in list.size():
			var g: TipThings.Geyser = list[i]
			Kit.ring(self, g.global_position + Vector3.UP * (g.tall + 0.1), Color(1, 0.85, 0.3), 3.0, 0.7)
			if _next == 2:
				Sfx.note("perle", Music.tone(i * 2), -9.0)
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
