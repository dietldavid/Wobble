class_name RoomPuff
extends Room
## Testraum Windbeutel: Wolken in der Höhe, ein Aufwind, eine Windmühle, Pustewolken.

var clouds: Array[WindThings.Cloud] = []
var mill: WindThings.Mill
var draft: WindThings.Draft


func _init() -> void:
	super()
	key = "raum_wind"
	form_kind = PuffForm
	look_name = "himmel"
	song = "wiese"
	title = "Windbeutel"
	subtitle = "Spring in den Ofen und blas dich auf"
	help = "{jump} halten: steigen    {whirl} davonschießen    {stomp} Bö auf Wolken"
	spawn = Vector3(0, 1.0, 6)


func cloud(pos: Vector3, r: float) -> WindThings.Cloud:
	var c := WindThings.Cloud.new(r)
	c.position = pos
	add_child(c)
	clouds.append(c)
	return c


func build() -> void:
	look.add_backdrop(Vector3(0, 0, -50), 110, 170, 22, 6)
	var start := cloud(Vector3.ZERO, 9.0)
	put_oven(start, Vector3(0, -0.1, 1))
	gate_home(Vector3(-6.5, -0.4, 2), 1.2)
	# 1: aufblasen und hinübergleiten
	var one := cloud(Vector3(0, 6, -24), 6.0)
	coins(Vector3(0, 5, -8), Vector3(0, 8, -18), 5)
	# 2: Aufwind
	var column := WindThings.Draft.new(3.2, 29.0)
	column.position = Vector3(0, 0, -37)
	add_child(column)
	var two := cloud(Vector3(0, 21, -50), 8.0)
	checkpoint(two, Vector3(-4, 0, 3))
	for y: float in [8.0, 11.0, 14.0, 17.0]:
		coin(Vector3(0, y, -37))
	foe(Pustewolke.new(two), Vector3(3, 0.5, -3))
	foe(Gummidrop.new(two, 1.4), Vector3(-3, 0, -3))
	# 3: weit davonschießen
	var three := cloud(Vector3(0, 19, -92), 8.0)
	checkpoint(three, Vector3(-4, 0, 3))
	coins(Vector3(0, 26, -62), Vector3(0, 24, -80), 6)
	foe(Pustewolke.new(three), Vector3(-4, 0.5, -3))
	mill = WindThings.Mill.new()
	mill.position = Vector3(4.5, 18.6, -95)
	add_child(mill)
	PlayThings.sign_at(mill, "Wind!", Vector3(0, 7.6, 0), 60, Color.WHITE)
	# 4: die Mühle macht den Aufwind an
	draft = WindThings.Draft.new(3.4, 26.0, false)
	draft.position = Vector3(0, 17, -106)
	add_child(draft)
	mill.running.connect(func() -> void:
		draft.turn_on()
		hud.announce("Aufwind!", 1.4))
	var top := cloud(Vector3(0, 40, -120), 8.0)
	finish_at(top.position + Vector3(0, -0.2, -2), top)
