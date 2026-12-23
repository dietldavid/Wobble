class_name OptionsMenu
extends Control
## Optionen. Jede Zeile ist ein Knopf: links/rechts ändert den Wert, Bestätigen schaltet weiter.

signal closed

const QUALITY := ["niedrig", "mittel", "hoch"]

var _list: VBoxContainer
var _rows: Array[Button] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_list = Ui.menu(self, "Optionen")
	_row("Schwierigkeit", "difficulty", 1.0)
	_row("Musik", "music", 0.1)
	_row("Effekte", "sfx", 0.1)
	_row("Grafik", "quality", 1.0)
	_row("Vollbild", "fullscreen", 1.0)
	_row("Kamera-Tempo", "sensitivity", 0.1)
	_row("Kamera umkehren", "invert_y", 1.0)
	_row("Ruhige Kamera", "calm_camera", 1.0)
	Ui.button(_list, "Zurück", close)
	visible = false


func open() -> void:
	visible = true
	Ui.link(_list)
	_rows[0].grab_focus()


func close() -> void:
	visible = false
	Game.save()
	closed.emit()


func _row(caption: String, key: String, step: float) -> void:
	var b := Ui.button(_list, "", func() -> void: _change(key, step, true))
	b.custom_minimum_size = Vector2(640, 56)
	b.set_meta("key", key)
	b.set_meta("caption", caption)
	b.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("ui_left", true):
			_change(key, -step, false)
			b.accept_event()
		elif event.is_action_pressed("ui_right", true):
			_change(key, step, false)
			b.accept_event())
	_rows.append(b)
	_show(b)


func _change(key: String, step: float, wrap: bool) -> void:
	var o: Dictionary = Game.data.options
	if o[key] is bool:
		o[key] = not o[key]
	else:
		var top := 2.0 if key in ["quality", "sensitivity", "difficulty"] else 1.0
		var low := 0.2 if key == "sensitivity" else 0.0
		var v := float(o[key]) + step
		if wrap and v > top + 0.01:
			v = low
		o[key] = snappedf(clampf(v, low, top), 0.1)
	Game.apply_options()
	Sfx.play("select", 1.2, -14.0)
	for b in _rows:
		_show(b)


func _show(b: Button) -> void:
	var key: String = b.get_meta("key")
	var v: Variant = Game.data.options[key]
	var text := ""
	if v is bool:
		text = "an" if v else "aus"
	elif key == "quality":
		text = QUALITY[int(v)]
	elif key == "difficulty":
		text = Balance.NAMES[int(v)]
	else:
		text = "%d %%" % roundi(float(v) * 100.0)
	b.text = "%s:   ‹ %s ›" % [b.get_meta("caption"), text]


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		close()
