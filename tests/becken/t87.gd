extends BeckenProbe
## Die Gummibande: Bilder jeder Haltung und ob man sie fair besiegen kann.
##   werk.sh bild b87-posen      werk.sh bot b87-kampf-2 (Grad)

func loads(_nr: int) -> Array:
	Becken.first = 1
	if t._group.contains("lehre"):
		return [1]
	return [] if t._group.contains("zaehlen") or t._group.contains("orte") else [99]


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
	await t._shot("b87_stand")
	k._pump = 0.35
	a._timer = 0.2
	await t._wait(0.25)
	await t._shot("b87_ducken")
	await t._wait(0.3)
	await t._shot("b87_sprung")
	await _start()
	a = _rowdy(Vector3(-1.6, 90, -25))
	var c := _rowdy(Vector3(1.6, 90, -25))
	c.strong = true
	p.place(Vector3(3, 90.6, -19))
	p.become(DiveForm.new(p))
	b.settle(false)
	await t._wait(1.4)
	await t._shot("b87_ring")
	b.settle(true)
	await t._wait(0.4)
	await t._shot("b87_steckt")
	a.toss(9.0, Vector3.LEFT, 2.0)
	await t._wait(0.25)
	await t._shot("b87_fliegt")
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


## Bilder der Begegnungen im Level: shots/b87_ort_*.png
func orte() -> void:
	var only := arg(0)
	var river: Bahn = b.sections[4].track
	var ride: Walritt = b.sections[8].ride
	while b.in_scene: # Eröffnung überspringen
		await t._tap("jump", 0.05)
		await t._wait(0.2)
	for s: Dictionary in [
		{"name": "ort_1", "near": Vector3(1, 90.3, -27), "cam": Vector3(-1, 94, -25), "look": Vector3(3, 90.6, -39), "solid": true},
		{"name": "ort_1b", "near": Vector3(0, 90.3, -76), "cam": Vector3(3, 95, -72), "look": Vector3(-4, 90.6, -94), "solid": true},
		{"name": "ort_2", "near": Vector3(0, 90.3, -154), "cam": Vector3(0, 95, -150), "look": Vector3(0, 90.4, -168), "solid": false},
		{"name": "ort_3", "near": Vector3(0, 96.3, -243), "cam": Vector3(0, 101, -236), "look": Vector3(6, 96.4, -249), "solid": false},
		{"name": "ort_4", "near": river.at(70, 0, 1), "cam": river.at(71, 0, 4.0), "look": river.at(84, 0, 0.4), "solid": true},
		{"name": "ort_5", "near": Vector3(-25, 34.6, -1030), "cam": Vector3(-29, 36, -1012), "look": Vector3(-29, 34.5, -1030), "solid": true},
		{"name": "ort_7", "near": Vector3(31, 40.4, -1104), "cam": Vector3(32, 45, -1101), "look": Vector3(20, 40.6, -1122), "solid": true},
		{"name": "ort_8", "near": ride.track.at(ride.place_at(5.0), 0, 1), "cam": ride.track.at(ride.place_at(5.0), 0, 7), "look": ride.track.at(ride.place_at(6.2), 0, 0), "solid": false}]:
		p.invincible = 99.0
		if only and not (s.name as String).contains(str(only)):
			continue
		s.wait = 0.9
		b._go_to(Karte.nr_at(s.near))
		await _set_up(s)
		await t._shot("b87_" + s.name)
		b.camera.stage = Callable()


## Kommen die Tastenbilder für Schub, Stoß und Kreisel, und verschwinden sie nach dem ersten Benutzen?
func lehre() -> void:
	Lehre.known.clear()
	while b.in_scene:
		await t._tap("jump", 0.05)
		await t._wait(0.2)
	var foe := get_tree().get_nodes_in_group("enemy").filter(func(e: Node3D) -> bool: return e.global_position.z > -50.0)[0] as Gummidrop
	for step: Array in [["jump", Vector3(6, 90.3, -14)], ["dash", Vector3(4, 90.3, -31)], ["whirl", Vector3(3, 90.3, -80)]]:
		p.invincible = 99.0
		foe._timer = 9.0
		if step[0] == "whirl":
			for e: Gummidrop in get_tree().get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return e is Gummidrop and e != foe):
				e._timer = 9.0
				e.global_position = Vector3(e.global_position.x * 0.4 + 2.0, 90, -83)
		p.place(step[1])
		await t._wait(1.7)
		var shown: String = b.hud._key_now
		await t._shot("b87_lehre_" + step[0])
		if step[0] == "dash":
			await t._tap("dash", 0.05)
		else:
			Input.action_press(step[0])
			await t._wait(1.3)
			Input.action_release(step[0])
		await t._wait(0.3)
		ok("Tastenbild %s" % step[0], shown.begins_with(step[0]) and Lehre.known.has(step[0]), "%s, gelernt %s" % [shown, Lehre.known.keys()])
