extends BeckenProbe
## Nahaufnahmen der Gestalt von Abschnitt 1 und 2 mit freier Kamera: b93-views (werk.sh bild).


func loads(_nr: int) -> Array:
	return [1, 2]


func spots() -> Array:
	return [
		{"name": "kegel", "cam": Vector3(-7.5, 93.0, -26), "look": Vector3(-13, 90.8, -34), "near": Vector3(-9, 90.3, -24)},
		{"name": "loeffel", "cam": Vector3(2.5, 98.0, -20), "look": Vector3(14.5, 95.5, -36), "near": Vector3(9, 90.3, -22)},
		{"name": "torte", "cam": Vector3(-11, 97, -92), "look": Vector3(0, 90.5, -106), "near": Vector3(0, 91.3, -99)},
		{"name": "bogen", "cam": Vector3(-7, 99, -138), "look": Vector3(3, 97, -180), "near": Vector3(0, 90.3, -146)},
		{"name": "hoehle", "cam": Vector3(9, 80, -127), "look": Vector3(0, 78.5, -108), "near": Vector3(0, 78, -119), "solid": false},
		{"name": "garten", "cam": Vector3(-15, 76, -127), "look": Vector3(-4, 72.5, -146), "near": Vector3(-6, 75, -139), "solid": false},
		{"name": "tor", "cam": Vector3(8, 79, -174), "look": Vector3(-1, 75, -198), "near": Vector3(0, 77, -186), "solid": false},
	]


func views(_id := "") -> void:
	await t._until(func() -> bool: return b.in_scene, 1.0)
	await t._wait(0.6)
	await t._tap("jump", 0.05)
	await t._until(func() -> bool: return not b.in_scene and p.grounded, 4.0)
	p.become(DiveForm.new(p))
	b.sections[2]._stage = 3
	b.sections[2]._learned = true
	await super()


## Wer kostet wie viele Dreiecke? b93-last-<Abschnitt>: blendet jedes Teil einmal aus und misst den Unterschied.
func last(_id := "") -> void:
	await t._until(func() -> bool: return b.in_scene, 1.0)
	await t._wait(0.6)
	await t._tap("jump", 0.05)
	await t._until(func() -> bool: return not b.in_scene and p.grounded, 4.0)
	var part := arg(0, 1)
	b.sections[2]._stage = 3
	b.sections[2]._learned = true
	p.become(DiveForm.new(p))
	var places: Array = [{"at": Vector3(0, 93.3, -62), "solid": true}, {"at": Vector3(0, 90.3, 13), "solid": true}] if part == 1 else [{"at": Vector3(0, 90.3, -150), "solid": true}, {"at": Vector3(0, 80, -140), "solid": false}]
	for s: Dictionary in places:
		await _set_up(s)
		t.get_tree().paused = true # sonst rauscht die Messung
		var full := await _drawn()
		var sums := {}
		for root: Node in [b, b.sections[1], b.sections[2], b.sections[1].fern, b.sections[2].fern, p]:
			for n in root.get_children():
				if is_instance_valid(n) and n is Node3D and (n as Node3D).visible and not n in b.sections.values() and not n == p and not n in [b.sections[1].fern, b.sections[2].fern]:
					(n as Node3D).visible = false
					var cost := full - await _drawn()
					(n as Node3D).visible = true
					var code := n.get_script() as Script
					var key := code.resource_path.get_file() if code and code.resource_path else String(n.name).rstrip("0123456789").trim_prefix("@").trim_suffix("@")
					sums[key] = int(sums.get(key, 0)) + cost
		t.get_tree().paused = false
		var names := sums.keys()
		names.sort_custom(func(x: String, y: String) -> bool: return sums[x] > sums[y])
		print("  %s: %d gesamt; %s" % [s.at, full, ", ".join(names.slice(0, 16).map(func(k: String) -> String: return "%s %d" % [k, sums[k]]))])


func _drawn() -> int:
	for i in 3:
		await t.get_tree().process_frame
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))


## Auftakt mit der Kelle: b93-auftakt (werk.sh bild).
func auftakt(_id := "") -> void:
	await t._until(func() -> bool: return b.in_scene, 1.0)
	for i in 2:
		await t._wait(1.3)
		await t._shot("b93_auftakt_%d" % i)
