extends Node
## Spielt die Testinsel mit simulierten Eingaben. Aufruf über tests/run.ps1, oder direkt:
##   godot --headless --fixed-fps 120 --path . -- --test --group=bewegung
## Beendet sich immer selbst: Code 0 = ok, 1 = Fehler, 3 = Zeitlimit.

const HZ := 120.0
const LIMIT := 55.0 ## Sekunden Echtzeit

var _level: Node3D
var _p: Player
var _failed := 0
var _group := ""
var _started := 0
var _log := ErrorCounter.new()


## Zählt jede Fehlermeldung und Warnung von Godot mit.
class ErrorCounter extends Logger:
	var lines: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		lines.append("%s:%d %s %s" % [file, line, code, rationale])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	OS.add_logger(_log)
	_started = Time.get_ticks_msec()
	_level = get_parent()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--group="):
			_group = arg.trim_prefix("--group=")
	_run.call_deferred()


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() - _started > LIMIT * 1000.0:
		print("[FAIL] Zeitlimit in Gruppe ", _group)
		get_tree().quit(3)


func _run() -> void:
	var part := _group.get_slice("-", 1).to_int() if "-" in _group else 1
	seed(4711 * part)
	_p = _level.player
	await _wait(1.0)
	var groups := {
		"formel": _test_formula, "bewegung": _test_movement, "wellensprung": _test_wave_jump,
		"mensch": _test_human, "route": _test_route, "gegner": _test_enemies,
		"fehler": _test_failure, "zufall": _test_random, "anzeige": _test_display, "kamera": _test_camera, "bilder": _shots, "fps": _fps,
	}
	var key := _group.get_slice("-", 0)
	if groups.has(key):
		await (groups[key] as Callable).call()
	else:
		_check("Gruppe bekannt", false, _group)
	_check("keine Fehler oder Warnungen", _log.lines.is_empty(), "\n".join(_log.lines))
	OS.remove_logger(_log)
	print("GRUPPE %s: %s" % [_group, "OK" if _failed == 0 else "%d FEHLER" % _failed])
	_go(Vector3.ZERO)
	await Sfx.quit_game(1 if _failed else 0)


# --- Gruppen ---

## Shader und Spiellogik müssen dieselbe Höhe liefern.
func _test_formula() -> void:
	Waves.add(Vector3(2, 0, -3), 1.2, true)
	Waves.add(Vector3(-9, 1.0, 5), 2.2, true)
	await _wait(0.6)
	Waves.add(Vector3(6, 0, 6), 0.75, false)
	Waves.add(Vector3(0, 2.8, 0), 1.0, false)
	await _wait(0.5)
	get_tree().paused = true
	var size := 200
	var mat := ShaderMaterial.new()
	mat.shader = load("res://tests/formula.gdshader")
	var rect := ColorRect.new()
	rect.size = Vector2(size, size)
	rect.material = mat
	var view := SubViewport.new()
	view.size = Vector2i(size, size)
	view.use_hdr_2d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(rect)
	add_child(view)
	Waves.register(mat)
	Waves.set_process(false)
	Waves.upload(0.0)
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	var worst := 0.0
	var biggest := 0.0
	for y in size:
		for x in size:
			var px := (x + 0.5) / size * 40.0 - 20.0
			var pz := (y + 0.5) / size * 40.0 - 20.0
			var want := Waves.idle(px, pz) + Waves.lift(px, pz, 0.0)
			worst = maxf(worst, absf(img.get_pixel(x, y).r - 1.0 - want))
			biggest = maxf(biggest, want)
	_check("Shader = Logik, 40000 Punkte, größte Abweichung unter 5 mm", worst < 0.005, "%.5f m bei Wellen bis %.2f m" % [worst, biggest])
	Waves.unregister(mat)
	Waves.set_process(true)
	get_tree().paused = false


func _test_movement() -> void:
	_go(Vector3.FORWARD)
	var t := await _time_until(func() -> bool: return _speed() > Tuning.RUN_SPEED * 0.95, 1.0)
	_check("in unter 0,2 s auf Tempo", t < 0.2, "%.3f s" % t)
	await _wait(0.3)
	_go(Vector3.BACK)
	t = await _time_until(func() -> bool: return _p.velocity.z > Tuning.RUN_SPEED * 0.9, 1.0)
	_check("Umkehren in unter 0,3 s", t < 0.3, "%.3f s" % t)
	_go(Vector3.ZERO)
	t = await _time_until(func() -> bool: return _speed() < 0.3, 1.0)
	_check("steht in unter 0,2 s", t < 0.2, "%.3f s" % t)
	await _wait(0.5)

	var base := _p.global_position.y
	await _tap("jump", 0.05)
	var low := await _apex() - base
	await _landed()
	base = _p.global_position.y
	Input.action_press("jump")
	await _until(func() -> bool: return _p.hovering, 2.0)
	var high := _p.global_position.y - base
	t = await _time_until(func() -> bool: return not _p.hovering, 3.0)
	Input.action_release("jump")
	await _landed()
	_check("kurzer Sprung 0,6 bis 1,1 m", low > 0.6 and low < 1.1, "%.2f m" % low)
	_check("langer Sprung 1,8 bis 2,4 m", high > 1.8 and high < 2.4, "%.2f m" % high)
	_check("Schweben etwa 1 s", absf(t - 1.0) < 0.15, "%.2f s" % t)

	# Sprungpuffer: kurz vor der Landung gedrückt
	await _wait(0.3)
	await _tap("jump", 0.05)
	await _until(func() -> bool: return _p.velocity.y < 0.0 and _p.global_position.y < _p.ground_y + 0.6, 2.0)
	await _tap("jump", 0.05)
	var jumped := await _until(func() -> bool: return _p.velocity.y > 5.0, 0.3)
	_check("Sprungpuffer", jumped, "")
	await _landed()

	# Coyote-Time: 0,1 s nach der Kante des hohen Blocks gedrückt
	_p.place(Vector3(-14.5, 4.6, 9.5))
	await _wait(0.8)
	_go(Vector3(-1, 0, 0.4).normalized())
	await _until(func() -> bool: return not _p.grounded, 2.0)
	await _wait(0.09)
	await _tap("jump", 0.1)
	_check("Coyote-Time", _p.velocity.y > 3.0, "%.1f m/s" % _p.velocity.y)
	_go(Vector3.ZERO)
	await _landed()

	# Stampfen
	_p.place(Vector3(0, 0.5, 6))
	await _wait(0.8)
	Input.action_press("stomp")
	t = await _time_until(func() -> bool: return _own_wave() != null, 2.0)
	Input.action_release("stomp")
	_check("Stampfer trifft nach unter 0,45 s", t < 0.45, "%.2f s" % t)
	var weak := _own_wave().amp if _own_wave() else 0.0
	await _wait(0.5)
	_p.place(Vector3(0, 7, 6))
	await _tap("stomp", 0.05)
	Waves.clear()
	await _until(func() -> bool: return _own_wave() != null, 2.0)
	var strong := _own_wave().amp if _own_wave() else 0.0
	_check("mehr Fallhöhe, stärkere Welle", strong > weak + 0.5, "%.2f m -> %.2f m" % [weak, strong])

	# Rand: Klecks steht auf dem, was man sieht, und balanciert an der Kante
	_p.place(Vector3(23.5, 0.5, 0))
	await _wait(1.0)
	_check("balanciert an der Kante", _p.teetering and _p.grounded, _p.global_position)
	_p.place(Vector3(0, 0.5, 6))
	await _wait(1.0)
	_check("in der Mitte kein Balancieren", not _p.teetering, "")


func _test_wave_jump() -> void:
	# Mit perfekter Ausführung in acht Richtungen, dazu Kontrollen, was NICHT zählen darf.
	var heights: Array[float] = []
	for i in 8:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		await _reset(Vector3.ZERO)
		_go(dir)
		await _tap("stomp", 0.05)
		var on := await _until(func() -> bool: return _p.surfing and absf(_p.crest.offset) < 0.4, 3.0)
		var base: float = _p.surface.global_position.y if _p.surface else 0.0
		Input.action_press("jump")
		var top := await _apex() - base
		Input.action_release("jump")
		heights.append(top if on else 0.0)
	_check("Wellensprung in 8 Richtungen über 4,4 m", heights.min() > 4.4, "%.2f bis %.2f m" % [heights.min(), heights.max()])
	_check("Höhe ist verlässlich (Streuung unter 0,6 m)", heights.max() - heights.min() < 0.6, "%.2f m" % (heights.max() - heights.min()))

	# Surfen: Richtung halten, Klecks bleibt auf dem Kamm
	await _reset(Vector3(0, 0, 14))
	_go(Vector3.FORWARD)
	await _tap("stomp", 0.05)
	await _until(func() -> bool: return _p.surfing, 3.0)
	var worst := 0.0
	var ticks := 0
	while _p.surfing and ticks < 260:
		await get_tree().physics_frame
		ticks += 1
		if ticks > 40 and _p.crest:
			worst = maxf(worst, absf(_p.crest.offset))
	_check("surft über 2 s auf dem Kamm", ticks >= 250 and worst < 0.35, "%.2f s, höchstens %.2f m daneben" % [ticks / HZ, worst])
	_go(Vector3.ZERO)

	# Auf der Stelle stampfen und sofort springen ist kein Wellensprung
	await _reset(Vector3.ZERO)
	await _tap("stomp", 0.05)
	await _until(func() -> bool: return _p.grounded, 2.0)
	Input.action_press("jump")
	var still := await _apex()
	Input.action_release("jump")
	_check("Stampfen und Springen im Stand bleibt niedrig", still < 3.0, "%.2f m" % still)

	# Stehen bleiben und eine fremde Welle unter sich durchlaufen lassen: kleiner Bonus
	await _reset(Vector3(0, 0, 8))
	Waves.add(Vector3(0, 0, -2), 1.2, false)
	await _until(func() -> bool: return _p.can_wave_jump, 3.0)
	Input.action_press("jump")
	var passing := await _apex()
	Input.action_release("jump")
	_check("Sprung im Stand auf durchlaufender Welle: mittlere Höhe", passing > 2.8 and passing < 4.6, "%.2f m" % passing)

	# Kette: Wellensprung, aus der Höhe stampfen, stärkere Welle, höherer Sprung
	await _reset(Vector3(0, 0, 18))
	_go(Vector3.FORWARD)
	await _tap("stomp", 0.05)
	var chain: Array[float] = []
	for i in 3:
		await _until(func() -> bool: return _p.surfing and absf(_p.crest.offset) < 0.5, 3.0)
		await _tap("jump", 0.05)
		chain.append(await _apex())
		_go(Vector3.FORWARD if i == 1 else Vector3.BACK)
		await _tap("stomp", 0.05)
		await _until(func() -> bool: return _p.grounded, 2.0)
	_go(Vector3.ZERO)
	_check("Ketten werden höher", chain[1] > chain[0] + 0.8 and chain[2] > chain[0] + 0.8, chain.map(func(v: float) -> String: return "%.1f m" % v))


## Simulierte Menschen mit Reaktionszeit, Richtungsfehler und schlechtem Timing.
func _test_human() -> void:
	var n := 20
	var good := 0
	var tops: Array[float] = []
	for i in n:
		var r := await _attempt(true)
		if r > 4.0:
			good += 1
			tops.append(r)
	tops.sort()
	_check("Spieler, der auf das Leuchten achtet: über 95 %", good >= n * 0.95, "%d von %d, Höhe %.1f bis %.1f m" % [good, n, tops[0] if tops else 0.0, tops[-1] if tops else 0.0])
	good = 0
	for i in n:
		if await _attempt(false) > 4.0:
			good += 1
	_check("Anfänger, der blind irgendwann springt: über 60 %", good >= n * 0.6, "%d von %d" % [good, n])


func _attempt(watches: bool) -> float:
	await _reset(Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)))
	var out := -_p.global_position
	out.y = 0
	var dir := (out.normalized() if out.length() > 2.0 else Vector3.FORWARD).rotated(Vector3.UP, randf_range(-0.6, 0.6))
	var holds := randf() < 0.5 # hält die Richtung schon beim Stampfen
	if holds:
		_go(dir)
	await _tap("stomp", 0.08)
	await _until(func() -> bool: return _p.grounded, 2.0)
	if not holds:
		await _wait(randf_range(0.1, 0.6)) # schaut der Welle erst nach
	_go(dir.rotated(Vector3.UP, randf_range(-0.25, 0.25)))
	if watches:
		await _until(func() -> bool: return _p.can_wave_jump, 2.5)
		await _wait(randf_range(0.15, 0.4))
	else:
		await _wait(randf_range(0.2, 1.6))
	Input.action_press("jump")
	var top := await _apex()
	Input.action_release("jump")
	_go(Vector3.ZERO)
	return top


## Ohne Teleportieren: Start -> Keks -> hoher Keks -> Kekse -> Minzinsel, und die Blöcke hinauf.
func _test_route() -> void:
	await _walk(Vector3(-4.8, 0, 13), 0.4)
	for block: Vector3 in [Vector3(-8, 1.3, 13), Vector3(-11.5, 2.6, 12), Vector3(-14.5, 3.9, 9.5)]:
		await _leap(block)
		_check("normaler Sprung auf Block %.1f m" % block.y, _p.grounded and absf(_p.global_position.y - block.y) < 0.4, _p.global_position)
	var ok := await _climb_to(Vector3(0, 3.8, -13), Vector3(0, 0, 3))
	_check("Wellensprung auf den ersten Keks", ok, _p.global_position)
	# Gegenprobe: eine normale Welle darf nicht bis zum hohen Keks reichen
	ok = await _climb_to(Vector3(8, 8.2, -14), Vector3(4, 0, 2))
	_check("normale Welle reicht nicht auf den hohen Keks", not ok, _p.global_position)
	ok = await _climb_to(Vector3(0, 3.8, -13), Vector3(0, 0, 3))
	# Von hier abspringen, stampfen, starke Welle zum hohen Keks
	await _walk(Vector3(-1.8, 0, -13), 0.4)
	_go(Vector3(-1, 0, 0.6).normalized())
	await _tap("jump", 0.3)
	await _wait(0.1)
	await _tap("stomp", 0.05)
	await _until(func() -> bool: return _p.grounded and _p.surface is JellyIsland, 3.0)
	_check("Stampfer vom Keks macht eine starke Welle", _own_wave() != null and _own_wave().amp > 1.5, "")
	ok = await _ride_to(Vector3(8, 8.2, -14), 6.5)
	_check("starke Welle trägt auf den hohen Keks", ok, _p.global_position)
	ok = await _climb_to(Vector3(0, 3.8, -13), Vector3(0, 0, 3))
	_check("zurück auf den ersten Keks", ok, _p.global_position)
	for target: Vector3 in [Vector3(0, 4.0, -24), Vector3(1.5, 4.0, -33), Vector3(0, 2, -47)]:
		await _leap(target)
		_check("Sprung mit Schweben nach %s" % target, _p.grounded and _flat_dist(target) < 3.0, _p.global_position)


## Läuft zu from, stampft und nimmt die Welle zum Ziel.
func _climb_to(target: Vector3, from: Vector3) -> bool:
	for tries in 3:
		await _walk(from, 0.6)
		await _wait(0.2)
		await _tap("stomp", 0.05)
		await _until(func() -> bool: return _p.grounded, 2.0)
		if await _ride_to(target, 6.0):
			return true
	return false


## Surft auf das Ziel zu, springt im passenden Abstand ab und steuert in der Luft nach.
func _ride_to(target: Vector3, distance: float) -> bool:
	for i in 600:
		_go(_toward(target))
		if (_p.can_wave_jump and _flat_dist(target) < distance) or (_flat_dist(target) < 2.0):
			break
		await get_tree().physics_frame
	Input.action_press("jump")
	for i in 480:
		_go(_toward(target) * clampf(_flat_dist(target) - 0.3, 0.0, 1.0))
		await get_tree().physics_frame
		if i > 20 and _p.grounded:
			break
	Input.action_release("jump")
	_go(Vector3.ZERO)
	await _wait(0.3)
	return _p.grounded and _p.global_position.y > target.y - 0.6 and _flat_dist(target) < 3.0


func _leap(target: Vector3) -> void:
	var from := _p.global_position
	for i in 240:
		_go(_toward(target))
		await get_tree().physics_frame
		var c := _p.surface as Cookie
		if c == null or (c.edge_distance(_p.global_position) < 0.35 and (_p.global_position - from).dot(_toward(target)) > 0.0 and (c.global_position - _p.global_position).dot(_toward(target)) < 0.0):
			break
	Input.action_press("jump")
	for i in 480:
		_go(_toward(target) * clampf(_flat_dist(target) - 0.3, 0.0, 1.0))
		await get_tree().physics_frame
		if i > 20 and _p.grounded:
			break
	Input.action_release("jump")
	_go(Vector3.ZERO)
	await _wait(0.2)


func _test_enemies() -> void:
	var mint: JellyIsland = _level.mint_island
	var enemies := get_tree().get_nodes_in_group("enemy")
	_check("zwei Gummidrops", enemies.size() == 2, enemies.size())
	# Welle wirft hoch
	var e: Gummidrop = enemies[0]
	_p.place(mint.global_position + Vector3(0, 1.0, 6))
	_p.hearts = 3
	await _wait(0.2)
	await _tap("stomp", 0.05)
	var tossed := await _until(func() -> bool: return not is_instance_valid(e) or e.tossed, 4.0)
	_check("eigene Welle wirft den Gummidrop hoch", tossed, "")
	await _wait(1.6)
	_check("und er zerplatzt bei der Landung", not is_instance_valid(e), "")
	# Gegnerwelle reiten, mit halb gekipptem Stick
	for other in get_tree().get_nodes_in_group("enemy"):
		other.queue_free()
	var foe := Gummidrop.new(mint, 0.5)
	foe.position = mint.global_position + Vector3(0, 0, -8)
	_level.add_child(foe)
	Waves.clear()
	_p.place(mint.global_position + Vector3(0, 0.5, 1))
	_p.invincible = 99.0
	await _until(func() -> bool: return not Waves.active.is_empty(), 4.0)
	_go(Vector3.BACK)
	var rode := await _until(func() -> bool:
		_go(Vector3.BACK * 0.45)
		return _p.surfing and not _p.crest.wave.by_player, 3.0)
	await _tap("jump", 0.3)
	var top := await _apex() - mint.global_position.y
	_go(Vector3.ZERO)
	_check("Gegnerwelle lässt sich reiten", rode and top > 3.6, "%.2f m" % top)
	await _landed()
	# Schneebesen
	if is_instance_valid(foe):
		foe.queue_free()
	foe = Gummidrop.new(mint, 9.0)
	foe.position = mint.global_position + Vector3(3, 0, 3)
	_level.add_child(foe)
	_p.place(mint.global_position + Vector3(1.4, 0.5, 3))
	await _wait(0.4)
	await _tap("whirl", 0.05)
	_check("Schneebesen trifft", is_instance_valid(foe) and foe.tossed, "")
	await _wait(1.5)
	# Berührung kostet ein Herz und wirft zurück
	foe = Gummidrop.new(mint, 9.0)
	foe.position = mint.global_position + Vector3(-3, 0, 3)
	_level.add_child(foe)
	_p.place(mint.global_position + Vector3(0, 0.5, 3))
	await _wait(0.3)
	_p.invincible = 0.0
	_p.hearts = 3
	_go(Vector3.LEFT)
	await _until(func() -> bool: return _p.hearts < 3, 1.5)
	_go(Vector3.ZERO)
	_check("Berührung kostet genau ein Herz", _p.hearts == 2, _p.hearts)
	# Taler per Wirbel anziehen
	_p.place(Vector3(5.5, 0.5, 0))
	await _wait(0.6)
	var before := _p.coins
	await _tap("whirl", 0.05)
	await _wait(0.8)
	_check("Schneebesen zieht Taler an", _p.coins > before, "%d Taler" % (_p.coins - before))


func _test_failure() -> void:
	# Aus eigener Kraft über den Rand laufen
	_go(Vector3.RIGHT)
	await _until(func() -> bool: return _p.dead, 8.0)
	_go(Vector3.ZERO)
	var t := await _time_until(func() -> bool: return not _p.dead and _p.grounded, 5.0)
	_check("nach dem Sturz in unter 2 s weiter", t < 2.0, "%.2f s" % t)
	_check("zurück auf sicherem Boden", _p.global_position.y > -1.0 and Vector2(_p.global_position.x, _p.global_position.z).length() < 23.5, _p.global_position)
	_check("ein Herz verloren", _p.hearts == 2, _p.hearts)
	await _wait(0.5)
	for i in 2:
		_go(Vector3.RIGHT)
		await _until(func() -> bool: return _p.dead, 8.0)
		_go(Vector3.ZERO)
		await _until(func() -> bool: return not _p.dead and _p.grounded, 5.0)
		await _wait(0.4)
	_check("nach drei Fehlern volle Herzen am Checkpoint", _p.hearts == 3 and _p.global_position.distance_to(_p.checkpoint) < 2.5, _p.global_position)
	# Pause hält alles an
	var menu: PauseMenu = _level.find_children("*", "PauseMenu", true, false)[0] if _level.find_children("*", "PauseMenu", true, false) else null
	for c in _level.get_children():
		if c is PauseMenu:
			menu = c
	menu.toggle(true)
	var time := Waves.time
	for i in 30:
		await get_tree().process_frame
	_check("Pause hält die Welt an", is_equal_approx(time, Waves.time), "")
	menu.toggle(false)
	_check("Mauszeiger bleibt im Test frei", Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "")


## Zufallseingaben: nichts darf hängen bleiben oder ungültig werden.
func _test_random() -> void:
	var bad := ""
	for i in 300:
		_go(Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * float(randf() < 0.85))
		for a: String in ["jump", "stomp", "whirl"]:
			if randf() < 0.3:
				Input.action_press(a)
			else:
				Input.action_release(a)
		await _wait(randf_range(0.05, 0.25))
		if not _p.global_position.is_finite() or _p.global_position.y < Tuning.SEA_Y - 1.0 or _p.global_position.y > 25.0 or Engine.time_scale > 1.0:
			bad = str(_p.global_position)
			break
	_check("45 s Zufallseingaben ohne ungültigen Zustand", bad == "", bad)


func _test_camera() -> void:
	var cam: FollowCamera = _level.camera
	var probe := SphereShape3D.new()
	probe.radius = 0.12
	var inside := 0
	var hidden := 0
	var lost := 0
	var under := 0
	var frames := 0
	for spot: Vector3 in [Vector3(-8, 0.5, 9.5), Vector3(-11, 0.5, 8.8), Vector3(-15.5, 0.5, 6.5), Vector3(-8, 1.6, 13), Vector3(0, 0.5, -13), Vector3(-17.5, 0.5, 10), Vector3(0, 2.5, -45)]:
		_p.place(spot)
		cam.snap()
		await _wait(0.4)
		for i in 240:
			cam.yaw += 0.035
			cam.pitch = -0.45 + sin(i * 0.05) * 0.5
			cam._idle = 0.0
			if i == 60:
				_tap("stomp", 0.05)
			_go(Vector3.FORWARD.rotated(Vector3.UP, i * 0.05) * 0.5)
			await get_tree().process_frame
			if i < 15 or _p.dead:
				continue
			frames += 1
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = probe
			q.transform = Transform3D(Basis.IDENTITY, cam.global_position)
			q.collision_mask = Walkable.LAYER_CAMERA
			var space := cam.get_world_3d().direct_space_state
			if space.intersect_shape(q, 1):
				inside += 1
			var chest := _p.global_position + Vector3.UP * 1.1
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, chest, Walkable.LAYER_CAMERA)):
				hidden += 1
			if not cam.is_position_in_frustum(chest):
				lost += 1
			for w in Walkable.all:
				if w.carries_waves and w.edge_distance(cam.global_position) > 0.0 and cam.global_position.y > w.global_position.y - 2.0 and cam.global_position.y < w.height(cam.global_position):
					under += 1
	_go(Vector3.ZERO)
	_check("Kamera nie in einem Objekt", inside == 0, "%d von %d Bildern" % [inside, frames])
	_check("Kamera nie unter dem Gelee", under == 0, "%d von %d Bildern" % [under, frames])
	_check("Klecks fast nie verdeckt (unter 2 %)", hidden < frames * 0.02, "%d von %d Bildern" % [hidden, frames])
	_check("Klecks immer im Bild", lost == 0, "%d von %d Bildern" % [lost, frames])


func _shots() -> void:
	DirAccess.make_dir_recursive_absolute("res://shots")
	if _group.ends_with("2"):
		await _shots_places()
		return
	await _shot("01_start")
	_go(Vector3.FORWARD)
	await _tap("stomp", 0.05)
	await _until(func() -> bool: return _p.grounded, 2.0)
	for i in 8:
		await _shot("02_welle_%d" % i)
		if i == 5:
			Input.action_press("jump")
		await _wait(0.13)
	await _wait(0.1)
	await _shot("03_flug")
	await _until(func() -> bool: return _p.hovering, 2.0)
	await _wait(0.2)
	await _shot("04_schweben")
	Input.action_release("jump")
	_go(Vector3.ZERO)
	await _landed()
	await _reset(Vector3(0, 0, 4))
	await _tap("whirl", 0.05)
	await _wait(0.1)
	await _shot("05_wirbel")


func _shots_places() -> void:
	_p.place(Vector3(23.6, 0.3, 0))
	_level.camera.yaw = 1.2
	_level.camera.snap()
	await _wait(1.0)
	await _shot("06_kante")
	_level.camera.yaw = 0.0
	_p.place(Vector3(-8, 0.5, 8))
	_level.camera.snap()
	await _wait(0.8)
	await _shot("07_bloecke")
	_p.place(_level.mint_island.global_position + Vector3(0, 0.5, 6))
	_level.camera.snap()
	await _wait(1.6)
	await _shot("08_minzinsel")
	for c in _level.get_children():
		if c is PauseMenu:
			c.toggle(true)
			for i in 3:
				await get_tree().process_frame
			await _shot("12_pause")
			c.toggle(false)
	# Haltungen aus der Nähe
	_level.camera.set_process(false)
	_p.place(Vector3(23.6, 0.3, 0))
	await _wait(0.8)
	for i in 2:
		await _close("10_kante_%d" % i, Vector3(1.5, 1.4, 3.0))
		await _wait(0.15)
	await _reset(Vector3(0, 0, 14))
	_go(Vector3.FORWARD)
	await _tap("stomp", 0.05)
	await _until(func() -> bool: return _p.surfing, 3.0)
	await _wait(0.5)
	await _close("11_surfen", Vector3(3.6, 1.6, 0.5))
	_go(Vector3.ZERO)
	await _wait(0.5)
	# Gesicht aus der Nähe
	_level.camera.set_process(false)
	for m in 6:
		_p.place(Vector3(0, 0.1, 6))
		_p.visual.set_physics_process(false)
		_p.visual.visible = true
		_p.visual._visor.set_shader_parameter("mood", m)
		_level.camera.global_position = _p.global_position + _p.visual._turn.global_basis.z * 2.4 + Vector3.UP * 1.3
		_level.camera.look_at(_p.global_position + Vector3.UP * 0.95)
		await _wait(0.15)
		await _shot("09_gesicht_%d" % m)


func _fps() -> void:
	# Aufwendig: alle Wellenplätze belegt, Effekte aktiv, Blick über alles.
	_p.place(Vector3(0, 0.5, 18))
	_level.camera.snap()
	for i in 60:
		await get_tree().process_frame
	var times: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in 500:
		if Waves.active.size() < Waves.MAX:
			Waves.add(Vector3(randf_range(-15, 15), 0, randf_range(-15, 15)), 1.0, i % 2 == 0)
		if i % 60 == 0:
			_tap("whirl", 0.05)
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
	times.sort()
	var mean: float = times.reduce(func(a: float, b: float) -> float: return a + b) / times.size()
	var slow := times[int(times.size() * 0.99)]
	print("Auflösung ", get_viewport().get_texture().get_image().get_size(), ", Fenster ", get_window().size)
	_check("60 FPS auch im langsamsten Prozent", slow < 16.7, "im Mittel %.0f FPS, 1 %% langsamste %.1f ms" % [1000.0 / mean, slow])


# --- Helfer ---

func _check(what: String, ok: bool, info: Variant) -> void:
	print("[ok]   " if ok else "[FAIL] ", what, "  ", info)
	if not ok:
		_failed += 1


func _wait(seconds: float) -> void:
	for i in maxi(int(seconds * HZ), 1):
		await get_tree().physics_frame


## Läuft in eine Weltrichtung, egal wie die Kamera steht.
func _go(dir: Vector3) -> void:
	var v := dir.rotated(Vector3.UP, -_p.camera_yaw)
	for pair: Array in [["right", v.x], ["left", -v.x], ["back", v.z], ["forward", -v.z]]:
		if pair[1] > 0.01:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func _tap(action: String, seconds: float) -> void:
	Input.action_press(action)
	await _wait(seconds)
	Input.action_release(action)


func _until(cond: Callable, timeout: float) -> bool:
	return await _time_until(cond, timeout) < timeout


func _time_until(cond: Callable, timeout: float) -> float:
	for i in int(timeout * HZ):
		if cond.call():
			return i / HZ
		await get_tree().physics_frame
	return timeout


func _landed() -> void:
	await _until(func() -> bool: return _p.grounded, 4.0)
	await _wait(0.2)


func _reset(pos: Vector3) -> void:
	_go(Vector3.ZERO)
	for a: String in ["jump", "stomp", "whirl"]:
		Input.action_release(a)
	Waves.clear()
	_p.hearts = 3
	_p.place(pos + Vector3.UP * 0.2)
	await _wait(0.4)


func _apex() -> float:
	var top := _p.global_position.y
	for i in 480:
		await get_tree().physics_frame
		top = maxf(top, _p.global_position.y)
		if i > 12 and (_p.velocity.y <= 0.0 or _p.grounded):
			break
	return top


func _speed() -> float:
	return Vector2(_p.velocity.x, _p.velocity.z).length()


func _toward(target: Vector3) -> Vector3:
	var d := target - _p.global_position
	d.y = 0
	return d.normalized()


func _flat_dist(target: Vector3) -> float:
	return Vector2(target.x - _p.global_position.x, target.z - _p.global_position.z).length()


func _walk(target: Vector3, tolerance: float) -> void:
	for i in 900:
		if _flat_dist(target) < tolerance:
			break
		_go(_toward(target) * clampf(_flat_dist(target) / 1.5, 0.35, 1.0))
		await get_tree().physics_frame
	_go(Vector3.ZERO)
	await _wait(0.15)


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % file)


func _own_wave() -> Waves.Wave:
	for i in range(Waves.active.size() - 1, -1, -1):
		if Waves.active[i].by_player:
			return Waves.active[i]
	return null


## Gezeichnete Figur gegen gezeichnete Welle, zwischen den Physikschritten (Bildrate 100, Physik 120).
func _test_display() -> void:
	await _reset(Vector3(0, 0, 14))
	_go(Vector3.FORWARD)
	await _tap("stomp", 0.05)
	await _until(func() -> bool: return _p.surfing, 3.0)
	var worst := 0.0
	var steps: Array[float] = []
	var last := _p.get_global_transform_interpolated().origin
	for i in 150:
		await get_tree().process_frame
		await get_tree().process_frame
		if not (_p.grounded and _p.surface):
			break
		var at := _p.get_global_transform_interpolated().origin
		var back := (1.0 - Engine.get_physics_interpolation_fraction()) / HZ
		for w in Waves.active:
			w.age -= back
		Waves.time -= back
		var seen := _p.surface.height(at)
		for w in Waves.active:
			w.age += back
		Waves.time += back
		worst = maxf(worst, absf(seen - at.y))
		if i > 20:
			steps.append(Vector2(at.x - last.x, at.z - last.z).length())
		last = at
	_check("Füße kleben im gezeichneten Bild an der Welle (unter 2 cm)", worst < 0.02 and steps.size() > 60, "%.4f m in %d Bildern" % [worst, steps.size()])
	_check("gleichmäßige Bewegung von Bild zu Bild", steps.max() - steps.min() < 0.02, "%.4f bis %.4f m je Bild" % [steps.min(), steps.max()])


func _close(file: String, offset: Vector3) -> void:
	_level.camera.global_position = _p.global_position + offset
	_level.camera.look_at(_p.global_position + Vector3.UP * 0.8)
	await _shot(file)
