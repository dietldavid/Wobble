extends BeckenProbe
## Krawallkuchen: klug-<Grad> kippt und kickt, stur-<Grad> haut nur drauf, wild-<Start>.

func loads(_nr: int) -> Array:
	return [5, 6, 7]


func spots() -> Array:
	return [
		{"name": "landung", "at": Vector3(44, 40.3, -1076), "yaw": 0.0, "solid": true, "pitch": -0.2},
		{"name": "drinnen", "at": Vector3(50, 40.3, -1068), "yaw": 0.35, "solid": true, "pitch": -0.3},
		{"name": "tor", "at": Vector3(37, 40.3, -1091), "yaw": 0.48, "solid": true, "pitch": -0.2},
		{"name": "oben", "cam": Vector3(38, 92, -1034), "look": Vector3(30, 40, -1100), "near": Vector3(44, 40.3, -1076), "solid": true},
	]


func a() -> Node:
	return b.sections[6]


func _enter_ring() -> void:
	if not through:
		b.settle(true)
		p.place(Karte.ARENA + Vector3(0, 0.4, 2))
	await t._wait(0.5)
	await walk_to_near(a().gong.global_position, 1.6, 6.0)
	await press("whirl", 0.05)
	ok("Gong startet den Kampf", await t._until(func() -> bool: return a().wave == 0, 2.0))


func klug() -> void:
	grade(arg(0, 1))
	await _enter_ring()
	var from := Waves.time
	p.hearts_changed.connect(func(_a = 0, _b = 0) -> void: print("   Herz! ", p.global_position, " ", a().foes.map(func(f: Rowdy) -> String: return "%.1f/%.1f" % [f.global_position.distance_to(p.global_position), f.global_position.y])))
	var lost := [0]
	p.defeated.connect(func() -> void: lost[0] += 1)
	var s := a()
	var tips := 0
	var pics := 0
	var said := 0.0
	while not s.won and lost[0] == 0 and Waves.time - from < 110.0:
		if Waves.time > said:
			said = Waves.time + 2.0
			print("  %.0f Runde %d fest %s Klecks %s %s" % [Waves.time - from, s.wave + 1, b.is_solid(), p.global_position.round(), s.foes.map(func(f: Rowdy) -> String: return "%s%s@%.0f" % [["hop","sunk","STECK","PUCK"][f.mode], "*" if f.crown else "", f.global_position.y])])
		if s.foes.is_empty():
			t._go(Vector3.ZERO)
			await tick()
			continue
		var target: Rowdy = null
		var near := INF
		for f: Rowdy in s.foes:
			if f.mode == Rowdy.STUCK and f.global_position.distance_to(p.global_position) < near:
				near = f.global_position.distance_to(p.global_position)
				target = f
		if s.foes.any(func(f: Rowdy) -> bool: return f.mode == Rowdy.PUCK): # erst zusehen
			t._go(Vector3.ZERO)
			await tick()
			continue
		if target == null or not b.is_solid():
			t._go(Vector3.ZERO)
			var all_down: bool = s.foes.all(func(f: Rowdy) -> bool: return f.global_position.y < 42.5)
			if b.is_solid() and all_down:
				await hold_tip()
				tips += 1
				await t._wait(0.5)
			if not b.is_solid():
				await hold_tip()
				tips += 1
				await t._until(func() -> bool: return p.grounded, 2.0)
			else:
				await tick()
			continue
		# hinter den Puck, so dass ein anderer in Schussrichtung liegt
		var aim: Vector3 = (s.C - target.global_position) * Vector3(1, 0, 1)
		var close := INF
		for f: Rowdy in s.foes:
			if f != target and f.global_position.distance_to(target.global_position) < close:
				close = f.global_position.distance_to(target.global_position)
				aim = (f.global_position - target.global_position) * Vector3(1, 0, 1)
		var stand: Vector3 = target.global_position - aim.normalized() * 1.7
		if t._flat_dist(stand) > 0.7 and t._flat_dist(target.global_position) > 1.5:
			t._go(t._toward(stand))
			await tick()
			continue
		t._go(Vector3.ZERO)
		print("   Tritt: Abstand %.1f, Höhe %.1f" % [t._flat_dist(target.global_position), p.global_position.y - target.global_position.y])
		await press("whirl", 0.05)
		if t._group.ends_with("-bild") and pics < 6:
			await t._wait(0.12)
			await t._shot("b06_kampf_%d" % pics)
			pics += 1
		await t._wait(0.35)
	t._go(Vector3.ZERO)
	ok("Kampf gewonnen", s.won, "%.0f s, %d mal gekippt, %d Herzen, Runde %d" % [Waves.time - from, tips, p.hearts, s.wave + 1])


func stur() -> void:
	grade(arg(0, 1))
	await _enter_ring()
	var from := Waves.time
	p.hearts_changed.connect(func(_a = 0, _b = 0) -> void: print("   Herz! ", p.global_position, " ", a().foes.map(func(f: Rowdy) -> String: return "%.1f/%.1f" % [f.global_position.distance_to(p.global_position), f.global_position.y])))
	var lost := [0]
	p.defeated.connect(func() -> void: lost[0] += 1)
	var s := a()
	while not s.won and lost[0] == 0 and Waves.time - from < 110.0:
		if s.foes.size():
			var f: Rowdy = s.foes[0]
			t._go(t._toward(f.global_position))
			if t._flat_dist(f.global_position) < 2.0:
				t._tap("whirl", 0.05)
		await tick()
	t._go(Vector3.ZERO)
	var must_lose := arg(0, 1) > 0
	ok("wer nur draufhaut, gewinnt nicht" if must_lose else "auf Gemütlich reicht Draufhauen", not s.won if must_lose else s.won, "%.0f s, Runde %d, %d Herzen" % [Waves.time - from, s.wave + 1, p.hearts])


func wild() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = arg(0, 1)
	await _enter_ring()
	for i in 90:
		t._go(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized())
		t._tap(["jump", "stomp", "whirl", "stomp"][rng.randi() % 4], rng.randf_range(0.03, 0.9))
		await t._wait(0.4)
	t._go(Vector3.ZERO)
	ok("noch in der Welt", p.global_position.y > 30.0 and p.global_position.y < 60.0, p.global_position)
