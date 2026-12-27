extends BeckenProbe
## Fontänenriff: weg-<Grad>, fenster, nest, krabbe, ahnungslos-<Start>, wild-<Start>.

const TOP := Karte.HIGH


func spots() -> Array:
	return [
		{"name": "naht", "at": Vector3(0, 83, -211), "solid": false, "pitch": -0.05},
		{"name": "solo", "at": Vector3(0, 84, -219), "solid": false, "pitch": -0.05},
		{"name": "terrasse1", "at": Vector3(0, 96.3, -243), "solid": false},
		{"name": "drei", "at": Vector3(-2, 96.3, -253), "solid": false, "pitch": -0.35},
		{"name": "fische", "at": Vector3(-3, 98.6, -288), "solid": false, "wait": 4.5},
		{"name": "woge", "at": Vector3(0, 99.3, -317.5), "solid": true},
		{"name": "orgel", "at": Vector3(-2, 95.5, -353), "solid": false, "wait": 2.6, "pitch": -0.2},
		{"name": "orgel_fest", "at": Vector3(-14, 90.2, -359), "solid": true, "yaw": -0.7, "pitch": -0.2},
		{"name": "ausguss", "at": Vector3(2, 102, -391), "solid": false, "pitch": -0.35},
		{"name": "tief1", "at": Vector3(-6, 81, -233), "solid": false, "pitch": 0.0},
		{"name": "tief2", "at": Vector3(8, 82, -272), "solid": false, "yaw": 0.25, "pitch": -0.05},
		{"name": "tief3", "at": Vector3(-5, 82, -304), "solid": false, "yaw": -0.2, "pitch": -0.05},
		{"name": "tief5", "at": Vector3(4, 83, -371), "solid": false, "pitch": 0.05},
	]


func s3() -> Node:
	return b.sections[3]


func tall(list: Array) -> Array:
	return list.map(func(g: TipThings.Geyser) -> float: return g.tall)


## Wie lange passt die Treppe, in echten Sekunden ohne Zeitlupe?
func fenster() -> void:
	var s := s3()
	for what: Array in [["drei Fontänen", s.steps, 7.4, 6.5], ["Orgel", s.organ.pipes, 11.7, 6.8]]:
		var run := 0
		var longest := 0
		var fits := 0
		for i in 2000:
			var time: float = i / 1000.0 * what[3]
			var hs := []
			for g: TipThings.Geyser in what[1]:
				hs.append(Orgel.height_at(g.nr, time) if g is Orgel.Pfeife else g.at_time(time))
			var good := steps_fit(hs, what[2])
			run = run + 1 if good else 0
			longest = maxi(longest, run)
			fits += 1 if good else 0
		var window: float = longest / 1000.0 * what[3]
		ok("%s: Fenster mindestens 0,8 s" % what[0], window >= 0.8, "%.2f s, %.0f %% der Zeit" % [window, fits / 20.0])


## Ganzer Weg. teil-<Nr>-<Grad> fährt nur ein Becken, damit Läufe kurz und gleichzeitig möglich sind.
func weg() -> void:
	grade(arg(0, 1))
	var from := Waves.time
	for i in range(1, 6):
		await _part(i)
		print("  %5.1f s  Mauer %d  %s" % [Waves.time - from, i, p.global_position])
	print("  Zeit %.1f s, %d Taler von %d, %d Herzen" % [Waves.time - from, p.coins, b.total, p.hearts])


func teil() -> void:
	var nr := arg(0, 1)
	grade(arg(1, 1))
	b.settle(nr == 1)
	b.settle(false)
	p.place([Vector3(0, 84, -219), Vector3(-3, TOP + 6.3, -252), Vector3(-4, TOP + 7.7, -288.5), Vector3(-1, TOP + 9.4, -317.5), Vector3(0, TOP + 5.5, -351)][nr - 1])
	await t._wait(0.3 + 0.7 * arg(2))
	await _part(nr)


func _part(nr: int) -> void:
	var s := s3()
	match nr:
		1:
			await swim_to(Vector3(0, 86, -231))
			await swim_to(Vector3(0, 88, -238.4), 1.0)
			await _wait_then_tip(func() -> bool: return s.solo.tall > 5.8)
			ok("oben auf der ersten Fontäne", p.grounded and p.global_position.y > TOP + 5.0, p.global_position)
			ok("auf Terrasse 1", await hop_to(Vector3(0, TOP + 6.0, -243.8), 1.6), p.global_position)
			await run_along([Vector3(-3, 96, -252)])
		2:
			await make(false)
			await walk_to(Vector3(-5, TOP, -258), 3.0)
			await t._wait(0.8)
			await swim_to(Vector3(-7, TOP - 1.2, -267), 1.5)
			await _wait_then_tip(func() -> bool: return steps_fit(tall(s.steps), 7.4))
			for g: TipThings.Geyser in s.steps:
				if p.global_position.y > TOP + g.tall + 0.3:
					continue
				ok("auf Fontäne %.1f m" % g.tall, await hop_to(g.global_position + Vector3.UP * g.tall, 1.2), p.global_position)
			ok("auf Terrasse 2", await hop_to(Vector3(4, TOP + 7.4, -285.5), 1.4), p.global_position)
		3:
			await run_along([Vector3(-4, 98, -288.5)])
			await walk_to(Vector3(-8, TOP, -294), 3.0)
			await make(false)
			await t._wait(0.8)
			await swim_to(Vector3(-11, TOP - 1.0, -296), 1.4)
			await _wait_then_tip(func() -> bool: return fish_fit() and s.train.share(0) > 0.6)
			var climbed := true
			for i in range(TipThings.Train.N - 1, -1, -1):
				var f: TipThings.Leaper = s.train.fish[i]
				if not f.on or f.global_position.z > -297.0 or f.global_position.z < -315.0 or p.global_position.y > f.global_position.y + 0.6:
					continue
				if not climbed:
					break
				climbed = await hop_to(f.global_position + Vector3.UP * 0.42, 0.8) or p.global_position.y > f.global_position.y + 0.3
				if not climbed:
					print("  hängt an Fisch %d bei %s, Klecks %s, Boden %s, auf %s" % [i, f.global_position, p.global_position, p.grounded, p.surface])
			ok("über den Fischzug", climbed, p.global_position)
			await hop_to(Vector3(-1, TOP + 9.1, -317.5), 1.6)
			ok("auf der dritten Mauer", p.global_position.y > TOP + 8.5 and p.global_position.z < -315.0, p.global_position)
		4:
			var up := false
			for n in 5: # die Orangen fallen zufällig, nicht jede Woge kommt mittig an
				await walk_to(Vector3(0, TOP, -324 if n == 0 else -340), 3.0)
				await make(false)
				await t._wait(0.8)
				await swim_to(Vector3(0, TOP - 1.0, -346), 1.0)
				Input.action_press("stomp")
				await t._until(func() -> bool: return (p.form as DiveForm).armed, 2.0)
				await t._until(func() -> bool: return s.sea.level(Vector3(0, 0, -349.8)) > TOP + 2.4, 4.0)
				Input.action_release("stomp")
				await t._until(func() -> bool: return p.grounded, 3.0)
				await t._wait(0.2)
				print("  Woge %.1f m an der Mauer" % (s.sea.level(Vector3(0, 0, -349)) - TOP))
				await walk_to(Vector3(0, TOP, -348.4), 3.0)
				up = await hop_to(Vector3(0, TOP + 5.2, -351), 1.6)
				if up:
					break
			ok("von der Woge auf Terrasse 4", up, p.global_position)
		5:
			await make(false)
			await walk_to(Vector3(-10, TOP, -356.8), 3.0)
			await t._wait(0.8)
			await swim_to(Vector3(-11.5, TOP - 1.0, -359.5), 1.4)
			await _wait_then_tip(func() -> bool: return steps_fit(tall(s.organ.pipes), 11.7))
			for g: TipThings.Geyser in s.organ.pipes:
				if p.global_position.y > TOP + g.tall + 0.3: # die eigene Woge ist schon höher
					continue
				await hop_to(g.global_position + Vector3.UP * g.tall, 1.2)
				await t._until(func() -> bool: return p.grounded, 1.0)
				ok("auf Pfeife %.1f m" % g.tall, p.global_position.y > TOP + g.tall - 0.5, "%s Boden %s auf %s v %s" % [p.global_position, p.grounded, p.surface, p.velocity])
			ok("auf der letzten Terrasse", await hop_to(Vector3(5, TOP + 11.7, -383), 1.4), p.global_position)
			await run_along([Vector3(3, 102, -386)])
			await t._until(func() -> bool: return b.in_scene, 1.5)
			ok("Aussicht läuft und endet von selbst", await t._until(func() -> bool: return not b.in_scene, 8.0), "")
			await run_along([Vector3(0, 102, -391.5)])
			await walk_to(Vector3(0, TOP, -399), 4.0)
			ok("am Ausguss", p.global_position.z < -396.0, p.global_position)


## Reicht der eingefrorene Fischzug vom Meer bis über die Mauer?
func fish_fit() -> bool:
	var tr: TipThings.Train = s3().train
	var at := TOP
	for i in range(tr.N - 1, -1, -1):
		var k := tr.share(i)
		if k <= 0.0 or k >= 1.0:
			continue
		var h := tr.spot(k).y + 0.42
		if h - at > 2.3:
			return false
		if at >= TOP + 8.1:
			return true
		at = h
	return at >= TOP + 8.1


func swim_to(at: Vector3, near := 2.0, limit := 12.0) -> bool:
	var from := Waves.time
	while Waves.time - from < limit:
		var d := at - p.global_position
		if d.length() < near:
			break
		b.camera.yaw = lerp_angle(b.camera.yaw, atan2(-d.x, -d.z), 0.08)
		b.camera.pitch = lerpf(b.camera.pitch, clampf(asin(d.normalized().y) - 0.28, -1.1, 0.9), 0.08)
		b.camera._idle = 0.0
		Input.action_press("forward")
		await tick()
	Input.action_release("forward")
	return p.global_position.distance_to(at) < near + 0.5


## Versteck 3: in der letzten Pfeife sitzen, wenn sie ganz oben ist, fest machen, hinüberspringen.
func nest() -> void:
	var s := s3()
	var pipe: TipThings.Geyser = s.organ.pipes[4]
	b.settle(false)
	p.place(Vector3(6.6, 84, -374))
	await t._wait(0.3)
	await swim_to(Vector3(6.6, TOP - 2.0, -377.6), 0.9)
	Input.action_press("stomp")
	await t._until(func() -> bool: return (p.form as DiveForm).armed, 2.0)
	for i in 120 * 12:
		if pipe.tall > 12.6:
			break
		await tick()
	Input.action_release("stomp")
	await t._until(func() -> bool: return p.grounded, 3.0)
	print("  auf der Pfeife %s, Höhe %.1f" % [p.global_position, pipe.tall])
	await hop_to(Vector3(11.0, TOP + 14.2, -377.6), 1.0)
	await t._wait(0.4)
	ok("Versteck 3 im Nest", 2 in b.hud.found, p.global_position)


func krabbe() -> void:
	var s := s3()
	b.settle(false)
	p.place(Vector3(0, TOP - 2, -330))
	await t._wait(0.5)
	var close := 99.0
	for i in 60: # im Flüssigen hinterher: aussichtslos
		var crab: Node3D = s.crab
		await swim_to(crab.global_position, 1.5, 0.1)
		close = minf(close, p.global_position.distance_to(crab.global_position))
	ok("flüssig entwischt sie", is_instance_valid(s.crab), "nächster Abstand %.1f m" % close)
	await make(true)
	await t._until(func() -> bool: return p.grounded, 3.0)
	var had := p.coins
	await walk_to_near(s.crab.global_position, 1.8, 8.0)
	await t._tap("whirl", 0.1)
	await t._wait(0.3)
	ok("fest ist sie gefangen", not is_instance_valid(s.crab), p.global_position)
	await t._wait(2.0)
	ok("Taler", p.coins > had + 3, p.coins - had)


func wild() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = arg(0, 1)
	for spot: Vector3 in [Vector3(0, 86, -230), Vector3(0, 88, -272), Vector3(0, 88, -300), Vector3(0, 88, -335), Vector3(0, 88, -368)]:
		p.place(spot)
		for i in 22:
			t._go(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1.3, 0.7)).normalized())
			b.camera.pitch = rng.randf_range(-0.9, 0.6)
			t._tap(["jump", "stomp", "whirl", "stomp"][rng.randi() % 4], rng.randf_range(0.03, 0.9))
			await t._wait(0.4)
		t._go(Vector3.ZERO)
		await t._wait(1.0)
		ok("noch in der Welt", p.global_position.y > 72.0 and p.global_position.y < 115.0 and absf(p.global_position.x) < 31.0, p.global_position)


## Weiß nichts, probiert: schwimmt herum, kippt irgendwann, klettert auf alles, was in Reichweite ist,
## und macht wieder flüssig, wenn es nicht höher geht. ahnungslos-<Start>-<Becken>
func ahnungslos() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = arg(0, 1)
	var nr := arg(1, 1)
	var w: Array = s3().WALLS[nr]
	var from_z: float = [-219.0, -257.0, -293.0, -322.0, -358.0][nr - 1]
	b.settle(false)
	p.place(Vector3(0, 86, from_z))
	var from := Waves.time
	var tries := 0
	while Waves.time - from < 90.0:
		print("  %4.1f s  %s, hier %d, Mauer %d, fest seit %.1f, hängt %.1f, Taste %s, Stufe %s, %s" % [Waves.time - from, "fest" if b.is_solid() else "flüssig", b.here, s3()._next, s3()._firm, s3()._stuck, "ja" if b.hud._key_time > 0.0 else "nein", _next_step(w), p.global_position])
		if p.grounded and p.global_position.y > TOP + w[2] - 0.5 and p.global_position.z < w[0] + w[1] / 2.0 + 0.5:
			break
		if b.hud._key_time > 0.0 and rng.randf() < 0.6: # wer das Tastenbild sieht, probiert es meistens
			await hold_tip()
			tries += 1
			await t._wait(0.6)
			continue
		if not b.is_solid():
			for i in rng.randi_range(1, 3):
				var goal := Vector3(rng.randf_range(-9, 9), TOP - 1.4, lerpf(from_z, w[0] + w[1] / 2.0 + 2.0, rng.randf_range(0.3, 1.0)))
				if rng.randf() < 0.5: # was auffällt, zieht an
					for g: Node in get_tree().get_nodes_in_group("tippy"):
						if g is TipThings.Geyser and g.global_position.z < from_z and g.global_position.z > w[0] and rng.randf() < (0.4 if s3()._stuck < 16.0 or nr != 1 else 0.8): # klingt sie, lockt sie mehr
							goal = g.global_position + Vector3.DOWN * 1.4
				await swim_to(goal, 1.2, 1.8)
				for k in 90: # hochgeworfen: zur Mauer lenken
					if p.global_position.y < TOP + 1.5 or p.grounded or b.hud._key_time > 0.0:
						break
					t._go(Vector3(0, 0, -1))
					await tick()
				t._go(Vector3.ZERO)
			if not p.grounded:
				await hold_tip()
				tries += 1
				await t._until(func() -> bool: return p.grounded, 2.0)
			continue
		var next := _next_step(w)
		if next == Vector3.INF:
			await walk_to_near(Vector3(rng.randf_range(-9, 9), TOP, w[0] + w[1] / 2.0 + rng.randf_range(2.0, 14.0)), 1.5, 1.2)
			if rng.randf() < 0.5 and p.grounded:
				await hold_tip()
				await t._wait(0.6)
			continue
		await hop_to(next, 0.9)
	ok("schafft Becken %d mit Probieren" % nr, p.global_position.y > TOP + w[2] - 0.6, "%.0f s, %d mal fest gemacht, %s" % [Waves.time - from, tries, p.global_position])


## Nächste Stufe, die etwas höher liegt.
func _next_step(goal: Array) -> Vector3:
	var best := Vector3.INF
	var sea: Meer = s3().sea
	var edge := Vector3(p.global_position.x, 0, goal[0] + goal[1] / 2.0 + 0.8)
	edge.y = sea.skin.height(edge)
	if TOP + goal[2] - edge.y < 2.3: # eine Woge steht an der Mauer
		return Vector3(edge.x, TOP + goal[2], edge.z - 1.8) if t._flat_dist(edge) < 1.5 else edge + Vector3.UP * 0.5
	var near := 9.0
	for w in Walkable.all:
		var c: Vector3 = w.global_position
		if w is Terrasse:
			c = Vector3(clampf(p.global_position.x, -25, 25), 0, c.z + w.size.z / 2.0 - 1.0)
		elif not (w is TipThings.Geyser or w is TipThings.Leaper):
			continue
		if w.edge_distance(c) < 0.0 or c.z < goal[0] - 1.0:
			continue
		c.y = w.height(c)
		var up := c.y - p.global_position.y
		var d := Vector2(c.x - p.global_position.x, c.z - p.global_position.z).length()
		if (up > 0.4 or w is Terrasse and up > -3.0) and up < 2.3 and d < near and c.z < p.global_position.z + 2.5: # die Terrasse vor sich sieht man, zurück klettert man nicht
			near = d
			best = c
	return best


## Fontäne trägt von selbst hinauf und lässt sich von oben einfrieren; ohne Kippen kommt man auf Terrasse 1.
func tragen() -> void:
	var s := s3()
	b.settle(false)
	p.place(Vector3(1.0, 85, -232))
	await t._wait(0.3)
	await swim_to(Vector3(0, TOP - 1.4, -237.6), 1.2, 4.0)
	var top := 0.0
	for i in 120 * 6:
		top = maxf(top, p.global_position.y)
		await tick()
	ok("Fontäne wirft den Schwimmer hoch", top > TOP + 5.5, top - TOP)
	await t._until(func() -> bool: return (p.form as DiveForm).jet > 0.0 and s.solo.tall > 5.0, 8.0)
	Input.action_press("stomp")
	await t._until(func() -> bool: return (p.form as DiveForm).armed, 1.5)
	Input.action_release("stomp")
	await t._until(func() -> bool: return p.grounded, 3.0)
	ok("von oben eingefroren, steht auf dem Turm", b.is_solid() and p.surface == s.solo and p.global_position.y > TOP + 2.5, "%s, Turm %.1f" % [p.global_position, s.solo.tall])
	b.settle(false)
	p.place(Vector3(0, TOP - 1.4, -238.0))
	Input.action_press("forward")
	b.camera.yaw = 0.0
	var made: bool = await t._until(func() -> bool: return p.grounded and p.surface is Terrasse, 12.0)
	Input.action_release("forward")
	ok("nur mit Vorwärts auf die Terrasse", made, p.global_position)
