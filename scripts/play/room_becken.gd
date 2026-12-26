class_name RoomBecken
extends Room
## Puddingbecken, Rohbau: voller Ablauf mit einfacher Grafik. Entwurf in LEVELDESIGN.md.
## Idee: Der Stoß bewegt die Welt. Er öffnet, schiebt, zielt und springt am Ende von allein weiter.

signal player_lost

const TOP := 34.0
const HELP := "Schwimm, wohin du schaust    {jump} hoch    {whirl} Schub    {stomp} Druckwelle"
const HELP_ZONE := "{whirl} Schub    {stomp} Druckwelle"
## Schlucht: [z, halbe Breite, Grundhöhe]
const CANYON := [
	[10, 14, 20], [-24, 14, 18], [-31, 6, 14], [-37, 6, 10], [-46, 30, 6], [-98, 32, 5], [-108, 9, 8], [-116, 9, 8], [-124, 15, 6],
	[-156, 15, 7], [-167, 34, 3], [-214, 34, 3], [-222, 30, 5], [-262, 28, 6], [-300, 30, 6], [-330, 28, 14], [-352, 28, 14], [-390, 26, 16],
]
const HOUSE := Color(0.12, 0.62, 0.78)
const BELLY := Color(1.0, 0.5, 0.6)
const BELLY_X := 200.0 ## das Innere des Wals liegt abseits
const ARENA := Vector3(-16, 12.5, -238)
const BOSS := Vector3(0, 20.5, -354)
const ARENA_ROUNDS := [[0.6, 2.6, 4.4], [0.2, 1.7, 3.2, 4.8], [0.4, 1.4, 2.5, 3.7, 5.0]]

var pool: Water
var ground: Hills
var whale: Whale
var boss: Blubber
var pearls: Array[PuddingThings.Pearl] = []
var pearls_held := 0
var gate: PuddingThings.Shutter
var gate_slots: Array[Node3D] = []
var berries: Array[PuddingThings.Berry] = []
var shutters: Array[PuddingThings.Shutter] = []
var belly_doors: Array[PuddingThings.Shutter] = []
var loose: PuddingThings.Berry
var arena_wave := -1
var arena_foes: Array[Enemy] = []
var arena_done := false
var _sent := false
var riding := false
var _arena_zone: ViewZone
var _arena_rest := 0.0
var _boss_zone: ViewZone
var _gap: PuddingThings.Echo
var _stations: Array = [] ## [Bereich, Rückkehrpunkt], der Reihe nach
var _station := -1
var demo_glass: PuddingThings.Glass
var first_glass: PuddingThings.Glass
var nose: PuddingThings.Bell
var guide: PuddingThings.Guide
var stage := "" ## woran man gerade arbeitet
var stage_time := 0.0
var stage_goal := Vector3.INF
var stage_text := ""
var _shown_whale := false
var _side := 0.0
var _hop := 0.0
var _hop_v := 0.0
var _swallowing := false
var _throat: Array[PuddingThings.Echo] = []


func _init() -> void:
	super()
	key = "raum_becken"
	form_kind = DiveForm
	look_name = "pudding"
	song = "pudding"
	title = "Puddingbecken"
	subtitle = "Rohbau: Ablauf ist da, Grafik folgt"
	help = HELP
	spawn = Vector3(0, TOP + 1.2, 66)


static func canyon(z: float) -> Vector2:
	var last: Array = CANYON[0]
	if z >= last[0]:
		return Vector2(last[1], last[2])
	for c: Array in CANYON:
		if z >= c[0]:
			var k := smoothstep(float(last[0]), float(c[0]), z)
			return Vector2(lerpf(last[1], c[1], k), lerpf(last[2], c[2], k))
		last = c
	return Vector2(last[1], last[2])


static func floor_at(x: float, z: float) -> float:
	var c := canyon(z)
	var y := c.y + 1.2 * sin(x * 0.17 + z * 0.05) * cos(z * 0.14)
	return lerpf(y, TOP + 5.0, smoothstep(c.x - 2.0, c.x + 8.0, absf(x)))


func build() -> void:
	look.add_backdrop(Vector3(0, 0, -160), 120, 190, 30, 9, Vector3(1, 1, 1.9))
	pool = Water.new(Vector3(84, TOP, 402))
	pool.position = Vector3(0, TOP, -191)
	add_child(pool)
	ground = Hills.new(Vector2(88, 404), func(x: float, z: float) -> float: return floor_at(x, z - 191.0), Color(0.5, 0.28, 0.9), Color(0.12, 0.02, 0.35))
	ground.step = 1.2
	ground.position = Vector3(0, 0, -191)
	add_child(ground)
	whale = Whale.new()
	whale.position = Vector3(6, 17, -264)
	add_child(whale)
	_surface()
	_lagoon()
	_reef()
	_stream()
	_house()
	_krawall()
	_belly()
	_boss_lagoon()
	guide = PuddingThings.Guide.new()
	add_child(guide)


# --- 1 Oberfläche: Bekanntes mit neuem Ausblick ---

func _surface() -> void:
	var a := island(Vector3(0, TOP + 0.5, 64), 11.0, {"tone": 0, "clear": 5.0})
	gate_home(Vector3(-7, TOP + 0.5, 70), 2.4)
	coins(Vector3(0, 0, 62), Vector3(0, 0, 55), 4, 0.0, a)
	foe(Gummidrop.new(a, 1.5), Vector3(4, 0, -4))
	var b := island(Vector3(0, TOP + 0.5, 41), 11.0, {"kind": JellyIsland.Kind.CHOCOLATE, "bumps": 0.03})
	thumper(b, Vector3(0, 0, 8), 3.0, 1.4)
	coins(Vector3(-3, 0, 47), Vector3(-3, 0, 34), 6, 0.0, b)
	foe(Spritzer.new(b), Vector3(5, 0, -5))
	var c := island(Vector3(0, TOP + 0.5, 17), 10.0, {"tone": 1, "clear": 8.0})
	put_oven(c, Vector3(0, 0, -1))


# --- 2 Lagune: Der Weg nach unten ist verglast ---

func _lagoon() -> void:
	coins(Vector3(0, TOP - 4, 2), Vector3(0, 24, -9), 5)
	coins(Vector3(0, 22.5, -18), Vector3(0, 21, -27), 4)
	# Erst sehen: ein Blubberkuchen pumpt und zerbricht die erste Scheibe vor deinen Augen
	_bulkhead(-15.0, 24.0, 6.0, 24.0)
	demo_glass = _glass(Vector3(0, 24, -15), Vector3(6, 6, 0.5))
	var pump := PuddingThings.Pump.new()
	pump.position = Vector3(5.5, 20.2, -11.5)
	add_child(pump)
	# Dann selbst machen: gleiche Scheibe, aber niemand pumpt
	_bulkhead(-31.0, 21.0, 6.0, 20.0)
	first_glass = _glass(Vector3(0, 21, -31), Vector3(6, 6, 0.5), true)
	coins(Vector3(0, 20, -34), Vector3(0, 17, -44), 4)


# --- 3 Riff: drei Perlen, dreimal derselbe Stoß, dreimal anders ---

func _reef() -> void:
	# Kandisturm in der Mitte als Wahrzeichen
	for i in 7:
		var a := i * 2.4
		_rock(Vector3(cos(a) * 4.0, 2.0, -74 + sin(a) * 4.0), 2.0 + (i % 3) * 0.6, 16.0 + (i * 5) % 11, Color(0.4, 0.85, 1.0))
	# links unten: Muschelgarten, eine Qualle hält Wache
	var clam := _clam(Vector3(-20, 0, -60), 0)
	var one := _pearl(clam.position + Vector3.UP * 1.2, Color(1, 0.5, 0.75))
	one.guard = func() -> bool: return not clam.open
	_clam(Vector3(-25, 0, -70), 4)
	_clam(Vector3(-14, 0, -68), 4)
	_qualle(Vector3(-19, 12, -63))
	_spikes(Vector3(-25, 11, -62))
	# rechts oben: Glaskuppel auf einem Felsen
	_rock(Vector3(21, 3.0, -72), 3.6, 17.0, Color(1, 0.7, 0.35))
	var two := _pearl(Vector3(21, 23.2, -72), Color(0.5, 0.9, 1.0))
	var dome := _glass(Vector3(21, 23.2, -72), Vector3(3.6, 3.6, 3.6))
	two.guard = func() -> bool: return true
	dome.broken.connect(func() -> void: two.guard = Callable())
	_bubble(Vector3(14, 9, -64))
	_qualle(Vector3(17, 21, -78))
	_qualle(Vector3(25, 24, -66))
	_spikes(Vector3(15, 23, -80))
	# hinten: Fischschwarm
	var swarm := PuddingThings.Swarm.new()
	swarm.position = Vector3(-8, 15, -92)
	add_child(swarm)
	var three := _pearl(swarm.position, Color(1, 0.85, 0.3))
	three.guard = func() -> bool: return swarm.guards()
	_qualle(Vector3(-2, 13, -90))
	_spikes(Vector3(2, 14, -95))
	coin_ring(Vector3(0, 12, -52), 5.0, 8)
	coins(Vector3(10, 10, -58), Vector3(18, 20, -66), 5)
	coins(Vector3(-10, 10, -80), Vector3(-9, 13, -88), 4)
	_fish(Vector3(8, 18, -90))
	# Versteck 1: hoher Keks, nur mit dem Ritt auf der Druckwelle
	cookie(Vector3(14, TOP + 7.0, -92), 2.6)
	konditor(Vector3(14, TOP + 7.1, -92))
	coins(Vector3(14, TOP - 5, -80), Vector3(14, TOP + 3, -86), 4)
	# Perlentor
	_bulkhead(-110.0, 18.0, 7.0, 24.0)
	gate = _shutter(Vector3(0, 18, -110), Vector3(7, 7, 1.4))
	for i in 3:
		var slot := Node3D.new()
		slot.position = Vector3((i - 1) * 2.4, 23.6, -108.8)
		add_child(slot)
		gate_slots.append(slot)
		var ring := PackedVector3Array()
		for k in 24:
			ring.append(Vector3(cos(TAU * k / 24.0), sin(TAU * k / 24.0), 0) * 0.95)
		Kit.candy(slot, Kit.tube(ring, 0.16, 8, true), [Color(1, 0.5, 0.75), Color(0.5, 0.9, 1.0), Color(1, 0.85, 0.3)][i], Vector3.ZERO, {"glow": 1.0})


# --- 4 Strömung: nach dem Suchen einfach loslassen ---

func _stream() -> void:
	var line := PackedVector3Array([Vector3(0, 18, -114), Vector3(6, 21, -123), Vector3(-6, 13, -134), Vector3(6, 23, -146), Vector3(0, 19.5, -158), Vector3(0, 19.5, -166)])
	var r := PuddingThings.River.new(line, 5.0)
	add_child(r)
	for i in range(3, r.points.size() - 3, 2):
		var a := i * 0.9
		coin(r.points[i] + Vector3(cos(a) * 2.4, sin(a) * 2.4 - 0.9, 0))
	for i in 4: # abwechselnd links und rechts vorbei
		var n := int((i + 1.2) / 5.4 * r.points.size())
		var s := _spikes(r.points[n] + Vector3(2.4 if i % 2 else -2.4, 0.4, 0))
		s.scale = Vector3.ONE * 0.8
	# Versteck 2: Nische neben dem Strom
	_glass(Vector3(-12.2, 14, -134), Vector3(0.4, 5, 5))
	konditor(Vector3(-14.0, floor_at(-14.0, -134) + 0.3, -134))
	coins(Vector3(-8, 12.5, -134), Vector3(-11, 13, -134), 3)


# --- 5 Versunkene Konditorei: Puppenhaus, von wo muss ich stoßen? ---

func _house() -> void:
	var zone := ViewZone.new(ViewZone.Kind.SIDE, Vector3(47, 30, 12), 21.0)
	zone.position = Vector3(0, 19, -190.5)
	zone.rotation.y = PI / 2
	zone.wide = 55.0
	add_child(zone)
	box(Vector3(-5.6, 19, -190.5), Vector3(1, 27, 46), Color(0.45, 0.25, 0.5)) # Rückwand
	# Außenwände und Böden: _part(s0, s1, y0, y1)
	_part(168, 169, 6, 17)
	_part(168, 169, 22, 32)
	_part(169, 212, 5.5, 7)
	_part(169, 183, 31, 32.5)
	_part(183, 212, 31, 32.5)
	# Raum A: geradeaus stoßen
	_part(169, 170.4, 13, 14)
	_part(173.6, 182, 13, 14)
	_part(169, 182, 25, 26)
	_part(182, 183, 7, 14)
	_part(182, 183, 17.6, 31)
	_berry(Vector3(0, 20.5, -174.5), Vector3(0, 20.5, -180.4), Vector3(0, 15.8, -182.5), 3.6, Rect2(172, 17, 9, 6))
	coins(Vector3(0, 14.4, -178), Vector3(0, 14.4, -181), 2)
	# Versteck 3: Man sieht den Keller von Anfang an, der Boden ist aus Glas
	_glass(Vector3(0, 13.5, -172), Vector3(7, 0.6, 3.2))
	konditor(Vector3(0, 7.2, -179))
	coins(Vector3(0, 8, -173), Vector3(0, 8, -177), 4)
	# Raum B: nach oben stoßen, quer weht der Strom, rechts hängt ein Bord im Weg
	_part(191, 196, 24, 25)
	_part(196, 197, 7, 26.4)
	_berry(Vector3(0, 10.5, -188), Vector3(0, 29, -187), Vector3(0, 28.7, -196.5), 4.6, Rect2(185.6, 10, 8, 19.8))
	var gust := DiveThings.Current.new(Vector3(6, 3.6, 13), Vector3(0, 0, -13))
	gust.position = Vector3(0, 19.5, -189.5)
	gust.most = 5.0
	add_child(gust)
	_qualle(Vector3(0, 15, -193))
	coins(Vector3(0, 9, -193), Vector3(0, 9, -195), 2)
	# Raum C: Glas, dann Gegner, dann um die Ecke
	_part(197, 206, 22, 23)
	_part(211, 212, 7, 19)
	_part(211, 212, 23.5, 31)
	_glass(Vector3(0, 27, -204), Vector3(7, 8, 0.5))
	_berry(Vector3(0, 27, -201), Vector3(0, 10, -209), Vector3(0, 21.2, -211.5), 4.5, Rect2(199.6, 9, 9.6, 18.4))
	_qualle(Vector3(0, 27, -208))
	_qualle(Vector3(0, 15, -205))
	_spikes(Vector3(0, 9.5, -199.5))
	coins(Vector3(0, 9, -202), Vector3(0, 9, -206), 3)


## Wandstück im Puppenhaus: s = Strecke entlang des Levels (-z), y = Höhe.
func _part(s0: float, s1: float, y0: float, y1: float, color := HOUSE, x := 0.0) -> StaticBody3D:
	return box(Vector3(x - 1.8, (y0 + y1) / 2, -(s0 + s1) / 2), Vector3(7, y1 - y0, s1 - s0), color)


func _berry(at: Vector3, into: Vector3, door: Vector3, tall: float, pen: Rect2, tone := Color(1, 0.2, 0.35)) -> PuddingThings.Berry:
	var so := PuddingThings.Socket.new()
	so.position = into
	so.rotation.y = PI / 2
	add_child(so)
	var b := PuddingThings.Berry.new()
	b.position = at
	b.socket = so
	b.pen = pen # so eng, dass man immer hinter die Beere kommt
	b.tone = tone
	add_child(b)
	berries.append(b)
	if tall > 0.0:
		var s := _shutter(door, Vector3(7, tall, 0.9))
		s.position.x = -1.8
		shutters.append(s)
		so.filled.connect(s.unlock)
	return b


# --- 6 Krawallkuchen: freiwillig, von oben, Billard mit Quallen ---

func _krawall() -> void:
	_arena_zone = ViewZone.new(ViewZone.Kind.TOP, Vector3(23, 9, 23), 19.0)
	_arena_zone.position = ARENA
	_arena_zone.wide = 66.0
	add_child(_arena_zone)
	var ring := PackedVector3Array()
	for k in 60:
		ring.append(Vector3(cos(TAU * k / 60.0) * 11.4, 0, sin(TAU * k / 60.0) * 11.4))
	Kit.candy(self, Kit.tube(ring, 0.5, 10, true, func(_u: float, v: float) -> Color:
		return Color(0.95, 0.12, 0.3) if fmod(v * 24.0, 1.0) < 0.5 else Color(1, 1, 1)), Color.WHITE, ARENA, {"glow": 0.4})
	Kit.candy(self, Kit.pillow(11.0, 2.0, 0.6), Color(0.2, 0.1, 0.45), ARENA + Vector3.DOWN * 5.5, {"rough": 0.6})
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		_spikes(ARENA + Vector3(cos(a) * 9.4, 0.4, sin(a) * 9.4))
	var gong := PuddingThings.Bell.new()
	gong.position = ARENA + Vector3.UP * 0.6
	add_child(gong)
	PlayThings.sign_at(self, "Krawallkuchen", ARENA + Vector3(8, 6, 8))
	gong.rung.connect(func() -> void:
		if arena_wave < 0 and not arena_done and _arena_zone.holds(player.global_position):
			gong.visible = false
			arena_wave = 0
			_arena_rest = 0.0
			get_tree().create_timer(1.2).timeout.connect(func() -> void: # der Stoß an den Gong soll nicht gleich treffen
				if arena_wave == 0:
					_send()))
	player_lost.connect(func() -> void:
		if arena_wave >= 0:
			for e in arena_foes:
				if is_instance_valid(e):
					e.queue_free()
			arena_foes.clear()
			_sent = false
			arena_wave = -1
			gong.visible = true)


func _send() -> void:
	_sent = true
	hud.announce("Runde %d / 3" % (arena_wave + 1), 1.2)
	Sfx.play("gong", 1.0, -4.0)
	_arena_rest = 1.2
	for i in (ARENA_ROUNDS[arena_wave] as Array).size():
		var a: float = ARENA_ROUNDS[arena_wave][i]
		var q := Qualle.new(ground)
		q.strong = arena_wave == 2 and i % 2 == 0
		q.position = ARENA + Vector3(cos(a) * 6.5, 0, sin(a) * 6.5)
		add_child(q)
		q._home = q.position
		arena_foes.append(q)
		q.popped.connect(func(_p: Vector3) -> void: arena_foes.erase(q))
		Kit.burst(self, q.position, Color(0.6, 1, 0.9), 24, 6.0)


func _run_arena(delta: float) -> void:
	if arena_wave == 0 and arena_foes.is_empty() and not _sent:
		return
	for e in arena_foes: # Bande
		var off := e.global_position - ARENA
		off.y = 0
		if off.length() > 10.4:
			e.global_position -= off.normalized() * (off.length() - 10.4)
			var q := e as Qualle
			q._v = q._v.bounce(-off.normalized()) * 0.7 if q._v.dot(off) > 0.0 else q._v
	var me := player.global_position - ARENA
	me.y = 0
	if me.length() > 10.6: # erst zu Ende kämpfen
		player.global_position -= me.normalized() * (me.length() - 10.6)
	if not arena_foes.is_empty():
		return
	_arena_rest -= delta
	if _arena_rest > 0.0:
		return
	arena_wave += 1
	if arena_wave < ARENA_ROUNDS.size():
		_send()
		return
	arena_wave = -1
	arena_done = true
	Music.jingle("win")
	hud.announce("Krawallkuchen gewonnen!", 2.5)
	Kit.confetti(self, player.global_position + Vector3.UP * 2.0, 140)
	Game.stock("gold")
	hud.got("gold")
	var k := Pickups.Konditor.new(3, false) # Versteck 4: der Preis
	k.position = ARENA + Vector3(0, -0.5, 0)
	k.rescued.connect(func(i: int) -> void: hud.found_konditor(i))
	add_child(k)


# --- 7 Im Gummiwal: Der Stoß springt weiter ---

func _belly() -> void:
	_konditoren += 1 # Platz 3 gehört der Arena
	var tank := Water.new(Vector3(30, 40, 110))
	tank.position = Vector3(BELLY_X, TOP + 6, -50)
	add_child(tank)
	var zone := ViewZone.new(ViewZone.Kind.SIDE, Vector3(100, 40, 12), 22.0)
	zone.position = Vector3(BELLY_X, 20, -46)
	zone.rotation.y = PI / 2
	zone.wide = 56.0
	add_child(zone)
	box(Vector3(BELLY_X - 1.8, 20, 14), Vector3(7, 46, 32), BELLY)
	box(Vector3(BELLY_X - 1.8, 20, -114), Vector3(7, 46, 32), BELLY)
	box(Vector3(BELLY_X - 1.8, -3, -48), Vector3(7, 18, 100), BELLY)
	box(Vector3(BELLY_X - 1.8, 40, -48), Vector3(7, 14, 100), BELLY)
	box(Vector3(BELLY_X - 6.0, 20, -46), Vector3(1, 30, 100), Color(0.75, 0.2, 0.4), {"glow": 0.25})
	for i in 12: # Rippen
		var rib := PackedVector3Array()
		for k in 20:
			rib.append(Vector3(sin(PI * k / 19.0) * -1.0, k * 1.2 - 11.4, 0))
		Kit.candy(self, Kit.tube(rib, 0.5, 8), Color(1, 0.75, 0.8), Vector3(BELLY_X - 5.0, 18, -4 - i * 8.0), {"glow": 0.4})
	_vein(-2, 98, 6, 8)
	_vein(-2, 24, 24, 25)
	_vein(27, 98, 24, 25)
	_vein(-2, 98, 32, 33)
	_vein(-2, -1, 6, 33)
	_vein(97, 98, 6, 33)
	# a) Die Kitzelstelle liegt weit hinter der Wand, die Perlen führen hin
	var d1 := _belly_door(22, 8, 24)
	for at: Vector2 in [Vector2(12, 20), Vector2(17, 28), Vector2(24, 28), Vector2(31, 28), Vector2(38, 28.4)]:
		_echo(at)
	_tickle(Vector2(40, 28.4), d1)
	coins(Vector3(BELLY_X, 12, -4), Vector3(BELLY_X, 16, -14), 4)
	# b) In der Kette fehlt eine Perle: hineinschieben wie in der Konditorei
	var d2 := _belly_door(52, 8, 24)
	_echo(Vector2(30, 12))
	_echo(Vector2(36, 12))
	_gap = _echo(Vector2(42, 12))
	_gap.asleep = true
	_echo(Vector2(48, 12))
	_echo(Vector2(55, 11))
	_tickle(Vector2(56.8, 11), d2)
	loose = _berry(Vector3(BELLY_X, 19, -33), Vector3(BELLY_X, 12, -42), Vector3.ZERO, 0.0, Rect2(26, 10.5, 22, 10.5), Color(0.55, 0.3, 1.0))
	loose.socket.filled.connect(func() -> void: _gap.asleep = false)
	# Versteck 5: Seitenkammer über der Decke
	_glass(Vector3(BELLY_X, 24.5, -25.5), Vector3(7, 0.8, 3.0))
	_part_belly(27.0, 28.0, 25, 26.4)
	konditor(Vector3(BELLY_X, 25.1, -20))
	coins(Vector3(BELLY_X, 25.5, -16), Vector3(BELLY_X, 25.5, -11), 3)
	# c) Wettlauf mit der eigenen Kette: das Tor bleibt nur kurz offen
	var d3 := _belly_door(82, 8, 24)
	d3.stay = 2.6
	for s: float in [58.5, 64.5, 70.5, 76.5]:
		_echo(Vector2(s, 21))
	_echo(Vector2(83.5, 21))
	_tickle(Vector2(84.8, 21), d3)
	coins(Vector3(BELLY_X, 14, -62), Vector3(BELLY_X, 14, -80), 7)
	# d) Niesen
	var throat: Array[PuddingThings.Echo] = []
	for i in 8:
		var a := TAU * i / 8.0
		throat.append(_echo(Vector2(90.5 + cos(a) * 4.6, 16 + sin(a) * 5.5)))
	for e in throat: # erst wach, wenn man wirklich davor steht
		e.asleep = true
	_throat = throat
	nose = PuddingThings.Bell.new()
	nose.tone = Color(1, 0.4, 0.5)
	nose.position = Vector3(BELLY_X, 16, -93.5)
	nose.rotation.y = PI / 2
	add_child(nose)
	nose.rung.connect(func() -> void:
		if -player.global_position.z > 83.0:
			_sneeze(throat))


func _vein(s0: float, s1: float, y0: float, y1: float) -> void:
	_part(s0, s1, y0, y1, BELLY, BELLY_X)


func _part_belly(s0: float, s1: float, y0: float, y1: float) -> void:
	_part(s0, s1, y0, y1, BELLY.darkened(0.2), BELLY_X)


func _belly_door(s: float, y0: float, y1: float) -> PuddingThings.Shutter:
	var d := _shutter(Vector3(BELLY_X - 1.8, (y0 + y1) / 2, -s), Vector3(7, y1 - y0, 1.0))
	belly_doors.append(d)
	return d


func _echo(at: Vector2) -> PuddingThings.Echo:
	var e := PuddingThings.Echo.new()
	e.position = Vector3(BELLY_X, at.y, -at.x)
	add_child(e)
	return e


func _tickle(at: Vector2, door: PuddingThings.Shutter) -> void:
	var b := PuddingThings.Bell.new()
	b.tone = Color(1, 0.35, 0.6)
	b.need = 0.55
	b.position = Vector3(BELLY_X, at.y, -at.x)
	b.rotation.y = PI / 2
	add_child(b)
	b.rung.connect(func() -> void:
		Juice.add_shake(0.35)
		door.unlock())


func _swallow() -> void:
	_swallowing = true
	player.frozen = true
	Sfx.play("puff", 0.5, 0.0)
	await Game.veil(false, 0.35)
	player.place(Vector3(BELLY_X, 14, -3))
	camera.snap()
	await get_tree().create_timer(0.15).timeout
	player.frozen = false
	_swallowing = false
	await Game.veil(true, 0.35)
	hud.say("Im Gummiwal", 2.0)


func _sneeze(ring: Array[PuddingThings.Echo]) -> void:
	if riding or _swallowing:
		return
	_swallowing = true
	for e in ring:
		e.pulsed(e.global_position, 1.0)
	Juice.add_shake(0.7)
	player.frozen = true
	await get_tree().create_timer(0.7).timeout
	Sfx.play("boom", 1.6, 0.0)
	Sfx.play("puff", 0.6, 2.0)
	await Game.veil(false, 0.25)
	_start_ride()
	_swallowing = false
	await Game.veil(true, 0.4)


## Erster Auftritt: springt vor dem Ofen aus dem Becken und schwimmt dann an seinen Platz.
func _first_jump() -> void:
	var rest := whale.position
	whale.swim([Vector3(8, 16, -84), Vector3(5, 26, -66), Vector3(0, 44, -48), Vector3(-5, 24, -32), Vector3(-6, 6, -20)] as Array[Vector3], 17.0)
	whale.landed.connect(func() -> void:
		if not riding:
			whale.position = rest
			whale.rotation = Vector3.ZERO, CONNECT_ONE_SHOT)


# --- 8 Walritt ---

func _start_ride() -> void:
	var pts: Array[Vector3] = [Vector3(0, 14, -240), Vector3(8, 20, -258), Vector3(-4, 24, -276), Vector3(0, 33, -290), Vector3(3, 42, -302), Vector3(0, 33, -315), Vector3(0, 24, -328), Vector3(0, 16, -345)]
	whale.swim(pts, 9.5)
	whale.global_position = pts[0]
	riding = true
	_side = 0.0
	_hop = 0.0
	player.frozen = true
	(player.form as DiveForm).held = true
	camera.stage = _ride_view
	for i in 14:
		var at := whale.path.sample_baked(whale.path.get_baked_length() * (0.1 + i * 0.05), true)
		coin(at + Vector3(sin(i * 0.8) * 2.4, 5.4, 0))
	hud.say(Hud.keys("Links, rechts und {jump}: Taler schnappen"), 2.5)


func _ride_view(_delta: float) -> Transform3D:
	var at := whale.global_position
	var from := at + Vector3(13.0, 9.0, 15.0) + whale.global_basis.z * -4.0
	return Transform3D(Basis.IDENTITY, from).looking_at(at + Vector3(0, 3.0, -4.0), Vector3.UP)


func _ride(delta: float) -> void:
	var ax := Input.get_axis("left", "right")
	_side = clampf(_side + ax * 7.0 * delta, -3.4, 3.4)
	if _hop <= 0.0 and Input.is_action_just_pressed("jump"):
		_hop_v = 9.0
		Sfx.play("jump")
	_hop_v -= 22.0 * delta
	_hop = maxf(_hop + _hop_v * delta, 0.0)
	player.velocity = Vector3.ZERO
	player.global_position = whale.back(-_side) + Vector3.UP * _hop
	player.visual.basis = Basis.looking_at(whale.global_basis.z * Vector3(1, 0, 1) + Vector3(0, 0, 0.001), Vector3.UP)
	if whale.progress() > 0.88 or whale.path == null:
		riding = false
		player.frozen = false
		(player.form as DiveForm).held = false
		camera.stage = Callable()
		player.place(BOSS + Vector3(0, 0, 16))
		player.velocity = Vector3(0, 0, -6)


# --- 9 Baron Blubber ---

func _boss_lagoon() -> void:
	boss = Blubber.new()
	boss.center = BOSS
	boss.position = BOSS + Vector3(0, 0, -8)
	add_child(boss)
	_boss_zone = ViewZone.new(ViewZone.Kind.WATCH, Vector3(52, 14, 44), 10.0)
	_boss_zone.position = BOSS
	_boss_zone.subject = boss
	_boss_zone.wide = 62.0
	add_child(_boss_zone)
	for i in 5:
		var e := PuddingThings.Echo.new()
		var a := TAU * i / 5.0
		e.position = BOSS + Vector3(cos(a), 0, sin(a)) * 11.0
		e.asleep = true
		add_child(e)
		boss.echoes.append(e)
	var ring := PackedVector3Array()
	for k in 60:
		ring.append(Vector3(cos(TAU * k / 60.0), 0, sin(TAU * k / 60.0)) * 20.5)
	Kit.candy(self, Kit.tube(ring, 0.6, 10, true), Color(1, 0.8, 0.3), BOSS + Vector3.DOWN * 1.0, {"glow": 0.4})
	var isle := island(Vector3(0, TOP + 0.6, -386), 8.0, {"tone": 1, "depth": 4.0})
	boss.hit.connect(func(left: int) -> void: hud.boss_bar("Baron Blubber", left, Blubber.LIVES))
	boss.beaten.connect(func() -> void:
		_boss_zone.on = false
		Music.jingle("win")
		hud.announce("Baron Blubber ist geplatzt!", 2.5)
		coins(BOSS + Vector3(0, 0, -14), Vector3(0, TOP - 2, -374), 6)
		finish_at(isle.position + Vector3(0, 0, -1), isle))


func _run_boss() -> void:
	if boss.state == Blubber.State.GONE:
		return
	if boss.state == Blubber.State.SLEEP and _boss_zone.holds(player.global_position) and not player.dead:
		boss.wake()
		hud.boss_bar("Baron Blubber", boss.lives, Blubber.LIVES)
	if boss.state != Blubber.State.SLEEP and not player.dead:
		var off := player.global_position - BOSS
		off.y = 0.0
		if off.length() > 19.5:
			player.global_position -= off.normalized() * (off.length() - 19.5)


# --- Ablauf ---

func started() -> void:
	super()
	hud.total = total
	_stations = [
		[-33.0, Vector3(0, 19, -38)], [-111.0, Vector3(0, 18, -112)], [-166.0, Vector3(0, 19.5, -165)],
		[-183.5, Vector3(0, 15.6, -185)], [-197.5, Vector3(0, 28.6, -198.5)], [-213.0, Vector3(0, 21, -215)],
	]
	player.defeated.connect(func() -> void:
		player_lost.emit()
		if boss.state != Blubber.State.GONE and boss.state != Blubber.State.SLEEP:
			boss.again())


func _mark(pos: Vector3) -> void:
	player.checkpoint = pos
	player.heal()
	hud.announce("Checkpoint!", 1.0)
	Sfx.play("ready", 0.8, -8.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if player == null:
		return
	if riding:
		_ride(delta)
		return
	var me := player.global_position
	var form := player.form as DiveForm
	if not _shown_whale and me.z < 27.0 and me.z > 4.0: # der Wal zeigt sich, lange bevor man ihn trifft
		_shown_whale = true
		_first_jump()
	var zone := ViewZone.at(me)
	help = HELP if zone == null else HELP_ZONE
	_help_along(delta)
	if not player.dead and Water.here(me) == null and me.y < TOP - 5.0 or form == null and Water.here(me, 2.0) != null and player.visible:
		if not player.dead:
			player._fell()
		return
	if form == null or player.dead:
		return
	var inside := me.x > 100.0
	if not inside:
		# Schluchtwände
		var w := canyon(me.z).x + 1.0
		if form.swimming and absf(me.x) > w:
			player.global_position.x = lerpf(me.x, clampf(me.x, -w, w), 0.3)
		if _station + 1 < _stations.size() and me.z < float(_stations[_station + 1][0]):
			_station += 1
			_mark(_stations[_station][1])
		_bring_pearls(me)
		if arena_wave >= 0:
			_run_arena(delta)
		if not _swallowing and (me + Vector3.UP).distance_to(whale.mouth()) < 4.0:
			_mark(whale.mouth() + Vector3(0, 0, 8))
			_swallow()
		if me.z < BOSS.z + 24.0:
			if player.checkpoint.z > BOSS.z + 20.0:
				_mark(BOSS + Vector3(0, 0, 16))
			_run_boss()
	else:
		for e in _throat:
			e.asleep = -me.z < 83.0
		for i in belly_doors.size():
			var spots := [22.0, 52.0, 82.0]
			if -me.z > spots[i] + 1.5 and (player.checkpoint.x < 100.0 or -player.checkpoint.z < spots[i]):
				_mark(Vector3(BELLY_X, 14, -spots[i] - 2.5))


func _bring_pearls(me: Vector3) -> void:
	if gate.open or me.distance_to(gate.position) > 15.0:
		return
	var placed := 0
	for i in 3:
		if pearls[i].follow >= 0 and pearls[i].slot == null:
			pearls[i].slot = gate_slots[i]
			Sfx.play("ready", 1.5, -6.0)
		placed += 1 if pearls[i].slot else 0
	if placed == 3:
		get_tree().create_timer(0.8).timeout.connect(gate.unlock)


# --- Hilfe, wenn man hängt ---

const TEXT_AFTER := 10.0
const GUIDE_AFTER := 16.0


## Nach zehn Sekunden ohne Fortschritt steht der nächste Schritt da, danach zeigt ihn der Goldfisch.
func _help_along(delta: float) -> void:
	var was := stage
	_find_stage()
	stage_time = 0.0 if stage != was else stage_time + delta
	if stage == "" or player.dead or player.frozen or riding:
		guide.rest()
		return
	if stage_time > TEXT_AFTER:
		help = stage_text
		_shown = 0.0
	if stage_time > GUIDE_AFTER and stage_goal != Vector3.INF:
		guide.lead(stage_goal, delta)
	else:
		guide.rest()


func _step(what: String, goal: Vector3, text: String) -> void:
	stage = what
	stage_goal = goal
	stage_text = text


func _find_stage() -> void:
	var me := player.global_position
	stage = ""
	if player.form == null:
		if me.z < 28.0:
			_step("ofen", oven.global_position + Vector3.UP * 2.0, "Spring in den Ofen")
		return
	if me.x > 100.0:
		_belly_stage()
	elif me.z > -16.0 and is_instance_valid(demo_glass) and not demo_glass.gone:
		_step("lagune", Vector3(0, 24, -10), "Tauch ab, den Talern nach")
	elif me.z > -32.0 and is_instance_valid(first_glass) and not first_glass.gone:
		_step("glas", Vector3(0, 24, -17.5) if me.z > -15.5 else first_glass.position, "Schwimm nah ans Glas und drück {stomp}: Die Druckwelle zerbricht es")
	elif me.z > -110.0:
		_reef_stage(me)
	elif me.z > -167.0:
		_step("strom", Vector3(0, 19.5, -170), "Lass dich vom Strom tragen")
	elif me.z > -212.0:
		_house_stage(me)
	elif me.z > BOSS.z + 24.0:
		if arena_wave < 0:
			_step("wal", whale.mouth(), "Schwimm dem Wal ins offene Maul")
		else:
			_step("arena", Vector3.INF, "Stoß die Quallen mit {stomp} in die Stacheln oder ineinander")
	elif boss.state == Blubber.State.GONE:
		_step("ziel", goal_at if goal_at != Vector3.INF else Vector3(0, TOP, -374), "Tauch auf und spring auf die Insel zur Torte")
	elif boss.state == Blubber.State.LEAK:
		_step("rammen%d" % boss.lives, Vector3.INF, "Jetzt rammen: {whirl}")
		stage_time = TEXT_AFTER + 1.0 # sofort sagen, das Fenster ist kurz
	else:
		_step("boss%d%d" % [boss.lives, boss.gas], Vector3.INF, "{stomp}, wenn ein Stachelbonbon nah ist: Es fliegt zurück")


func _reef_stage(me: Vector3) -> void:
	var best := -1
	for i in 3:
		if pearls[i].follow < 0 and (best < 0 or me.distance_to(pearls[i].position) < me.distance_to(pearls[best].position)):
			best = i
	if best < 0:
		_step("tor%s" % gate.open, gate.position, "Das Tor ist offen" if gate.open else "Bring die drei Perlen zum Tor")
		return
	var text: String = ["Die Perle steckt in der Muschel: {stomp} öffnet sie", "Die Perle liegt unter Glas: {stomp} zerbricht es", "Die Fische lassen dich nicht durch: {stomp} verscheucht sie"][best]
	_step("perle%d" % pearls_held, pearls[best].position, text) # zählt neu, sobald eine Perle geholt ist


func _house_stage(me: Vector3) -> void:
	var i := 0 if me.z > -182.5 else (1 if me.z > -196.5 else 2)
	var doors := [Vector3(0, 15.8, -184), Vector3(0, 28.7, -198), Vector3(0, 21.2, -214)]
	if berries[i].socket.full:
		_step("tuer%d" % i, doors[i], "Die Tür ist offen")
		return
	var way := (berries[i].socket.position - berries[i].position).normalized()
	_step("beere%d" % i, berries[i].position - way * 3.0, "Schwimm hinter die Beere und stoß sie mit {stomp} in den goldenen Ring")


func _belly_stage() -> void:
	var s := -player.global_position.z
	var spots := [22.0, 52.0, 82.0]
	for i in 3:
		if s > spots[i] + 0.6:
			continue
		if belly_doors[i].open:
			_step("offen%d" % i, belly_doors[i].position + Vector3(1.8, 0, -3), "Schnell durch das Tor!" if i == 2 else "Das Tor ist offen")
			if i == 2:
				stage_time = TEXT_AFTER + 1.0
		elif i == 1 and not loose.socket.full:
			var way := (loose.socket.position - loose.position).normalized()
			_step("luecke", loose.position - way * 3.0, "In der Kette fehlt eine Perle: Stoß die lila Beere mit {stomp} in den Ring")
		else:
			var first: Vector3 = [Vector3(BELLY_X, 19, -11), Vector3(BELLY_X, 13, -30), Vector3(BELLY_X, 20, -58)][i]
			_step("kette%d" % i, first, ["{stomp} bei den lila Perlen: Sie geben den Stoß weiter", "Jetzt die ganze Kette anstoßen: {stomp}", "{stomp} an der ersten Perle, dann sofort losschwimmen"][i])
		return
	_step("nase", nose.position + Vector3(0, 0, 4), "Kitzle den Wal mit {stomp}")


# --- Bausteine ---

func _glass(at: Vector3, area: Vector3, prompt := false) -> PuddingThings.Glass:
	var g := PuddingThings.Glass.new(area)
	g.prompt = prompt
	g.position = at
	add_child(g)
	return g


func _shutter(at: Vector3, area: Vector3) -> PuddingThings.Shutter:
	var s := PuddingThings.Shutter.new(area)
	s.position = at
	add_child(s)
	return s


func _pearl(at: Vector3, tone: Color) -> PuddingThings.Pearl:
	var o := PuddingThings.Pearl.new()
	o.tone = tone
	o.position = at
	add_child(o)
	pearls.append(o)
	o.taken.connect(func() -> void:
		o.follow = pearls_held
		pearls_held += 1
		hud.announce("Perle %d / 3" % pearls_held, 1.3))
	return o


func _bubble(at: Vector3) -> void:
	var b := DiveThings.Bubble.new()
	b.position = at
	add_child(b)


func _fish(at: Vector3) -> void:
	var f := DiveThings.Fish.new()
	f.position = at
	add_child(f)


func _spikes(at: Vector3) -> DiveThings.Spikes:
	var s := DiveThings.Spikes.new()
	s.position = at
	add_child(s)
	return s


func _qualle(at: Vector3) -> Qualle:
	var q := Qualle.new(ground)
	foe(q, Vector3.ZERO)
	q.position = at
	q._home = at
	return q


func _clam(at: Vector3, worth: int) -> DiveThings.Clam:
	var c := DiveThings.Clam.new()
	c.position = Vector3(at.x, floor_at(at.x, at.z) - 0.1, at.z)
	add_child(c)
	total += worth
	var above := c.position + Vector3.UP * 2.0
	c.opened.connect(func() -> void:
		for i in worth:
			_drop_coin(above + Vector3(cos(TAU * i / worth), 0.3, sin(TAU * i / worth)) * 1.2, null))
	return c


func _rock(at: Vector3, r: float, tall: float, color: Color) -> void:
	var body := PuddingThings.solid(self, Vector3(r * 1.5, tall, r * 1.5))
	body.position = at + Vector3.UP * tall / 2
	Kit.candy(self, Kit.cyl(r * 0.55, r, tall), color, at + Vector3.UP * tall / 2, {"rough": 0.15, "glow": 0.2})


## Querwand mit quadratischer Öffnung.
func _bulkhead(z: float, y: float, hole: float, half: float) -> void:
	var h := hole / 2
	var c := Color(0.95, 0.65, 0.4)
	box(Vector3(0, (y - h) / 2, z), Vector3(half * 2, y - h, 2), c)
	box(Vector3(0, (y + h + TOP + 6) / 2, z), Vector3(half * 2, TOP + 6 - y - h, 2), c)
	for x: float in [-1.0, 1.0]:
		box(Vector3(x * (h + half) / 2, y, z), Vector3(half - h, hole, 2), c)
