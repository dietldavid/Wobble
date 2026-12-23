class_name Level3
extends Level
## Sirupfälle: hinauf mit Wellen in Folge, dann in einer langen Rutschpartie hinunter.

var _lift: Cookie
var _side_lift: Cookie
var _slide1: Slide
var _slide2: Slide


func _init() -> void:
	id = "level3"
	title = "Sirupfälle"
	subtitle = "Die Sirupglasur"
	look_name = "sirup"
	song = "sirup"
	spawn = Vector3(0, 0.6, 7)


func build() -> void:
	look.add_backdrop(Vector3(8, 0, -180), 95, 170, 30, 5, Vector3(1, 1, 1.9))
	waterfall(Vector3(-34, -5, -46), 16, 34, 0.7)
	waterfall(Vector3(48, -5, -78), 20, 46, -0.8)
	waterfall(Vector3(-26, -5, -140), 18, 52, 0.8)
	waterfall(Vector3(64, -5, -205), 22, 42, -1.1)
	waterfall(Vector3(-40, -5, -290), 20, 30, 1.0)

	# A bis C: drei Terrassen, jede mit einer Welle
	var a := island(Vector3.ZERO, 13.0, {"tone": 0, "clear": 7.0})
	coins(Vector3(0, 0, 2), Vector3(0, 0, -8), 5, 0.0, a)
	coins(Vector3(0, 2.0, -11), Vector3(0, 5.0, -15.5), 3)
	decorate(a, ["cane", "drop", "bear"], 10, 31)
	hint(Vector3(0, 0, 0), "Welle für Welle nach oben: {stomp}, laufen, {jump}", 8.0)
	var b1 := island(Vector3(0, 4.2, -25), 9.5, {"tone": 1, "clear": 5.0})
	coins(Vector3(0, 6.0, -32), Vector3(0, 9.4, -37), 3)
	coin_ring(b1.position, 5.0, 6, b1)
	decorate(b1, ["lolly", "cream"], 6, 32)
	cookie(Vector3(-16, 8.4, -26), 2.0) # Versteck 1
	konditor(Vector3(-16, 8.5, -26))
	var b2 := island(Vector3(0, 8.4, -47.5), 10.0, {"tone": 2, "clear": 6.0})
	checkpoint(b2, Vector3(-5, 0, 6))
	thumper(b2, Vector3(0, 0, 0), 2.8, 1.6)
	coin_ring(b2.position, 6.0, 8, b2)
	var b3 := island(Vector3(13, 12.6, -66), 9.5, {"tone": 0, "clear": 5.0})
	coins(Vector3(6, 10.4, -55), Vector3(9.5, 13.6, -59), 3)
	_gummi(b3, Vector3(-3, 0, -2), 1.0)
	_gummi(b3, Vector3(4, 0, 1), 2.2)
	decorate(b3, ["drop", "strawberry"], 6, 33)

	# D: fahrender Keks, Brummbonbons
	_lift = mover(Vector3(13, 12.8, -78.8), Vector3(13, 15, -90), 2.6, 2.6, 1.5)
	coins(Vector3(13, 13.4, -81), Vector3(13, 15, -88), 4)
	var d := island(Vector3(13, 15, -106), 11.5, {"tone": 1, "clear": 6.0})
	checkpoint(d, Vector3(-5, 0, 7.5))
	foe(Brummer.new(d), Vector3(-4, 0, 0))
	foe(Brummer.new(d), Vector3(5, 0, -2))
	jar(d, Vector3(-8.5, 0, 0), true)
	jar(d, Vector3(8.8, 0, 3))
	coin_ring(d.position, 5.5, 8, d)
	decorate(d, ["cane", "bear"], 6, 34)
	# Versteck 2: seitlicher Keksaufzug
	_side_lift = mover(Vector3(28.5, 15, -106), Vector3(38, 18, -106), 2.2, 2.6, 1.4)
	var nook := island(Vector3(46.5, 18.6, -106), 3.8, {"tone": 2, "grass": 2.0})
	konditor(nook.position)

	# E: Puddingsprung, dann Spritzer und Keksknacker
	pudding(d, Vector3(0, 0, -7.5), 20.0)
	coins(Vector3(13, 17, -113.5), Vector3(13, 22.6, -114.5), 5)
	var e := island(Vector3(13, 21.6, -128), 10.5, {"tone": 0, "clear": 5.0})
	checkpoint(e, Vector3(5.5, 0, 5.5))
	foe(Knacker.new(e), Vector3(-1, 0, -3))
	foe(Spritzer.new(e), Vector3(-6, 0, -5))
	coin_ring(e.position, 5.0, 6, e)
	decorate(e, ["lolly", "drop"], 6, 35)
	cookie(Vector3(21, 27.4, -113), 2.0) # Versteck 3: Trampolin mit Stampfer
	konditor(Vector3(21, 27.5, -113))

	# F: brüchige Kekse zum Gipfel
	crumble(Vector3(13, 22.2, -142.5), 2.4)
	crumble(Vector3(8, 23.2, -149), 2.3)
	crumble(Vector3(13, 24.2, -155.5), 2.3)
	for p: Vector3 in [Vector3(13, 22.2, -142.5), Vector3(8, 23.2, -149), Vector3(13, 24.2, -155.5)]:
		coin(p + Vector3.UP)
	var g := island(Vector3(13, 25, -170), 10.5, {"tone": 2, "clear": 5.0})
	checkpoint(g, Vector3(5, 0, 4))
	coins(Vector3(13, 25, -166), Vector3(13, 25, -177), 5, 0.0, g)
	decorate(g, ["cane", "bear", "lolly", "strawberry"], 9, 36)
	hint(Vector3(13, 25, -172), "Los geht die Rutschpartie!", 7.0)

	# Rutsche mit einem Sprung in der Mitte
	_slide1 = slide([Vector3(13, 24.7, -179), Vector3(13, 22, -198), Vector3(29, 18, -220), Vector3(39, 14.5, -248), Vector3(22, 11, -272)], 8.0)
	_slide2 = slide([Vector3(16.6, 7.4, -276.4), Vector3(-1, 6.2, -294), Vector3(-8, 4.8, -316), Vector3(0, 3.0, -337)], 8.0)
	for k in 26:
		coin(_slide1.point(0.08 + k * 0.033, sin(k * 0.6) * 2.3) + Vector3.UP * 0.9)
	coins(_slide1.point(0.985), _slide2.point(0.04), 4, 1.6)
	for k in 14:
		coin(_slide2.point(0.15 + k * 0.055, sin(k * 0.7 + 1.0) * 2.3) + Vector3.UP * 0.9)
	hint(_slide1.point(0.86), "{jump} Springen!", 14.0)
	konditor(_slide1.point(0.55) + Vector3.UP * 2.3) # Versteck 4: mitten im Flug

	# H: Finale
	var h := island(Vector3(0, 1.8, -355), 16.0, {"tone": 0, "bumps": 0.06, "clear": 8.0})
	checkpoint(h, Vector3(6, 0, 10))
	thumper(h, Vector3(0, 0, -1), 3.2, 1.9)
	_gummi(h, Vector3(-7, 0, -4), 1.3)
	foe(Brummer.new(h), Vector3(6, 0, -4))
	foe(Spritzer.new(h), Vector3(-9, 0, -8))
	coin_ring(h.position, 8.0, 12, h)
	coins(Vector3(0, 3.6, -369), Vector3(0, 7.0, -374), 4)
	decorate(h, ["drop", "bear", "lolly", "cane"], 10, 37)
	cookie(Vector3(18, 8.6, -357), 2.1) # Versteck 5: nur mit der starken Welle
	konditor(Vector3(18, 8.7, -357))
	var j := island(Vector3(0, 6.2, -384), 10.0, {"tone": 1, "clear": 4.0})
	decorate(j, ["cane", "lolly", "cream"], 9, 38)
	goal(j, Vector3(0, 0, -2))


func _gummi(on: JellyIsland, at: Vector3, wait: float) -> void:
	foe(Gummidrop.new(on, wait), at)


func route() -> Array:
	return [
		["wave", Vector3(0, 0, 3), Vector3(0, 4.2, -20)], ["wave", Vector3(0, 4.2, -19), Vector3(0, 8.4, -42)],
		["wave", Vector3(-4, 8.4, -44), Vector3(9, 12.6, -61)], ["fight", 11.0],
		["mover", _lift, 0, Vector3(13, 12.6, -73.5)], ["jump_from_mover", _lift, 1, Vector3(13, 15, -98)], ["fight", 14.0],
		["bounce", Vector3(13, 15, -113.5), Vector3(13, 21.6, -121)], ["fight", 13.0],
		["jump", Vector3(13, 22.2, -142.5)], ["jump", Vector3(8, 23.2, -149)], ["jump", Vector3(13, 24.2, -155.5)],
		["jump", Vector3(13, 25, -164)], ["walk", Vector3(13, 25, -177)], ["slide", _slide1, true], ["slide", _slide2, false],
		["walk", Vector3(0, 1.8, -345)], ["fight", 15.0], ["wave", Vector3(4, 1.8, -354), Vector3(0, 6.2, -378)],
		["walk", Vector3(0, 6.2, -384)],
	]


func secrets() -> Array:
	return [
		[Vector3(3, 4.2, -25), [["wave", Vector3(3, 4.2, -25), Vector3(-16, 8.4, -26)]]],
		[Vector3(20, 15, -106), [["mover", _side_lift, 0, Vector3(23, 15, -106)], ["jump_from_mover", _side_lift, 1, Vector3(46.5, 18.6, -106)]]],
		[Vector3(13, 15, -109), [["stomp_bounce", Vector3(13, 15, -113.5), Vector3(21, 27.4, -113)]]],
		[Vector3(13, 25, -176), [["slide_hop", _slide1, 0.53]]],
		[Vector3(0, 1.8, -350), [["wave", Vector3(-4, 1.8, -356), Vector3(18, 8.6, -357)]]],
	]
