class_name Zuckertitel
extends Control
## Großer Schriftzug, dessen Buchstaben einzeln hereinspringen, mit Schleife darunter und Streuseln.

const GLASUR := preload("res://shaders/ui/guss_text.gdshader")
const STREUSEL: Array[Color] = [Color(1, 0.35, 0.55), Color(0.4, 0.85, 1.0), Color(1, 0.85, 0.3), Color(0.55, 0.9, 0.45), Color(0.8, 0.55, 1.0)]

var _letters: Array[Label] = []
var _band: Control
var _text := ""
var _under := ""
var _tall := 96


func _init(big: String, small := "", tall := 96) -> void:
	_text = big
	_under = small
	_tall = tall
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func glaze(l: Label, tall: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = GLASUR
	m.set_shader_parameter("hoehe", tall * 1.35)
	l.material = m


func _ready() -> void:
	var font := Ui.bold()
	var wide := font.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _tall).x
	for i in _text.length():
		if _text[i] == " ":
			continue
		var l := Ui.label(self, _tall, Ui.GOLD, _text[i])
		l.add_theme_font_override("font", font)
		l.add_theme_constant_override("outline_size", int(_tall * 0.3))
		glaze(l, _tall)
		var middle := (i + 0.5) / _text.length() - 0.5
		l.position = Vector2(font.get_string_size(_text.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, _tall).x - wide / 2, -_tall * 0.7 + 26.0 * middle * middle * 4.0)
		l.rotation = middle * 0.14 + (0.03 if i % 2 else -0.03)
		l.reset_size()
		l.pivot_offset = l.size * Vector2(0.5, 0.8)
		_letters.append(l)
		var home := l.position
		var turn := l.rotation
		l.scale = Vector2.ZERO
		l.position.y = home.y - 130.0
		l.rotation = turn + (0.7 if i % 2 else -0.7)
		var t := create_tween().set_parallel()
		var wait := 0.045 * i
		t.tween_property(l, "scale", Vector2.ONE, 0.5).set_delay(wait).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(l, "position:y", home.y, 0.55).set_delay(wait).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		t.tween_property(l, "rotation", turn, 0.6).set_delay(wait).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if _under:
		_band = Schleife.new(_under)
		_band.position = Vector2(0, _tall * 0.86 + 20.0)
		add_child(_band)
		_band.scale = Vector2(0.0, 1.0)
		create_tween().tween_property(_band, "scale", Vector2.ONE, 0.45).set_delay(0.05 * _text.length() + 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sprinkle(wide)


func _sprinkle(wide: float) -> void:
	for i in 3:
		var s := CPUParticles2D.new()
		s.amount = 16
		s.one_shot = true
		s.explosiveness = 0.75
		s.lifetime = 1.7
		s.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		s.emission_rect_extents = Vector2(wide / 2, 20)
		s.direction = Vector2.UP
		s.spread = 60.0
		s.initial_velocity_min = 160.0
		s.initial_velocity_max = 460.0
		s.gravity = Vector2(0, 700)
		s.angle_max = 360.0
		s.angular_velocity_min = -400.0
		s.angular_velocity_max = 400.0
		s.texture = _streusel()
		s.color = STREUSEL[i * 2 % STREUSEL.size()]
		s.scale_amount_min = 0.7
		s.scale_amount_max = 1.2
		s.show_behind_parent = true
		add_child(s)
		move_child(s, 0)
		s.emitting = true


static var _bit: ImageTexture

## Kleines rundes Zuckerstäbchen.
static func _streusel() -> Texture2D:
	if _bit == null:
		var img := Image.create(28, 10, false, Image.FORMAT_RGBA8)
		for y in 10:
			for x in 28:
				var d := Vector2(maxf(absf(x - 13.5) - 9.0, 0.0), y - 4.5).length()
				img.set_pixel(x, y, Color(1, 1, 1, clampf(5.0 - d, 0.0, 1.0)).darkened(0.25 if y > 6 else 0.0))
		_bit = ImageTexture.create_from_image(img)
	return _bit


## Buchstaben fallen nacheinander weg.
func leave() -> void:
	var t := create_tween().set_parallel()
	for i in _letters.size():
		t.tween_property(_letters[i], "scale", Vector2.ZERO, 0.22).set_delay(0.018 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	if _band:
		t.tween_property(_band, "scale", Vector2(0.0, 1.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(queue_free)


## Banderole mit gefalteten Enden.
class Schleife extends Control:
	var _words := ""
	var _wide := 0.0

	func _init(text: String) -> void:
		_words = text
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_wide = Ui.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x

	func _draw() -> void:
		var w := _wide / 2 + 38.0
		for side: float in [-1.0, 1.0]:
			var tail := PackedVector2Array([Vector2(side * (w - 26), 2), Vector2(side * (w + 44), 2), Vector2(side * (w + 24), 27), Vector2(side * (w + 44), 52), Vector2(side * (w - 26), 52)])
			_shape(tail, Color(0.72, 0.1, 0.32))
			draw_colored_polygon(PackedVector2Array([Vector2(side * (w - 2), 42), Vector2(side * (w - 26), 42), Vector2(side * (w - 26), 54)]), Color(0.35, 0.02, 0.15))
		_shape(PackedVector2Array([Vector2(-w, -8), Vector2(w, -8), Vector2(w, 42), Vector2(-w, 42)]), Color(0.95, 0.24, 0.48))
		draw_line(Vector2(-w + 5, -2), Vector2(w - 5, -2), Color(1, 0.75, 0.83, 0.9), 2.5, true)
		draw_line(Vector2(-w + 5, 36), Vector2(w - 5, 36), Color(1, 0.75, 0.83, 0.9), 2.5, true)
		var font := Ui.font()
		var at := Vector2(-_wide / 2, 17 + font.get_ascent(32) - font.get_height(32) * 0.5)
		draw_string_outline(font, at, _words, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 8, Color(0.5, 0.03, 0.2))
		draw_string(font, at, _words, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)

	func _shape(points: PackedVector2Array, tone: Color) -> void:
		draw_colored_polygon(points, tone)
		var ring := points.duplicate()
		ring.append(points[0])
		draw_polyline(ring, Ui.DARK, 4.0, true)
