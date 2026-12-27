extends BeckenProbe
## Versunkene Konditorei: weg-<Grad> alles, teil-<Raum 0..4>-<Grad>, versteck, klavier, stur (Turm ohne
## Schwimmen), ahnungslos-<Start>-<Raum>, wild-<Start>.

const Z := -1030.0
const STARTS := [Vector3(0, 33, -962), Vector3(-17.5, 34.6, Z), Vector3(7, 41.6, Z), Vector3(31.0, 45.1, Z), Vector3(31.0, 45.1, Z)]


func spots() -> Array:
	return [
		{"name": "k_ankunft", "at": Vector3(0, 34, -965), "solid": false},
		{"name": "k_oben", "at": Vector3(0, 40.4, -965), "solid": true},
		{"name": "k_vogel", "cam": Vector3(-10, 120, -900), "look": Vector3(25, 40, -1060), "near": Vector3(0, 33, -962), "solid": false},
		{"name": "k_vogel2", "cam": Vector3(70, 150, -1190), "look": Vector3(25, 45, -1075), "near": Vector3(44, 41, -1076), "solid": true},
		{"name": "k_vorn", "at": Vector3(-24, 30, -1005), "yaw": 0.25, "solid": false, "pitch": -0.1},
		{"name": "k_luecke_r", "at": Vector3(51, 40.4, -1010), "solid": true},
		{"name": "k_haus", "at": Vector3(-24, 40.4, -996), "solid": true, "yaw": 0.1, "pitch": -0.1},
		{"name": "bucht", "cam": Vector3(0, 66, -906), "look": Vector3(2, 40, -1000), "near": Vector3(0, 33, -962), "solid": false},
		{"name": "unten", "at": Vector3(-4, 31, -975), "yaw": 0.2, "pitch": 0.0},
		{"name": "k_weg", "at": Vector3(-12, 26.5, -990), "yaw": 0.55, "solid": false, "pitch": -0.12},
		{"name": "k_tuer", "at": Vector3(-28.5, 27, -1013), "yaw": 0.12, "solid": false, "pitch": -0.08},
		{"name": "k_wand", "at": Vector3(-51, 40.4, -990), "solid": true, "yaw": 1.3, "pitch": 0.1},
		{"name": "k_wand2", "at": Vector3(50, 30, -978), "solid": false, "yaw": -1.4, "pitch": 0.0},
		{"name": "k_turm", "at": Vector3(36, 45.2, Z), "wait": 1.5},
		{"name": "laden", "at": Vector3(-29, 29, Z), "wait": 2.2, "solid": false},
		{"name": "backstube", "at": Vector3(-6, 33, Z), "wait": 2.2},
		{"name": "lager", "at": Vector3(19, 32, Z), "wait": 2.2},
		{"name": "dach", "at": Vector3(18, 45.2, Z), "wait": 1.5},
	]


func h() -> Node:
	return b.sections[5]


## In der Seitenansicht schwimmen oder laufen: rechts = +x, vorwärts = hinauf.
func side(to: Vector2, near := 1.0, timeout := 6.0) -> bool:
	for i in int(timeout * 120):
		var d := to - Vector2(p.global_position.x, p.global_position.y)
		if d.length() < near or not (p.form as DiveForm).swimming and absf(d.x) < near:
			break
		_side_keys(d)
		await tick()
	_side_keys(Vector2.ZERO)
	return absf(to.x - p.global_position.x) < near + 0.5


func _side_keys(d: Vector2) -> void:
	for a: String in ["left", "right", "forward", "back"]:
		Input.action_release(a)
	if d.length() < 0.1:
		return
	d = d.normalized()
	if absf(d.x) > 0.15:
		Input.action_press("right" if d.x > 0.0 else "left", absf(d.x))
	if absf(d.y) > 0.15 and (p.form as DiveForm).swimming:
		Input.action_press("forward" if d.y > 0.0 else "back", absf(d.y))


func hop(dir: float, seconds := 0.55) -> void:
	Input.action_press("jump")
	Input.action_press("right" if dir > 0.0 else "left")
	await t._wait(seconds)
	Input.action_release("jump")
	await t._until(func() -> bool: return p.grounded or (p.form as DiveForm).swimming, 2.0)
	_side_keys(Vector2.ZERO)


func weg() -> void:
	grade(arg(0, 1))
	var from := Waves.time
	for i in 5:
		await _part(i)
		print("  %5.1f s  Raum %d  %s" % [Waves.time - from, i, p.global_position])
	print("  Zeit %.1f s, %d Taler von %d, %d Herzen" % [Waves.time - from, p.coins, b.total, p.hearts])


## teil-0-1-bis: Raum 0 und gleich danach Raum 1
func paar() -> void:
	b.settle(false)
	p.place(STARTS[0])
	await _part(0)
	await _part(1)


func teil() -> void:
	var nr := arg(0)
	grade(arg(1, 1))
	b.settle(nr != 0)
	p.place(STARTS[nr])
	await t._wait(0.6)
	await _part(nr)


## Über die Borde durch das Loch in der Schokodecke
func _out_of_store() -> void:
	await side(Vector2(25.2, 41), 0.4)
	await hop(1.0, 0.45)
	await side(Vector2(27.6, 43), 0.25)
	await hop(1.0, 0.4)
	await side(Vector2(29.2, 44), 0.25)
	await hop(1.0, 0.4)


func _part(nr: int) -> void:
	var s := h()
	match nr:
		0:
			await make(false)
			await swim_to(Vector3(-20, 30, -1005), 2.0, 9.0)
			await swim_to(Vector3(-30, 29.5, -1027), 1.6, 9.0)
			ok("im Haus", s.inside or await t._until(func() -> bool: return s.inside, 2.0), p.global_position)
			await side(Vector2(-29, 28))
			await make(true)
			ok("Klingel getroffen, Tür offen", await t._until(func() -> bool: return s.door.open, 3.0))
			await t._wait(1.0)
			await side(Vector2(-17.5, 34), 0.6)
			if p.global_position.x < -19.0:
				await hop(1.0, 0.3)
			ok("in der Tür", p.grounded and p.global_position.x > -19.5 and p.global_position.y > 33.8, p.global_position)
		1:
			await make(true)
			await side(Vector2(-13, 34), 0.7)
			await make(false)
			await side(Vector2(1.5, 34), 1.0)
			for i in 3000:
				if i % 60 == 0 or b.is_solid():
					print("   ", i, " ", p.global_position, " schwimmt ", (p.form as DiveForm).swimming, " Pegel ", s.bakery.position.y, " fest ", b.is_solid(), " Herzen ", p.hearts, " tot ", p.dead)
				_side_keys(Vector2(0.4 * (2.2 - p.global_position.x), 1))
				if s.bakery.position.y > 40.6:
					break
				await tick()
			_side_keys(Vector2.ZERO)
			await make(true)
			ok("fest bei Flut", s.bakery.position.y > 39.8, s.bakery.position.y)
			await t._until(func() -> bool: return p.grounded, 2.0)
			await hop(1.0, 0.5)
			await side(Vector2(7, 42), 0.6)
			ok("oben im Durchgang", p.global_position.y > 41.2 and p.global_position.x > 4.0, p.global_position)
		2:
			await side(Vector2(12, 40), 0.7)
			await make(false)
			var berry: HausTeile.Beere = s.berries[1]
			await side(Vector2(11.4, 26.2), 0.7)
			for i in 14:
				if absf(berry.position.x - s.LID.x) < 1.0:
					break
				if berry.position.x - p.global_position.x > 4.0:
					await side(Vector2(berry.position.x - 2.6, 25.6), 0.6, 3.0)
				await press("stomp", 0.05)
				await t._wait(0.7)
			ok("Beere in der Schale", absf(berry.position.x - s.LID.x) < 1.2, berry.position)
			await side(Vector2(18, 34), 1.2)
			for i in 3000:
				_side_keys(Vector2(0.4 * (18.0 - p.global_position.x), 1))
				if s.store.position.y > 40.6:
					break
				await tick()
			_side_keys(Vector2.ZERO)
			await make(true)
			ok("Schokodecke zerschlagen", await t._until(func() -> bool: return s.lids[0].broken, 3.0), s.store.position.y)
			await t._wait(1.0)
			await _out_of_store()
			ok("in der Dachkammer oder schon im Turm", p.global_position.x > 29.9 and p.global_position.y > 43.0, p.global_position)
		3:
			await side(Vector2(31.0, 46), 0.5)
			ok("Dachkammer", p.global_position.x > 29.9 and p.global_position.y > 43.0, p.global_position)
		4:
			var tries := 0
			while not s.done and tries < 3: # wer verliert, versucht es noch einmal
				tries += 1
				await side(Vector2(36, 46), 0.8)
				await make(false)
				await _ascend(s)
			ok("Korken geknallt", s.done, "%d. Versuch, %d Herzen, %s" % [tries, p.hearts, p.global_position])
			await t._until(func() -> bool: return p.grounded, 8.0)
			ok("landet auf dem Meer", p.global_position.distance_to(s.LAND) < 9.0, p.global_position)


func _ascend(s: Node) -> void:
	var from := Waves.time
	var note := 0.0
	while not s.done and Waves.time - from < 70.0:
		var y := p.global_position.y
		var level: float = s.tower.position.y
		var goal := Vector2(38.5, level + 1.0)
		if Waves.time > note:
			note = Waves.time + 3.0
			print("    %.0f s Klecks %.1f %.1f  Pegel %.1f Schaum %.1f fest %s Herzen %d" % [Waves.time - from, p.global_position.x, y, level, s.foam, b.is_solid(), p.hearts])
			if t._group.ends_with("-bild"):
				await t._shot("b05_turm_%d" % int((Waves.time - from) / 3.0))
		for w: Node in s.get_children():
			if not w is HausTeile.Zahnrad or absf(y + 0.9 - w.position.y) > 7.8:
				continue
			var me := Vector2(p.global_position.x - 38.5, y + 0.9 - w.position.y)
			var inside_it := me.length() < 4.6
			if not inside_it and me.y > 3.0:
				continue
			var best := -INF
			var way := 0.0
			for k in w.gaps: # Lücke, die gleich am günstigsten steht: außen unten, innen oben
				var a: float = w.rotation.z + TAU / w.gaps * (k + 1) - 1.65 / 5.0 + w.speed * 0.4
				var worth := sin(a) * (1.0 if inside_it else -1.0) - 0.2 * absf(angle_difference(me.angle(), a))
				if worth > best:
					best = worth
					way = a
			var off := angle_difference(me.angle(), way)
			var spot := Vector2.ZERO
			if inside_it:
				spot = Vector2.from_angle(way) * (7.5 if absf(off) < 0.3 and me.length() > 2.0 and sin(way) > 0.3 else 3.0)
			elif absf(off) < 0.22:
				spot = Vector2.from_angle(way) * 2.0
			else:
				spot = Vector2.from_angle(me.angle() + clampf(off, -0.4, 0.4)) * 6.9
			goal = Vector2(38.5, w.position.y - 0.9) + spot
		var under_lid: bool = not s.lids[1].broken and level > 63.2
		if p.global_position.x < 32.0 and Waves.time - from > 5.0:
			await t._wait(1.5)
			break # verloren, steht wieder vor dem Turm
		if b.is_solid():
			_side_keys(Vector2.ZERO)
			await t._wait(0.5)
			if not s.done:
				await make(false)
			continue
		if under_lid or level > s.TOWER_TOP - 0.3 and y > 78.0:
			_side_keys(Vector2.ZERO)
			await make(true)
			await t._until(func() -> bool: return s.done or s.lids[1].broken, 1.0)
			continue
		if under_lid == false and not s.lids[1].broken and absf(goal.x - 38.5) < 0.1 and y > 58.0 and y < 63.0:
			goal = Vector2(34.0, 63.5) # neben der Schale warten
		_side_keys(goal - Vector2(p.global_position.x, y))
		await tick()
	_side_keys(Vector2.ZERO)
	print("  %.1f s im Turm, geschafft: %s" % [Waves.time - from, s.done])


## Versteck 4: bei Ebbe fest machen und die Krümelwand zerlegen.
func versteck() -> void:
	b.settle(false)
	p.place(Vector3(0, 33, Z))
	var s := h()
	await t._wait(0.5)
	await t._until(func() -> bool: return s.bakery.position.y < 29.4, 9.0)
	await make(true)
	await t._until(func() -> bool: return p.grounded, 3.0)
	await side(Vector2(3.5, 29), 0.3, 2.0)
	print("  vor dem Wirbel: ", p.global_position, " Boden ", p.grounded, " Wand ", s._crumbs.global_position, " fest ", b.is_solid())
	await press("whirl", 0.05)
	await t._wait(0.5)
	ok("Krümelwand zerlegt", not is_instance_valid(s._crumbs))
	await side(Vector2(7.4, 29), 0.5)
	await t._wait(1.0)
	ok("Konditor gefunden", b.found_now.size() > 0 if "found_now" in b else p.global_position.x > 6.0, p.global_position)


func klavier() -> void:
	b.settle(true)
	p.place(Vector3(11.0, 45.2, Z))
	await t._wait(0.5)
	var before := p.coins
	await side(Vector2(21.0, 46), 0.4)
	await t._wait(1.5)
	ok("Tonleiter gespielt", h()._tune < 0, h()._tune)
	print("  Taler ", p.coins - before)


## Wer im Turm nur wartet, verliert Herzen, bleibt aber nie stecken.
func stur() -> void:
	b.settle(true)
	p.place(STARTS[3])
	await side(Vector2(36, 46), 0.8)
	await make(false)
	var lost := [0]
	p.defeated.connect(func() -> void: lost[0] += 1)
	await t._until(func() -> bool: return lost[0] > 0, 45.0)
	ok("Schaum ist gefährlich", lost[0] > 0)
	await t._wait(2.5)
	ok("zurück vor dem Turm, Tor offen", p.global_position.x < 32.0 and h().gate.open and h().tower.position.y < 44.5, p.global_position)


func ahnungslos() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = arg(0, 1)
	var room := arg(1)
	grade(0)
	b.settle(room != 0)
	p.place(Vector3(-30, 29, Z) if room == 0 else STARTS[room])
	await t._wait(0.5)
	var goal_x: float = [-18.0, 6.0, 40.0, 31.0, 99.0][room]
	var from := Waves.time
	var s := h()
	var tips := 0
	while Waves.time - from < [58.0, 80.0, 85.0, 58.0, 110.0][room] and p.global_position.x < goal_x and not s.done:
		if room == 4 or room == 1:
			print("  %4.1f s  %s, Pegel %.1f, Taste %s, Deckel %s, Beere %s, Klecks %s, %d Herzen" % [Waves.time - from, "fest" if b.is_solid() else "flüssig", (s.tower if room == 4 else s.bakery).position.y, "ja" if b.hud._key_time > 0.0 else "nein", "offen" if s.lids[1].broken else "zu", s.berries[2].position.snapped(Vector3.ONE * 0.1), p.global_position.snapped(Vector3.ONE * 0.1), p.hearts])
		print("  %4.1f s  %s, Pegel %.1f, fest seit %.1f, Taste %s, Decke %s, Beere %s, %s" % [Waves.time - from, "fest" if b.is_solid() else "flüssig", s.store.position.y, s._firm, "ja" if b.hud._key_time > 0.0 else "nein", "offen" if s.lids[0].broken else "zu", s.berries[1].position.snapped(Vector3.ONE * 0.1), p.global_position.snapped(Vector3.ONE * 0.1)])
		if room == 2 and p.global_position.x > 29.9 and p.global_position.y > 43.0:
			break
		if b.hud._key_time > 0.0 and rng.randf() < 0.6: # wer das Tastenbild sieht, probiert es meistens
			await hold_tip()
			tips += 1
			continue
		if room == 2 and s.lids[0].broken and rng.randf() < 0.6: # über dem Loch wird es hell: Da geht es hinauf
			if not b.is_solid():
				await side(Vector2(26.0, 43), 0.8, 2.5)
				continue
			if s.store.position.y > s.TIDE.y - 2.0:
				await _out_of_store()
				continue
		if rng.randf() < (0.8 if room == 1 and s.bakery.position.y > 39.0 else 0.3) and b.is_solid() and (room != 0 or s.door.open): # wo es weitergeht, sieht man
			await side(Vector2(goal_x + 1.0, p.global_position.y), 0.5, 2.0)
			await hop(1.0, 0.5)
			continue
		if room == 2 and not b.is_solid() and rng.randf() < 0.35: # die Beere fällt auf
			await side(Vector2(s.berries[1].position.x + rng.randf_range(-3, 3), 26), 0.8, 2.5)
			await press("stomp", 0.05)
			continue
		match rng.randi() % 6:
			0, 1, 2:
				var area: Vector2 = [Vector2(-38, -18), Vector2(-14, 6), Vector2(11, 29), Vector2(20, 30), Vector2(33, 44)][room]
				await side(Vector2(rng.randf_range(area.x, area.y), p.global_position.y + rng.randf_range(-6, 8)), 0.8, 2.0)
			3:
				await hop(1.0 if rng.randf() < 0.75 else -1.0, 0.5)
			4:
				await hold_tip()
				tips += 1
				await t._wait(rng.randf_range(0.3, 1.5))
			5:
				await press("stomp", 0.05)
				await t._wait(0.5)
	ok("schafft Raum %d mit Probieren" % room, p.global_position.x >= goal_x or room == 2 and p.global_position.x > 29.9 and p.global_position.y > 43.0 or s.done, "%.0f s, %d mal gekippt, %s, Tür %s, Beere %s" % [Waves.time - from, tips, p.global_position, s.door.open, s.berries.map(func(x: Node3D) -> Vector3: return x.global_position)])


func wild() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = arg(0, 1)
	for i in 5:
		p.place([Vector3(-30, 29, Z), Vector3(-6, 33, Z), Vector3(20, 32, Z), Vector3(16, 46, Z), Vector3(38, 47, Z)][i])
		for k in 22:
			_side_keys(Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)))
			t._tap(["jump", "stomp", "whirl", "stomp"][rng.randi() % 4], rng.randf_range(0.03, 0.9))
			await t._wait(0.4)
		_side_keys(Vector2.ZERO)
		await t._wait(1.0)
		var at := p.global_position
		ok("noch in der Welt", at.y > 22.0 and at.y < 100.0 and at.x > -44.0 and at.x < 60.0, at)


## Wer unter der Schokodecke wartet, bis der Pegel steht, muss immer noch festmachen können. An jeder Stelle, auf jedem Grad.
func decke() -> void:
	grade(arg(0, 0))
	var s := h()
	var fails := ""
	for x: float in [33.6, 35.5, 38.5, 41.5, 43.4]:
		s.restart()
		b.settle(false)
		p.hearts = 3
		p.place(Vector3(38.5, 50, Z))
		s.rising = true
		s.tower.position.y = s.TOWER_WAIT - 0.3
		s.foam = 50.0
		await t._wait(0.2)
		p.place(Vector3(x, 62.0, Z))
		await t._wait(1.2)
		await hold_tip()
		await t._wait(1.0)
		if not s.lids[1].broken:
			fails += "x %.1f (fest %s, Klecks %s); " % [x, b.is_solid(), p.global_position.snapped(Vector3.ONE * 0.1)]
	ok("Decke bricht auch nach langem Warten", fails == "", fails)


## Nach jeder Art zu verlieren muss der Turm wieder offen und zu schaffen sein: 0 im selben Augenblick wie der Abflug,
## 1 über das Pausenmenü mitten im Aufstieg, 2 nach dem Abflug, noch vor dem nächsten Rückkehrpunkt.
func zurueck() -> void:
	grade(arg(1, 1))
	var s := h()
	b.settle(true)
	p.place(STARTS[4])
	await t._wait(1.0)
	b.settle(false)
	p.place(Vector3(38.5, 48, Z))
	await t._until(func() -> bool: return s.rising, 3.0)
	match arg(0, 0):
		0, 2:
			s.lids[1].smash()
			s.tower.position.y = s.TOWER_TOP
			s.foam = 70.0
			p.place(Vector3(38.5, 79, Z))
			await t._wait(0.3)
			if arg(0, 0) == 0:
				p.hearts = 1
				p.invincible = 0.0
				p.hurt(p.global_position + Vector3.DOWN)
				b.settle(true)
				s._tipped(true)
			else:
				await hold_tip()
				ok("fliegt hinaus", await t._until(func() -> bool: return s.done and p.global_position.y > 91.0, 3.0), p.global_position)
				p.hearts = 1
				p.invincible = 0.0
				p.hurt(p.global_position + Vector3.DOWN)
		1:
			await t._wait(1.0)
			p.to_checkpoint()
	await t._wait(2.5)
	ok("steht wieder vor dem Turm", p.global_position.x < 32.5 and p.global_position.y < 48.0, p.global_position)
	ok("Turm ist wieder bereit", not s.done and not s.rising and s.gate.open and s._cork.visible and s._cork.position.distance_to(Vector3(38.5, 90.2, Z)) < 0.2, "geschafft %s, steigt %s, Rollo offen %s, Korken %s" % [s.done, s.rising, s.gate.open, s._cork.position])
	await side(Vector2(36, p.global_position.y), 0.8, 4.0)
	ok("kommt wieder hinein", p.global_position.x > 34.0, p.global_position)


## Will am Haus vorbei: springt, schwebt, stampft und taucht immer wieder gegen die Wand. Darf nur durchs Haus gehen.
func vorbei() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 50 + arg(0, 1)
	grade(1)
	var out := 0
	var far := 0.0
	for i in 60:
		if i % 10 == 0: # jedes Mal an einer anderen Stelle der Bucht beginnen, abwechselnd fest und flüssig
			b.settle(i % 20 == 0)
			p.place(Vector3(rng.randf_range(-50, 50), 41.0 if b.is_solid() else 33.0, rng.randf_range(-1015, -960)))
			await t._wait(0.2)
		t._go(Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 0.2)).normalized())
		t._tap(["jump", "jump", "stomp", "whirl"][rng.randi() % 4], rng.randf_range(0.1, 0.9))
		await t._wait(0.9)
		var at := p.global_position
		far = maxf(far, at.y)
		if not h().inside and (at.z < -1027.0 or absf(at.x - 2.0) > 68.0 or at.z > -900.0):
			out += 1
			print("   draußen bei ", at)
	t._go(Vector3.ZERO)
	ok("niemand kommt am Haus vorbei", out == 0, "%d mal, höchstens %.1f m" % [out, far])
