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
