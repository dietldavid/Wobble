extends BeckenProbe
## Die Gummibande: Bilder jeder Haltung und ob man sie fair besiegen kann.
##   werk.sh bild b90-posen      werk.sh bot b90-kampf-2 (Grad)

func loads(_nr: int) -> Array:
	Becken.first = 1
	return [] if t._group.contains("zaehlen") else [99]


func _start() -> void:
	b.settle(true)
	Waves.active.clear()
	for e in get_tree().get_nodes_in_group("enemy"):
		e.free()
	p.place(Vector3(0, 90.2, -20))
	t._go(Vector3.ZERO)
	await t._wait(0.5)


func _rowdy(at: Vector3, wait := 9.0) -> Rowdy:
	var r := Rowdy.new(b.sea_high, wait)
	r.middle = Vector3(0, 90, -24)
	r.radius = 9.0
	r.position = at
	b.add_child(r)
	return r


func _look(at: Vector3, from: Vector3) -> void:
	b.camera.stage = func(_d: float) -> Transform3D: return Transform3D(Basis.IDENTITY, from).looking_at(at, Vector3.UP)
	b.camera._mix = 1.0


func posen() -> void:
	await _start()
	p.invincible = 99.0
	var a := _rowdy(Vector3(-1.6, 90, -25))
	var k := Kanonier.new(b.sea_high.skin, 1.0)
	k.position = Vector3(1.8, 90, -25.5)
	b.add_child(k)
	_look(Vector3(0, 90.9, -25), Vector3(0.6, 91.6, -20.4))
	p.place(Vector3(2.8, 90.2, -20.6))
	await t._wait(0.9)
	await t._shot("b90_stand")
	k._pump = 0.35
	a._timer = 0.2
	await t._wait(0.25)
	await t._shot("b90_ducken")
	await t._wait(0.3)
	await t._shot("b90_sprung")
	await _start()
	a = _rowdy(Vector3(-1.6, 90, -25))
	var c := _rowdy(Vector3(1.6, 90, -25))
	c.strong = true
	p.place(Vector3(3, 90.6, -19))
	p.become(DiveForm.new(p))
	b.settle(false)
	await t._wait(1.4)
	await t._shot("b90_ring")
	b.settle(true)
	await t._wait(0.4)
	await t._shot("b90_steckt")
	a.toss(9.0, Vector3.LEFT, 2.0)
	await t._wait(0.25)
	await t._shot("b90_fliegt")
	b.camera.stage = Callable()


## Kanonier gegen einen, der stur hinläuft und zuschlägt: Wie viele Herzen kostet das im Schnitt?
func kampf() -> void:
	grade(arg(0, 1))
	var lost := 0
	var won := 0
	var slow := 0.0
	for i in 6:
		await _start()
		p.hearts = p.max_hearts
		var k := Kanonier.new(b.sea_high.skin, 1.0)
		k.position = Vector3(3.0 * sin(i * 2.0), 90, -38)
		b.add_child(k)
		var time := 0.0
		while is_instance_valid(k) and time < 14.0 and not p.dead:
			var to := (k.global_position - p.global_position) * Vector3(1, 0, 1)
			t._go(to.normalized())
			if to.length() < 2.4 and p.whirl_left <= 0.0:
				await t._tap("whirl", 0.05)
				time += 0.05
			await get_tree().physics_frame
			time += 1.0 / 120.0
		won += 0 if is_instance_valid(k) else 1
		slow = maxf(slow, time)
		lost += p.max_hearts - p.hearts
	ok("Kanonier ist zu fassen", won >= 5, "%d von 6, längster %.1f s, %d Herzen verloren" % [won, slow, lost])


## Was steht wo: zählt die Gegner je Abschnitt (alle Abschnitte geladen).
func zaehlen() -> void:
	var by := {}
	for s: Abschnitt in b.sections.values():
		var names := {}
		for c in s.find_children("*", "Node3D", true, false):
			if c is Enemy:
				var kind: String = (c.get_script() as Script).get_global_name()
				names[kind if kind else "Qualle"] = names.get(kind if kind else "Qualle", 0) + 1
		by[s.nr] = names
	for n: int in by:
		print("   %2d %s" % [n, by[n]])
	ok("Gegner stehen", true, "")
