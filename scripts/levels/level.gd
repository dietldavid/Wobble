class_name Level
extends Node3D
## Gemeinsamer Rahmen aller Level: Licht, Klecks, Kamera, Anzeige, Checkpoints, Ziel.
## Unterklassen setzen in _init() id, title, look_name, song und bauen in build() mit den
## Baustein-Funktionen unten. route() beschreibt den Weg für den automatischen Durchlauf.

signal finished

var id := ""
var title := ""
var subtitle := ""
var look_name := "wiese"
var song := "wiese"
var spawn := Vector3(0, 0.6, 6)
var spawn_yaw := 0.0
var home := "hub" ## dorthin geht es nach dem Ziel und aus dem Pausemenü
var room := false ## Spielplatz-Raum: Pausemenü wie im Level, aber ohne Spielstand
var title_later := false ## der Titel kommt in der Auftaktszene, nicht sofort

var player: Player
var camera: FollowCamera
var hud: Hud
var look: WorldLook
var total := 0
var ending := false
var _checkpoints: Array[Pickups.Checkpoint] = []
var _konditoren := 0
var _tone := 0


func _ready() -> void:
	look = make_look()
	add_child(look)
	build()
	player = Player.new()
	player.position = spawn
	var resume: Dictionary = Game.data.resume
	var from := -1
	if resume.get("level", "") == id:
		from = int(resume.get("checkpoint", -1))
	if from >= 0 and from < _checkpoints.size():
		player.position = _checkpoints[from].position + Vector3(0, 0.8, 1.8)
		player.coins = int(resume.get("coins", 0))
		for i in from + 1:
			_checkpoints[i].light(false)
	add_child(player)
	player.visual.face(spawn_yaw + PI)
	camera = FollowCamera.new()
	camera.target = player
	camera.yaw = spawn_yaw
	add_child(camera)
	camera.make_current()
	hud = Hud.new(player)
	hud.total = total
	hud.konditor_count = _konditoren
	hud.found = Game.konditoren(id) if id else []
	add_child(hud)
	add_child(PauseMenu.new(player, id != "" or room, home))
	look.apply_quality()
	player.wave_jumped.connect(func(_h: float) -> void: Music.excite(2.5))
	if song:
		Music.play(song)
	started()
	if title and not title_later:
		hud.show_title(title, subtitle)


## Himmel, Licht und Nebel dieses Levels.
func make_look() -> WorldLook:
	return WorldLook.new(look_name)


## Von Unterklassen gefüllt.
func build() -> void:
	pass


func started() -> void:
	pass


## Wege zu den fünf Mini-Konditoren für den Test: je [Startpunkt, Schritte].
func secrets() -> Array:
	return []


## Schritte für den Testlauf, siehe tests/bot.gd.
func route() -> Array:
	return []


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	# Musikspuren: Bass und Begleitung immer, Melodie beim Laufen, Schlagzeug bei Gefahr oder Tempo
	var danger := false
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_squared_to(player.global_position) < 260.0:
			danger = true
			break
	Music.mood(danger or player.sliding, player.surfing or player.sliding, Vector2(player.velocity.x, player.velocity.z).length() > 1.0)


# --- Ablauf ---

## Hinter der geschlossenen Blende: Kamera einmal an allen Checkpoints vorbei, damit alles
## schon einmal gezeichnet wurde, bevor man es im Spiel sieht.
func prewarm_views() -> void:
	if _checkpoints.is_empty() or DisplayServer.get_name() == "headless":
		return
	var scout := Camera3D.new()
	scout.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(scout)
	scout.make_current()
	for c in _checkpoints:
		for turn: float in [0.0, PI]:
			scout.global_position = c.global_position + Vector3(0, 6, 0)
			scout.rotation = Vector3(-0.35, turn, 0)
			await get_tree().process_frame
	camera.make_current()
	scout.queue_free()


func complete() -> void:
	if ending:
		return
	ending = true
	player.frozen = true
	player.invincible = 0.0
	player.velocity = Vector3.ZERO
	if id:
		Game.finish_level(id, player.coins, total)
	Music.jingle("win")
	Kit.confetti(self, player.global_position + Vector3.UP * 2.5, 120)
	Juice.rumble(0.5, 0.5, 0.5)
	hud.show_result(title, player.coins, total, Game.konditoren(id).size() if id else 0, _konditoren)
	player.visual.face(camera.yaw)
	player.visual.dance(6.0)
	camera.celebrate()
	finished.emit()
	await get_tree().create_timer(4.2).timeout
	leave()


func leave() -> void:
	Game.goto(home)


# --- Bausteine ---

## opt: tone (Index in der Palette), kind, stretch, bumps, grass, sprinkles, clear, bob, depth
func island(pos: Vector3, r: float, opt := {}) -> JellyIsland:
	var tones: Array = look.palette.jelly
	var pick: int = opt.get("tone", _tone)
	_tone = (pick + 1) % tones.size()
	var pair: Array = tones[pick % tones.size()]
	var kind: JellyIsland.Kind = opt.get("kind", JellyIsland.Kind.JELLY)
	if kind == JellyIsland.Kind.CHOCOLATE:
		pair = [Color(0.42, 0.17, 0.06), Color(0.13, 0.035, 0.01)]
	elif kind == JellyIsland.Kind.CARAMEL:
		pair = [Color(1.0, 0.6, 0.08), Color(0.62, 0.2, 0.0)]
	var j := JellyIsland.new(r, pair[0], pair[1])
	j.kind = kind
	j.stretch = opt.get("stretch", Vector2.ONE)
	j.bumps = opt.get("bumps", 0.05)
	j.bob = opt.get("bob", 0.0)
	j.depth = opt.get("depth", clampf(r * 0.55, 4.5, 9.0))
	j.position = pos
	add_child(j)
	if kind == JellyIsland.Kind.JELLY:
		var grass: Array[Color] = []
		grass.assign(look.palette.grass)
		j.add_grass(opt.get("grass", 1.0), grass, opt.get("clear", 0.0))
	if kind != JellyIsland.Kind.CARAMEL:
		j.add_sprinkles(opt.get("sprinkles", 0.5), WorldLook.STREUSEL)
	return j


func cookie(pos: Vector3, r := 2.4) -> Cookie:
	var c := Cookie.new(r)
	c.position = pos
	add_child(c)
	return c


func crumble(pos: Vector3, r := 2.0) -> Cookie:
	var c := Cookie.new(r)
	c.crumbles = true
	c.position = pos
	add_child(c)
	return c


func mover(a: Vector3, b: Vector3, r := 2.4, travel := 3.0, wait := 1.2) -> Cookie:
	var c := Cookie.new(r)
	c.path = [a, b]
	c.travel_time = travel
	c.wait_time = wait
	c.position = a
	add_child(c)
	return c


## Block auf einer Insel; at = Stelle relativ zur Inselmitte.
func block(on: Walkable, at: Vector3, r: float, h: float, color := Color(1, 0.95, 0.95)) -> Marshmallow:
	var m := Marshmallow.new(r, h, color, on)
	m.position = on.position + at
	add_child(m)
	return m


func pudding(on: Walkable, at: Vector3, power := 17.0, color := Color(1.0, 0.72, 0.08)) -> Gugelhupf:
	var g := Gugelhupf.new(power, color, on)
	g.position = on.position + at
	add_child(g)
	return g


func thumper(on: Walkable, at: Vector3, every := 3.2, amp := 1.4, offset := 0.0) -> Thumper:
	var t := Thumper.new(on, every, amp, offset)
	t.position = on.position + at
	add_child(t)
	return t


func slide(points: Array[Vector3], width := 7.0) -> Slide:
	var s := Slide.new(points, width)
	add_child(s)
	return s


func coin(pos: Vector3, on: Walkable = null) -> void:
	total += 1
	_drop_coin(pos, on)


func _drop_coin(pos: Vector3, on: Walkable) -> void:
	var c := Coin.new(on)
	c.position = pos
	add_child(c)


## Reihe von a nach b; arc hebt die Mitte an und zeigt so die Sprungbahn.
func coins(a: Vector3, b: Vector3, n: int, arc := 0.0, on: Walkable = null) -> void:
	for i in n:
		var f := float(i) / maxi(n - 1, 1)
		coin(a.lerp(b, f) + Vector3.UP * (4.0 * f * (1.0 - f) * arc + (0.0 if on else 0.9)), on)


func coin_ring(center: Vector3, r: float, n: int, on: Walkable = null) -> void:
	for i in n:
		var a := TAU * i / n
		coin(center + Vector3(cos(a) * r, 0.0 if on else 0.9, sin(a) * r), on)


## Setzt einen Gegner und lässt ihn drei Taler hinterlassen.
func foe(e: Enemy, at: Vector3) -> Enemy:
	e.position = e.island.position + at
	total += 3
	e.popped.connect(func(pos: Vector3) -> void:
		if e.island.edge_distance(pos) < 0.5: # über dem Abgrund: Taler auf die Insel zurück
			pos = pos.lerp(e.island.global_position, 0.4)
		pos.y = maxf(pos.y, e.island.global_position.y)
		_spill(pos, e.island, 3))
	add_child(e)
	return e


func _spill(pos: Vector3, on: Walkable, n: int) -> void:
	for i in n:
		var a := TAU * i / n
		var at := pos + Vector3(cos(a), 0.4, sin(a)) * 1.2
		_drop_coin(at, on if on.edge_distance(at) > 0.0 else null)


func jar(on: Walkable, at: Vector3, heart := false) -> void:
	var j := Pickups.Jar.new(heart, on)
	j.position = on.position + at
	var worth := 0 if heart else 4
	total += worth
	j.broken.connect(func(pos: Vector3, has_heart: bool) -> void:
		if has_heart:
			var h := Pickups.Heart.new()
			h.position = pos + Vector3.UP
			add_child(h)
		else:
			_spill(pos, on, worth))
	add_child(j)


func prop(kind: String, on: JellyIsland, at: Vector3, color := Color(1, 0.2, 0.4), size := 1.0, turn := 0.0) -> Prop:
	var p := Prop.new(kind, color, size, on)
	p.position = on.position + at
	p.position.y = on.position.y - 0.05
	p.rotation.y = turn
	add_child(p)
	return p


## Verteilt Dekoration am Inselrand; der Weg nach vorne und hinten bleibt frei.
func decorate(on: JellyIsland, kinds: Array[String], n: int, seed_value := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + hash(on.position)
	var colors: Array[Color] = [Color(1, 0.18, 0.38), Color(0.12, 0.6, 1), Color(1, 0.62, 0.05), Color(0.55, 0.25, 1), Color(0.15, 0.75, 0.4)]
	for i in n:
		var a := (PI if i % 2 == 0 else 0.0) + rng.randf_range(-0.85, 0.85)
		var at := Vector3(cos(a), 0, sin(a)) * (on.outline(a) - rng.randf_range(1.5, 2.6))
		prop(kinds[i % kinds.size()], on, at, colors[rng.randi() % colors.size()], rng.randf_range(0.8, 1.35), rng.randf_range(-0.7, 0.7) - a + PI / 2)


func checkpoint(on: Walkable, at: Vector3) -> void:
	var c := Pickups.Checkpoint.new(on)
	c.position = on.position + at
	var index := _checkpoints.size()
	_checkpoints.append(c)
	c.reached.connect(func() -> void:
		hud.announce("Checkpoint!", 1.0)
		if id:
			Game.remember_checkpoint(id, index, player.coins))
	add_child(c)


func konditor(pos: Vector3) -> void:
	var index := _konditoren
	_konditoren += 1
	var k := Pickups.Konditor.new(index, id != "" and index in Game.konditoren(id))
	k.position = pos
	k.rescued.connect(func(i: int) -> void:
		if id:
			Game.rescue(id, i)
		hud.found_konditor(i))
	add_child(k)


func goal(on: Walkable, at := Vector3.ZERO) -> void:
	var g := Pickups.CakePart.new(Game.LEVELS.find(id))
	g.position = on.position + at
	g.taken.connect(complete)
	add_child(g)


func hint(pos: Vector3, text: String, r := 7.0) -> void:
	var h := Pickups.Hint.new(text, r)
	h.position = pos
	add_child(h)


## Sirup- oder Schokofall als Kulisse.
func waterfall(pos: Vector3, width: float, tall: float, turn := 0.0, thick := Color(0.62, 0.13, 0.0), thin := Color(1.0, 0.5, 0.04)) -> void:
	pos.y -= 3.0 # Fuß taucht ins Meer ein
	tall += 3.0
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/syrup.gdshader")
	m.set_shader_parameter("thick", thick)
	m.set_shader_parameter("thin", thin)
	m.set_shader_parameter("repeat", Vector2(width * 0.42, tall * 0.22))
	m.set_shader_parameter("speed", 0.9)
	m.set_shader_parameter("foam", 1.0)
	m.set_shader_parameter("shine", 0.3)
	var mesh := Kit.surface(40, 30, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0
		var lip := smoothstep(0.0, 0.12, v)
		return Vector3(x * width * 0.5 * (1.0 + 0.1 * v), (1.0 - v) * tall - (1.0 - lip) * 0.4, lip * 2.2 + sin(u * 13.0 + v * 1.5) * 0.45 - x * x * 1.6))
	var mi := Kit.part(self, mesh, m, pos)
	mi.rotation.y = turn
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rock := Kit.candy(self, Kit.pillow(width * 0.62, tall + 1.0, 2.0), Color(0.5, 0.2, 0.16), pos + Vector3(sin(turn), 0, cos(turn)) * -width * 0.55, {"rough": 0.7, "coat": 0.1, "sugar_amount": 0.5})
	rock.scale.z = 0.8
	# Gischt am Fuß
	for i in 7:
		var x := (i / 6.0 - 0.5) * width * 1.15
		var foam := Kit.candy(self, Kit.swirl(2.2, 2.2), Color(1.0, 0.86, 0.66), pos + Vector3(cos(turn) * x, 1.8, -sin(turn) * x) + Vector3(sin(turn), 0, cos(turn)) * (2.4 - absf(x) * 0.12), {"rough": 0.6})
		foam.scale = Vector3.ONE * (1.0 + 0.45 * sin(i * 2.3))
		foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
