class_name PauseMenu
extends CanvasLayer
## Einfaches Pausemenü für die Testinsel. Optionen folgen in Schritt 5.

var _player: Player
var _root: Control
var _first: Button


func _init(player: Player) -> void:
	_player = player


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = ColorRect.new()
	(_root as ColorRect).color = Color(0.25, 0.02, 0.12, 0.6)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	var title := Hud.label(box, 72, Color(1, 0.88, 0.3))
	title.text = "Pause"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_first = _button(box, "Weiter", func() -> void: toggle(false))
	_button(box, "Zum Checkpoint", func() -> void:
		toggle(false)
		_player.to_checkpoint())
	_button(box, "Beenden", func() -> void: Sfx.quit_game())
	_root.visible = false


func _button(box: Container, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(380, 64)
	b.add_theme_font_size_override("font_size", 32)
	b.pressed.connect(action)
	box.add_child(b)
	return b


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle(not _root.visible)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _root and Controls.allow_capture:
		toggle(true)


func toggle(on: bool) -> void:
	_root.visible = on
	get_tree().paused = on
	Controls.capture_mouse(not on)
	if on:
		_first.grab_focus()
