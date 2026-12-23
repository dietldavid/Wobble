class_name RoomCream
extends Room
## Testraum Spritzbeutel: Eisfläche mit Brocken und Frosteln, Eiswand, Steilwand mit
## Baustellen, Brücke, Sprungkissen und Zielscheiben.

var ice: Hills
var spots: Array[CreamThings.Spot] = []
var targets: Array[CreamThings.Bullseye] = []
var _hits := 0


func _init() -> void:
	super()
	key = "raum_sahne"
	form_kind = CreamForm
	look_name = "eis"
	song = "pudding"
	title = "Spritzbeutel"
	subtitle = "Spring in den Ofen und spritz los"
	help = "{aim} zielen    {shoot} Sahne    {stomp} Welle bricht Eis und wirft Brocken hoch"
	spawn = Vector3(0, 1.0, 33)


func spot(pos: Vector3, kind: String) -> CreamThings.Spot:
	var s := CreamThings.Spot.new(kind)
	s.position = pos
	add_child(s)
	spots.append(s)
	return s


func build() -> void:
	look.add_backdrop(Vector3(0, 0, -30), 100, 160, 24, 8)
	var first := island(Vector3(0, 0.1, 29), 9.0, {"tone": 1})
	put_oven(first, Vector3(0, 0, -1))
	gate_home(Vector3(-6.5, 0.1, 31), 1.2)
	ice = hills(Vector3(0, 0, -4), Vector2(48, 50), func(x: float, z: float) -> float:
		return 0.5 * sin(x * 0.18) * sin(z * 0.15), Color(0.72, 0.92, 1.0), Color(0.2, 0.5, 0.85))
	ice.grip = Tuning.ICE_GRIP
	for at: Vector2 in [Vector2(-10, 10), Vector2(10, 8), Vector2(-14, -4), Vector2(3, 2), Vector2(14, -8), Vector2(-5, -12)]:
		var c := CreamThings.Chunk.new(ice)
		c.position = Vector3(at.x, 0, at.y)
		add_child(c)
		total += 2
		c.shot_down.connect(func() -> void:
			_drop_coin(c.global_position, ice)
			_drop_coin(c.global_position + Vector3.RIGHT, ice), CONNECT_ONE_SHOT)
	foe(Frostel.new(ice), Vector3(-9, 0, -13))
	foe(Frostel.new(ice), Vector3(9, 0, -12))
	foe(Gummidrop.new(ice, 2.0), Vector3(0, 0, -4))
	# Eiswand in der Mitte, Berge daneben
	box(Vector3(-14, 2.5, -27), Vector3(21, 7, 3), Color(0.85, 0.93, 1.0))
	box(Vector3(14, 2.5, -27), Vector3(21, 7, 3), Color(0.85, 0.93, 1.0))
	var barrier := CreamThings.IceWall.new(Vector3(7, 5.5, 1.4), ice)
	barrier.position = Vector3(0, 0, -26.8)
	add_child(barrier)
	# Steilwand: Stufen spritzen
	var ledge := island(Vector3(0, 0, -38), 10.0, {"tone": 0})
	checkpoint(ledge, Vector3(-6, 0, 4))
	box(Vector3(0.5, 5.0, -48), Vector3(23, 12, 4), Color(0.95, 0.75, 0.85))
	for at: Vector2 in [Vector2(-8.5, 2.2), Vector2(-5.0, 3.8), Vector2(-1.5, 5.4), Vector2(2.0, 7.0), Vector2(5.5, 8.6), Vector2(9.0, 10.0)]:
		spot(Vector3(at.x, at.y, -45.9), "step")
	spot(ledge.position + Vector3(-7.0, 0.0, -4.0), "cushion")
	var plateau := island(Vector3(0, 11.0, -57), 9.0, {"tone": 1, "depth": 5.0})
	checkpoint(plateau, Vector3(-5, 0, 3))
	# Brücke
	for i in 4:
		spot(Vector3(sin(i * 1.4) * 1.5, 11.6 + i * 0.4, -69.0 - i * 4.4), "bridge")
	var far := island(Vector3(0, 12.0, -94), 9.0, {"tone": 0, "depth": 5.0})
	checkpoint(far, Vector3(-5, 0, 3))
	# drei Scheiben fahren die letzte Brücke aus
	for i in 3:
		var b := CreamThings.Bullseye.new()
		b.position = Vector3((i - 1) * 7.0, 15.5 + (i % 2) * 2.0, -108)
		b.sweep = Vector3(2.0, 0, 0) if i != 1 else Vector3(0, 1.6, 0)
		add_child(b)
		targets.append(b)
		b.hit.connect(_scored)
	var end := island(Vector3(0, 12.0, -124), 8.0, {"tone": 1, "depth": 5.0})
	finish_at(end.position + Vector3(0, 0, -2), end)


func _scored() -> void:
	_hits += 1
	hud.announce("%d / 3" % mini(_hits, 3), 1.0)
	if _hits == 3:
		for i in 4:
			cookie(Vector3(0, 12.2, -105.0 - i * 3.9), 2.0)
		Sfx.play("checkpoint", 1.0, -4.0)
