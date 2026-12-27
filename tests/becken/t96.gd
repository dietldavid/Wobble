extends BeckenProbe
## Wege zwischen den Abschnitten ansehen: b96-arena (werk.sh bild).

func loads(_nr: int) -> Array:
	Becken.first = 5
	return [5, 6, 7]


func _eye(from: Vector3, to: Vector3, file: String, fov := 62.0) -> void:
	b.camera.stage = func(_d: float) -> Transform3D: return Transform3D(Basis.IDENTITY, from).looking_at(to, Vector3.UP)
	b.camera._mix = 1.0
	b.camera.stage_fov = fov
	await t._wait(0.7)
	await t._shot(file)
	b.camera.stage = Callable()


func arena() -> void:
	b.settle(true)
	p.place(b.sections[5].LAND + Vector3.UP)
	await t._wait(1.2)
	await t._shot("b96_0")
	await _eye(Vector3(44, 62, -1052), Vector3(58, 40, -1085), "b96_1")
	p.place(Vector3(48, 41, -1079))
	b.camera.yaw = -1.1
	b.camera.snap()
	await t._wait(0.8)
	await t._shot("b96_2")
	await _eye(Vector3(60, 95, -1070), Vector3(62, 40, -1085), "b96_3")
	p.place(Vector3(44, 41, -1076))
	b.camera.yaw = 0.3
	b.camera.snap()
	await t._wait(1.0)
	await t._shot("b96_4")


## Woge im Zimmer und Verschlucken: b96-woge, b96-schluck (werk.sh bild).
func woge() -> void:
	b.settle(false)
	p.place(Vector3(0, 33, -1030))
	await t._wait(1.0)
	b.sections[5].bakery.swell(Vector3(-4, 0, -1030), 3.0)
	for i in 3:
		await t._wait(0.35)
		await t._shot("b96_w%d" % i)
	b.settle(true)
	await t._wait(0.3)
	await t._shot("b96_w3")


func schluck() -> void:
	b.settle(true)
	p.place(b.sections[5].LAND + Vector3.UP)
	await t._wait(0.5)
	await walk_to_near(Vector3(36, 40, -1088), 2.0, 9.0)
	var s: Node = b.sections[7]
	var going := walk_to_near.bind(Vector3(22, 40, -1112), 2.0, 14.0)
	going.call()
	await t._until(func() -> bool: return s.inside, 25.0)
	for i in 6:
		await t._shot("b96_s%d" % i)
		await t._wait(0.12)


## Tiere aus der Nähe: b96-tiere.
func tiere() -> void:
	b.settle(true)
	var home := Vector3(0, 40.4, -1060)
	p.place(home + Vector3(0, 1, 9))
	await t._wait(0.4)
	var all: Array[Node3D] = [Getier.Kugelfisch.new(b.sea_low, 0.0, Color(1, 0.5, 0.45)), Getier.Goldkrabbe.new(b.sea_low, Rect2(-4, -1062, 8, 4)), Getier.Brausequalle.new(b.sea_low, b.sea_low.skin)]
	for i in 3:
		all[i].position = home + Vector3(-5 + i * 5, 0.0, 0)
		b.add_child(all[i])
	var duck := Konfekt.model(b, "tier_ente", home + Vector3(-9, 0.2, 1), {"scale": 1.15, "turn": PI * 0.85})
	await t._wait(0.6)
	for i in 2:
		all[i].get_child(0).rotation.y = PI + 0.4
	b.camera.stage = func(_d: float) -> Transform3D: return Transform3D(Basis.IDENTITY, home + Vector3(-2, 3.4, 9.5)).looking_at(home + Vector3(-1.6, 0.4, 0), Vector3.UP)
	p.visible = false
	await t._wait(0.5)
	await t._shot("b96_tiere")
	duck.queue_free()

