extends BeckenProbe
## Auf der Haut: weg-<Grad>, ahnungslos-<Start>, wild-<Start>, kegel, loeffel, eis.

func spots() -> Array:
	return [
		{"name": "start", "at": Vector3(0, 90.3, 13)},
		{"name": "blasen", "at": Vector3(0, 90.3, -2)},
		{"name": "kegel", "at": Vector3(-9, 90.3, -14), "yaw": 0.15},
		{"name": "zaun", "at": Vector3(0, 90.3, -42)},
		{"name": "eis", "at": Vector3(0, 93.3, -62), "wait": 0.1},
		{"name": "oben", "cam": Vector3(40, 128, 20), "look": Vector3(0, 90, -50), "near": Vector3(0, 90.3, -30)},
	]


func views(_id := "") -> void:
	await _skip()
	await super()


func _skip() -> void:
	await t._until(func() -> bool: return b.in_scene, 1.0)
	await t._wait(0.6)
	await t._tap("jump", 0.05)
	await t._until(func() -> bool: return not b.in_scene and p.grounded, 4.0)


func weg() -> void:
	grade(arg(0, 1))
	var from := Waves.time
	if arg(1) == 0:
		await _skip()
	else:
		await t._until(func() -> bool: return b.in_scene, 1.0)
		await t._until(func() -> bool: return not b.in_scene, 8.0)
		ok("Auftakt dauert höchstens 7 s", Waves.time - from < 7.0, Waves.time - from)
	from = Waves.time
	ok("Blasenkette", await run_along([Vector3(1, 90, -4), Vector3(-1.5, 90, -12.5), Vector3(1.5, 90, -19), Vector3(0, 90, -30)], 1.6), p.global_position)
	var bubbles := Waves.time - from
	await run_along([Vector3(0, 90, -44)], 2.0)
	# auf den Buckel warten: stehen bleiben, bis er trägt
	if arg(2):
		for i in 32:
			await t._wait(0.5)
			print("  %.1f s p %s boden %s buckel %s uhr %.1f" % [Waves.time - from, p.global_position, p.grounded, b.sea_high.bumps, b.sections[1]._hump])
	var over: bool = await wait_alert(func() -> bool: return p.global_position.z < -60.0 and p.grounded, 18.0)
	ok("Buckel wirft über den Zaun", over, "%s nach %.1f s" % [p.global_position, Waves.time - from])
	await run_along([Vector3(1, 90, -67.6)], 1.0)
	var high := [0.0]
	var watch := func() -> bool:
		high[0] = maxf(high[0], p.global_position.y)
		return high[0] > 94.5
	ok("dünne Haut bricht und wirft hoch", await t._until(watch, 4.0), high[0])
	ok("kommt zur Törtcheninsel", await run_along([Vector3(3, 90, -76), Vector3(0, 90, -88), Vector3(0, 90, -102)], 2.5, 14.0), p.global_position)
	ok("niemand muss Herzen verlieren", p.hearts >= p.max_hearts - 1, p.hearts)
	print("  Zeiten: Blasen %.1f s, gesamt %.1f s, %d Taler von %d" % [bubbles, Waves.time - from, p.coins, b.total])


func kegel() -> void:
	await _skip()
	var won := [false]
	for c in b.sections[1].get_children():
		if c is Kegeln:
			c.strike.connect(func() -> void: won[0] = true)
	p.place(Vector3(-12, 90.2, -17.2))
	await t._wait(0.3)
	t._go(Vector3.FORWARD)
	await t._wait(0.12)
	await t._tap("whirl", 0.05)
	t._go(Vector3.ZERO)
	var all: bool = await t._until(func() -> bool: return won[0], 5.0)
	ok("ein guter Schlag räumt alle ab", all, "%s Kirsche %s" % [b.sections[1].find_children("*", "Kegeln", false, false)[0]._down, b.sections[1].find_children("*", "Kegeln", false, false)[0]._ball.position])


func loeffel() -> void:
	await _skip()
	p.place(Vector3(6.5, 90.2, -22.5))
	await t._wait(1.2)
	for i in 900:
		var goal := Vector3(9.5, 90, -25) if p.global_position.y < 91.5 and p.grounded else (Vector3(12.5, 92, -31.5) if p.global_position.y < 92.0 or p.global_position.z > -30.8 else Vector3(17.5, 103, -48))
		t._go(t._toward(goal))
		if 0 in b.hud.found:
			break
		await tick()
	t._go(Vector3.ZERO)
	await t._wait(0.6)
	ok("Versteck 1 über Blase und Stiel", 0 in b.hud.found, p.global_position)


## Sinnvoll, aber ohne Wissen: läuft dem Weg nach, springt und haut ab und zu.
func ahnungslos() -> void:
	await _skip()
	await _stumble(arg(0, 1), 75.0)
	ok("kommt ohne Wissen durch", p.global_position.z < -100.0, "%s, %d Herzen" % [p.global_position, p.hearts])


func _stumble(start: int, limit: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = start
	var s: Abschnitt = b.sections[1]
	var from := Waves.time
	while Waves.time - from < limit and p.global_position.z > -100.0:
		var at := s.path.get_closest_offset(p.global_position)
		var goal := s.path.sample_baked(at + 7.0) + Vector3(rng.randf_range(-5, 5), 0, 0)
		t._go(t._toward(goal))
		if rng.randf() < 0.35:
			t._tap("jump", rng.randf_range(0.05, 0.3))
		elif rng.randf() < 0.2:
			t._tap("whirl", 0.05)
		await t._wait(rng.randf_range(0.3, 0.8))
	t._go(Vector3.ZERO)


func wild() -> void:
	await _skip()
	var rng := RandomNumberGenerator.new()
	rng.seed = arg(0, 1)
	for i in 110:
		t._go(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1.3, 0.7)).normalized())
		t._tap(["jump", "stomp", "whirl", "jump"][rng.randi() % 4], rng.randf_range(0.03, 0.5))
		await t._wait(0.35)
	t._go(Vector3.ZERO)
	await t._wait(2.0)
	ok("steht noch in der Welt", p.global_position.y > 89.0 and p.global_position.y < 112.0 and absf(p.global_position.x) < 34.0, p.global_position)


## Der erste Buckel zieht quer vorbei, der zweite trägt (mit Fenster): Bilder aus der Spielkamera.
func buckel() -> void:
	await _skip()
	p.place(Vector3(0, 90.2, -33))
	b.camera.yaw = 0.0
	b.camera.snap()
	for i in 8:
		await t._wait([1.6, 0.8, 0.8, 0.8, 1.9, 0.8, 1.2, 0.9][i])
		await t._shot("b01_buckel_%d" % i)
	ok("Bilder des Buckels", true)
