extends BeckenProbe
## Im Wal: weg-<Grad>, teil-<Raum>-<Grad>, schluck, stur (nur stampfen), ahnungslos-<Start>-<Raum>, wild-<Start>, views, b07-film-bild.

const X := 2000.0
const STARTS := [Vector3(X, 40.5, -9), Vector3(X + 1, 40.5, -48), Vector3(X, 40.5, -88), Vector3(X, 40.5, -129.5), Vector3(X, 46.5, -178)]


func spots() -> Array:
	return [
		{"name": "draussen", "at": Vector3(31, 40.3, -1102), "yaw": 0.48, "solid": true, "pitch": -0.2},
		{"name": "wal_nah", "cam": Vector3(35, 49, -1104), "look": Vector3(12, 41, -1138), "near": Vector3(31, 40.3, -1102), "solid": true},
		{"name": "kammer1", "at": Vector3(X, 40.3, -13), "yaw": 0.0, "solid": true, "pitch": -0.25},
		{"name": "kammer2", "at": Vector3(X, 40.3, -48), "yaw": 0.0, "solid": false, "pitch": -0.35},
		{"name": "kammer3", "at": Vector3(X, 40.3, -88), "yaw": 0.0, "solid": true, "pitch": -0.2},
		{"name": "kammer4", "at": Vector3(X, 40.3, -129), "yaw": 0.0, "solid": true, "pitch": -0.2},
		{"name": "falte", "at": Vector3(X, 40.3, -152), "yaw": 0.0, "solid": true, "pitch": -0.1},
		{"name": "herz", "at": Vector3(X, 46.4, -177), "yaw": 0.0, "solid": true, "pitch": -0.2},
		{"name": "k_rutsche", "cam": Vector3(X + 8.6, 76, 45), "look": Vector3(X - 3, 67, 32), "near": Vector3(X, 40.3, -13), "solid": true},
		{"name": "k_wand", "at": Vector3(X - 6, 40.3, -26), "yaw": 1.1, "solid": true, "pitch": -0.05},
		{"name": "k_hoch", "cam": Vector3(X, 66, -181), "look": Vector3(X, 56, -196), "near": Vector3(X, 46.4, -178), "solid": true},
		{"name": "herz_oben", "cam": Vector3(X + 7, 60, -178), "look": Vector3(X, 47, -192), "near": Vector3(X, 46.4, -178), "solid": true},
	]


func a() -> Node:
	return b.sections[7]


func schluck() -> void:
	grade(1)
	await _swallowed()


func _swallowed() -> void:
	if not through:
		b.settle(true)
		p.place(Karte.SEAMS[7][0])
	await t._wait(0.3)
	for i in 1500:
		if a()._busy:
			break
		t._go(t._toward(a().whale.throat()))
		await tick()
	t._go(Vector3.ZERO)
	ok("der Wal schluckt Klecks", await t._until(func() -> bool: return a().inside, 6.0), p.global_position)
	Input.action_press("right")
	await t._wait(1.2)
	Input.action_release("right")
	ok("Rutsche endet im Bauch", await t._until(func() -> bool: return p.ride == null and p.global_position.y < 41.5, 9.0), p.global_position)
	print("  Taler in der Rutsche: ", p.coins)


func teil() -> void:
	grade(arg(1, 1))
	var i := arg(0, 0)
	if i == 4:
		a().doors.map(func(d: Node) -> void: d.set_open(true))
	b.settle(i != 1)
	p.place(STARTS[i])
	await t._wait(0.4)
	await _room(i)


func weg() -> void:
	grade(arg(0, 1))
	var from := Waves.time
	await _swallowed()
	for i in 5:
		await _room(i)
		print("  %5.1f s  Raum %d  %s" % [Waves.time - from, i, p.global_position])
	print("  Zeit %.1f s, %d Taler von %d, %d Herzen" % [Waves.time - from, p.coins, b.total, p.hearts])


func _room(i: int) -> void:
	var s := a()
	var row: WalTeile.Kette = s.rows[i]
	if i < 3:
		await _solve(row)
		ok("Klappe %d offen" % (i + 1), s.doors[i].open)
		await make(true)
		await walk_to_near(Vector3(X, 40, s.DOORS[i] - 4.0), 1.5, 14.0)
		ok("durch Klappe %d" % (i + 1), p.global_position.z < s.DOORS[i] - 1.0, p.global_position)
	elif i == 3:
		await _ledge(row)
	else:
		for k in 3:
			var before: int = s.round_nr
			await _solve(row)
			await t._until(func() -> bool: return s.sneezed or s.round_nr > before and s._rise <= 0.0 and not row.finished, 5.0)
			ok("Runde %d im Herzschacht" % (k + 1), s.sneezed or s.round_nr > before, "%s, Pegel %.1f" % [p.global_position, s.shaft.position.y])
		ok("HATSCHI", await t._until(func() -> bool: return p.global_position.x < 1000.0, 5.0), p.global_position)


## Kette zum Klingen bringen, wie ein kluger Spieler.
func _solve(row: WalTeile.Kette) -> void:
	var rounds := 0
	var from := Waves.time
	while not row.finished and Waves.time - from < 60.0:
		rounds += 1
		if not row.linked():
			await make(false)
			for i in 1800:
				if row.linked(0.3) and row.linked(0.44) and row.linked(0.56):
					break
				await tick()
			await hold_tip()
			await t._until(func() -> bool: return p.grounded, 3.0)
			if not row.linked():
				continue
		elif not b.is_solid():
			await make(true)
			await t._until(func() -> bool: return p.grounded, 3.0)
			continue
		for m in row.bitters.duplicate():
			if not is_instance_valid(m):
				continue
			for i in 900:
				if not is_instance_valid(m) or m.is_queued_for_deletion() or m.tossed:
					break
				t._go(t._toward(m.global_position) if t._flat_dist(m.global_position) > 1.4 else Vector3.ZERO)
				if t._flat_dist(m.global_position) < 1.9:
					t._tap("whirl", 0.05)
				await tick()
			t._go(Vector3.ZERO)
		var first := row.pearls[0]
		if row.closed:
			for q in row.pearls:
				if t._flat_dist(q.at) < t._flat_dist(first.at):
					first = q
		if row.closed: # ums Herz herum
			var mid: Vector3 = a().HEART
			var out: Vector3 = ((first.at - mid) * Vector3(1, 0, 1)).normalized()
			await walk_to_near(first.at + out * 1.2, 1.6, 4.0)
		else:
			await walk_to_near(first.at + Vector3(0, 0, 1.6), 1.0, 8.0)
		await press("stomp", 0.05)
		var tries := row.pearls.size() * 1.8 + 1.5
		await t._until(func() -> bool: return row.finished, tries)
	print("   Kette: %d Anläufe, %.1f s, %d Herzen" % [rounds, Waves.time - from, p.hearts])


## Kette anstoßen, der Riesenwelle entgegen und mit ihr auf die Magenfalte.
func _ledge(row: WalTeile.Kette) -> void:
	var last := row.pearls[5]
	for tries in 5:
		await make(true)
		await run_along([Vector3(X - 3, 40, -140), Vector3(X - 5, 40, -152)], 1.5, 5.0)
		await walk_to_near(row.pearls[0].at + Vector3(1.6, 0, 0), 0.8, 6.0)
		await press("stomp", 0.05)
		await t._wait(0.7)
		await walk_to_near(Vector3(X, 40, -151), 0.8, 5.0)
		var before := last.lit
		await t._until(func() -> bool: return last.lit > 0.9, 12.0)
		for i in 500:
			var crest := Waves.crest_near(p.global_position, 40.0, 0.7)
			if crest and crest.amp > 1.6 or p.global_position.z < -152.0:
				break
			await tick()
		var from := Waves.time
		while Waves.time - from < 4.0:
			t._go(Vector3(0, 0, -1))
			if p.global_position.z < -158.5 and p.can_wave_jump and p.grounded:
				var at := p.global_position
				Input.action_press("jump")
				await t._wait(0.6)
				Input.action_release("jump")
				print("   Wellensprung bei ", at, " Höhe jetzt ", p.global_position.y, " vorher ", before)
			await tick()
			if p.grounded and p.global_position.y > 45.5:
				break
		t._go(Vector3.ZERO)
		if p.global_position.y > 45.5:
			break
	ok("auf der Magenfalte", p.global_position.y > 45.5, p.global_position)
	await walk_to_near(Vector3(X, 46, -178), 1.0, 5.0)
	ok("im Herzschacht", p.global_position.z < -176.5, p.global_position)


## Nur stampfen, nie kippen oder denken: Raum 2 darf so nicht aufgehen.
func stur() -> void:
	grade(1)
	b.settle(true)
	p.place(STARTS[1])
	await t._wait(0.4)
	var row: WalTeile.Kette = a().rows[1]
	for q in row.pearls:
		await walk_to_near(q.at + Vector3(0, 0, 1.5), 1.0, 5.0)
		await press("stomp", 0.05)
		await t._wait(2.6)
	ok("einzelne Stampfer genügen nicht", not row.finished, row.count())


func ahnungslos() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = arg(0, 1)
	var i := arg(1, 0)
	grade(1)
	b.settle(true)
	p.place(STARTS[i])
	await t._wait(0.4)
	var s := a()
	var row: WalTeile.Kette = s.rows[i]
	var from := Waves.time
	var huge := [false]
	row.done.connect(func() -> void: huge[0] = true)
	while not huge[0] and Waves.time - from < 80.0:
		if p.global_position.x < 1000.0: # verloren: Im Spiel ginge es am Eingang des Raums weiter
			p.place(STARTS[i])
			await t._wait(0.4)
		if b.hud._key_time > 0.0 and rng.randf() < 0.6: # wer das Tastenbild sieht, probiert es meistens
			if b.hud._key_now.begins_with("whirl"):
				var foe: Node3D = row.in_the_way()
				if foe:
					await walk_to_near(foe.global_position, 1.5, 2.0)
				await press("whirl", 0.05)
				continue
			if b.hud._key_now.ends_with("tap"):
				await press("stomp", 0.05)
			else:
				await hold_tip()
			await t._wait(1.0)
			continue
		match rng.randi() % 5:
			0, 1: # die Perlen fallen auf
				var q := row.pearls[rng.randi() % row.pearls.size()]
				await walk_to_near(q.at + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)), 1.2, 3.0)
				await press("stomp", 0.05)
				await t._wait(rng.randf_range(0.8, 3.0))
			2: await hold_tip()
			3:
				t._go(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized())
				t._tap("whirl", 0.05)
				await t._wait(0.7)
				t._go(Vector3.ZERO)
			4: await t._wait(0.8)
	ok("schafft Raum %d mit Probieren" % i, huge[0], "%.0f s, %d Herzen, %s" % [Waves.time - from, p.hearts, p.global_position])


func wild() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = arg(0, 1)
	b.settle(false)
	p.place(STARTS[rng.randi() % 5])
	for i in 100:
		t._go(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized())
		t._tap(["jump", "stomp", "whirl", "stomp"][rng.randi() % 4], rng.randf_range(0.03, 0.9))
		await t._wait(0.4)
	t._go(Vector3.ZERO)
	ok("noch in der Welt", p.global_position.y > 30.0 and p.global_position.y < 90.0 and absf(p.global_position.x - X) < 17.0 or p.global_position.x < 1000.0, p.global_position)


func ring() -> void:
	b.settle(true)
	p.place(STARTS[4])
	await t._wait(0.5)
	var row: WalTeile.Kette = a().rows[4]
	for i in 12:
		t._go(t._toward(row.pearls[1].at))
		await t._wait(0.2)
		print(" geht ", p.global_position, " v ", p.velocity, " Boden ", p.grounded, " ", p.surface, " frozen ", p.frozen, " room ", a().room(), " Pegel ", a().shaft.position.y, " h ", a().shaft.skin.height(p.global_position), " rand ", a().shaft.skin.edge_distance(p.global_position))
	t._go(Vector3.ZERO)
	await press("stomp", 0.05)
	for i in 30:
		await t._wait(0.1)
		print("   st ", p.stomp, " ", p.global_position, " v ", p.velocity.y, " Boden ", p.grounded, " aim ", b.sea_low.aim, " busy ", a()._busy, " szene ", b.in_scene)
		print("  ", i, " ", row.pearls.map(func(q: Node) -> String: return "%.1f" % q.lit), " n=", row.count(), " Wellen ", Waves.active.map(func(w: Variant) -> String: return "%s@%.0f/%.0f" % ["S" if w.by_player else "-", w.radius_at(w.age), w.origin.y]))


## Bilderfolge vom Verschlucken und aus der Rutsche.
func film_schluck() -> void:
	b.settle(true)
	p.place(Vector3(33, 40.4, -1100))
	await t._wait(0.3)
	for i in 1500:
		if a()._busy:
			break
		t._go(t._toward(a().whale.throat()))
		await tick()
	t._go(Vector3.ZERO)
	for i in 3:
		await t._wait(0.7)
		await t._shot("b07_schluck_%d" % i)
	await t._until(func() -> bool: return a().inside, 5.0)
	for i in 3:
		await t._wait(1.1)
		await t._shot("b07_schluck_%d" % (i + 3))


## Bilderfolge: Kette in Kammer 1, Riesenwelle, Herz.
func film_kette() -> void:
	b.settle(true)
	p.place(STARTS[0])
	await t._wait(0.4)
	var row: WalTeile.Kette = a().rows[0]
	await walk_to_near(row.pearls[0].at + Vector3(0, 0, 1.6), 1.0, 8.0)
	await press("stomp", 0.05)
	for i in 6:
		await t._wait(1.0)
		await t._shot("b07_kette_%d" % i)



## Bilder von drinnen brauchen das Licht des Bauchs; sonst schaltet es der Schluck ein.
func _set_up(s: Dictionary) -> void:
	await super(s)
	if p.global_position.x > 1000.0 and not a().inside:
		a().enter()
		await t._wait(0.5)
