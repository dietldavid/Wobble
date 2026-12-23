class_name RoomLamp
extends Room
## Testraum Knisterlampe: dunkle Mine mit Knisterspur und Tor, Munkeln und Fallgruben,
## einer Schlucht mit verborgenen Platten und einer Lorenfahrt.

const Y := 12.0

var hall_a: Hills
var hall_b: Hills
var hall_c: Hills
var fuse: CaveThings.Fuse
var plates: Array[CaveThings.Plate] = []
var cart: CaveThings.Cart
var gate: StaticBody3D
var _field: CaveThings.Field


func _init() -> void:
	super()
	key = "raum_lampe"
	form_kind = LampForm
	look_name = "mine"
	song = "sirup"
	title = "Knisterlampe"
	subtitle = "Spring in den Ofen und mach Licht"
	help = "{stomp} Echo zeigt Verborgenes    {whirl} Blitz, zündet Knisterspuren"
	spawn = Vector3(0, Y + 1.0, 56)


func hall(pos: Vector3, area: Vector2) -> Hills:
	var h := Hills.new(area, func(x: float, z: float) -> float:
		return 0.25 * sin(x * 0.5) * cos(z * 0.4), Color(0.17, 0.11, 0.22), Color(0.05, 0.03, 0.08))
	h.shader = preload("res://shaders/cave.gdshader")
	h.gain = 0.55
	h.position = pos
	add_child(h)
	_field.mats.append(h.material)
	return h


func crystal(on: Hills, x: float, z: float, color := Color(0.3, 0.9, 1.0)) -> void:
	var c := CaveThings.Crystal.new(color)
	c.position = Vector3(x, on.rest(Vector3(x, 0, z)), z)
	add_child(c)


func build() -> void:
	_field = CaveThings.Field.new()
	add_child(_field)
	hall_a = hall(Vector3(0, Y, 25), Vector2(28, 74)) # z 62 .. -12
	for x: float in [-15.0, 15.0]:
		CaveThings.wall(self, Vector3(x, Y + 5, 25), Vector3(2, 16, 78))
	CaveThings.wall(self, Vector3(0, Y + 5, 63), Vector3(32, 16, 2))
	CaveThings.wall(self, Vector3(0, Y + 14, 25), Vector3(32, 2, 78))
	put_oven(hall_a, Vector3(0, 0, 24))
	gate_home(Vector3(-9, Y, 57), 1.2)
	for at: Vector2 in [Vector2(-9, 52), Vector2(10, 44), Vector2(-11, 38), Vector2(9, 30), Vector2(-10, 14), Vector2(11, 8), Vector2(-11, -4), Vector2(10, -8)]:
		crystal(hall_a, at.x, at.y, Color(0.3, 0.9, 1.0) if at.x < 0 else Color(1.0, 0.45, 0.85))
	# Knisterspur öffnet das Felstor
	var line := PackedVector3Array([Vector3(4, 0, 42), Vector3(7, 0, 38), Vector3(2, 0, 34), Vector3(-6, 0, 33), Vector3(-7, 0, 28), Vector3(-1, 0, 25.5)])
	for i in line.size():
		line[i].y = hall_a.rest(line[i]) + 0.05
	fuse = CaveThings.Fuse.new(line)
	add_child(fuse)
	gate = CaveThings.wall(self, Vector3(0, Y + 5, 23.5), Vector3(28, 16, 1.6))
	fuse.burned.connect(func() -> void:
		Sfx.play("boom", 0.8, -3.0)
		Juice.add_shake(0.5)
		Kit.burst(self, Vector3(0, Y + 1, 24.5), Color(1, 0.7, 0.3), 60, 12.0, 0.2)
		create_tween().tween_property(gate, "position:y", Y - 12.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN))
	# Munkel und Fallgruben
	for at: Vector2 in [Vector2(-6, 12), Vector2(6, 8), Vector2(0, -2)]:
		var pit := CaveThings.Pit.new()
		pit.position = Vector3(at.x, hall_a.rest(Vector3(at.x, 0, at.y)) + 0.02, at.y)
		add_child(pit)
	for at: Vector2 in [Vector2(-8, 4), Vector2(8, 14), Vector2(-3, -7), Vector2(7, -5)]:
		foe(Munkel.new(hall_a), Vector3(at.x, 0, at.y - 25))
	checkpoint(hall_a, Vector3(-10, 0.1, -34))
	# Schlucht mit verborgenen Platten
	for i in 7:
		var p := CaveThings.Plate.new(1.8)
		p.position = Vector3([0.0, 2.8, 3.6, 0.8, -2.6, -3.0, -0.4][i], Y + 0.2, -15.2 - i * 3.6)
		add_child(p)
		plates.append(p)
	hall_b = hall(Vector3(0, Y, -53), Vector2(28, 26)) # z -40 .. -66
	for x: float in [-15.0, 15.0]:
		CaveThings.wall(self, Vector3(x, Y + 5, -53), Vector3(2, 16, 28))
	CaveThings.wall(self, Vector3(-9.5, Y + 5, -67), Vector3(13, 16, 2))
	CaveThings.wall(self, Vector3(9.5, Y + 5, -67), Vector3(13, 16, 2))
	checkpoint(hall_b, Vector3(-6, 0.1, 9))
	for at: Vector2 in [Vector2(-9, -46), Vector2(9, -44), Vector2(-9, -60), Vector2(9, -58)]:
		crystal(hall_b, at.x, at.y)
	# Lore
	var rails := Track.new()
	rails.rails = true
	rails.start(Vector3(0, Y + 0.5, -60), 0.0).bend(10.0).aim(6.0, -0.35).bend(8.0).aim(6.0, 0.0)
	rails.bend(26.0, PI * 0.5, 0.0, 0.3).bend(10.0).bend(26.0, -PI * 0.5, 0.0, -0.3).aim(5.0, 0.2).bend(6.0).aim(5.0, 0.0).bend(4.0)
	add_child(rails)
	cart = CaveThings.Cart.new(rails)
	cart.bars = [38.0, 57.0, 74.0, 90.0]
	add_child(cart)
	for i in 12: # Kristalle säumen die Strecke
		var s := 18.0 + i * 8.0
		var c := CaveThings.Crystal.new(Color(1.0, 0.6, 0.2) if i % 2 else Color(0.4, 0.9, 1.0))
		c.position = rails.point(s) + rails.side_at(s) * (4.5 if i % 2 else -4.5) + Vector3.DOWN * 1.5
		add_child(c)
	var out := rails.tip()
	hall_c = hall(Vector3(out.x, out.y - 1.0, out.z - 13.0), Vector2(24, 24))
	for x: float in [-7.0, 7.0]:
		crystal(hall_c, out.x + x, out.z - 16.0, Color(1.0, 0.85, 0.3))
	finish_at(Vector3(out.x, out.y - 0.9, out.z - 18.0), hall_c)
