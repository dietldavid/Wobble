class_name Level1
extends Level
## Wackelwiese: laufen, springen, schweben, stampfen, erster Wellensprung.

var _d: JellyIsland
var _g: JellyIsland
var _i: JellyIsland
var _f: JellyIsland
var _mover: Cookie


func _init() -> void:
	id = "level1"
	title = "Wackelwiese"
	subtitle = "Der Erdbeerboden"
	look_name = "wiese"
	song = "wiese"
	spawn = Vector3(0, 0.6, 9)


func build() -> void:
	look.add_backdrop(Vector3(-12, 0, -110), 85, 150, 30, 7, Vector3(1, 1, 1.5))

	# A: ankommen, laufen, erster Hüpfer auf weiche Blöcke
	var a := island(Vector3.ZERO, 15.0, {"tone": 0, "bumps": 0.07, "clear": 6.0})
	coins(Vector3(0, 0, 4), Vector3(0, 0, -11), 6, 0.0, a)
	block(a, Vector3(-7, 0, -3), 1.6, 1.0, Color(1, 0.8, 0.86))
	block(a, Vector3(-9.8, 0, -5.2), 1.6, 2.1, Color(1, 0.93, 0.7))
	coin(Vector3(-7, 1.9, -3))
	coins(Vector3(-9.8, 2.1, -5.7), Vector3(-9.8, 2.1, -4.7), 2)
	jar(a, Vector3(7, 0, -2))
	jar(a, Vector3(8.4, 0, -4))
	decorate(a, ["lolly", "drop", "bear", "cane"], 12, 3)
	hint(Vector3(0, 0, 9), "{move} Laufen     {look} Umsehen", 5.0)
	hint(Vector3(-5, 0, -1), "{jump} Springen", 4.5)
	hint(Vector3(7, 0, -2), "{whirl} Schneebesen", 3.5)
	# Versteck 1: hinter dem Start
	var back := island(Vector3(3, 0.6, 26), 3.6, {"tone": 2, "grass": 2.0, "bumps": 0.02})
	konditor(back.position + Vector3(0, 0, 1))
	coins(Vector3(1, 0.8, 16.5), Vector3(2.4, 1.0, 21.5), 3, 0.9)

	# B, C: Lücken, dann eine zum Schweben
	var b := island(Vector3(0, 0, -27.5), 9.0, {"tone": 1})
	coins(Vector3(0, 0.2, -14.5), Vector3(0, 0.2, -19), 3, 1.0)
	decorate(b, ["cream", "lolly", "strawberry"], 6, 4)
	hint(Vector3(0, 0, -11), "{jump} Springen", 4.0)
	var c := island(Vector3(10, 1.2, -46), 8.0, {"tone": 2})
	coins(Vector3(4, 0.4, -34.5), Vector3(6.5, 1.4, -39.5), 3, 1.0)
	coin_ring(c.position, 4.0, 6, c)
	decorate(c, ["cane", "drop"], 5, 5)
	hint(Vector3(7, 1.2, -51), "{jump} halten: Schweben", 5.0)

	# D: Stampfwiese. Der Weg geht nach oben - nur eine Welle hilft.
	_d = island(Vector3(0, 1.2, -78), 17.0, {"tone": 0, "bumps": 0.06, "clear": 9.0})
	coins(Vector3(7.2, 1.2, -53.5), Vector3(4.6, 1.2, -62), 5, 2.0)
	checkpoint(_d, Vector3(5, 0, 12.5))
	for k in 5:
		var ang := PI * (0.15 + 0.175 * k)
		jar(_d, Vector3(cos(ang) * 4.0, 0, sin(ang) * 4.0 + 2.0), k == 2)
	hint(Vector3(0, 1.2, -73), "{stomp} Stampfen", 6.0)
	hint(Vector3(0, 1.2, -82), "{stomp} Stampfen, der Welle nachlaufen, auf dem goldenen Kamm {jump}", 8.0)
	coins(Vector3(0, 1.2, -79), Vector3(0, 1.2, -86), 4, 0.0, _d)
	coins(Vector3(0, 3.0, -87.5), Vector3(0, 5.6, -91), 3)
	cookie(Vector3(0, 5.2, -93.5), 2.8)
	decorate(_d, ["drop", "lolly", "bear", "cream", "cane"], 14, 6)
	# Versteck 2: oben auf dem Marshmallowturm
	block(_d, Vector3(-9.5, 0, 6), 1.6, 1.3, Color(1, 0.8, 0.86))
	block(_d, Vector3(-12, 0, 3.4), 1.6, 2.7, Color(0.75, 0.9, 1))
	block(_d, Vector3(-12.4, 0, -0.6), 1.6, 4.1, Color(1, 0.93, 0.7))
	konditor(_d.position + Vector3(-12.4, 4.2, -0.6))

	# E: erste Gummidrops
	var e := island(Vector3(0, 5.2, -110), 12.0, {"tone": 1, "clear": 5.0})
	checkpoint(e, Vector3(-4.5, 0, 8.5))
	_gummi(e, Vector3(-3, 0, -4), 1.6)
	_gummi(e, Vector3(5, 0, -3), 2.6)
	coin_ring(e.position, 6.0, 8, e)
	decorate(e, ["strawberry", "lolly", "drop"], 8, 7)

	# F: Pudding-Trampolin
	_f = island(Vector3(-18, 5.2, -127), 8.5, {"tone": 2})
	coins(Vector3(-8, 5.4, -118.5), Vector3(-11.5, 5.4, -121.5), 3, 1.0)
	pudding(_f, Vector3(-3, 0, -3))
	coins(Vector3(-21, 7.0, -130), Vector3(-21, 10.6, -130), 4)
	hint(_f.position, "Draufhüpfen! Mit {stomp} geht es noch höher", 6.0)
	decorate(_f, ["cane", "cream"], 5, 8)
	# Versteck 3: Trampolin mit Stampfer
	cookie(Vector3(-15.5, 13.2, -128), 2.0)
	konditor(Vector3(-15.5, 13.3, -128))

	# G: Keksknacker
	_g = island(Vector3(-30, 10.2, -144), 11.0, {"tone": 0, "clear": 6.0})
	checkpoint(_g, Vector3(6, 0, 5))
	foe(Knacker.new(_g), Vector3(-2, 0, -4))
	hint(_g.position, "Harte Schale: erst mit {stomp} umwerfen", 9.0)
	coin_ring(_g.position + Vector3(0, 0, -1), 5.0, 6, _g)
	decorate(_g, ["bear", "drop", "lolly"], 8, 9)

	# H: fahrender Keks
	_mover = mover(Vector3(-30, 10.2, -159), Vector3(-30, 10.2, -171), 2.6, 2.6, 1.4)
	coins(Vector3(-30, 10.4, -161), Vector3(-30, 10.4, -169), 4)
	var step := cookie(Vector3(-30, 11.0, -178.5), 2.4)
	# Versteck 4: weiter Schwebesprung zur Seite
	cookie(Vector3(-45, 11.4, -180), 2.2)
	konditor(Vector3(-45, 11.5, -180))
	coins(step.position + Vector3(-4, 0.8, 0), Vector3(-42, 11.6, -180), 4, 1.2)

	# I: Finale mit Stampfkuchen, allen Gegnern und hoher Terrasse
	_i = island(Vector3(-30, 10.2, -202), 18.0, {"tone": 2, "bumps": 0.06, "clear": 9.0})
	checkpoint(_i, Vector3(7, 0, 13))
	thumper(_i, Vector3(0, 0, 0), 3.4, 1.4)
	_gummi(_i, Vector3(-9, 0, -4), 1.2)
	_gummi(_i, Vector3(9, 0, -5), 2.2)
	foe(Knacker.new(_i), Vector3(-7, 0, 5))
	coin_ring(_i.position, 10.0, 14, _i)
	coins(Vector3(-30, 12.0, -217), Vector3(-30, 15.6, -222), 4)
	decorate(_i, ["lolly", "bear", "drop", "strawberry", "cane"], 14, 10)
	var j := island(Vector3(-30, 14.4, -232), 9.5, {"tone": 0, "clear": 4.0})
	decorate(j, ["cane", "cream", "lolly"], 8, 11)
	goal(j, Vector3(0, 0, -2))
	# Versteck 5: hinter dem Ziel nach unten
	var low := island(Vector3(-30, 9.6, -250), 3.6, {"tone": 1, "grass": 2.0})
	konditor(low.position)
	coins(Vector3(-30, 14.0, -243), Vector3(-30, 11.4, -247), 3)


func _gummi(on: JellyIsland, at: Vector3, wait: float) -> void:
	foe(Gummidrop.new(on, wait), at)


func route() -> Array:
	return [
		["walk", Vector3(0, 0, -11)], ["jump", Vector3(0, 0, -23)], ["jump", Vector3(9, 1.2, -43)],
		["jump", Vector3(2, 1.2, -68)], ["wave", Vector3(0, 1.2, -77), Vector3(0, 5.2, -93.5)],
		["jump", Vector3(0, 5.2, -103)], ["fight", 12.0], ["jump", Vector3(-15, 5.2, -123)],
		["bounce", Vector3(-21, 5.2, -130), Vector3(-26, 10.2, -139)], ["fight", 14.0],
		["mover", _mover, 0, Vector3(-30, 10.2, -153)], ["jump_from_mover", _mover, 1, Vector3(-30, 11.0, -178.5)],
		["jump", Vector3(-30, 10.2, -188)], ["fight", 16.0],
		["wave", Vector3(-24, 10.2, -206), Vector3(-29, 14.4, -226)], ["walk", Vector3(-30, 14.4, -232)],
	]


func secrets() -> Array:
	var d := _d.position
	return [
		[Vector3(1, 0, 10), [["jump", Vector3(3, 0.6, 26)]]],
		[d + Vector3(-6, 0, 9), [["jump", d + Vector3(-9.5, 1.3, 6)], ["jump", d + Vector3(-12, 2.7, 3.4)], ["jump", d + Vector3(-12.4, 4.1, -0.6)]]],
		[_f.position + Vector3(2, 0, 2), [["stomp_bounce", Vector3(-21, 5.2, -130), Vector3(-15.5, 13.2, -128)]]],
		[Vector3(-30, 11.0, -178.5), [["jump", Vector3(-45, 11.4, -180)]]],
		[Vector3(-35, 14.4, -235), [["jump", Vector3(-30, 9.6, -250)]]],
	]
