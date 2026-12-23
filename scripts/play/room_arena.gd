class_name RoomArena
extends Room
## Kampfarena „Krawallkuchen": Knopf startet vier Wellen, dazu Schwierigkeitswahl, Backtisch,
## Zuckerdose zum Üben des Zuckerrauschs, rissige Zuckerwand und eine Keksmauer für Knacker.

signal won
signal lost

const RADIUS := 19.0
## Je Welle: Gegner als [Art, Winkel, stark]. Die Schwierigkeit streckt oder kürzt die Liste.
const ROUNDS := [
	[["gummi", 0.3, false], ["gummi", 2.2, false], ["gummi", 4.3, false]],
	[["sahne", 0.0, false], ["gummi", 1.6, false], ["keks", 3.1, false], ["gummi", 4.7, false]],
	[["honig", 0.5, false], ["keks", 2.4, false], ["sahne", 4.0, false], ["honig", 5.2, false], ["gummi", 1.4, true]],
	[["keks", 0.0, true], ["sahne", 2.0, true], ["honig", 3.6, true], ["gummi", 5.0, true], ["gummi", 1.0, false], ["keks", 4.3, false]],
]

var ring: JellyIsland
var start: PlayThings.Knopf
var wave := -1 ## laufende Runde, -1 = Ruhe
var foes: Array[Enemy] = []
var _levels: Array[PlayThings.Knopf] = []
var _rest := 0.0
var _wall: PlayThings.SugarWall


func _init() -> void:
	super()
	key = "raum_arena"
	look_name = "boss"
	song = "boss"
	title = "Krawallkuchen"
	subtitle = "Stufe wählen, Leckerei backen, auf den roten Knopf springen"
	spawn = Vector3(0, 0.8, 30)


func build() -> void:
	look.add_backdrop(Vector3.ZERO, 90, 150, 22, 3)
	ring = island(Vector3.ZERO, RADIUS, {"clear": RADIUS, "bumps": 0.0, "sprinkles": 0.3})
	start = PlayThings.Knopf.new("Kampf!", Color(1, 0.12, 0.2), 1.5)
	add_child(start)
	start.pressed.connect(begin)
	# Vorplatz
	var porch := island(Vector3(0, 0, 32), 12.0, {"clear": 10.0, "bumps": 0.0, "sprinkles": 0.2})
	gate_home(Vector3(-5.5, 0, 40), 2.4)
	for i in 3:
		var k := PlayThings.Knopf.new(Balance.NAMES[i], [Color(0.45, 0.85, 0.35), Color(1, 0.7, 0.15), Color(0.85, 0.15, 0.3)][i], 1.2)
		k.position = porch.position + Vector3(-7.5, 0, 3.8 - i * 3.6)
		add_child(k)
		_levels.append(k)
		k.pressed.connect(_choose.bind(i))
	var table := PlayThings.Table.new(porch)
	table.position = porch.position + Vector3(7.0, 0, 0)
	table.rotation.y = -PI / 2
	add_child(table)
	var dose := PlayThings.Knopf.new("Rausch-Dose", Ui.GOLD, 1.0)
	dose.position = porch.position + Vector3(-2.5, 0, -8.0)
	add_child(dose)
	dose.pressed.connect(func() -> void:
		player.rush.add(1.0)
		hud.say(Hud.keys("Leiste voll. {rush} löst den Zuckerrausch aus"), 2.5))
	# rissige Wand: dahinter liegt ein Schatz
	var nook := island(Vector3(27, 0, 0), 8.5, {"clear": 7.0, "bumps": 0.0})
	_wall = PlayThings.SugarWall.new(Vector3(8, 5, 1.2))
	_wall.position = Vector3(20.5, -0.1, 0)
	_wall.rotation.y = PI / 2
	add_child(_wall)
	for z: float in [-5.4, 5.4]:
		box(Vector3(20.5, 2.2, z), Vector3(1.8, 5.5, 3.0), Color(0.85, 0.5, 0.75))
	coin_ring(nook.position, 3.0, 12, nook)
	jar(nook, Vector3(4, 0, 0), true)
	# Keksmauer: ein angelockter Knacker rennt sie ein
	var shelf := island(Vector3(-26, 0, 0), 7.5, {"clear": 6.0, "bumps": 0.0})
	var cookie_wall := BallThings.Wall.new(60.0, 6.0, 4.0)
	cookie_wall.position = Vector3(-17.2, 0, 0)
	cookie_wall.rotation.y = PI / 2
	add_child(cookie_wall)
	coin_ring(shelf.position, 2.5, 8, shelf)
	jar(shelf, Vector3(-3, 0, 0), true)
	# Kekse zum Ausweichen nach oben
	cookie(Vector3(-9, 3.8, -11), 2.4)
	cookie(Vector3(9, 3.8, -11), 2.4)


func started() -> void:
	super()
	for z: String in Balance.ZUTATEN: # Übungsvorrat
		Game.data.pantry[z] = maxi(int(Game.data.pantry.get(z, 0)), 6)
	_choose_mark()
	player.defeated.connect(func() -> void:
		if wave >= 0:
			_stop()
			hud.announce("Verloren - noch einmal?", 2.5)
			lost.emit())


func _choose(i: int) -> void:
	Game.data.options.difficulty = i
	Balance.level = i
	Game.save()
	player.max_hearts = Balance.of("hearts")
	player.hearts = player.max_hearts
	hud.rebuild_hearts()
	_choose_mark()
	hud.announce(Balance.NAMES[i], 1.2)


func _choose_mark() -> void:
	for i in _levels.size():
		_levels[i].mark(i == Balance.level)


func begin() -> void:
	if wave >= 0:
		return
	wave = 0
	player.checkpoint = Vector3(0, 0.8, 30)
	player.hearts = player.max_hearts
	player.hearts_changed.emit(player.hearts)
	start.position.y = -30.0
	_send()


func _send() -> void:
	hud.announce("Runde %d / %d" % [wave + 1, ROUNDS.size()], 1.4)
	Sfx.play("gong", 1.0, -4.0)
	var list: Array = (ROUNDS[wave] as Array).duplicate()
	var want := maxi(int(round(list.size() * float(Balance.of("wave_size")))), 2)
	while list.size() > want:
		list.pop_back()
	var n := list.size()
	while list.size() < want:
		var copy: Array = (list[list.size() - n] as Array).duplicate()
		copy[1] = float(copy[1]) + 0.9
		list.append(copy)
	for entry: Array in list:
		var e := spawn_foe(entry[0], entry[2])
		var a: float = entry[1]
		e.position = Vector3(cos(a), 0, sin(a)) * 12.5
		add_child(e)
		_join(e)
		Kit.burst(self, e.position + Vector3.UP, Color(1, 0.9, 0.95), 24, 7.0)


func spawn_foe(kind: String, strong: bool) -> Enemy:
	var e: Enemy
	match kind:
		"keks": e = Knacker.new(ring)
		"sahne": e = Spritzer.new(ring)
		"honig": e = Brummer.new(ring)
		_: e = Gummidrop.new(ring, randf_range(1.0, 2.2))
	e.strong = strong
	return e


func _join(e: Enemy) -> void:
	foes.append(e)
	e.split.connect(_join)
	e.popped.connect(func(_pos: Vector3) -> void: foes.erase(e))


func _stop() -> void:
	wave = -1
	for e in foes:
		if is_instance_valid(e):
			e.queue_free()
	foes.clear()
	Brawl.clear()
	start.position.y = 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if wave < 0 or player == null:
		return
	if not foes.is_empty():
		_rest = 1.6
		return
	_rest -= delta
	if _rest > 0.0:
		return
	wave += 1
	if wave < ROUNDS.size():
		player.heal()
		_send()
		return
	_stop()
	Music.jingle("win")
	hud.announce("Arena gewonnen!", 3.0)
	Kit.confetti(self, player.global_position + Vector3.UP * 3.0, 150)
	player.visual.cheer(2.0)
	Game.stock("gold")
	hud.got("gold")
	won.emit()
