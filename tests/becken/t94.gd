extends BeckenProbe
## Baron Blubber im Licht von Abschnitt 10 (Nacht): b94-views (werk.sh bild), einzeln b94-mienen, b94-groesse, b94-hut, b94-starr;
## b94-dienst (werk.sh bot) prüft die Schnittstelle ohne Bilder.

const AT := Vector3(0, 100, -50)

var w: Baron


func loads(_nr: int) -> Array:
	return [1]


func _baron() -> void:
	p.place(Vector3(20, 91, -40))
	p.invincible = 99.0
	(b.look as Lichtwelt).mood("10", 0.0)
	w = Baron.new()
	b.add_child(w)
	w.global_position = AT


func _cam(from: Vector3, to: Vector3, fov := 45.0) -> void:
	b.camera.stage = func(_d: float) -> Transform3D: return Transform3D(Basis.IDENTITY, AT + from).looking_at(AT + to, Vector3.UP)
	b.camera._mix = 1.0
	b.camera.stage_fov = fov


func views(_id := "") -> void:
	_baron()
	for s: Array in [["vorn", Vector3(0, 1.2, -13.5)], ["seite", Vector3(12.5, 2.2, -3.0)], ["schraeg", Vector3(-8, 3, -10)], ["hinten", Vector3(7, 4, 11)]]:
		_cam(s[1], Vector3(0, 0.8, 0))
		await t._wait(0.7)
		await t._shot("b94_%s" % s[0])
	await hut()
	await mienen()
	await groesse()
	await starr()
	w.queue_free()
	b.camera.stage = Callable()


func hut(_id := "") -> void:
	if w == null:
		_baron()
	_cam(Vector3(1.5, 14.5, -5.0), Vector3(0, 2, 0))
	await t._wait(0.6)
	await t._shot("b94_oben")
	_cam(Vector3(-4, 4.5, -13), Vector3(0, 2.0, 0))
	w.mood("schreck")
	w.hat_pop()
	await t._wait(0.3)
	await t._shot("b94_huepf")
	var off := w.hat_off()
	off.global_position += Vector3(-3.5, 1.0, 0)
	await t._wait(0.5)
	await t._shot("b94_ohne")
	w.hat_on()
	w.mood("")
	w.squash(1.0)
	await t._wait(0.12)
	await t._shot("b94_treffer")
	await t._wait(1.0)
	w.roll(Quaternion(Vector3.BACK, 1.1))
	await t._wait(0.2)
	await t._shot("b94_rollt")
	for i in 180:
		w.upright(1.0 / 120.0)
		await tick()


func mienen(_id := "") -> void:
	if w == null:
		_baron()
	_cam(Vector3(2.2, 1.2, -11.5), Vector3(0, 0.75, 0), 46.0)
	w.look_to(AT + Vector3(2.2, 1.2, -11.5))
	for m: String in ["", "hochmut", "wut", "lachen", "schreck", "schwindlig", "traurig", "angestrengt"]:
		w.mood(m)
		w._next_blink = 9.0
		await t._wait(1.0)
		await t._shot("b94_m_%s" % (m if m else "ruhig"))
	w.mood("")
	w.mouth(1.0)
	await t._wait(0.8)
	await t._shot("b94_m_maul")
	w.mouth(0.0)
	w.look_to(Vector3.INF)


func groesse(_id := "") -> void:
	if w == null:
		_baron()
	for k: float in [-1.0, 0.0, 1.0]:
		w.mood("traurig" if k < 0.0 else "hochmut" if k < 0.5 else "wut")
		w.puff(k)
		w.spikes(maxf(k, 0.0))
		_cam(Vector3(-9, 4.5, -23), Vector3(0, 1.2, 0))
		await t._wait(2.2)
		await t._shot("b94_puff%d" % int(k + 1.0))
	_cam(Vector3(-5, 2.0, -19), Vector3(0, 1.0, 0), 60.0)
	w.mouth(1.0)
	await t._wait(0.7)
	await t._shot("b94_riesig")
	w.mouth(0.0)
	w.puff(-1.0)
	w.mood("traurig")
	w.spikes(0.0)
	_cam(Vector3(6, 1.2, -5.5), Vector3(0, 0.2, 0))
	await t._wait(2.2)
	await t._shot("b94_schlaff")
	w.puff(0.0)
	w.mood("")
	w.spikes(1.0)
	_cam(Vector3(7, 2.5, -10.5), Vector3(0, 0.8, 0))
	await t._wait(1.8)
	await t._shot("b94_stacheln")


func starr(_id := "") -> void:
	if w == null:
		_baron()
	w.mood("wut")
	w.spikes(1.0)
	_cam(Vector3(5, 2.5, -11.5), Vector3(0, 0.8, 0))
	w.look_to(AT + Vector3(5, 2.5, -11.5))
	await t._wait(1.4)
	w.harden(true)
	await t._wait(0.32)
	await t._shot("b94_starr0")
	await t._wait(1.0)
	await t._shot("b94_starr")
	w.harden(false)
	await t._wait(0.8)
	w.look_to(Vector3.INF)


## Schnittstelle ohne Bilder: Größen, Punkte, Hut, Rollen, Erstarren.
func dienst(_id := "") -> void:
	_baron()
	await t._wait(0.3)
	ok("Halbmesser normal", absf(w.radius() - Baron.R) < 0.05, w.radius())
	var most := 0.0
	w.puff(1.0)
	for i in 300:
		await tick()
		most = maxf(most, w.radius())
	ok("riesig, schwingt über", absf(w.radius() - 7.5) < 0.1 and most > 7.8 and most < 8.6, "%.2f, höchstens %.2f" % [w.radius(), most])
	w.puff(-1.0)
	await t._wait(3.0)
	ok("schlaff", absf(w.radius() - 2.0) < 0.1, w.radius())
	w.puff(0.0)
	await t._wait(3.0)
	var top := w.hat_top()
	ok("Hutmitte über dem Körper", top.y - AT.y > 4.3 and Vector2(top.x - AT.x, top.z - AT.z).length() < 0.8, top - AT)
	var maw := w.throat()
	ok("Maul vorn", maw.z - AT.z < -2.7 and absf(maw.x - AT.x) < 0.3, maw - AT)
	w.roll(Quaternion(Vector3.RIGHT, PI * 0.5))
	await t._wait(0.1)
	ok("gerollt", w.throat().distance_to(maw) > 2.5, w.throat() - AT)
	for i in 400:
		w.upright(1.0 / 120.0)
		await tick()
	ok("wieder aufrecht", w.throat().distance_to(maw) < 0.35, w.throat() - AT)
	w.harden(true)
	w.puff(1.0)
	await t._wait(1.0)
	ok("erstarrt wächst er nicht", absf(w.radius() - 3.0) < 0.1, w.radius())
	w.harden(false)
	var off := w.hat_off()
	ok("Hut beim Elternknoten", off.get_parent() == w.get_parent() and off.get_child_count() == 1, off.get_parent())
	w.squash(1.0)
	off.free()
	await t._wait(0.5)
	ok("Hut weggeräumt, Punkt bleibt brauchbar", w.hat_top().is_finite(), w.hat_top() - AT)
	w.hat_on()
	await t._wait(0.2)
	ok("Hut wieder auf", w.hat_top().y > AT.y + 4.0, w.hat_top() - AT)
	var tris := 0
	for g: Node in w.find_children("*", "GeometryInstance3D", true, false):
		var n := 1
		var mesh: Mesh
		if g is MultiMeshInstance3D:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
			n = (g as MultiMeshInstance3D).multimesh.instance_count
		else:
			mesh = (g as MeshInstance3D).mesh
		var own: int = (mesh as ArrayMesh).surface_get_array_index_len(0) / 3 if mesh is ArrayMesh else 512
		print("  %s: %d × %d Dreiecke" % [g.name, n, own])
		tris += own * n
	ok("höchstens 90.000 Dreiecke", tris <= 90000, tris)
	var from := Time.get_ticks_usec()
	for i in 300:
		w._process(1.0 / 60.0)
	print("  Rechnen je Bild: %.2f ms" % [(Time.get_ticks_usec() - from) / 300000.0])
	w.queue_free()
