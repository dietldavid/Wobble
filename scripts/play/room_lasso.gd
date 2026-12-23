class_name RoomLasso
extends Room
## Testraum Karamell-Lasso: drei Schwünge, Gegner zum Wirbeln, Wand zum Hochlaufen,
## Schacht mit zwei Wänden, Hebel, und eine weite Lücke für den goldenen Absprung.

var arena: JellyIsland
var high: JellyIsland
var last: JellyIsland


func _init() -> void:
	super()
	key = "raum_lasso"
	form_kind = LassoForm
	look_name = "sirup"
	song = "sirup"
	title = "Karamell-Lasso"
	subtitle = "Spring in den Ofen und schwing dich hinüber"
	help = "{whirl} Faden    {jump} loslassen    {stomp} Welle in den Faden, bei Gold loslassen"
	spawn = Vector3(0, 0.8, 6)


func hook(pos: Vector3) -> LassoThings.Hook:
	var h := LassoThings.Hook.new()
	h.position = pos
	add_child(h)
	return h


func wall(pos: Vector3, size: Vector2, turn := 0.0) -> LassoThings.Wall:
	var w := LassoThings.Wall.new(size)
	w.position = pos
	w.rotation.y = turn
	add_child(w)
	return w


func build() -> void:
	look.add_backdrop(Vector3(0, 0, -60), 110, 170, 26, 4)
	var first := island(Vector3.ZERO, 9.0, {"tone": 0})
	put_oven(first, Vector3(0, 0, 1))
	gate_home(Vector3(-6.5, 0, 2), 1.2)
	hook(Vector3(0, 10, -16))
	hook(Vector3(0, 11, -31))
	hook(Vector3(0, 11, -46))
	coins(Vector3(0, 3, -11), Vector3(0, 3, -21), 5, -1.5)
	coins(Vector3(0, 4, -26), Vector3(0, 4, -36), 5, -1.5)
	arena = island(Vector3(0, 0, -66), 12.0, {"tone": 1, "clear": 9.0})
	checkpoint(arena, Vector3(-8, 0, 5))
	foe(Gummidrop.new(arena, 1.5), Vector3(-4, 0, -2))
	foe(Gummidrop.new(arena, 2.1), Vector3(4, 0, -3))
	foe(Gummidrop.new(arena, 2.8), Vector3(0, 0, -6))
	foe(Knacker.new(arena), Vector3(6, 0, 3))
	# hoch an der Wand
	wall(Vector3(0, 5.0, -79.5), Vector2(8, 9.5))
	high = island(Vector3(0, 10.2, -89), 8.0, {"tone": 2, "depth": 5.0})
	checkpoint(high, Vector3(-4, 0, 3))
	# Schacht: zwei Wände gegenüber, von einer zur anderen
	wall(Vector3(-5.5, 18, -99), Vector2(7, 14), PI / 2)
	wall(Vector3(5.5, 21, -99), Vector2(7, 14), -PI / 2)
	last = island(Vector3(0, 27.5, -110), 8.0, {"tone": 0, "depth": 5.0})
	checkpoint(last, Vector3(-4, 0, 3))
	var lever := LassoThings.Lever.new()
	lever.position = Vector3(12, 30, -113)
	add_child(lever)
	cookie(Vector3(12, 29.8, -113), 1.6)
	lever.switched.connect(func() -> void:
		mover(Vector3(0, 27.5, -121), Vector3(0, 27.5, -160), 3.0, 5.0, 1.5)
		hud.announce("Ein Keks fährt vor!", 1.5))
	# weite Lücke: goldener Absprung, oder der Keks vom Hebel
	hook(Vector3(0, 39, -127))
	var end := island(Vector3(0, 27, -174), 10.0, {"tone": 1, "depth": 5.0})
	finish_at(end.position + Vector3(0, 0, -2), end)
