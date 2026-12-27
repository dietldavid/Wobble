extends BeckenProbe
## Eingefrorener Sprung: weg-<Grad>, versteck, frueh (falscher Moment), wild-<Start>, views.


func s() -> Node:
	return b.sections[9]


func _freeze(late := 0.0) -> void:
	var a := s()
	await t._until(func() -> bool: return a.phase == 1 and a.clock > 0.9 + late or a.phase == 3 and late > 0.4, 14.0)
	Input.action_press("stomp")
	await t._until(func() -> bool: return (p.form as DiveForm).armed, 3.0)
	await t._until(func() -> bool: return a.phase == (2 if late < 0.4 else 3), 3.0)
	Input.action_release("stomp")
	await t._until(func() -> bool: return b.is_solid(), 2.0)
	await t._wait(0.1)


func _top() -> int:
	var a := s()
	var tries := 0
	for i in a.STAIR.size():
		var goal: Vector3 = a._tips[i].global_position
		while p.global_position.y < goal.y - 0.4 and tries < 30:
			await hop(goal)
			tries += 1
			if p.global_position.y < goal.y - 3.0 and i > 0:
				return -1
	return tries


## Läuft und springt zu einem Punkt.
func hop(goal: Vector3, time := 2.2) -> void:
	var began := p.global_position
	var far := Vector2(goal.x - p.global_position.x, goal.z - p.global_position.z).length()
	if far > 7.0:
		await walk(goal, far - 5.0)
	t._tap("jump", 0.3)
	var until := Waves.time + time
	var up := false
	while Waves.time < until:
		steer(goal)
		up = up or not p.grounded
		if up and p.grounded:
			break
		await tick()
	stop()
	if p.global_position.y < goal.y - 0.5:
		print("   verfehlt: von %s nach %s, jetzt %s, Boden %s, Herzen %d" % [began, goal, p.global_position, p.grounded, p.hearts])


func walk(goal: Vector3, dist: float, time := 4.0) -> void:
	var from := p.global_position
	var until := Waves.time + time
	while p.global_position.distance_to(from) < dist and Waves.time < until:
		steer(goal)
		await tick()
	stop()


func steer(goal: Vector3) -> void:
	var d := goal - p.global_position
	d.y = 0.0
	if d.length() < 0.35:
		stop()
		return
	var v := Basis(Vector3.UP, -p.camera_yaw) * d.normalized() * clampf(d.length() / 1.2, 0.35, 1.0)
	for q: Array in [["left", -v.x], ["right", v.x], ["forward", -v.z], ["back", v.z]]:
		if q[1] > 0.05:
			Input.action_press(q[0], q[1])
		else:
			Input.action_release(q[0])


func stop() -> void:
	for key: String in ["left", "right", "forward", "back"]:
		Input.action_release(key)


func _balls_clear() -> bool:
	for ball in s().get_children():
		if "hits" in ball and ball.global_position.y > p.global_position.y - 1.5 and ball.global_position.distance_to(p.global_position) < 11.0:
			return false
	return true


func weg() -> void:
	grade(arg(0, 1))
	var a := s()
	var from := Waves.time
	await _freeze()
	ok("in der Luft erwischt", a.caught, "Phase %d" % a.phase)
	await t._until(func() -> bool: return not b.in_scene, 6.0)
	var steps: PackedVector3Array = []
	for q in a.whale.steps:
		if q.y >= 51.2:
			steps.append(q)
	print("   %d Stufen auf dem Wal, erste %s, letzte %s" % [steps.size(), steps[0], steps[-1]])
	var ok_ := false
	var falls := 0
	for round_ in 6:
		var used: int = await _top()
		if used < 0:
			falls += 1
			continue
		for i in steps.size():
			for k in 3:
				if p.global_position.y > steps[i].y - 0.4:
					break
				await t._until(_balls_clear, 5.0)
				await hop(steps[i])
				if p.global_position.y > steps[i].y - 0.4: # außen auf der Stufe ist man vor den Kugeln sicher
					await walk(steps[i] + Vector3(signf(steps[i].x) * 0.9, 0, 0), 1.2, 0.5)
			if p.global_position.y < steps[i].y - 2.5:
				break
		if p.global_position.y > steps[-1].y - 0.5:
			ok_ = true
			break
		falls += 1
	ok("über die Spritzer auf die Nase", ok_, "%d Abstürze, %s" % [falls, p.global_position])
	await hop(Vector3(0, 66, -1965))
	ok("auf dem Wall", await t._until(func() -> bool: return a.done, 3.0), "%.1f s, %d Herzen, %s" % [Waves.time - from, p.hearts, p.global_position])
	await t._wait(0.5)


func versteck() -> void:
	var a := s()
	await _freeze()
	await t._until(func() -> bool: return not b.in_scene, 6.0)
	for i in 5:
		await hop(a._tips[i].global_position)
	for i in 3:
		await hop(a._tips[a.STAIR.size() + i].global_position)
	await t._wait(0.6)
	ok("Versteck 5 erreichbar", p.global_position.distance_to(a.AWAY[2]) < 2.6, p.global_position)


func frueh() -> void:
	var a := s()
	await _freeze(0.6)
	ok("zu spät: er hängt tiefer", not a.caught and a.whale.stiff, "Phase %d, %.2f" % [a.phase, a.clock])
	await t._wait(1.0)
	Input.action_press("stomp")
	await t._wait(0.7)
	Input.action_release("stomp")
	await t._until(func() -> bool: return not b.is_solid(), 3.0)
	await _freeze()
	ok("zweiter Versuch gelingt", a.caught, "")


func wild() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = arg(0, 1)
	for i in 100:
		t._go(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1.4, 0.6)).normalized())
		t._tap(["jump", "stomp", "whirl", "stomp"][rng.randi() % 4], rng.randf_range(0.03, 0.9))
		await t._wait(0.4)
	t._go(Vector3.ZERO)
	ok("nichts kaputt", p.global_position.y > 0.0 and p.global_position.is_finite(), p.global_position)


func views(_id := "") -> void:
	var a := s()
	await t._wait(1.2)
	await t._shot("b09_0")
	await t._until(func() -> bool: return a.phase == 1 and a.clock > 0.8, 14.0)
	await t._shot("b09_1")
	await _freeze()
	await t._wait(1.0)
	await t._shot("b09_2")
	await t._wait(1.6)
	await t._shot("b09_3")
	await t._until(func() -> bool: return not b.in_scene, 6.0)
	p.place(a._tips[3].global_position + Vector3.UP * 0.2)
	b.camera.yaw = 0.3
	b.camera.snap()
	await t._wait(0.7)
	await t._shot("b09_4")
	p.place(a.whale.steps[-4] + Vector3.UP * 0.2)
	await t._wait(2.0)
	await t._shot("b09_5")
	p.place(Vector3(0, 66.3, -1966))
	await t._wait(3.4)
	await t._shot("b09_6")


## Der Baron lugt über den Wall, lacht und nimmt Reißaus: Bilder b09_baron_0 bis 4.
func lugen() -> void:
	var a := s()
	await t._wait(1.0)
	await _freeze()
	await t._until(func() -> bool: return not b.in_scene, 8.0)
	p.place(a.whale.steps[-7] + Vector3.UP * 0.2)
	b.camera.yaw = 0.0
	b.camera.pitch = 0.05
	b.camera.snap()
	await t._until(func() -> bool: return a._peek > 0.95, 8.0)
	await t._shot("b09_baron_0")
	await t._wait(0.9)
	await t._shot("b09_baron_1")
	ok("der Baron lugt hervor", a._baron.visible, a._baron.global_position)
	p.place(a.whale.steps[-1] + Vector3.UP * 0.2)
	await t._until(func() -> bool: return a._flee > 0.3, 5.0)
	await t._shot("b09_baron_2")
	await t._wait(0.6)
	await t._shot("b09_baron_3")
	await t._wait(1.6)
	ok("und ist weg, wenn man oben ist", a._flee > 1.7 and not a._baron.visible, a._flee)


func spots() -> Array:
	return [
		{"name": "k_floss", "at": Vector3(-24, 41, -1937), "yaw": -0.6, "solid": false, "pitch": -0.35},
		{"name": "k_wall", "at": Vector3(14, 40.4, -1950), "yaw": -0.2, "solid": true, "pitch": 0.2},
		{"name": "k_oben", "at": Vector3(2, 66.3, -1968), "yaw": 1.2, "solid": true, "pitch": -0.15},
	]


## Die Kulisse aus der Nähe: Bilder b09_k_*.
func nah() -> void:
	await super.views()
