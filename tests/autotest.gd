extends Node
## Spielt die Testinsel mit simulierten Eingaben. Aufruf über tests/run.ps1, oder direkt:
##   godot --headless --fixed-fps 120 --path . -- --test --group=bewegung
## Beendet sich immer selbst: Code 0 = ok, 1 = Fehler, 3 = Zeitlimit.

const HZ := 120.0
const LIMIT := 70.0 ## Sekunden Echtzeit, länger mit --limit=
const SCENES := {"level1": "level1", "level2": "level2", "level3": "level3", "boss": "boss", "menues": "title", "ausgabe": "title", "spielstand": "title",
	"arten": "test", "ansicht": "title", "tempo-1": "level1", "tempo-2": "level2", "tempo-3": "level3", "tempo-4": "boss", "tempo-5": "hub", "rechenzeit-1": "level1", "rechenzeit-2": "level2", "rechenzeit-3": "level3", "rechenzeit-4": "boss", "profil-1": "level1", "profil-2": "level2", "profil-3": "level3", "profil-4": "boss", "profil-5": "hub"}

var _level: Level
var _p: Player
var _failed := 0
var _limit := LIMIT
var _group := ""
var _started := 0
var _log := ErrorCounter.new()


## Zählt jede Fehlermeldung und Warnung von Godot mit.
class ErrorCounter extends Logger:
	var lines: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if "maximum number of jobs" in code + rationale: # Jolt meldet das nur, wenn der Rechner überlastet ist
			return
		lines.append("%s:%d %s %s" % [file, line, code, rationale])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	OS.add_logger(_log)
	preload("res://scripts/world/schaerfe.gd").on = false
	_started = Time.get_ticks_msec()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--group="):
			_group = arg.trim_prefix("--group=")
		elif arg.begins_with("--limit="):
			_limit = maxf(arg.trim_prefix("--limit=").to_float(), LIMIT)
	_run.call_deferred()


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() - _started > _limit * 1000.0:
		print("[FAIL] Zeitlimit in Gruppe ", _group)
		get_tree().quit(3)


func _run() -> void:
	var part := _group.get_slice("-", 1).to_int() if "-" in _group else 1
	seed(4711 * part)
	Game.data.options.difficulty = 0 # alte Gruppen prüfen das Verhalten von früher
	Balance.level = 0
	var key := _group.get_slice("-", 0)
	var groups_done := false
	if key.length() == 3 and key.begins_with("b") and key.substr(1).is_valid_int():
		await _run_becken(key.substr(1).to_int())
		_finish()
		return
	await _open(key if key.begins_with("raum_") or key == "spielplatz" else SCENES.get(_group, SCENES.get(key, "test")))
	await _wait(1.0)
	if key.begins_with("raum_") or key == "spielplatz":
		var proben := Proben.new()
		proben.t = self
		proben.level = _level
		proben.p = _p
		add_child(proben)
		var what := _group.get_slice("-", 1)
		if what == _group:
			what = "views"
		if what == "views":
			await proben.views(key)
		else:
			if _group.ends_with("-bild"):
				if not _group.begins_with("raum_kipp"): proben.film()
			await proben.call(what)
		groups_done = true
	var groups := {
		"formel": _test_formula, "level1": _test_level, "level2": _test_level, "level3": _test_level, "boss": _test_boss,
		"arten": _test_kinds, "verstecke": _test_secrets, "bausteine": _test_blocks, "spielstand": _test_save, "menues": _test_menus, "ausgabe": _test_only_becken, "ansicht": _views, "tempo": _level_fps, "profil": _profile, "rechenzeit": _cpu_profile, "musik": _music_heard, "bewegung": _test_movement, "wellensprung": _test_wave_jump,
		"mensch": _test_human, "route": _test_route, "gegner": _test_enemies,
		"fehler": _test_failure, "zufall": _test_random, "anzeige": _test_display, "kamera": _test_camera, "bilder": _shots, "fps": _fps,
	}
	if groups_done:
		pass
	elif groups.has(key):
		await (groups[key] as Callable).call()
	else:
		_check("Gruppe bekannt", false, _group)
	_finish()


func _finish() -> void:
	for f in DirAccess.get_files_at("user://"): # auch der eigene Spielstand des Spielplatzes
		if f.begins_with("test_%d" % OS.get_process_id()):
			DirAccess.remove_absolute("user://" + f)
	_check("keine Fehler oder Warnungen", _log.lines.is_empty(), "\n".join(_log.lines))
	OS.remove_logger(_log)
	print("GRUPPE %s: %s" % [_group, "OK" if _failed == 0 else "%d FEHLER" % _failed])
	_go(Vector3.ZERO)
	await Sfx.quit_game(1 if _failed else 0)


## Puddingbecken: b03-weg-1 ruft weg() in tests/becken/t03.gd auf, siehe tests/becken/probe.gd.
func _run_becken(nr: int) -> void:
	var probe := (load("res://tests/becken/t%02d.gd" % nr) as GDScript).new() as BeckenProbe
	probe.t = self
	Becken.first = nr if Karte.SEAMS.has(nr) else 1
	Becken.only = probe.loads(nr)
	Balance.level = 1
	Game.data.options.difficulty = 1
	await _open("raum_puddingbecken")
	await _wait(0.5)
	probe.level = _level
	probe.b = _level as Becken
	probe.p = _p
	add_child(probe)
	if _group.ends_with("-bild"):
		probe.film()
	await probe.call(_group.get_slice("-", 1))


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

	# Auf der Stelle stampfen und sofort springen ist kein Wellensprung (der trägt 7 m), nur der Schub hilft (4,2 m)
	await _reset(Vector3.ZERO)
	await _tap("stomp", 0.05)
	await _until(func() -> bool: return _p.grounded, 2.0)
	Input.action_press("jump")
	var still := await _apex()
	Input.action_release("jump")
	_check("Stampfen und Springen im Stand bleibt niedrig", still < 5.0, "%.2f m" % still)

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
	_p.invincible = 0.0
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
	if not is_instance_valid(_p):
		return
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
	if DisplayServer.get_name() == "headless": # ohne Fenster wird nie ein Bild fertig
		return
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


# --- Ganze Szenen ---

func _open(id: String) -> void:
	Game.goto(id)
	while Game.busy or Game.scene == null or not Game.scene.is_node_ready():
		await get_tree().process_frame
	_level = Game.scene as Level
	_p = _level.player
	await _wait(0.6)


## Start -> Ziel ohne Teleportieren. Danach muss das Level als geschafft gespeichert sein.
func _test_level() -> void:
	var from := Waves.time
	var id := _level.id
	var bot := Bot.new(_level)
	add_child(bot)
	var ok := await bot.run()
	_check("%s von Start bis Ziel" % id, ok, "%.0f s Spielzeit, %d Taler von %d, %d neue Anläufe, %d Rückkehrer, Ende bei %s" % [
			Waves.time - from, _p.coins, _level.total, bot.retries, bot.falls, _p.global_position.snappedf(0.1)])
	bot.queue_free()
	if not ok:
		return
	_check("Level ist gespeichert", Game.is_done(id) and FileAccess.file_exists(Game.save_path), "")
	var back := await _until(func() -> bool: return Game.scene is Backstube, 12.0)
	_check("danach zurück in der Backstube", back, "")


func _test_boss() -> void:
	var arena := _level as LevelBoss
	var bot := Bot.new(_level)
	add_child(bot)
	var ok := await bot.do_jump(Vector3(0, 0, 18))
	_check("Sprung in die Arena", ok, _p.global_position)
	await _until(func() -> bool: return arena.boss._awake, 5.0)
	var from := Waves.time
	var rings := 0
	var hurt := 0
	var hearts := _p.hearts
	_p.hearts_changed.connect(func(v: int) -> void:
		if v < hearts:
			hurt += 1
		hearts = v)
	while is_instance_valid(arena.boss) and arena.boss.lives > 0 and Waves.time - from < 240.0:
		var b := arena.boss
		if _p.dead:
			await bot.tick()
			continue
		# Stachelringe überspringen
		var jump := false
		for w in Waves.active:
			if w.harm:
				var gap := _flat_dist(w.origin) - w.radius_at(w.age)
				if gap > 0.0 and gap < 2.6:
					jump = true
		var away := -_toward(b.global_position)
		if jump and _p.grounded:
			rings += 1
			_go(Vector3.ZERO)
			await _tap("jump", 0.3)
			await _until(func() -> bool: return _p.grounded or _p.dead, 2.0)
			continue
		if b.state == Baronesse.State.TIRED:
			# goldene Welle nehmen, sonst selbst stampfen
			var wave := _p.crest
			if wave == null or wave.dir.dot(_toward(b.global_position)) < 0.3:
				if _flat_dist(b.global_position) < 9.0:
					_go(away)
					await _wait(0.05)
					continue
				_go(Vector3.ZERO)
				await _tap("stomp", 0.05)
				await _until(func() -> bool: return _p.grounded or _p.dead, 2.0)
			for i in 260:
				_go(_toward(b.global_position))
				if _p.can_wave_jump and _flat_dist(b.global_position) < 7.0:
					break
				await bot.tick()
			Input.action_press("jump")
			for i in 420:
				_go(_toward(b.global_position) * clampf(_flat_dist(b.global_position), 0.0, 1.0))
				await bot.tick()
				if i > 60 and _p.velocity.y < 0.0 and _flat_dist(b.global_position) < 1.0:
					Input.action_release("jump")
				if i > 20 and (_p.grounded or _p.dead):
					break
			Input.action_release("jump")
			continue
		var d := _flat_dist(b.global_position)
		var spot := b.global_position + away * 11.0
		if arena.arena.edge_distance(spot) < 3.0:
			spot = b.global_position + away.rotated(Vector3.UP, 0.9) * 11.0
		_go(_toward(spot) * clampf(_flat_dist(spot) - 0.4, 0.0, 1.0) if absf(d - 11.0) > 0.8 else Vector3.ZERO)
		await bot.tick()
	_go(Vector3.ZERO)
	var time := Waves.time - from
	_check("Baronesse besiegt in unter 3 Minuten", is_instance_valid(arena.boss) and arena.boss.lives <= 0 and time < 180.0, "%.0f s, %d Ringe übersprungen, %d Treffer kassiert" % [time, rings, hurt])
	await _until(func() -> bool: return not get_tree().get_nodes_in_group("goal").is_empty(), 8.0)
	await bot.walk(Vector3.ZERO, 1.0, 10.0)
	await _until(func() -> bool: return Game.is_done("boss"), 3.0)
	_check("Sternkerze eingesammelt", Game.is_done("boss"), "")
	var film := await _until(func() -> bool: return Game.scene is CreditsScene, 25.0)
	_check("Backstube setzt das letzte Teil ein, dann Abspann", film, "")
	var home := await _until(func() -> bool: return Game.scene is TitleScreen, 45.0)
	_check("nach dem Abspann wieder das Titelbild", home, "")


# --- Gegnerarten und Bausteine ---

func _foe(e: Enemy, at: Vector3) -> Enemy:
	e.position = e.island.position + at
	_level.add_child(e)
	return e


func _test_kinds() -> void:
	var on: JellyIsland = (_level as TestIsland).main_island
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	# Keksknacker: Schneebesen prallt ab, Stampfer wirft um, dann verwundbar
	var k := _foe(Knacker.new(on), Vector3(0, 0, -4)) as Knacker
	await _reset(Vector3(0, 0, -2.4))
	await _tap("whirl", 0.05)
	await _wait(0.2)
	_check("Keksknacker: Schneebesen prallt ab", is_instance_valid(k) and not k.tossed, "")
	_p.hearts = 3
	_p.invincible = 0.0
	_p.place(Vector3(0, 0.3, 8))
	var hearts := _p.hearts
	var charged := await _until(func() -> bool: return k.state == Knacker.State.CHARGE, 4.0)
	var stopped := await _until(func() -> bool: return k.state != Knacker.State.CHARGE, 4.0)
	_check("Keksknacker rennt an und bleibt auf der Insel", charged and stopped and on.edge_distance(k.global_position) > 0.0, "%d Herzen" % hearts)
	_p.invincible = 5.0
	_p.place(k.global_position + Vector3(3.5, 0.3, 0))
	await _wait(0.2)
	await _tap("stomp", 0.05)
	var flipped := await _until(func() -> bool: return k.state == Knacker.State.FLIPPED, 2.0)
	_check("Keksknacker: Welle wirft ihn um", flipped, "")
	for i in 200:
		_go(_toward(k.global_position))
		await get_tree().physics_frame
		if _flat_dist(k.global_position) < 1.8:
			break
	await _tap("whirl", 0.05)
	_go(Vector3.ZERO)
	await _wait(1.6)
	_check("Keksknacker: umgeworfen ist er besiegbar", not is_instance_valid(k), "")
	# Sahnespritzer: trifft, lässt sich zurückschlagen
	await _reset(Vector3(0, 0, 8))
	var s := _foe(Spritzer.new(on), Vector3(0, 0, -4)) as Spritzer
	_p.invincible = 0.0
	var ouch := await _until(func() -> bool: return _p.hearts < 3, 6.0)
	_check("Sahnespritzer trifft, wer stehen bleibt", ouch, "")
	_p.invincible = 0.0
	_p.place(Vector3(0, 0.3, 8))
	var done := false
	for i in 2400:
		for c in _level.get_children():
			if c is CreamBlob and not (c as CreamBlob)._returned and c.global_position.distance_to(_p.global_position) < 2.6:
				_tap("whirl", 0.03)
		await get_tree().physics_frame
		if not is_instance_valid(s):
			done = true
			break
	_check("Sahneklecks zurückschlagen erledigt ihn", done, "")
	# Brummbonbon: stürzt herab, Trampolin
	await _reset(Vector3(0, 0, 4))
	var b := _foe(Brummer.new(on), Vector3(0, 0, -2)) as Brummer
	_p.invincible = 60.0
	var dive := await _until(func() -> bool: return b.state == Brummer.State.DIVE, 8.0)
	_go(Vector3.RIGHT)
	var sits := await _until(func() -> bool: return b.state == Brummer.State.STUNNED, 3.0)
	_go(Vector3.ZERO)
	_check("Brummbonbon stürzt herab und ist benommen", dive and sits, "")
	_p.place(b.global_position + Vector3.UP * 3.0)
	await _until(func() -> bool: return _p.velocity.y > 10.0, 2.0)
	var high := await _apex()
	_check("Brummbonbon ist ein Trampolin", high > 4.0 and not is_instance_valid(b), "%.1f m" % high)
	# Gummidrop per eigener Welle: Gruppe gegner


func _test_blocks() -> void:
	# Eigene kleine Strecke weit weg von der Testinsel
	var far := Vector3(200, 0, 0)
	var choco := _level.island(far, 12.0, {"kind": JellyIsland.Kind.CHOCOLATE})
	var caramel := _level.island(far + Vector3(40, 0, 0), 12.0, {"kind": JellyIsland.Kind.CARAMEL})
	await _reset(far)
	_go(Vector3.FORWARD)
	await _wait(0.7)
	var slow := _speed()
	_check("Schokolade bremst", slow > 3.0 and slow < Tuning.RUN_SPEED * 0.7, "%.1f m/s" % slow)
	await _reset(far + Vector3(0, 0, 8))
	_go(Vector3.FORWARD)
	await _tap("stomp", 0.05)
	var surf := await _until(func() -> bool: return _p.surfing, 3.0)
	_check("auf Schokolade tragen Wellen", surf, "%.1f m/s" % _speed())
	await _reset(caramel.position)
	var base := _p.global_position.y
	Input.action_press("jump")
	await _wait(0.35)
	Input.action_release("jump")
	_check("Karamell klebt beim Springen", _p.global_position.y - base < 1.4, "%.2f m" % (_p.global_position.y - base))
	# Brüchiger Keks
	var c := _level.crumble(far + Vector3(0, 0, 30), 2.4)
	await _reset(c.position)
	var broke := await _until(func() -> bool: return not c.visible, 3.0)
	_check("brüchiger Keks zerbricht", broke, "")
	var again := await _until(func() -> bool: return c.visible, 5.0)
	_check("und wächst nach", again, "")
	await _until(func() -> bool: return not _p.dead and _p.grounded, 4.0)
	# Fahrender Keks nimmt Klecks mit
	var m := _level.mover(far + Vector3(0, 0, 50), far + Vector3(0, 0, 62), 2.4, 2.0, 0.5)
	await _wait(0.1)
	_p.place(m.global_position + Vector3.UP * 0.4)
	await _wait(0.6)
	var rel := _p.global_position - m.global_position
	await _wait(4.5)
	var slip := (_p.global_position - m.global_position - rel).length()
	_check("fahrender Keks nimmt Klecks mit", _p.surface == m and slip < 0.1, "%.3f m gerutscht" % slip)
	# Pudding
	var g := _level.pudding(choco, Vector3(0, 0, 0))
	await _reset(g.global_position + Vector3.UP * 2.0)
	await _until(func() -> bool: return _p.velocity.y > 10.0, 2.0)
	var top := await _apex()
	_check("Pudding federt über 4 m", top > 4.0, "%.1f m" % top)
	g.queue_free()
	# Stampfkuchen: seine Wellen tragen
	_level.thumper(choco, Vector3(0, 0, -5), 2.0, 1.4)
	await _reset(far + Vector3(0, 0, 0))
	_go(Vector3.BACK)
	var ride := await _until(func() -> bool:
		_go(Vector3.BACK * float(_p.global_position.z < 3.0 or (_p.crest != null and _p.crest.offset < 1.6)))
		return _p.surfing, 5.0)
	_go(Vector3.ZERO)
	_check("Wellen des Stampfkuchens tragen", ride, "")
	# Checkpoint und Bonbonglas
	_level.checkpoint(caramel, Vector3(0, 0, 5))
	_p.place(caramel.position + Vector3(0, 0.4, 2.8))
	await _wait(0.6)
	_check("Checkpoint merkt sich die Stelle", _p.checkpoint.distance_to(caramel.position) < 9.0, _p.checkpoint)
	_p.place(far + Vector3(0, 0.4, 6))
	_p.hearts = 1
	_p.hurt(_p.global_position + Vector3.LEFT)
	await _until(func() -> bool: return not _p.dead and _p.hearts == 3 and _p.grounded, 4.0)
	_check("ohne Herzen zurück zum Checkpoint", _p.global_position.distance_to(_p.checkpoint) < 4.0, _p.global_position)
	var before := _level.total
	_level.jar(caramel, Vector3(-4, 0, 0))
	_p.place(caramel.position + Vector3(-4, 0.4, 1.7))
	var had := _p.coins
	await _wait(0.4)
	await _tap("whirl", 0.05)
	await _wait(1.0)
	_check("Bonbonglas gibt Taler", _p.coins > had and _level.total == before + 4, "%d Taler" % (_p.coins - had))


func _test_save() -> void:
	Game.new_game()
	Game.rescue("level1", 2)
	Game.rescue("level1", 2)
	Game.rescue("level1", 4)
	Game.remember_checkpoint("level2", 1, 17)
	Game.data.options.music = 0.3
	Game.finish_level("level1", 40, 90)
	Game.finish_level("level1", 12, 90)
	Game.remember_checkpoint("level2", 1, 17)
	Game.data = {}
	Game.load_save()
	_check("Konditoren gespeichert, keiner doppelt", Game.konditoren("level1") == [2, 4], Game.konditoren("level1"))
	_check("beste Talerzahl bleibt", int(Game.level_data("level1").coins) == 40, Game.level_data("level1"))
	_check("nächstes Level ist offen, übernächstes nicht", Game.is_open("level2") and not Game.is_open("level3"), "")
	_check("Optionen gespeichert", is_equal_approx(float(Game.data.options.music), 0.3), "")
	await _open("level2")
	_check("Weiterspielen beginnt am Checkpoint", _p.global_position.distance_to(_level._checkpoints[1].global_position) < 4.0 and _p.coins == 17, _p.global_position)
	# Kaputte Datei darf das Spiel nicht aufhalten
	var f := FileAccess.open(Game.save_path, FileAccess.WRITE)
	f.store_string("{\"levels\": 7, \"options\": {\"music\": 0.5}, \"resume\": []}")
	f.close()
	Game.load_save()
	_check("beschädigter Spielstand wird aufgefangen", Game.data.levels is Dictionary and Game.data.options.has("quality"), "")
	# Spielstand aus der ersten Fassung: ohne Zutaten, Leckerei und Schwierigkeit
	f = FileAccess.open(Game.save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "levels": {"level1": {"done": true, "coins": 60, "total": 128, "konditoren": [1, 3]}, "level2": {"done": true, "coins": 58, "total": 130, "konditoren": []}},
		"intro": true, "ending": false, "resume": {}, "options": {"music": 0.4, "sfx": 0.5, "quality": 1, "fullscreen": false, "sensitivity": 1.2, "invert_y": true, "calm_camera": false}}))
	f.close()
	Game.load_save()
	_check("alter Spielstand: Fortschritt bleibt", Game.is_done("level2") and Game.is_open("level3") and Game.konditoren("level1") == [1, 3] and Game.data.intro, Game.data.levels)
	_check("alter Spielstand: Optionen bleiben, Schwierigkeit wird Normal", Game.data.options.invert_y and is_equal_approx(float(Game.data.options.music), 0.4) and int(Game.data.options.difficulty) == 1, Game.data.options)
	_check("alter Spielstand: Vorrat ist leer da", Game.data.pantry == {} and Game.data.snack == "", "")
	# Im Spielplatz den Ton abstellen und dort beenden: beim nächsten Start bleibt er aus, der Fortschritt unberührt
	var main := Game.save_path
	Game.use_playground(true)
	Game.data.options.music = 0.0
	Game.stock("gummi", 3)
	Game.save()
	Game._main_path = ""
	Game.save_path = main
	Game.load_save()
	_check("Optionen aus dem Spielplatz überstehen den Neustart", is_zero_approx(float(Game.data.options.music)), Game.data.options)
	_check("Spielplatz lässt den Fortschritt in Ruhe", Game.is_done("level2") and Game.konditoren("level1") == [1, 3] and Game.data.pantry == {}, Game.data)


func _press(action: String, pad := false) -> void:
	for down: bool in [true, false]:
		var event: InputEvent = null
		for e in InputMap.action_get_events(action):
			if pad == (e is InputEventJoypadButton) and (e is InputEventKey or e is InputEventJoypadButton):
				event = e.duplicate()
				break
		event.set("pressed", down)
		Input.parse_input_event(event)
		for i in 3:
			await get_tree().process_frame


func _focus() -> String:
	var f := get_viewport().gui_get_focus_owner()
	return (f as Button).text if f is Button else ""


## Eigene Ausgabe "Puddingbecken": Titelbild, Level, zurück zum Titelbild, sonst ist nichts erreichbar.
func _test_only_becken() -> void:
	Game.only_becken = true
	Game.data.intro = true # auch mit Fortschritt gibt es nur "Spielen"
	Game.goto("title")
	await _until(func() -> bool: return not Game.busy, 10.0)
	_check("Titelbild bietet nur Spielen", _focus() == "Spielen", _focus())
	await _press("ui_accept")
	var there := await _until(func() -> bool: return Game.scene is Becken and not Game.busy, 40.0)
	_check("Spielen führt ins Puddingbecken", there, Game.scene)
	await _wait(1.0)
	await _press("pause")
	var points: Array[String] = []
	for b: Node in Game.scene.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree():
			points.append((b as Button).text)
	_check("Pausemenü ohne Backstube und Spielplatz", points == ["Weiter", "Zum Checkpoint", "Optionen", "Zum Titelbild", "Spiel beenden"], points)
	await _press("ui_cancel")
	(Game.scene as Level).complete()
	var back := await _until(func() -> bool: return Game.scene is TitleScreen and not Game.busy, 20.0)
	_check("nach dem Ziel zurück zum Titelbild", back, Game.scene)
	for id: String in ["hub", "level1", "level3", "boss", "spielplatz", "raum_arena"]:
		var node := Game.make_scene(id)
		_check(id + " ist nicht erreichbar", node is Becken, node)
		node.free()


func _test_menus() -> void:
	_check("Titelbild hat einen gewählten Punkt", _focus() == "Spielen", _focus())
	await _press("ui_down")
	await _press("ui_accept")
	_check("Optionen öffnen per Tastatur", _focus().begins_with("Schwierigkeit"), _focus())
	await _press("ui_right")
	_check("Schwierigkeit umschalten wirkt sofort", int(Game.data.options.difficulty) == 1 and Balance.level == 1, Game.data.options.difficulty)
	await _press("ui_down")
	var old := float(Game.data.options.music)
	await _press("ui_left")
	_check("Musik leiser mit Pfeil links", float(Game.data.options.music) < old, Game.data.options.music)
	for i in 5:
		await _press("ui_down", true)
	_check("Steuerkreuz wandert durch die Liste", _focus().begins_with("Kamera umkehren"), _focus())
	await _press("ui_accept", true)
	_check("Controller-A schaltet um", Game.data.options.invert_y == true, "")
	_check("Hinweise zeigen Controller-Tasten", Hud.keys("{jump}") == "[A]", Hud.keys("{jump}"))
	await _press("ui_cancel", true)
	_check("zurück zum Titelbild", _focus() == "Spielen", _focus())
	await _press("ui_accept")
	_check("Hinweise zeigen Tastatur", Hud.keys("{jump}") == "[Leertaste]", "")
	var film := await _until(func() -> bool: return Game.scene is IntroScene, 5.0)
	_check("Spielen startet die Vorgeschichte", film, "")
	var hub := await _until(func() -> bool: return Game.scene is Backstube and not Game.busy, 25.0)
	_check("danach die Backstube", hub, "")
	_level = Game.scene as Level
	_p = _level.player
	await _wait(0.8)
	var door: Backstube.Door = (_level as Backstube).doors[0]
	_check("nur das erste Tor ist offen", door.open and not (_level as Backstube).doors[1].open, "")
	# Pause in der Backstube
	await _press("pause")
	_check("Pause hält an", get_tree().paused and _focus() == "Weiter", _focus())
	await _press("pause")
	_check("und geht wieder weiter", not get_tree().paused, "")
	# Durch das Tor laufen, um die Torte herum
	var bot := Bot.new(_level)
	add_child(bot)
	await bot.walk(Vector3(-7.5, 0, 3), 1.2, 8.0)
	await bot.walk(door.position * 0.75, 1.0, 8.0)
	_go(_toward(door.position))
	var inside := await _until(func() -> bool: return Game.scene is Level1, 6.0)
	_go(Vector3.ZERO)
	_check("durchs Tor in Level 1", inside, "")
	await _until(func() -> bool: return not Game.busy, 5.0)
	await _wait(0.5)
	await _press("pause", true)
	for i in 3:
		await _press("ui_down", true)
	_check("Pausemenü im Level", _focus() == "Zur Backstube", _focus())
	await _press("ui_accept", true)
	var out := await _until(func() -> bool: return Game.scene is Backstube and not Game.busy, 5.0)
	_check("zurück in die Backstube", out and not get_tree().paused, "")


# --- Bilder und Tempo der Level ---

## Bilder aus der echten Spielkamera an jedem Wegpunkt. ansicht-1..3 = Level, 4 = Boss, 5 = Rest.
func _views() -> void:
	DirAccess.make_dir_recursive_absolute("res://shots")
	var which := _group.get_slice("-", 1).to_int()
	if which == 5:
		await _shot("titel")
		Game.goto("intro")
		await _until(func() -> bool: return Game.scene is IntroScene and not Game.busy, 6.0)
		for i in 6:
			await _wait(2.0)
			await _shot("intro_%d" % i)
		for n in 3:
			Game.finish_level(Game.LEVELS[n], 30, 60)
			for c in 3:
				Game.rescue(Game.LEVELS[n], c)
		Game.fresh_part = -1
		Game.last_level = ""
		await _open("hub")
		await _wait(1.0)
		await _shot("hub")
		Game.fresh_part = 2
		await _open("hub")
		for i in 3:
			await _wait(0.8)
			await _shot("hub_teil_%d" % i)
		return
	if which == 6:
		await _open("credits")
		for i in 3:
			await _wait(6.0)
			await _shot("abspann_%d" % i)
		await _wait(12.5)
		await _shot("abspann_ende")
		return
	if which == 7:
		await _slide_views()
		return
	await _open(["level1", "level2", "level3", "boss"][which - 1])
	await _wait(1.0)
	await _shot("%s_00" % _level.id)
	if which == 4:
		_p.invincible = 0.0
		_p.place(Vector3(0, 0.5, 13))
		_level.camera.snap()
		for i in 12:
			await _wait(1.0)
			await _shot("boss_%02d" % (i + 1))
		return
	var half := _group.get_slice("-", 2).to_int()
	var n := 0
	for step in _level.route():
		var goal := Bot.goal_of(step)
		n += 1
		if goal == Vector3.INF or n % 2 != half:
			continue
		_p.invincible = 0.0
		_p.place(goal + Vector3.UP * 0.4)
		_level.camera.snap()
		await _wait(0.8)
		await _shot("%s_%02d" % [_level.id, n])


## Bildrate an jedem Wegpunkt bei 1920x1080, mit Wellen und Wirbel. Gemeldet wird die langsamste Stelle.
func _level_fps() -> void:
	preload("res://scripts/world/schaerfe.gd").on = _group.get_slice("-", 2) != "0" # tempo-1-0 misst ohne Sicherheitsnetz
	var spots: Array[Vector3] = []
	for step in _level.route():
		var goal := Bot.goal_of(step)
		if goal != Vector3.INF:
			spots.append(goal)
	if spots.is_empty():
		spots = [_p.global_position, Vector3(0, 0.3, 12), Vector3(9, 0.3, 6)]
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	await _wait(3.0) # so lange pendelt es sich ein
	var worst := 0.0
	var worst_mean := 0.0
	var fastest := INF
	var gpu_worst := 0.0
	var tris := 0.0
	var where := Vector3.ZERO
	for spot in spots:
		_p.invincible = 0.0
		_p.place(spot + Vector3.UP * 0.4)
		_level.camera.snap()
		for i in 12:
			await get_tree().process_frame
		var times: Array[float] = []
		var last := Time.get_ticks_usec()
		var gpu := 0.0
		for i in 50:
			if i % 10 == 0 and Waves.active.size() < Waves.MAX:
				Waves.add(spot + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)), 0.8, true)
			if i == 20:
				_tap("whirl", 0.05)
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			if now - last > 15000:
				print("sung    Ruckler %.1f ms, Bild %d bei %s, CPU-Render %.1f, Skript %.1f, Physik %.1f" % [(now - last) / 1000.0, i, spot.snappedf(0.1), RenderingServer.viewport_get_measured_render_time_cpu(rid),
						Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
			last = now
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid) / 50.0
		gpu_worst = maxf(gpu_worst, gpu)
		tris = maxf(tris, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6)
		times.sort()
		var mean: float = times.reduce(func(a: float, b: float) -> float: return a + b) / times.size()
		if mean > worst_mean:
			worst_mean = mean
			where = spot
		fastest = minf(fastest, mean)
		worst = maxf(worst, times[int(times.size() * 0.98)])
	print("sung Grafikkarte höchstens %.1f ms je Bild, %.1f Mio Dreiecke" % [gpu_worst, tris])
	if absf(fastest - 33.3) < 0.6: # Akkubetrieb: der Grafiktreiber lässt höchstens 30 Bilder zu
		print("sung ACHTUNG: Bildrate von außen auf 30 begrenzt (Akku?), FPS nicht messbar - es zählt die Rechenzeit")
		_check("Rechenzeit der Grafikkarte reicht für 60 FPS (%s)" % Game.scene.get_script().get_global_name(), gpu_worst < 14.0, "%.1f ms" % gpu_worst)
		return
	_check("60 FPS an der langsamsten Stelle von %s" % Game.scene.get_script().get_global_name(), worst_mean < 16.0 and worst < 16.7,
			"im Mittel %.0f FPS bei %s, langsamste 2 %%: %.1f ms, Fenster %s" % [1000.0 / worst_mean, where.snappedf(0.1), worst, get_window().size])


## Jeder Mini-Konditor muss mit normalen Mitteln erreichbar sein.
func _test_secrets() -> void:
	await _open("level%d" % _group.get_slice("-", 1).to_int())
	var bot := Bot.new(_level)
	add_child(bot)
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var n := 0
	for secret: Array in _level.secrets():
		n += 1
		var got := false
		var tries := 0
		while not got and tries < 4:
			tries += 1
			Waves.clear()
			_p.hearts = 3
			_p.place(secret[0] + Vector3.UP * 0.4)
			await _wait(0.5)
			for step: Array in secret[1]:
				if not await bot.callv("do_" + String(step[0]), step.slice(1)):
					break
			got = await _until(func() -> bool: return (n - 1) in Game.konditoren(_level.id), 0.6)
			await bot._settle()
		_check("Versteck %d" % n, got, "%d Versuche, Klecks bei %s" % [tries, _p.global_position.snappedf(0.1)])
	_check("alle fünf gerettet", Game.konditoren(_level.id).size() == 5, Game.konditoren(_level.id))


## Entwicklerwerkzeug: Was kostet wie viel? Schaltet an einer Stelle nacheinander Dinge ab.
func _profile() -> void:
	var spots := {"profil-1": Vector3(9, 1.2, -43), "profil-2": Vector3(0, 0, -45), "profil-3": Vector3(13, 15, -98)}
	if spots.has(_group):
		_p.place(spots[_group] + Vector3.UP * 0.4)
	_level.camera.snap()
	await _wait(1.0)
	var vp := get_viewport()
	var rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var env := _level.look.env
	var sun := _level.look.sun
	var kinds := func(test: Callable) -> Array:
		return _level.find_children("*", "Node3D", true, false).filter(test)
	var props: Array = kinds.call(func(n: Node) -> bool: return n is Prop)
	var grass: Array = kinds.call(func(n: Node) -> bool: return n is MultiMeshInstance3D)
	var coins_all: Array = kinds.call(func(n: Node) -> bool: return n is Coin)
	var islands: Array = kinds.call(func(n: Node) -> bool: return n is JellyIsland)
	var show := func(list: Array, on: bool) -> void:
		for n: Node3D in list:
			n.visible = on
	var cases := [
		["alles", func(_on: bool) -> void: pass],
		["ohne Schatten", func(on: bool) -> void: sun.shadow_enabled = on],
		["ohne MSAA", func(on: bool) -> void: vp.msaa_3d = Viewport.MSAA_4X if on else Viewport.MSAA_DISABLED],
		["ohne SSAO", func(on: bool) -> void: env.ssao_enabled = on],
		["ohne Tiefenschärfe", func(on: bool) -> void: _level.look._attributes.dof_blur_far_enabled = on],
		["ohne Glow", func(on: bool) -> void: env.glow_enabled = on],
		["ohne Deko", func(on: bool) -> void: show.call(props, on)],
		["ohne Gras/Streusel", func(on: bool) -> void: show.call(grass, on)],
		["ohne Taler", func(on: bool) -> void: show.call(coins_all, on)],
		["ohne Inseln", func(on: bool) -> void: show.call(islands, on)],
		["ohne Meer/Kulisse", func(on: bool) -> void: _level.look.visible = on],
		["halbe Auflösung", func(on: bool) -> void: vp.scaling_3d_scale = 1.0 if on else 0.5],
	]
	print("sung GPU: ", RenderingServer.get_video_adapter_name())
	for c: Array in cases:
		c[1].call(false)
		for i in 12:
			await get_tree().process_frame
		var gpu := 0.0
		var cpu := 0.0
		var from := Time.get_ticks_usec()
		for i in 40:
			await get_tree().process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid) / 40.0
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid) / 40.0
		var ms := (Time.get_ticks_usec() - from) / 40000.0
		print("sung %-22s Bild %5.1f ms  GPU %5.1f  CPU-Render %4.1f  Physik %4.1f  Skript %4.1f  Aufrufe %d  Dreiecke %.2f Mio" % [c[0], ms, gpu, cpu,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
		c[1].call(true)


## Prozessorzeit je Physikschritt, aufgeschlüsselt nach Bausteinen (ohne Fenster, so schnell es geht).
func _cpu_profile() -> void:
	var spots := {"rechenzeit-1": Vector3(9, 1.2, -43), "rechenzeit-2": Vector3(0, 0, -45), "rechenzeit-3": Vector3(13, 15, -98)}
	if spots.has(_group):
		_p.place(spots[_group] + Vector3.UP * 0.4)
	await _wait(0.5)
	var measure := func() -> float:
		var from := Time.get_ticks_usec()
		for i in 180:
			await get_tree().physics_frame
		return (Time.get_ticks_usec() - from) / 180000.0
	var full: float = await measure.call()
	var by := {}
	for n in _level.find_children("*", "Node", true, false) + [_level, Waves, Music]:
		if n.is_physics_processing() or n.is_processing():
			var s: Script = n.get_script()
			var key := String(s.get_global_name()) if s and s.get_global_name() else String(n.get_class() if s == null else s.resource_path.get_file())
			if n.get_parent() is Coin or n is Coin:
				key = "Coin"
			by.get_or_add(key, []).append(n)
	print("sung %s: %.2f ms je Schritt" % [_group, full])
	for key: String in by:
		var list: Array = by[key]
		for n: Node in list:
			if is_instance_valid(n):
				n.set_meta("a", [n.is_physics_processing(), n.is_processing()])
				n.set_physics_process(false)
				n.set_process(false)
		var less: float = await measure.call()
		for n: Node in list:
			if is_instance_valid(n):
				n.set_physics_process(n.get_meta("a")[0])
				n.set_process(n.get_meta("a")[1])
		if full - less > 0.03:
			print("sung    %-16s %4d Stück  %.2f ms" % [key, list.size(), full - less])
	_check("ein Physikschritt unter 3 ms (120 je Sekunde)", full < 3.0, "%.2f ms" % full)


## Bildfolge aus der Bewegung: Rutschpartie.
func _slide_views() -> void:
	await _open("level3")
	var l := _level as Level3
	_p.place(Vector3(13, 25.4, -172))
	_level.camera.snap()
	await _wait(0.5)
	var bot := Bot.new(_level)
	add_child(bot)
	bot.do_slide(l._slide1, true)
	for i in 10:
		await _wait(0.75)
		await _shot("rutsche_%d" % i)


## Kommt im laufenden Spiel wirklich Musik am Ausgang des Musikkanals an?
func _music_heard() -> void:
	var bus := AudioServer.get_bus_index("Musik")
	for id: String in ["hub", "level1", "level2", "level3", "boss"]:
		await _open(id)
		var top := -200.0
		var until := Time.get_ticks_msec() + 2500 # echte Zeit, der Ton läuft nicht mit der Testzeit
		while Time.get_ticks_msec() < until:
			await get_tree().process_frame
			top = maxf(top, AudioServer.get_bus_peak_volume_left_db(bus, 0))
		_check("Musik klingt in %s" % id, top > -30.0 and top < 0.5, "Spitze %.1f dB" % top)
