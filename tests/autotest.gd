extends Node
## Start: godot --path . -- --autotest   (Bilder landen in shots/)
## Spielt mit simulierten Eingaben und beendet sich mit Code 0 (ok) oder 1 (Fehler).

var _failed := 0
var _main: Node
var _p: Player


func _ready() -> void:
	_main = get_parent()
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://shots")
	_p = _main.player
	seed(1)
	await _wait(1.5)
	_check("steht auf Gelee", _p.grounded and _p.island != null, _p.global_position)
	await _shot("01_start")

	var base := _p.global_position.y
	Input.action_press("jump")
	await _wait(0.1)
	Input.action_release("jump")
	var top := await _apex()
	_check("kurzer Sprung ist niedrig", top - base > 0.4 and top - base < 1.8, top - base)
	await _wait(1.0)

	base = _p.global_position.y
	await _tap("stomp")
	await _until(func() -> bool: return _p.island != null and _p.island.lift(_p.global_position + Vector3(0, 0, -3)) > 0.7, 3.0)
	await _shot("02_welle")
	# Welle einholen und auf dem Kamm springen
	Input.action_press("forward")
	var on_crest := await _until(func() -> bool: return _p.island != null and _p.island.lift(_p.global_position) > 0.75, 3.0)
	_check("holt eigene Welle ein", on_crest, _p.global_position)
	Input.action_press("jump")
	top = await _apex()
	await _shot("03_wellensprung")
	Input.action_release("jump")
	Input.action_release("forward")
	_check("Wellensprung erreicht Kekshöhe (4.75)", top > 5.0, top)
	await _wait(2.0)

	# Gegner durch Welle hochwerfen
	var enemy: Enemy = null
	for e: Enemy in get_tree().get_nodes_in_group("enemy"):
		if e.island.global_position == Vector3.ZERO:
			enemy = e
	_check("Gegner vorhanden", enemy != null, "")
	if enemy:
		var away := (enemy.island.global_position - enemy.global_position)
		away.y = 0
		_p.global_position = enemy.global_position + away.normalized() * 4.0 + Vector3.UP * 2.0
		_p.velocity = Vector3.ZERO
		await _wait(0.1)
		await _tap("stomp")
		var hit := await _until(func() -> bool: return not is_instance_valid(enemy) or enemy.tossed, 3.0)
		await _wait(0.3)
		await _shot("04_gegner")
		_check("Welle wirft Gegner hoch", hit, "")
		await _wait(1.5)
		_check("Gegner zerplatzt", not is_instance_valid(enemy), "")

	# Sturz in die Schokolade: Respawn auf sicherem Boden
	_p.global_position = Vector3(40, 1, 0)
	await _wait(3.0)
	_check("Respawn nach Sturz", _p.global_position.y > -2.0 and _p.grounded, _p.global_position)

	_p.global_position = Vector3(0, 6, -35)
	_p.velocity = Vector3.ZERO
	await _wait(1.5)
	await _shot("05_minzinsel")
	print("FPS: ", Engine.get_frames_per_second())
	print("AUTOTEST ", "OK" if _failed == 0 else "FEHLER: %d" % _failed)
	get_tree().quit(1 if _failed else 0)


func _check(what: String, ok: bool, info: Variant) -> void:
	print("[ok]   " if ok else "[FAIL] ", what, "  ", info)
	if not ok:
		_failed += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, true).timeout


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(0.05)
	Input.action_release(action)


func _until(cond: Callable, timeout: float) -> bool:
	var frames := int(timeout * Engine.physics_ticks_per_second)
	for i in frames:
		if cond.call():
			return true
		await get_tree().physics_frame
	return false


func _apex() -> float:
	var top := _p.global_position.y
	for i in 360:
		await get_tree().physics_frame
		top = maxf(top, _p.global_position.y)
		if i > 10 and (_p.velocity.y <= 0.0 or _p.grounded):
			break
	return top


func _shot(file: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % file)
