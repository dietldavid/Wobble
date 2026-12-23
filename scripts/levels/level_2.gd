class_name Level2
extends Level
## Puddingbecken: Schokolade bremst, Karamell klebt, Keks zerbricht, Wellen laufen über
## schwimmende Inseln.

const CHOCO := JellyIsland.Kind.CHOCOLATE
const CARAMEL := JellyIsland.Kind.CARAMEL


func _init() -> void:
	id = "level2"
	title = "Puddingbecken"
	subtitle = "Die Puddingmitte"
	look_name = "pudding"
	song = "pudding"
	spawn = Vector3(0, 0.6, 7)


func build() -> void:
	look.add_backdrop(Vector3(0, 0, -150), 80, 150, 32, 11, Vector3(1, 1, 1.9))

	var a := island(Vector3.ZERO, 13.0, {"tone": 0, "clear": 5.0})
	coins(Vector3(0, 0, 3), Vector3(0, 0, -10), 5, 0.0, a)
	jar(a, Vector3(-6, 0, -3))
	jar(a, Vector3(6, 0, -3))
	decorate(a, ["cream", "lolly", "strawberry", "drop"], 10, 21)

	# B: Schokolade gefahrlos kennenlernen
	var b := island(Vector3(0, 0, -26), 11.0, {"kind": CHOCO, "bob": 0.12})
	coin_ring(b.position, 5.5, 8, b)
	hint(Vector3(0, 0, -20), "Schokolade bremst - aber Wellen tragen dich: {stomp}", 9.0)
	prop("cupcake", b, Vector3(-8, 0, 1), Color(0.15, 0.6, 0.9), 1.0)
	prop("cupcake", b, Vector3(8, 0, -2), Color(1, 0.4, 0.6), 1.2)

	# C: lange Schokoladenzunge mit Stampfkuchen - goldene Wellen als Förderband
	var c := island(Vector3(0, 0, -59), 12.5, {"kind": CHOCO, "stretch": Vector2(1, 1.55), "bumps": 0.03})
	thumper(c, Vector3(0, 0, 13), 3.0, 1.4)
	foe(Spritzer.new(c), Vector3(0, 0, -14))
	coins(Vector3(3, 0, -49), Vector3(3, 0, -71), 8, 0.0, c)
	coins(Vector3(-3, 0, -49), Vector3(-3, 0, -71), 8, 0.0, c)
	hint(c.position + Vector3(0, 0, -4), "{whirl} schlägt Sahnekleckse zurück", 9.0)
	# Versteck 1: Wellensprung zur Seite
	cookie(Vector3(16.5, 4.0, -58), 2.2)
	konditor(Vector3(16.5, 4.1, -58))
	coins(Vector3(11, 3.2, -58), Vector3(14, 4.6, -58), 2)

	# D: brüchige Kekse
	crumble(Vector3(0, 0.4, -83.5), 2.4)
	crumble(Vector3(4, 0.9, -91), 2.3)
	crumble(Vector3(0, 1.4, -98), 2.3)
	crumble(Vector3(-4, 1.8, -105), 2.3)
	for p: Vector3 in [Vector3(0, 0.4, -83.5), Vector3(4, 0.9, -91), Vector3(0, 1.4, -98), Vector3(-4, 1.8, -105)]:
		coin(p + Vector3.UP)
	hint(Vector3(0, 0, -76), "Helle Kekse zerbrechen - nicht stehen bleiben!", 6.0)
	# Versteck 2: Abzweigung über brüchige Kekse
	crumble(Vector3(12, 1.6, -94), 1.9)
	crumble(Vector3(19, 2.2, -98), 1.9)
	cookie(Vector3(26, 2.8, -100), 2.0)
	konditor(Vector3(26, 2.9, -100))
	coin(Vector3(12, 2.6, -94))
	coin(Vector3(19, 3.2, -98))

	# E: Brummbonbon
	var e := island(Vector3(0, 2, -119), 11.0, {"tone": 2, "clear": 5.0})
	checkpoint(e, Vector3(4.5, 0, 7.5))
	foe(Brummer.new(e), Vector3(0, 0, -3))
	coin_ring(e.position, 5.0, 8, e)
	decorate(e, ["drop", "cream", "bear"], 8, 22)
	hint(e.position, "Brummbonbon: ausweichen, dann draufspringen", 8.0)

	# F: Karamell klebt - über die Marshmallows geht es schneller
	var f := island(Vector3(0, 1.2, -145), 13.0, {"kind": CARAMEL})
	block(f, Vector3(-1, 0, 8), 1.7, 0.6, Color(1, 0.95, 0.95))
	block(f, Vector3(3, 0, 3), 1.7, 1.2, Color(1, 0.8, 0.86))
	block(f, Vector3(-1.5, 0, -2), 1.7, 1.6, Color(0.75, 0.9, 1))
	block(f, Vector3(2, 0, -7.5), 1.7, 1.2, Color(1, 0.95, 0.95))
	for p: Vector3 in [Vector3(-1, 0.6, 8), Vector3(3, 1.2, 3), Vector3(-1.5, 1.6, -2), Vector3(2, 1.2, -7.5)]:
		coin(f.position + p + Vector3.UP)
	foe(Spritzer.new(f), Vector3(-8, 0, -4))
	hint(Vector3(0, 1.2, -133), "Karamell klebt: Hüpf über die Marshmallows", 7.0)

	# G: eine Welle läuft über drei schwimmende Inseln
	var g1 := island(Vector3(0, 1.2, -172), 12.0, {"tone": 0, "bob": 0.12, "clear": 6.0})
	var g2 := island(Vector3(0, 1.2, -194), 8.5, {"tone": 1, "bob": 0.12})
	var g3 := island(Vector3(0, 1.2, -213), 8.5, {"tone": 2, "bob": 0.12, "clear": 5.0})
	checkpoint(g1, Vector3(-5, 0, 7))
	thumper(g1, Vector3(0, 0, -1), 3.4, 1.7)
	coins(Vector3(4, 0, -176), Vector3(2, 0, -182), 3, 0.0, g1)
	coins(Vector3(0, 0, -188), Vector3(0, 0, -200), 5, 0.0, g2)
	coins(Vector3(0, 3.0, -218), Vector3(0, 6.6, -223), 4)
	coin_ring(g3.position, 4.0, 6, g3)
	decorate(g2, ["lolly", "cane"], 5, 23)
	decorate(g3, ["strawberry", "cream"], 5, 24)
	# Versteck 3: Wellensprung von der mittleren Insel
	cookie(Vector3(14, 5.4, -194), 2.0)
	konditor(Vector3(14, 5.5, -194))
	# Versteck 4: Schwebesprung vom ersten Eiland
	var hide := island(Vector3(-22, 1.2, -174), 3.4, {"tone": 2, "grass": 2.0})
	konditor(hide.position)
	coins(Vector3(-13, 1.4, -172.5), Vector3(-17.5, 1.4, -173.5), 3, 1.4)

	# H: Kampf mit drei Gegnerarten
	var h := island(Vector3(0, 5.6, -234), 13.0, {"tone": 0, "clear": 7.0})
	checkpoint(h, Vector3(-6, 0, 8.5))
	foe(Knacker.new(h), Vector3(4, 0, -3))
	foe(Brummer.new(h), Vector3(-4, 0, -4))
	jar(h, Vector3(9, 0, 3), true)
	jar(h, Vector3(-9.5, 0, 0))
	coin_ring(h.position, 6.0, 8, h)
	decorate(h, ["bear", "drop", "lolly"], 9, 25)

	# I: Finale - Schokolade, Wellen, Spritzer, brüchige Treppe
	var i := island(Vector3(0, 5.6, -268), 12.5, {"kind": CHOCO, "stretch": Vector2(1.1, 1.45), "bumps": 0.04})
	coins(Vector3(0, 5.8, -247.3), Vector3(0, 5.8, -249.8), 2, 0.8)
	thumper(i, Vector3(0, 0, 10), 3.0, 1.5)
	_gummi(i, Vector3(-6, 0, -4), 1.4)
	foe(Spritzer.new(i), Vector3(5, 0, -13))
	coins(Vector3(-3, 5.6, -260), Vector3(-3, 5.6, -280), 7, 0.0, i)
	coins(Vector3(3, 5.6, -260), Vector3(3, 5.6, -280), 7, 0.0, i)
	# Versteck 5
	cookie(Vector3(-18.5, 9.6, -266), 2.0)
	konditor(Vector3(-18.5, 9.7, -266))
	crumble(Vector3(0, 6.4, -290.5), 2.4)
	crumble(Vector3(3, 7.6, -297), 2.3)
	crumble(Vector3(-1, 8.8, -303.5), 2.3)
	for p: Vector3 in [Vector3(0, 6.4, -290.5), Vector3(3, 7.6, -297), Vector3(-1, 8.8, -303.5)]:
		coin(p + Vector3.UP)
	var j := island(Vector3(0, 9.4, -318), 10.0, {"tone": 1, "clear": 4.0})
	decorate(j, ["cream", "lolly", "strawberry", "cane"], 9, 26)
	goal(j, Vector3(0, 0, -2))


func _gummi(on: JellyIsland, at: Vector3, wait: float) -> void:
	foe(Gummidrop.new(on, wait), at)


func route() -> Array:
	return [
		["walk", Vector3(0, 0, -10)], ["jump", Vector3(0, 0, -19)], ["walk", Vector3(2, 0, -34)], ["jump", Vector3(5, 0, -45)],
		["fight", 9.0], ["walk", Vector3(1, 0, -74)], ["fight", 10.0],
		["jump", Vector3(0, 0.4, -83.5)], ["jump", Vector3(4, 0.9, -91)], ["jump", Vector3(0, 1.4, -98)], ["jump", Vector3(-4, 1.8, -105)],
		["jump", Vector3(-1, 2, -113)], ["fight", 14.0], ["jump", Vector3(0, 1.2, -134.5)],
		["walk", Vector3(5, 1.2, -148)], ["walk", Vector3(4, 1.2, -155.5)], ["jump", Vector3(3.5, 1.2, -164)],
		["walk", Vector3(4, 1.2, -178)], ["jump", Vector3(0, 1.2, -190)], ["jump", Vector3(0, 1.2, -208)],
		["wave", Vector3(0, 1.2, -208), Vector3(0, 5.6, -227)], ["fight", 14.0], ["jump", Vector3(-3, 5.6, -254)],
		["walk", Vector3(-4, 5.6, -268)], ["fight", 10.0], ["walk", Vector3(0, 5.6, -283)],
		["jump", Vector3(0, 6.4, -290.5)], ["jump", Vector3(3, 7.6, -297)], ["jump", Vector3(-1, 8.8, -303.5)],
		["jump", Vector3(0, 9.4, -312)], ["walk", Vector3(0, 9.4, -318)],
	]


func secrets() -> Array:
	return [
		[Vector3(-3, 0, -56), [["wave", Vector3(-3, 0, -57), Vector3(16.5, 4.0, -58)]]],
		[Vector3(0, 0.4, -83.5), [["jump", Vector3(4, 0.9, -91)], ["jump", Vector3(12, 1.6, -94)], ["jump", Vector3(19, 2.2, -98)], ["jump", Vector3(26, 2.8, -100)]]],
		[Vector3(-3, 1.2, -194), [["wave", Vector3(-3, 1.2, -194), Vector3(14, 5.4, -194)]]],
		[Vector3(-7, 1.2, -172), [["jump", Vector3(-22, 1.2, -174)]]],
		[Vector3(4, 5.6, -268), [["wave", Vector3(3, 5.6, -267), Vector3(-18.5, 9.6, -266)]]],
	]
