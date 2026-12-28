class_name PauseMenu
extends CanvasLayer
## Pausemenü. In der Backstube fehlen die Punkte, die nur im Level sinnvoll sind.

var _player: Player
var _in_level := true
var _home := "hub"
var _root: ColorRect
var _list: VBoxContainer
var _first: Button
var _options: OptionsMenu


func _init(player: Player, in_level := true, home := "hub") -> void:
	_player = player
	_home = home
	_in_level = in_level


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = ColorRect.new()
	_root.color = Color(0.1, 0.05, 0.15, 0.62)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_list = Ui.menu(_root, "Pause")
	_first = Ui.button(_list, "Weiter", func() -> void: toggle(false))
	if _in_level:
		Ui.button(_list, "Zum Checkpoint", func() -> void:
			toggle(false)
			_player.to_checkpoint())
	Ui.button(_list, "Optionen", func() -> void:
		_list.visible = false
		_options.open())
	if _in_level and _home != "title":
		Ui.button(_list, "Zur Backstube" if _home == "hub" else "Zum Spielplatz", func() -> void: _leave(_home))
	Ui.button(_list, "Zum Titelbild", func() -> void: _leave("title"))
	Ui.button(_list, "Spiel beenden", func() -> void:
		Game.save()
		Sfx.quit_game())
	_options = OptionsMenu.new()
	_root.add_child(_options)
	_options.closed.connect(func() -> void:
		_list.visible = true
		_first.grab_focus())
	_root.visible = false
	Controls.capture_mouse(true)


func _leave(id: String) -> void:
	for c in _list.get_children():
		if c is Button:
			(c as Button).disabled = true
	Game.goto(id)


func _input(event: InputEvent) -> void:
	if _options.visible or Game.busy:
		return
	if event.is_action_pressed("pause") or (_root.visible and event.is_action_pressed("ui_cancel")):
		toggle(not _root.visible)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _root and Controls.allow_capture and not Game.busy:
		toggle(true)


func toggle(on: bool) -> void:
	_root.visible = on
	get_tree().paused = on
	Controls.capture_mouse(not on)
	Music.muffle(on)
	if on:
		_list.visible = true
		_options.visible = false
		Ui.link(_list)
		_first.grab_focus()
