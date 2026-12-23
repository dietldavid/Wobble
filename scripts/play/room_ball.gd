class_name RoomBall
extends Room
## Testraum Bonbonkugel: Abfahrt, Tal mit Kegeln und Keksmauern, Bahn mit Looping zum Ziel.

const VALLEY := 0.0

var ground: Hills
var loop: Track


func _init() -> void:
	super()
	key = "raum_kugel"
	form_kind = BallForm
	look_name = "wiese"
	song = "wiese"
	title = "Bonbonkugel"
	subtitle = "Spring in den Ofen und roll los"
	help = "{whirl} Schwungstoß    {stomp} Aufprall, am Hang schneller    {jump} Sprung"
	spawn = Vector3(0, 17.5, 72)


## Höhe des Geländes: Startkuppe, Abfahrt mit Buckel, Tal, Gegenhang; Seiten hochgezogen.
static func shape(x: float, z: float) -> float:
	var h := 16.0 * smoothstep(8.0, 54.0, z)
	h += 1.7 * exp(-pow((z - 30.0) / 4.5, 2.0)) * smoothstep(17.0, 8.0, absf(x))
	h += 11.0 * smoothstep(-42.0, -72.0, z)
	var side := maxf(absf(x) - 24.0, 0.0) / 12.0
	return h + side * side * 11.0


func build() -> void:
	look.add_backdrop(Vector3(0, 0, -10), 100, 160, 26, 5)
	ground = hills(Vector3.ZERO, Vector2(74, 160), shape, Color(0.4, 0.86, 0.14), Color(0.04, 0.36, 0.06))
	put_oven(ground, Vector3(0, 15.9, 65))
	gate_home(Vector3(-9, 15.9, 70), 1.1)
	for at: Vector2 in [Vector2(-7, 48), Vector2(7, 40), Vector2(0, 20), Vector2(-14, 10), Vector2(14, 12), Vector2(-18, -14), Vector2(3, -8), Vector2(18, -20)]:
		var c := BallThings.Crumbs.new()
		c.position = Vector3(at.x, shape(at.x, at.y), at.y)
		add_child(c)
	for z: float in [44.0, 38.0, 32.0, 26.0]: # Talerspur die Abfahrt hinunter
		coins(Vector3(-2, 0, z), Vector3(2, 0, z), 3, 0.0, ground)
	# Kegel
	for i in 6:
		var row := 0 if i == 0 else (1 if i < 3 else 2)
		var x := [0.0, -1.3, 1.3, -2.6, 0.0, 2.6][i] as float
		foe(Gummidrop.new(ground, 3.0 + i * 0.4), Vector3(-10 + x, 0, -6 - row * 2.4))
	# Mauern: dünne geht immer, dicke braucht Tempo oder Größe
	_wall(Vector3(-16, 0, -30), 10.0, "Tempo")
	_wall(Vector3(0, 0, -30), 21.0, "mehr Tempo")
	_wall(Vector3(16, 0, -30), 34.0, "Tempo und Größe")
	# Bahn: Anlauf, Looping, Steilkurve, hinauf zum Ziel
	loop = Track.new()
	loop.start(Vector3(9, 0.12, 8), 0.0).bend(12.0).bend(29.0, 0.0, TAU, 0.0, 6.5).bend(6.0)
	loop.aim(8.0, 0.42).bend(8.0).bend(30.0, PI * 0.5, 0.0, -0.55).aim(8.0, 0.0).bend(8.0)
	add_child(loop)
	var out := loop.tip()
	var ahead := Vector3(-sin(loop.heading()), 0, -cos(loop.heading()))
	var isle := island(out + ahead * 13.0 + Vector3.DOWN * 1.6, 10.0, {"tone": 0})
	finish_at(isle.position + ahead * 3.0, isle)
	coin_ring(isle.position, 5.0, 10, isle)


func _wall(pos: Vector3, power: float, text: String) -> void:
	var w := BallThings.Wall.new(power, 7.5, 4.0)
	w.position = pos
	add_child(w)
	PlayThings.sign_at(w, text, Vector3(0, 5.2, 0), 60, Color.WHITE)
	w.broken.connect(func() -> void:
		for i in 6:
			_drop_coin(pos + Vector3((i - 2.5) * 1.1, 0.8, -4), ground))
