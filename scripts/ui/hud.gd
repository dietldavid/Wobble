class_name Hud
extends CanvasLayer
## Taler, Herzen und kurze Hinweise. Tastennamen folgen dem benutzten Eingabegerät.

const FONT_OUTLINE := Color(0.3, 0.03, 0.14)

var total := 0
var _player: Player
var _coins: Label
var _hearts: Array[Panel] = []
var _message: Label
var _help: Label
var _message_tween: Tween


func _init(player: Player) -> void:
	_player = player


func _ready() -> void:
	_coins = label(self, 44, Color(1, 0.82, 0.2))
	_coins.position = Vector2(40, 78)
	for i in Tuning.HEARTS:
		var p := Panel.new()
		p.size = Vector2(38, 38)
		p.position = Vector2(40 + i * 48, 34)
		p.pivot_offset = p.size / 2
		add_child(p)
		_hearts.append(p)
	_message = label(self, 64, Color(1, 0.88, 0.3))
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 120
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.modulate.a = 0.0
	_help = label(self, 22, Color.WHITE)
	_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 32)
	_help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_player.coins_changed.connect(func(_v: int) -> void: update())
	_player.hearts_changed.connect(func(_v: int) -> void: update())
	Controls.device_changed.connect(func(_pad: bool) -> void: _update_help())
	_update_help()
	update()


static func label(parent: Node, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", FONT_OUTLINE)
	l.add_theme_constant_override("outline_size", maxi(int(size / 4.0), 7))
	parent.add_child(l)
	return l


func update() -> void:
	_coins.text = "%d / %d" % [_player.coins, total]
	for i in _hearts.size():
		var full := i < _player.hearts
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1, 0.2, 0.42) if full else Color(0.3, 0.05, 0.15, 0.5)
		style.border_color = FONT_OUTLINE
		style.set_border_width_all(4)
		style.set_corner_radius_all(19)
		_hearts[i].add_theme_stylebox_override("panel", style)
		_hearts[i].scale = Vector2.ONE * (1.0 if full else 0.8)


func announce(text: String, seconds: float) -> void:
	if _message_tween:
		_message_tween.kill()
	_message.text = text
	_message.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(seconds)
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.4)


func _update_help() -> void:
	var g := Controls.glyph
	_help.text = "Laufen: %s    Springen, halten zum Schweben: %s    Stampfen: %s    Wirbeln: %s    Pause: %s\nStampfe, lauf deiner Welle nach und spring ab, sobald ihr Kamm golden leuchtet!" % [
		g.call("move"), g.call("jump"), g.call("stomp"), g.call("whirl"), g.call("pause")]
