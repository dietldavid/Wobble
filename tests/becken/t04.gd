extends BeckenProbe
## Strömung: weg-<Grad> fährt bis zum Wasserfall, blind-<Startwert> drückt wahllos, stur bleibt oben,
## rast verliert alle Herzen und muss am Rückkehrpunkt weiterfahren.

func spots() -> Array:
	var tr: Bahn = b.sections[4].track
	var list := [{"name": "von_oben", "cam": Vector3(60, 150, -640), "look": Vector3(0, 72, -680), "near": Vector3(0, 90, -396)}]
	for s: float in [20.0, 90.0, 180.0, 270.0, 340.0, 560.0]:
		list.append({"name": "bahn_%d" % s, "cam": tr.at(s, 0, 4.2), "look": tr.at(s + 14.0, 0, 0.5), "near": Vector3(0, 90, -396), "solid": s < 100.0 or s > 300.0})
	list.append({"name": "naht", "cam": tr.at(13.0, 1.0, 4.4), "look": tr.at(27.0, -3.0, 2.0), "near": Vector3(0, 90, -396), "solid": true})
	list.append({"name": "naht_rechts", "cam": tr.at(15.0, -2.0, 3.6), "look": tr.at(24.0, 7.0, 2.5), "near": Vector3(0, 90, -396), "solid": true})
	for s: float in [40.0, 120.0, 200.0, 290.0, 346.0, 368.0, 440.0, 545.0, 566.0]: # wie die Fahrtkamera unter Wasser
		var x := -3.2 if s > 340.0 and s < 400.0 else 0.0
		list.append({"name": "tief_%d" % s, "cam": tr.at(s - 6.4, x * 0.8, -1.0), "look": tr.at(s + 9.0, x, -1.7), "near": Vector3(0, 90, -396), "solid": false})
	return list


func views(_id := "") -> void:
	b.last_ride_end = 1e9 # keine Fahrt
	await super()


func _start() -> Fluss:
	if through: # aus Abschnitt 3 weiter in den Ausguss laufen
		t._go(Vector3.FORWARD)
	await t._until(func() -> bool: return b.sections[4].fluss.on, 5.0)
	t._go(Vector3.ZERO)
	return b.sections[4].fluss


func weg() -> void:
	grade(arg(0, 1))
	var s4: Node = b.sections[4]
	var f := await _start()
	var hits: Array = []
	f.crashed.connect(func(o: Fluss.Hurdle) -> void: hits.append(snappedf(o.from.x, 1.0)))
	var from := Waves.time
	var flips := [0]
	f.flipped.connect(func(_s: bool) -> void: flips[0] += 1)
	while f.on and Waves.time - from < 70.0:
		_drive(f, 1.0)
		await tick()
	_let_go()
	var used: int = s4.rings.filter(func(r: Dictionary) -> bool: return r.used).size()
	ok("Fahrt bis zum Wasserfall ohne Treffer", hits.is_empty() and f.hits == 0 and Waves.time - from < 60.0, "%.1f s, %.0f m, %d Wechsel, Treffer bei %s und %d gesamt" % [Waves.time - from, f.track.length, flips[0], hits, f.hits])
	ok("Kaugummikugeln", s4.kugel.count >= 2, s4.kugel.count)
	await t._until(func() -> bool: return p.global_position.y < Karte.LOW + 1.0, 6.0)
	ok("landet in der unteren Schüssel", p.global_position.z < -915.0 and p.global_position.z > -985.0, p.global_position)
	print("  %d Taler von %d, %d Ringe, %d Herzen" % [p.coins, b.total, used, p.hearts])


func _let_go() -> void:
	for a: String in ["left", "right", "stomp", "jump"]:
		Input.action_release(a)


## Vorausschauender Spieler: sieht lead Sekunden weit.
func _drive(f: Fluss, lead: float) -> void:
	var ball: Kugel = b.sections[4].kugel
	var goal := 0.0
	var solid := f.solid()
	var want := solid
	var due := false
	var near := INF
	for o in f.hurdles:
		if o.to.x < f.s - 0.6 or o.from.x > f.s + f.speed * lead or o.done:
			continue
		if o.from.y > -1.0 and o.to.y < 1.0: # Insel der Weggabelung
			goal = 3.2 if solid else -3.2
			continue
		if o.from.y > 1.0 and f.x < 1.0 or o.to.y < -1.0 and f.x > -1.0:
			continue
		if o.from.z > -1.0 or o.to.z < 1.0: # Schranke oben oder Gitter unten: das nächste zählt
			if o.from.x < near:
				near = o.from.x
				want = o.from.z <= -1.0
				due = true
		elif o.to.y < 1.0:
			goal = 2.6
		else:
			goal = -2.6
	if ball.state in [Kugel.WARN, Kugel.LUNGE]:
		want = false
		due = true
	for a: String in ["left", "right"]:
		Input.action_release(a)
	if absf(goal - f.x) > 0.4:
		Input.action_press("right" if (goal > f.x) == (f.view > 0.0) else "left")
	if want != solid and due and not Input.is_action_pressed("stomp") and f._wait <= 0.0:
		Input.action_press("stomp")
	else:
		Input.action_release("stomp")


## Drückt wahllos: kommt trotzdem immer an, verliert aber Herzen.
func blind() -> void:
	grade(0)
	var rng := RandomNumberGenerator.new()
	rng.seed = arg(0, 1)
	var f := await _start()
	var from := Waves.time
	var lost := [0]
	p.defeated.connect(func() -> void: lost[0] += 1)
	var far := 0.0
	while Waves.time - from < 75.0 and far < f.track.length - 1.0:
		_let_go()
		if rng.randf() < 0.45:
			Input.action_press(["left", "right", "stomp", "stomp", "jump"][rng.randi() % 5])
		await t._wait(rng.randf_range(0.1, 0.5))
		far = maxf(far, f.s)
	_let_go()
	ok("bleibt nie hängen", far > 215.0, "%.0f m in %.0f s, %d Treffer, %d mal zurück" % [far, Waves.time - from, f.hits, lost[0]])


## Wer nie wechselt, verliert alle Herzen und fährt am Rückkehrpunkt weiter.
func stur() -> void:
	var f := await _start()
	var gone := [0]
	p.defeated.connect(func() -> void: gone[0] += 1)
	await t._until(func() -> bool: return gone[0] > 0, 30.0)
	ok("ohne Wechsel verliert man", gone[0] > 0, "bei %.0f m" % f.s)
	var again: bool = await t._until(func() -> bool: return f.on and p.hearts == p.max_hearts, 5.0)
	ok("fährt vom Rückkehrpunkt weiter", again, "%s bei %.0f m" % [p.global_position, f.s])


func rast() -> void:
	var f := await _start()
	while f.on and f.s < 235.0:
		_drive(f, 1.0)
		await tick()
	_let_go()
	p.hearts = 1
	p.invincible = 0.0
	f.crash(p)
	p.hearts_changed.connect(func(n: int) -> void: print("  Herzen %d bei %.0f m, an %s tot %s, %s" % [n, f.s, f.on, p.dead, p.global_position]))
	await t._wait(0.3)
	var again: bool = await t._until(func() -> bool: return f.on and not p.dead and f.s > 205.0 and f.s < 232.0, 6.0)
	ok("weiter ab dem ersten Windlicht", again and p.hearts == p.max_hearts, "%.0f m, %d Herzen" % [f.s, p.hearts])


## Vier Bilder aus der laufenden Fahrt ab einem Meter: b04-fahrt-<Meter> (mit Fenster), 0 = Absprung
func fahrt() -> void:
	var f := await _start()
	var go := arg(0)
	f.s = float(go if go else 545) - 6.0
	for i in 4:
		var goal := go + i * arg(1, 14)
		while f.on and (f._fly == Vector3.ZERO if go == 0 else f.s < goal):
			_drive(f, 1.0)
			await tick()
		_let_go()
		if go == 0:
			await t._wait(0.35)
		await t._shot("b04_fahrt_%d_%d" % [go, i])
	ok("Bilder der Fahrt", true)


## Bildrate während der Fahrt (werk.sh tempo b04-schnell). Danach dieselbe Stelle ohne einzelne Teile.
func schnell() -> void:
	var f := await _start()
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var times: Array[float] = []
	var parts := {}
	var last := Time.get_ticks_usec()
	var from := last
	while f.on and last - from < 38e6:
		_drive(f, 1.0)
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		if f.s < 5.0:
			continue
		times.append(ms)
		var k := int(f.s / 60.0) * 60
		if not parts.has(k):
			parts[k] = [0, 0.0, 0.0, 0.0, 0.0, 0.0]
		var sum: Array = parts[k]
		for pair: Array in [[0, 1], [1, ms], [2, RenderingServer.viewport_get_measured_render_time_gpu(view)], [3, RenderingServer.viewport_get_measured_render_time_cpu(view)], [4, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0]]:
			sum[pair[0]] += pair[1]
		sum[5] = maxf(sum[5], ms)
	_let_go()
	for k: int in parts:
		var s: Array = parts[k]
		print("  ab %3d m: %.1f ms je Bild, GPU %.1f, CPU-Zeichnen %.1f, Physik %.1f, schlechtestes %.0f" % [k, s[1] / s[0], s[2] / s[0], s[3] / s[0], s[4] / s[0], s[5]])
	var total: float = times.reduce(func(a: float, c: float) -> float: return a + c)
	var n := times.size()
	times.sort()
	ok("60 FPS in der Fahrt", times[int(n * 0.98)] < 16.7, "im Mittel %.0f FPS, langsamste 2 %% %.1f ms" % [1000.0 * n / total, times[int(n * 0.98)]])


## Was kostet wie viel? Fahrt bei arg(0) Metern anhalten und einzelne Teile ausblenden (werk.sh tempo b04-teile-550).
func teile() -> void:
	var f := await _start()
	var s4: Node = b.sections[4]
	f.s = float(arg(0, 100))
	await t._wait(0.6)
	f.set_physics_process(false)
	await t._wait(0.3)
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var base: Array = await _cost(view)
	print("  alles: %.1f ms, GPU %.1f, CPU-Zeichnen %.1f, _process %.1f, Physik %.1f, Aufrufe %d, %.2f Mio." % (base + [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6]))
	for scale: float in [0.35, 1.0]:
		get_viewport().scaling_3d_scale = scale
		var c: Array = await _cost(view)
		print("  Auflösung x%.2f: %.1f ms, GPU %.1f, Zeichnen %.1f" % [scale, c[0], c[1], c[2]])
	b.process_mode = Node.PROCESS_MODE_DISABLED
	var idle: Array = await _cost(view)
	print("  ohne jedes Skript: %.1f ms, GPU %.1f" % [idle[0], idle[1]])
	b.process_mode = Node.PROCESS_MODE_INHERIT
	b.visible = false
	idle = await _cost(view)
	print("  leeres Bild: %.1f ms, GPU %.1f" % [idle[0], idle[1]])
	b.visible = true
	var what := {"obere Schüssel": b.sea_high, "untere Schüssel": b.sea_low, "Abschnitt 4": s4}
	for c in b.get_children():
		if c is Node3D and not c in [b.sea_high, b.sea_low, b.player, b.camera] and (c as Node3D).visible and not c in b.sections.values():
			what[str(c.name) + " " + (c.get_script().get_global_name() if c.get_script() else c.get_class())] = c
	for key: String in what:
		var n: Node3D = what[key]
		if n == null or not n.visible:
			continue
		n.visible = false
		var mode := n.process_mode
		n.process_mode = Node.PROCESS_MODE_DISABLED
		var now: Array = await _cost(view)
		n.visible = true
		n.process_mode = mode
		if absf(base[0] - now[0]) > 0.4 or absf(base[1] - now[1]) > 0.3:
			print("  ohne %-28s %+.1f ms, GPU %+.1f, Zeichnen %+.1f, _process %+.1f, Physik %+.1f" % [key, now[0] - base[0], now[1] - base[1], now[2] - base[2], now[3] - base[3], now[4] - base[4]])
	ok("gemessen", true)


func _cost(view: RID) -> Array:
	for i in 12:
		await get_tree().process_frame
	var sum := [0.0, 0.0, 0.0, 0.0, 0.0]
	var last := Time.get_ticks_usec()
	for i in 60:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var one := [(now - last) / 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(view), RenderingServer.viewport_get_measured_render_time_cpu(view), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0]
		last = now
		for k in 5:
			sum[k] += one[k] / 60.0
	return sum



## "Zum Checkpoint" im Pausenmenü mitten in der Strömung: Sie nimmt Klecks am Rückkehrpunkt sofort wieder mit.
func menue() -> void:
	grade(arg(0, 1))
	var f := await _start()
	await t._wait(4.0)
	var there := p.checkpoint
	var far := f.s
	print("  Menü bei ", p.global_position, ", Rückkehrpunkt ", there)
	p.to_checkpoint()
	ok("Strömung nimmt wieder mit", await t._until(func() -> bool: return f.on and f.s < far, 3.0), "%s, fährt %s" % [p.global_position, f.on])
	var s_now := f.s
	await t._wait(1.5)
	ok("fährt weiter", f.on and f.s > s_now + 10.0, "%.0f nach %.0f" % [s_now, f.s])
