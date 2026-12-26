class_name RoomKipp
extends Room
## Probe für „Das Meer kippt“: vier kleine Becken hintereinander. Der Weg führt erst unter
## einem Damm durch, dann über Fontänen, dann über einen Fischzug, dann über eine eigene Woge.
## Das letzte Becken ist zugleich Spielwiese mit hohen Türmen.

const TOP := 24.0
const DEEP := 14.0
const HALF := 18.0
const DAM := 9.1 ## Damm samt Kante 9,4 m: höher als Wellensprung (6,2 m) und Sprung aus dem Schub-Ritt (8,5 m)
const HOLE_Y := TOP - 8.0
const WALL := Color(0.98, 0.45, 0.6)
const RIM := Color(1.0, 0.9, 0.8)

var seas: Array[Sea] = []
var geysers: Array[TipThings.Geyser] = []
var train: TipThings.Train
var _stage := 0


func _init() -> void:
	super()
	key = "raum_kipp"
	form_kind = DiveForm
	look_name = "pudding"
	song = "pudding"
	title = "Das Meer kippt"
	subtitle = "Lauf über die Haut zum Ofen"
	spawn = Vector3(0, TOP + 1.6, 16)


static func floor_at(x: float, z: float) -> float:
	return 1.2 * sin(x * 0.2) * cos(z * 0.17) + 4.5 * smoothstep(12.0, 18.0, absf(x))


func _sea(z0: float, z1: float, starts_solid := false) -> Sea:
	var s := Sea.new(Vector3(HALF * 2.0, DEEP, z0 - z1), starts_solid)
	s.position = Vector3(0, TOP, (z0 + z1) / 2.0)
	add_child(s)
	seas.append(s)
	return s


## Damm quer durchs Becken; mit hole bleibt unten ein Durchgang.
func _dam(z: float, hole := false) -> void:
	var wide := HALF * 2.0 + 8.0
	var top := TOP + DAM
	var bottom := TOP - DEEP - 2.0
	if hole:
		box(Vector3(0, (top + HOLE_Y + 3.0) / 2.0, z), Vector3(wide, top - HOLE_Y - 3.0, 3), WALL)
		box(Vector3(0, (HOLE_Y - 3.0 + bottom) / 2.0, z), Vector3(wide, HOLE_Y - 3.0 - bottom, 3), WALL)
		for x: float in [-1.0, 1.0]:
			box(Vector3(x * (wide / 4.0 + 1.5), HOLE_Y, z), Vector3(wide / 2.0 - 3.0, 6, 3), WALL)
		var hoop := PackedVector3Array()
		for k in 40:
			hoop.append(Vector3(cos(TAU * k / 40.0), sin(TAU * k / 40.0), 0) * 3.4)
		Kit.candy(self, Kit.tube(hoop, 0.3, 10, true), Color(1, 0.8, 0.2), Vector3(0, HOLE_Y, z + 1.6), {"glow": 1.4})
	else:
		box(Vector3(0, (top + bottom) / 2.0, z), Vector3(wide, top - bottom, 3), WALL)
	box(Vector3(0, top + 0.15, z), Vector3(wide + 0.4, 0.3, 3.6), RIM)


func build() -> void:
	look.add_backdrop(Vector3(0, 0, -70), 130, 190, 22, 9)
	hills(Vector3(0, TOP - DEEP, -72), Vector2(HALF * 2.0 + 2.0, 172), floor_at, Color(0.5, 0.3, 0.9), Color(0.12, 0.03, 0.4))
	for x: float in [-1.0, 1.0]:
		box(Vector3(x * (HALF + 1.5), TOP - DEEP / 2.0 + 0.2, -72), Vector3(3, DEEP + 3.6, 172), WALL)
		box(Vector3(x * (HALF + 1.5), TOP + 2.15, -72), Vector3(3.4, 0.3, 172), RIM)
	box(Vector3(0, TOP - DEEP / 2.0 - 1.0, 12.0), Vector3(HALF * 2.0 + 6.0, DEEP + 1.6, 6), WALL)
	_sea(9.0, -32.0, true)
	_sea(-32.0, -72.0)
	_sea(-72.0, -112.0)
	_sea(-112.0, -157.0)
	_first()
	_second()
	_third()
	_last()


# --- 1 Über die Haut zum Ofen, dann unter dem Damm durch ---

func _first() -> void:
	var a := island(Vector3(0, TOP + 0.6, 17), 7.5, {"tone": 0, "depth": 5.0, "clear": 4.0})
	gate_home(Vector3(-5, TOP + 0.6, 19), 2.4)
	coins(Vector3(0, TOP + 0.5, 7), Vector3(0, TOP + 0.5, 1), 4)
	var b := island(Vector3(0, TOP + 0.7, -7), 5.5, {"tone": 1, "depth": 4.0, "clear": 5.0})
	put_oven(b, Vector3(0, 0, -1))
	_dam(-30.5, true)
	coins(Vector3(0, TOP - 3.0, -16), Vector3(0, HOLE_Y - 0.8, -27), 6)
	coins(Vector3(0, HOLE_Y - 0.8, -33), Vector3(0, TOP - 3.0, -40), 4)
	_floaters(seas[0], [Vector3(-9, 0, -16), Vector3(10, 0, -20)])
	PlayThings.sign_at(self, "Drunter durch!", Vector3(0, TOP + 3.2, -26.5), 130)
	a.name = "start"


func _floaters(s: Sea, spots: Array) -> void:
	for at: Vector3 in spots:
		var f := TipThings.Floater.new(s, Color.from_hsv(randf_range(0.93, 1.03), 0.8, 1.0))
		f.position = Vector3(at.x, TOP, at.z)
		add_child(f)


# --- 2 Fontänen: im richtigen Moment eine Treppe ---

func _second() -> void:
	var steps := [Vector3(-6, 0, -46.5), Vector3(-2.5, 0, -50.5), Vector3(2, 0, -54), Vector3(5, 0, -59), Vector3(1, 0, -63.5)]
	for i in steps.size():
		var g := TipThings.Geyser.new(seas[1])
		g.position = Vector3(steps[i].x, TOP, steps[i].z)
		g.shift = 0.65 * i
		add_child(g)
		geysers.append(g)
	_dam(-70.5)
	coins(Vector3(-6, TOP + DAM + 0.4, -70.5), Vector3(6, TOP + DAM + 0.4, -70.5), 5)
	_floaters(seas[1], [Vector3(9, 0, -46), Vector3(-11, 0, -60)])


# --- 3 Fischzug: ein Regenbogen über den Damm ---

func _third() -> void:
	train = TipThings.Train.new(seas[2], Vector3(-12, TOP, -93), Vector3(9, TOP, -127))
	add_child(train)
	_dam(-110.5)
	_floaters(seas[2], [Vector3(-9, 0, -84), Vector3(9, 0, -100), Vector3(-10, 0, -102)])


# --- 4 Eigene Woge, dazu Türme zum Austoben ---

func _last() -> void:
	_tower(Vector3(0, 0, -147), 5.0, 3.2, Color(0.35, 0.8, 0.9))
	var goal := cookie(Vector3(0, TOP + 5.15, -147), 3.4)
	finish_at(Vector3(0, TOP + 5.2, -147.5), goal)
	_tower(Vector3(-12, 0, -136), 8.2, 1.9, Color(0.7, 0.5, 1.0))
	coin_ring(Vector3(-12, TOP + 8.4, -136), 1.1, 6)
	_tower(Vector3(12, 0, -138), 11.0, 1.9, Color(1, 0.6, 0.25))
	coin_ring(Vector3(12, TOP + 11.2, -138), 1.1, 8)
	box(Vector3(0, TOP - DEEP / 2.0 + 0.2, -158.5), Vector3(HALF * 2.0 + 6.0, DEEP + 3.6, 3), WALL)
	_floaters(seas[3], [Vector3(-5, 0, -122), Vector3(6, 0, -128), Vector3(0, 0, -134)])


func _tower(at: Vector3, tall: float, half: float, tone: Color) -> void:
	var bottom := TOP - DEEP
	box(Vector3(at.x, (TOP + tall + bottom) / 2.0, at.z), Vector3(half * 2.0, TOP + tall - bottom, half * 2.0), tone)


# --- Ablauf ---

func started() -> void:
	super()
	hud.total = total


func _physics_process(delta: float) -> void:
	super(delta)
	if player == null or player.dead:
		return
	var me := player.global_position
	var now := 0
	for i in seas.size():
		if me.z < seas[i].position.z + seas[i].size.z / 2.0 - 1.0:
			now = i
	var say := _advice(now)
	if say != help:
		help = say
		_shown = 0.0
	if player.form == null and _still > 3.0:
		hud.hint(say)
	if now > _stage:
		_stage = now
		player.checkpoint = Vector3(0, TOP + 2.5, seas[now].position.z + seas[now].size.z / 2.0 - 5.0)
		hud.announce(["", "Fontänen: Warte auf den richtigen Moment", "Der Fischzug", "Mach dir selbst eine Woge"][now], 2.6)

## Der nächste Schritt an dieser Stelle, passend zum Zustand des Meers.
func _advice(now: int) -> String:
	var sea := seas[now]
	if player.form == null:
		return "Spring in den Ofen"
	if (player.form as DiveForm).charging:
		return "Loslassen: %s     {whirl} bricht ab" % ("flüssig" if sea.solid else "fest")
	var melt := "{stomp} halten und loslassen: wieder flüssig"
	match now:
		0:
			return "{stomp} halten und loslassen: Du brichst durch die Haut" if sea.solid else "Tauch durch den goldenen Ring    {jump} hoch    {whirl} Schub"
		1:
			return "Rauf auf die Fontänen!    Passt die Treppe nicht? " + melt if sea.solid else "{stomp} halten, und loslassen, wenn die Fontänen eine Treppe bilden"
		2:
			return "Rauf auf die Fische!    Passt es nicht? " + melt if sea.solid else "{stomp} halten, und loslassen, wenn die Fische bis zum Wasser reichen"
	return "Lauf auf deine Woge und spring!    " + melt if sea.solid else "Am Turm {stomp} halten: Deine Woge wächst.    Loslassen: Sie bleibt stehen"

