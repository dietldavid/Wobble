extends BeckenProbe
## Einbruch: weg-<Grad>, hoehle, strom (kein Durchkommen), ahnungslos-<Start>, wild-<Start>.

func spots() -> Array:
	return [
		{"name": "insel", "at": Vector3(0, 91.3, -101), "solid": true},
		{"name": "lagune", "at": Vector3(0, 82, -130), "solid": false, "pitch": -0.1},
		{"name": "strom", "at": Vector3(0, 84, -147), "solid": false, "pitch": -0.1},
		{"name": "strom_fest", "at": Vector3(0, 90.2, -150), "solid": true},
		{"name": "wand", "at": Vector3(0, 90.2, -181), "solid": true},
		{"name": "tor", "at": Vector3(0, 80, -183), "solid": false, "pitch": -0.1},
		{"name": "naht", "at": Vector3(6, 90.2, -108), "solid": true, "yaw": -1.1},
		{"name": "naht_links", "at": Vector3(-8, 90.2, -112), "solid": true, "yaw": 1.2},
		{"name": "wand_fern", "at": Vector3(0, 90.2, -160), "solid": true},
		{"name": "wand_schraeg", "at": Vector3(-20, 90.2, -172), "solid": true, "yaw": -0.5},
		{"name": "ecke", "at": Vector3(18, 78, -181), "solid": false, "yaw": -0.6, "pitch": -0.05},
	]


func _bell() -> void:
	if not p.form is DiveForm:
		p.become(DiveForm.new(p))
	b.sections[2]._stage = 3
	b.sections[2]._learned = true


func views(_id := "") -> void:
	_bell()
	await super()


## Schwimmt mit echten Tasten zu einem Punkt.
func swim_to(at: Vector3, near := 2.0, limit := 12.0) -> bool:
	var from := Waves.time
	while Waves.time - from < limit:
		var d := at - p.global_position
		if d.length() < near:
			break
		var yaw := atan2(-d.x, -d.z)
		b.camera.yaw = lerp_angle(b.camera.yaw, yaw, 0.08)
		b.camera.pitch = lerpf(b.camera.pitch, clampf(asin(d.normalized().y) - 0.28, -1.1, 0.9), 0.08)
		b.camera._idle = 0.0
		Input.action_press("forward")
		await tick()
	Input.action_release("forward")
	return p.global_position.distance_to(at) < near + 0.5


func weg() -> void:
	grade(arg(0, 1))
	var from := Waves.time
	await run_along([Vector3(0, 91, -103)], 0.8)
	t._go(t._toward(Vector3(0, 91, -107)))
	await t._tap("jump", 0.3)
	ok("bekommt die Glocke", await t._until(func() -> bool: return p.form is DiveForm, 4.0), p.global_position)
	t._go(Vector3.ZERO)
	ok("fliegt auf die dünne Haut", await t._until(func() -> bool: return b.in_scene, 4.0), p.global_position)
	var scene := Waves.time
	ok("Szene endet von selbst", await t._until(func() -> bool: return not b.in_scene, 12.0), "%.1f s" % (Waves.time - scene))
	ok("Welt ist flüssig, Klecks schwimmt", not b.is_solid() and (p.form as DiveForm).swimming, p.global_position)
	await swim_to(Vector3(-2, 82, -140))
	var shown: bool = await t._until(func() -> bool: return b.is_solid(), 8.0)
	ok("der Wal macht es vor: fest", shown, "")
	ok("und wieder flüssig", await t._until(func() -> bool: return not b.is_solid(), 8.0), "")
	await t._wait(1.0)
	ok("kippt selbst", await make(true), "")
	await t._until(func() -> bool: return p.grounded, 3.0)
	ok("läuft über den Strom", await run_along([Vector3(0, 90, -160), Vector3(0, 90, -180), Vector3(0, 90, -190)], 2.0), p.global_position)
	ok("Wand ist zu hoch", p.global_position.z > -196.0, "")
	await make(false)
	ok("taucht durchs Tor", await swim_to(Vector3(0, 76, -192)) and await swim_to(Vector3(0, 76, -203)), p.global_position)
	ok("erreicht das Riff", await swim_to(Vector3(0, 84, -215)), p.global_position)
	print("  Zeit %.1f s, %d Taler von %d" % [Waves.time - from, p.coins, b.total])


func hoehle() -> void:
	_bell()
	b.settle(false)
	p.place(Vector3(0, 80, -128))
	await t._wait(0.3)
	b.camera.yaw = PI
	await swim_to(Vector3(0, 77.5, -112))
	await swim_to(Vector3(0, 76.8, -104.5), 1.6)
	await t._wait(0.3)
	ok("Versteck 2 unter der Insel", 1 in b.hud.found, p.global_position)


## Schwimmen und Schub gegen den Strom: kein Durchkommen.
func strom() -> void:
	_bell()
	b.settle(false)
	p.place(Vector3(0, 80, -150))
	b.camera.yaw = 0.0
	var best := 0.0
	Input.action_press("forward")
	for i in 100:
		if i % 4 == 0:
			t._tap("whirl", 0.05)
		await t._wait(0.1)
		best = minf(best, p.global_position.z)
	Input.action_release("forward")
	ok("Gegenstrom hält auf", best > -170.0, best)


func ahnungslos() -> void:
	_bell()
	b.sections[2]._learned = false
	b.settle(false)
	p.place(Vector3(0, 82, -130))
	var rng := RandomNumberGenerator.new()
	rng.seed = arg(0, 1)
	var s: Abschnitt = b.sections[2]
	var from := Waves.time
	while Waves.time - from < 80.0 and p.global_position.z > -205.0:
		var at := s.path.get_closest_offset(p.global_position)
		var goal := s.path.sample_baked(at + 7.0) + Vector3(rng.randf_range(-4, 4), rng.randf_range(-3, 3), 0)
		if p.grounded:
			await walk_to_near(goal, 1.5, 0.9)
		else:
			await swim_to(goal, 1.5, 0.9)
		if rng.randf() < 0.18 or p.grounded and p.velocity.length() < 1.0:
			await hold_tip()
	ok("kommt durch, wenn er ab und zu kippt", p.global_position.z < -200.0, "%s nach %.0f s" % [p.global_position, Waves.time - from])


func wild() -> void:
	_bell()
	var rng := RandomNumberGenerator.new()
	rng.seed = arg(0, 1)
	for i in 100:
		t._go(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1.3, 0.7)).normalized())
		b.camera.pitch = rng.randf_range(-0.9, 0.6)
		t._tap(["jump", "stomp", "whirl", "stomp"][rng.randi() % 4], rng.randf_range(0.03, 0.9))
		await t._wait(0.4)
	t._go(Vector3.ZERO)
	await t._wait(1.5)
	ok("steht noch in der Welt", p.global_position.y > 60.0 and p.global_position.y < 112.0 and absf(p.global_position.x) < 32.0, p.global_position)


## Teilchen aus der Nähe (mit Fenster): Tropfen und Sahne in der Luft, Seifenblasen unter Wasser, Streuselregen.
func teilchen() -> void:
	_bell()
	b.settle(true)
	p.place(Vector3(12, 90.2, -128))
	await t._wait(3.5)
	var at := Vector3(0, 91.2, -140)
	for part: Array in [["luft", at], ["wasser", Vector3(0, 84, -140)]]:
		if part[0] == "wasser":
			b.settle(false)
			p.place(Vector3(12, 82, -126))
		at = part[1]
		b.camera.stage = func(_d: float) -> Transform3D: return Transform3D(Basis.IDENTITY, at + Vector3(0, 0.6, 5.5)).looking_at(at + Vector3.UP * 0.6, Vector3.UP)
		b.camera._mix = 1.0
		await t._wait(0.5)
		for i in 4:
			Kit.burst(b.sections[2], at + Vector3((i - 1.5) * 1.7, 0, 0), [Color(0.8, 1, 1), Color(1, 0.96, 0.7), Color(1, 0.4, 0.65), Color(0.4, 0.2, 0.1)][i], 14, 5.0, 0.2)
		await t._wait(0.22)
		await t._shot("b02_teilchen_" + part[0])
		Kit.confetti(b.sections[2], at + Vector3(0, 0, 2.0), 60)
		await t._wait(0.16)
		await t._shot("b02_teilchen_%s_bunt" % part[0])
	ok("Bilder der Teilchen", true)
