extends Node
## Autoload "Controls": legt alle Eingaben an und merkt sich das zuletzt benutzte Gerät.

signal device_changed(gamepad: bool)

const KEYS := {
	"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN],
	"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE], "stomp": [KEY_SHIFT], "whirl": [KEY_E], "pause": [KEY_ESCAPE],
	"rush": [KEY_Q], "dash": [KEY_CTRL], "aim": [], "shoot": [],
	"look_left": [], "look_right": [], "look_up": [], "look_down": [],
}
const AXES := {
	"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
	"forward": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0],
	"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
	"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
	"aim": [JOY_AXIS_TRIGGER_LEFT, 1.0], "shoot": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
}
const BUTTONS := {"jump": JOY_BUTTON_A, "stomp": JOY_BUTTON_X, "whirl": JOY_BUTTON_B, "pause": JOY_BUTTON_START, "rush": JOY_BUTTON_Y, "dash": JOY_BUTTON_RIGHT_SHOULDER}
const GLYPHS := {
	"move": ["WASD", "linker Stick"], "jump": ["Leertaste", "A"], "stomp": ["Shift", "X"],
	"whirl": ["linke Maustaste", "B"], "look": ["Maus", "rechter Stick"], "pause": ["Esc", "Start"],
	"rush": ["Q", "Y"], "dash": ["rechte Maustaste", "RB"], "aim": ["rechte Maustaste", "LT"], "shoot": ["linke Maustaste", "RT"],
}

var gamepad := false
## Testläufe setzen das, damit der Mauszeiger frei bleibt.
var allow_capture := true


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fenster="):
			away(arg.trim_prefix("--fenster="))
	for action: String in KEYS:
		InputMap.add_action(action, 0.2)
		for key: Key in KEYS[action]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(action, e)
		if AXES.has(action):
			var m := InputEventJoypadMotion.new()
			m.axis = AXES[action][0]
			m.axis_value = AXES[action][1]
			InputMap.action_add_event(action, m)
		if BUTTONS.has(action):
			var b := InputEventJoypadButton.new()
			b.button_index = BUTTONS[action]
			InputMap.action_add_event(action, b)
	for pair: Array in [["whirl", MOUSE_BUTTON_LEFT], ["shoot", MOUSE_BUTTON_LEFT], ["aim", MOUSE_BUTTON_RIGHT], ["dash", MOUSE_BUTTON_RIGHT]]:
		var click := InputEventMouseButton.new()
		click.button_index = pair[1]
		InputMap.action_add_event(pair[0], click)
	# Menüs: Godot belegt von sich aus nur das Steuerkreuz
	for pair: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var b := InputEventJoypadButton.new()
		b.button_index = pair[1]
		if not InputMap.action_has_event(pair[0], b):
			InputMap.action_add_event(pair[0], b)


## Testfenster weit neben alle Bildschirme schieben und erst dort auf seine Größe bringen, "1600x900".
static func away(size: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var far := Vector2i(20000, 20000)
	DisplayServer.window_set_position(far)
	DisplayServer.window_set_size(Vector2i(size.get_slice("x", 0).to_int(), size.get_slice("x", 1).to_int()))
	DisplayServer.window_set_position(far)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	var pad := gamepad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false
	if pad != gamepad:
		gamepad = pad
		device_changed.emit(pad)


func glyph(action: String) -> String:
	return GLYPHS[action][1 if gamepad else 0]


func capture_mouse(on: bool) -> void:
	if on and allow_capture:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
