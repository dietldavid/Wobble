extends Node
## Autoload "Game": Spielstand, Optionen und Szenenwechsel.

signal scene_changed

const LEVELS: Array[String] = ["level1", "level2", "level3", "boss"]
const DEFAULT_OPTIONS := {"music": 0.7, "sfx": 0.85, "quality": 2, "fullscreen": false, "sensitivity": 1.0, "invert_y": false, "calm_camera": false, "difficulty": 1}

var save_path := "user://spielstand.json"
var data := {}
var scene: Node
var stage: Node
var last_level := "" ## aus welchem Level man in die Backstube zurückkehrt
var fresh_part := -1 ## eben gewonnenes Tortenteil, die Backstube setzt es feierlich ein
var busy := false
var only_becken := OS.has_feature("nur_puddingbecken") ## eigene Ausgabe (Exportvorlage "Puddingbecken"): nur Titelbild und dieses Level

var _main_path := "" ## gemerkter Spielstand, solange der Spielplatz läuft
var _veil: ColorRect
var _veil_mat: ShaderMaterial


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_veil = ColorRect.new()
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil_mat = ShaderMaterial.new()
	_veil_mat.shader = preload("res://shaders/iris.gdshader")
	_veil_mat.set_shader_parameter("open", 0.0)
	_veil.material = _veil_mat
	layer.add_child(_veil)
	data = _blank()


func _blank() -> Dictionary:
	return {"version": 1, "levels": {}, "intro": false, "ending": false, "resume": {}, "pantry": {}, "snack": "", "options": DEFAULT_OPTIONS.duplicate()}


# --- Spielstand ---

func load_save() -> void:
	data = _blank()
	if FileAccess.file_exists(save_path):
		var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
		if got is Dictionary:
			for key: String in data:
				if (got as Dictionary).has(key) and typeof(got[key]) == typeof(data[key]) or key == "version":
					data[key] = got.get(key, data[key])
			for key: String in DEFAULT_OPTIONS:
				if not (data.options as Dictionary).has(key):
					data.options[key] = DEFAULT_OPTIONS[key]
	apply_options()


## Erst in eine Nebendatei schreiben, dann umbenennen: ein Absturz zerstört den Stand nicht.
func save() -> void:
	_write(save_path, data)
	if _main_path == "" or not FileAccess.file_exists(_main_path):
		return
	var main: Variant = JSON.parse_string(FileAccess.get_file_as_string(_main_path)) # Optionen gelten für beide Spielstände
	if main is Dictionary and str(main.get("options")) != str(data.options):
		main.options = data.options
		_write(_main_path, main)


func _write(path: String, what: Dictionary) -> void:
	var f := FileAccess.open(path + ".neu", FileAccess.WRITE)
	if f == null:
		push_warning("Spielstand lässt sich nicht schreiben: " + path)
		return
	f.store_string(JSON.stringify(what, "\t"))
	f.close()
	DirAccess.rename_absolute(path + ".neu", path)


func new_game() -> void:
	var options: Dictionary = data.options
	data = _blank()
	data.options = options
	last_level = ""
	fresh_part = -1
	save()


func has_progress() -> bool:
	return data.intro or not (data.levels as Dictionary).is_empty()


func level_data(id: String) -> Dictionary:
	if not (data.levels as Dictionary).has(id):
		data.levels[id] = {"done": false, "coins": 0, "total": 0, "konditoren": []}
	return data.levels[id]


func is_done(id: String) -> bool:
	return (data.levels as Dictionary).has(id) and data.levels[id].done


func is_open(id: String) -> bool:
	var i := LEVELS.find(id)
	return i <= 0 or is_done(LEVELS[i - 1])


func parts() -> int:
	var n := 0
	for id in LEVELS:
		n += int(is_done(id))
	return n


func konditoren(id: String) -> Array:
	return (level_data(id).konditoren as Array).map(func(v: Variant) -> int: return int(v))


func rescue(id: String, index: int) -> void:
	var list: Array = konditoren(id)
	if not index in list:
		list.append(index)
	level_data(id).konditoren = list
	save()


func remember_checkpoint(id: String, index: int, coins: int) -> void:
	data.resume = {"level": id, "checkpoint": index, "coins": coins}
	save()


func finish_level(id: String, coins: int, total: int) -> void:
	var d := level_data(id)
	if not d.done:
		fresh_part = LEVELS.find(id)
	d.done = true
	d.coins = maxi(int(d.coins), coins)
	d.total = total
	data.resume = {}
	last_level = id
	save()


## Zutat ins Regal legen (gespeichert wird beim nächsten Speichern).
func stock(zutat: String, n := 1) -> void:
	data.pantry[zutat] = int(data.pantry.get(zutat, 0)) + n


func can_bake(recipe: String) -> bool:
	for z: String in Balance.REZEPTE[recipe].cost:
		if int(data.pantry.get(z, 0)) < int(Balance.REZEPTE[recipe].cost[z]):
			return false
	return true


func bake(recipe: String) -> void:
	for z: String in Balance.REZEPTE[recipe].cost:
		stock(z, -int(Balance.REZEPTE[recipe].cost[z]))
	data.snack = recipe
	save()


## Der Spielplatz hat einen eigenen Spielstand; Optionen gelten für beide.
func use_playground(on: bool) -> void:
	if on == (_main_path != ""):
		return
	var options: Dictionary = data.options.duplicate()
	save()
	if on:
		_main_path = save_path
		save_path = save_path.get_basename() + "_spielplatz.json"
	else:
		save_path = _main_path
		_main_path = ""
	load_save()
	data.options = options
	save()
	apply_options()


# --- Optionen ---

func apply_options() -> void:
	var o: Dictionary = data.options
	for pair: Array in [["Musik", o.music], ["Effekte", o.sfx]]:
		var bus := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(float(pair[1]), 0.0001)))
		AudioServer.set_bus_mute(bus, float(pair[1]) < 0.01)
	WorldLook.quality = clampi(int(o.quality), 0, 2)
	Juice.shake_scale = 0.2 if o.calm_camera else 1.0
	Balance.level = clampi(int(o.difficulty), 0, 2)
	if DisplayServer.get_name() != "headless" and Controls.allow_capture:
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if o.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if o.fullscreen != full:
			DisplayServer.window_set_mode(want)
	for look: WorldLook in get_tree().get_nodes_in_group("world_look"):
		look.apply_quality()
	for cam in get_tree().get_nodes_in_group("follow_camera"):
		(cam as FollowCamera).read_options()


# --- Szenen ---

func make_scene(id: String) -> Node:
	if only_becken and id != "title":
		id = "raum_puddingbecken"
	use_playground(id == "spielplatz" or id.begins_with("raum_"))
	match id:
		"title": return TitleScreen.new()
		"intro": return IntroScene.new()
		"hub": return Backstube.new()
		"level1": return Level1.new()
		"level2": return Level2.new()
		"level3": return Level3.new()
		"boss": return LevelBoss.new()
		"credits": return CreditsScene.new()
		"test": return TestIsland.new()
		"spielplatz": return Spielplatz.new()
	if id.begins_with("raum_"):
		return Spielplatz.make_room(id)
	push_error("Unbekannte Szene: " + id)
	return TitleScreen.new()


func goto(id: String) -> void:
	if busy:
		return
	busy = true
	if scene:
		await veil(false)
		get_tree().paused = false
		scene.queue_free()
		await scene.tree_exited
	Player.current = null
	Hud.current = null
	Waves.clear()
	Brawl.clear()
	Sfx.quiet()
	Juice.pace(1.0)
	Engine.time_scale = 1.0
	scene = make_scene(id)
	stage.add_child(scene)
	Kit.prewarm(scene)
	Ui.prewarm(scene)
	if scene is Level:
		await (scene as Level).prewarm_views()
	for i in 14: # Shader übersetzen, bevor man etwas sieht
		await get_tree().process_frame
	busy = false
	scene_changed.emit()
	await veil(true)


func veil(open: bool, seconds := 0.45) -> void:
	var t := create_tween()
	t.tween_method(func(v: float) -> void: _veil_mat.set_shader_parameter("open", v), 0.0 if open else 1.0, 1.0 if open else 0.0, seconds)
	await t.finished
