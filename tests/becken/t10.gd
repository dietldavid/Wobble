extends BeckenProbe
## Baron Blubber: klug-<Grad> kennt die drei Tricks, stur-<Grad> schlägt nur drauf, phase-<n>-<Grad>,
## strudel, insel, film, wild-<Start>.


func s() -> Node:
	return b.sections[10]


func _enter() -> void:
	if not through:
		p.place(Vector3(3, 48, -2015))
	for i in 120 * 25: # vom Wall über die Stufen hinunter
		if s().met:
			break
		if through:
			steer(BaronKampf.C)
		await tick()
	halt()
	ok("der Baron zeigt sich", s().met, p.global_position)
	await t._until(func() -> bool: return s().fight.state != 0 and not b.in_scene, 10.0)


func flip(solid: bool) -> bool:
	if b.sea_low.solid == solid:
		return true
	Input.action_press("stomp")
	await t._until(func() -> bool: return (p.form as DiveForm).armed, 2.5)
	Input.action_release("stomp")
	return await t._until(func() -> bool: return b.sea_low.solid == solid, 1.5)


func steer(goal: Vector3, much := 1.0) -> void:
	var d := goal - p.global_position
	d.y = 0.0
	if d.length() < 0.35 or much == 0.0:
		halt()
		return
	var v := Basis(Vector3.UP, -p.camera_yaw) * d.normalized() * clampf(d.length() / 1.2, 0.35, 1.0) * much
	for q: Array in [["left", -v.x], ["right", v.x], ["forward", -v.z], ["back", v.z]]:
		if q[1] > 0.05:
			Input.action_press(q[0], q[1])
		else:
			Input.action_release(q[0])


func halt() -> void:
	for key: String in ["left", "right", "forward", "back"]:
		Input.action_release(key)


func klug() -> void:
	grade(arg(0, 1))
	await _enter()
	await _battle(1, 4)


func phase() -> void:
	var n := arg(0, 1)
	grade(arg(1, 1))
	await _enter()
	var f: BaronKampf = s().fight
	f.phase = n
	f.left = f.full()
	f._begin_phase()
	await _battle(n, n + 1)


## Spielt mit Verstand bis vor Phase until (4 = Sieg).
func _battle(from: int, until: int) -> void:
	var f: BaronKampf = s().fight
	var began := Waves.time
	var seen := from
	var deaths := [0]
	p.defeated.connect(func() -> void: deaths[0] += 1)
	var last_hurt := p.hearts
	var was := -1
	while f.state != BaronKampf.GONE and f.phase < until and Waves.time - began < float(arg(2, 150)):
		if f.state != was:
			was = f.state
			print("      %5.1f [%.0f s echt] %-12s Meer %s, Klecks %s, Baron %s, fehlt %d" % [Waves.time - began, Time.get_ticks_msec() / 1000.0, BaronKampf.NAMES[f.state], "fest" if b.sea_low.solid else "flüssig", (p.global_position - BaronKampf.C).snapped(Vector3.ONE * 0.1), (f._pos - BaronKampf.C).snapped(Vector3.ONE * 0.1), f.left])
		if f.phase != seen:
			print("   Phase %d nach %.1f s, %d Herzen, %d Niederlagen" % [seen, Waves.time - began, p.hearts, deaths[0]])
			seen = f.phase
		if p.hearts < last_hurt:
			print("      getroffen: Baron %s, Phase %d, %.1f s" % [BaronKampf.NAMES[f.state], f.phase, Waves.time - began])
		last_hurt = p.hearts
		match f.phase:
			1: await _one(f)
			2: await _two(f)
			3: await _three(f)
	halt()
	ok("Phasen %d bis %d geschafft" % [from, until - 1], f.phase >= until or f.state == BaronKampf.GONE, "%.1f s, %d Herzen, %d Niederlagen, zuletzt %s" % [Waves.time - began, p.hearts, deaths[0], BaronKampf.NAMES[f.state]])


func _one(f: BaronKampf) -> void:
	match f.state:
		BaronKampf.WARN, BaronKampf.RISE: # weg von der Marke, aber erst nach einer menschlichen Schrecksekunde
			if f.state == BaronKampf.WARN and f.time > 0.85 * f.warn() + 0.2 - 0.25:
				await tick()
				return
			var off := p.global_position - f._aim
			steer(p.global_position + (off if Vector2(off.x, off.z).length() > 0.5 else Vector3.RIGHT) * Vector3(4, 0, 4) + (BaronKampf.C - p.global_position) * 0.2)
			await tick()
		BaronKampf.HOVER:
			halt()
			await flip(true)
			await tick()
		BaronKampf.STUCK:
			var goal := f.hat.global_position
			steer(goal)
			var d := goal - p.global_position
			if Vector2(d.x, d.z).length() < 3.6 and p.grounded:
				t._tap("jump", 0.35)
			if not p.grounded and Vector2(d.x, d.z).length() < 1.2 and p.global_position.y > goal.y + 0.3 and p.velocity.y < 3.0:
				t._tap("stomp", 0.05)
			await tick()
		_:
			if f.state == BaronKampf.LURK and b.sea_low.solid:
				await flip(false)
			steer(BaronKampf.C + (p.global_position - BaronKampf.C).normalized() * 12.0, 0.5)
			await tick()


## Drückt wild durcheinander, in jeder Phase: nichts darf hängen, nichts darf Klecks aus dem Kessel werfen.
func wild(_id := "") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + arg(0, 1)
	grade(arg(0, 1) % 3)
	await _enter()
	var f: BaronKampf = s().fight
	var out := 0
	for i in 150:
		if i == 50 or i == 100: # jede Phase kommt dran
			f.phase = 1 + i / 50
			f.left = f.full()
			f._begin_phase()
		t._go(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized())
		t._tap(["jump", "stomp", "whirl", "stomp"][rng.randi() % 4], rng.randf_range(0.03, 0.9))
		await t._wait(0.4)
		var d := p.global_position - BaronKampf.C
		if not p.dead and (Vector2(d.x, d.z).length() > 75.0 or d.y < -14.0 or not d.is_finite()):
			out += 1
	halt()
	await t._wait(1.5) # letzte Taste loslassen und die Kipp-Zeitlupe ausklingen lassen
	ok("bleibt im Kessel", out == 0, "%d mal draußen, zuletzt %s" % [out, p.global_position - BaronKampf.C])
	ok("Kampf läuft noch", f.state != BaronKampf.SLEEP and is_equal_approx(Engine.time_scale, 1.0), "%s, Zeit %.2f" % [BaronKampf.NAMES[f.state], Engine.time_scale])


func _two(f: BaronKampf) -> void:
	match f.state:
		BaronKampf.INHALE:
			if f.time < 3.3 and not b.sea_low.solid:
				halt()
				await flip(true)
			var away := p.global_position - f._pos
			steer(p.global_position + away.normalized() * 5.0)
			await tick()
		BaronKampf.DRILL:
			var off := p.global_position - f._pos
			var side := off.cross(Vector3.UP).normalized()
			steer(p.global_position + (side if f.time < 1.4 else off.normalized()) * 6.0 + (BaronKampf.C - p.global_position) * 0.15)
			await tick()
		BaronKampf.SPIT, BaronKampf.AIM:
			halt()
			for n: Node3D in t.get_tree().get_nodes_in_group("thorn"):
				if not n.back and n.global_position.distance_to(p.global_position) < 4.5:
					t._tap("whirl" if b.sea_low.solid else "stomp", 0.05)
					await t._wait(0.12)
					break
			await tick()
		_:
			steer(BaronKampf.C, 0.4)
			await tick()


func _three(f: BaronKampf) -> void:
	var near: Node3D = f.chain.pearls[0]
	for q in f.chain.pearls:
		var away: float = q.global_position.distance_to(f._pos)
		if q.global_position.distance_to(p.global_position) - away * 0.4 < near.global_position.distance_to(p.global_position) - near.global_position.distance_to(f._pos) * 0.4:
			near = q
	if f.state == BaronKampf.BIG_ROLL:
		var off := p.global_position - f._pos
		var side := f._v.cross(Vector3.UP).normalized()
		steer(p.global_position + side * signf(side.dot(off) + 0.01) * 8.0 + (BaronKampf.C - p.global_position) * 0.12)
		await tick()
		return
	if not b.sea_low.solid:
		await tick()
		return
	var goal := near.global_position
	var d := goal - p.global_position
	if Vector2(d.x, d.z).length() < 3.2 and f.chain.idle > 3.6:
		if p.grounded:
			t._tap("jump", 0.3)
			await t._wait(0.3)
			t._tap("stomp", 0.05)
			await t._wait(0.35)
		else:
			await tick()
	else:
		steer(goal)
		await tick()


## Springt und stampft nur, kippt nie.
func stur() -> void:
	grade(arg(0, 1))
	await _enter()
	var f: BaronKampf = s().fight
	var began := Waves.time
	while Waves.time - began < 70.0 and f.phase == 1:
		steer(f._pos)
		t._tap(["jump", "stomp", "whirl"][randi() % 3], 0.05)
		await t._wait(0.2)
	halt()
	ok("nur draufhauen reicht nicht", f.phase == 1, "%d Treffer fehlen" % f.left)


func strudel() -> void:
	s().met = true
	s().fight.state = BaronKampf.GONE
	s().ride_down()
	await surf()


## Den Strudel hinunter bis ins Ziel.
func surf() -> void:
	var f: Fluss = s().strudel.fluss
	var began := Waves.time
	while f.on and Waves.time - began < 50.0:
		var want := 0.0
		for o in f.hurdles:
			if o.from.x > f.s and o.from.x < f.s + 24.0:
				if o.to.z - o.from.z < 1.5 and o.to.y - o.from.y > 7.0:
					if o.from.x - f.s < 5.0:
						t._tap("jump", 0.2)
				elif absf(o.from.y + o.to.y) > 0.5 and o.from.y < f.x + 1.2 and o.to.y > f.x - 1.2:
					want = -signf(o.from.y + o.to.y)
				break
		Input.action_release("left")
		Input.action_release("right")
		if want != 0.0:
			Input.action_press("left" if want < 0.0 else "right")
		await tick()
	Input.action_release("left")
	Input.action_release("right")
	ok("unten angekommen", not f.on, "%.1f s, %d Stöße, Taler %d" % [Waves.time - began, f.hits, p.coins])
	ok("auf der Festinsel", await t._until(func() -> bool: return p.grounded and p.global_position.distance_to(s().ISLE) < 16.0, 8.0), p.global_position)
	await _finish()


func _finish() -> void:
	var began := Waves.time
	while not b.ending and Waves.time - began < 10.0:
		steer(s().ISLE)
		await tick()
	halt()
	ok("Ziel", b.ending, "")


func insel() -> void:
	s().arrive()
	await t._wait(1.4)
	await t._shot("b10_insel_0")
	await t._wait(1.6)
	await t._shot("b10_insel_1")
	await _finish()
	await t._wait(1.0)
	await t._shot("b10_insel_2")
	await t._wait(1.4)
	await t._shot("b10_insel_3")


func views(_id := "") -> void:
	await t._wait(0.6)
	await t._shot("b10_wall")
	p.place(Vector3(3, 48, -2015))
	await t._wait(3.0)
	await t._shot("b10_0")
	await t._wait(1.8)
	await t._shot("b10_1")
	var f: BaronKampf = s().fight
	await t._until(func() -> bool: return f.state == BaronKampf.LURK and not b.in_scene, 8.0)
	p.place(Vector3(2, 41, -2044))
	await t._until(func() -> bool: return f.state == BaronKampf.HOVER, 8.0)
	await t._wait(0.2)
	await t._shot("b10_2")
	b.settle(true)
	await t._until(func() -> bool: return f.state == BaronKampf.STUCK, 4.0)
	await t._wait(0.5)
	await t._shot("b10_3")
	f.phase = 2
	f.left = 2
	f._begin_phase()
	p.place(Vector3(3, 41, -2054))
	await t._until(func() -> bool: return f.state == BaronKampf.INHALE and f.time < 2.2, 8.0)
	await t._shot("b10_4")
	await t._until(func() -> bool: return f.state == BaronKampf.SPIT, 12.0)
	await t._wait(0.5)
	await t._shot("b10_5")
	f.phase = 3
	f.left = 2
	f._begin_phase()
	p.place(Vector3(4, 41, -2040))
	await t._until(func() -> bool: return f.state == BaronKampf.BIG_ROLL, 8.0)
	await t._wait(0.4)
	await t._shot("b10_6")
	f.chain.done.emit()
	await t._wait(0.15)
	await t._shot("b10_7")


func finale() -> void:
	await _enter()
	s().fight.state = BaronKampf.GONE
	s()._finale()
	for i in 6:
		await t._wait(1.35)
		await t._shot("b10_f%d" % i)
	await t._until(func() -> bool: return s().strudel.fluss.on, 6.0)
	for i in 4:
		await t._wait(2.5)
		await t._shot("b10_s%d" % i)
	s().strudel.fluss.s = s().strudel.track.length - 5.0
	await t._until(func() -> bool: return not s().strudel.visible, 5.0)
	await t._wait(1.0)
	await t._shot("b10_i0")
	await t._wait(2.0)
	await t._shot("b10_i1")



## Bilder vom Ende des Strudels: b10-abfluss.
func abfluss() -> void:
	s().met = true
	s().fight.state = BaronKampf.GONE
	s().ride_down()
	var f: Fluss = s().strudel.fluss
	await t._until(func() -> bool: return f.on, 10.0)
	f.s = s().strudel.track.length - 62.0
	for i in 6:
		await t._wait(0.35)
		await t._shot("b10_ab%d" % i)


## Mitten im Strudel wählt jemand im Pausenmenü "Zum Checkpoint": Die Fahrt läuft weiter und endet im Ziel.
func strudelmenue() -> void:
	s().met = true
	s().fight.state = BaronKampf.GONE
	s().ride_down()
	var f: Fluss = s().strudel.fluss
	await t._until(func() -> bool: return f.on, 10.0)
	await t._wait(3.0)
	p.to_checkpoint()
	await t._wait(0.5)
	ok("Fahrt läuft weiter", f.on and p.ride == f, "%s, bei %.0f" % [p.global_position, f.s])
	await surf()


func spots() -> Array:
	return [
		{"name": "k_rand", "at": Vector3(18, 41, -2027), "yaw": -0.9, "solid": true, "pitch": 0.05},
		{"name": "k_ankunft", "at": Vector3(0, 66.3, -1983), "yaw": 0.0, "solid": true},
		{"name": "k_stufe", "at": Vector3(9, 52.2, -2003), "yaw": -1.2, "solid": true, "pitch": -0.1},
	]


## Ränge und Kanten aus der Nähe: Bilder b10_k_*.
func nah() -> void:
	await super.views()
