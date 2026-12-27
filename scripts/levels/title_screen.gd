class_name TitleScreen
extends Level
## Titelbild: Klecks vor der Torte, die Kamera schwenkt langsam. Alle paar Sekunden läuft eine Welle durch.

var _letters: Array[Label] = []
var _root: Control
var _menu: VBoxContainer
var _ask: VBoxContainer
var _options: OptionsMenu
var _time := 0.0
var _wave := 2.0


func _ready() -> void:
	look = WorldLook.new("backstube")
	add_child(look)
	look.add_backdrop(Vector3.ZERO, 45, 90, 24, 11)
	var j := island(Vector3.ZERO, 13.0, {"tone": 0, "bumps": 0.05, "clear": 6.0})
	decorate(j, ["lolly", "cane", "strawberry", "bear"], 10, 77)
	var cake := Cake.new()
	cake.position = Vector3(-4.6, 0.05, -3.2)
	add_child(cake)
	cake.show_parts(Game.parts() if Game.has_progress() else 4)
	for i in 4:
		var chef := LittleChef.new(j, Pickups.Konditor.TONES[i], 40 + i, 6.0)
		chef.position = Vector3(cos(i * 1.1 - 0.6) * 7.0, 0, sin(i * 1.1 - 0.6) * 7.0)
		add_child(chef)
	player = Player.new()
	player.position = Vector3(-1.2, 0.3, 4.6)
	player.frozen = true
	add_child(player)
	player.visual.face(0.35)
	var cam := Camera3D.new()
	cam.fov = 48
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.name = "TitleCamera"
	add_child(cam)
	cam.make_current()
	look.apply_quality()
	Music.play("hub")
	_build_menu()


func _physics_process(_delta: float) -> void:
	Music.mood(false, false, true)


func _build_menu() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_root)
	var tones: Array[Color] = [Color(1, 0.35, 0.5), Color(1, 0.62, 0.15), Color(1, 0.88, 0.25), Color(0.5, 0.9, 0.35), Color(0.35, 0.75, 1), Color(0.75, 0.5, 1)]
	for i in 6:
		var l := Ui.label(_root, 150, tones[i], "WOBBLE"[i])
		l.add_theme_font_override("font", Ui.bold())
		l.add_theme_constant_override("outline_size", 40)
		_letters.append(l)
	var side := MarginContainer.new()
	side.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	side.add_theme_constant_override("margin_right", 110)
	side.add_theme_constant_override("margin_top", 250)
	_root.add_child(side)
	_menu = VBoxContainer.new()
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.add_theme_constant_override("separation", 14)
	side.add_child(_menu)
	if Game.has_progress():
		Ui.button(_menu, "Weiterspielen", _go_on)
		Ui.button(_menu, "Neues Spiel", func() -> void:
			_menu.visible = false
			_ask.visible = true
			Ui.link(_ask)
			(_ask.get_child(1) as Button).grab_focus())
	else:
		Ui.button(_menu, "Spielen", _new_game)
	Ui.button(_menu, "Optionen", func() -> void:
		_menu.visible = false
		_options.open())
	Ui.button(_menu, "Beenden", func() -> void: Sfx.quit_game())
	_ask = VBoxContainer.new()
	_ask.alignment = BoxContainer.ALIGNMENT_CENTER
	_ask.add_theme_constant_override("separation", 14)
	side.add_child(_ask)
	Ui.label(_ask, 30, Color.WHITE, "Alten Spielstand\nüberschreiben?").horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.button(_ask, "Nein, zurück", _back)
	Ui.button(_ask, "Ja, neu anfangen", _new_game)
	_ask.visible = false
	_options = OptionsMenu.new()
	_root.add_child(_options)
	_options.closed.connect(_back)
	Controls.capture_mouse(false)
	_back()


func _back() -> void:
	_ask.visible = false
	_menu.visible = true
	Ui.link(_menu)
	(_menu.get_child(0) as Button).grab_focus()


func _go_on() -> void:
	var resume: Dictionary = Game.data.resume
	if resume.has("level") and Game.is_open(resume.level):
		Game.goto(resume.level)
	else:
		Game.goto("hub")


func _new_game() -> void:
	Game.new_game()
	Game.goto("intro")


func _process(delta: float) -> void:
	_time += delta
	_wave -= delta
	if _wave <= 0.0:
		_wave = 5.0
		Waves.add(Vector3(-1.2, 0, 4.6), 0.55, true)
	var cam := get_node("TitleCamera") as Camera3D
	var a := 0.28 + sin(_time * 0.22) * 0.2
	cam.position = Vector3(sin(a) * 14.0 + 1.6, 3.6 + sin(_time * 0.3) * 0.3, cos(a) * 14.0)
	cam.look_at(Vector3(1.6, 2.4, 0))
	var total_width := 0.0
	for l in _letters:
		total_width += l.size.x - 8.0
	var x := (_root.size.x - total_width) * 0.5
	for i in _letters.size():
		var l := _letters[i]
		l.pivot_offset = l.size / 2
		var beat := sin(_time * 3.0 - i * 0.7)
		l.position = Vector2(x, 34 + beat * 12.0)
		x += l.size.x - 8.0
		l.rotation = sin(_time * 2.0 - i * 0.7) * 0.06
		l.scale = Vector2(1.0 - beat * 0.05, 1.0 + beat * 0.07)
	_menu.visible = _menu.visible and not _options.visible
