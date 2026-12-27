class_name Zuckertitel
extends Control
## Großer Schriftzug: ruhig, weiß, ohne Rand. Zieht sich beim Erscheinen zusammen, darunter eine feine Zeile zwischen
## zwei Strichen. Ohne Unterzeile (Level geschafft) fliegen Streusel dazu.

const STREUSEL: Array[Color] = [Color(1, 0.35, 0.55), Color(0.4, 0.85, 1.0), Color(1, 0.85, 0.3), Color(0.55, 0.9, 0.45), Color(0.8, 0.55, 1.0)]

var _text := ""
var _under := ""
var _tall := 96
var _big: Label
var _small: Label
var _open := 0.0 ## Länge der Striche, 0 … 1


func _init(big: String, small := "", tall := 96) -> void:
	_text = big
	_under = small
	_tall = tall
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	modulate.a = 0.0
	_big = _line(_text, _tall, Ui.bold(), Color.WHITE)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "modulate:a", 1.0, 0.45)
	t.tween_method(func(k: float) -> void: _space(_big, lerpf(0.22, 0.02, k) * _tall, -_tall * 0.7), 0.0, 1.0, 1.1)
	if _under:
		_small = _line(_under.to_upper(), int(_tall * 0.25), Ui.font(), Color(1, 1, 1, 0.92))
		_space(_small, _tall * 0.05, _tall * 0.62)
		_small.modulate.a = 0.0
		t.tween_property(_small, "modulate:a", 1.0, 0.5).set_delay(0.45)
		t.tween_method(func(k: float) -> void:
			_open = k
			queue_redraw(), 0.0, 1.0, 0.8).set_delay(0.35)
	else:
		_sprinkle(Ui.bold().get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _tall).x)


func _line(text: String, tall: int, of: Font, tone: Color) -> Label:
	var l := Ui.label(self, tall, tone, text)
	var f := (of as FontVariation).duplicate() as FontVariation
	l.add_theme_font_override("font", f)
	return l


## Buchstabenabstand setzen und mittig ausrichten.
func _space(l: Label, gap: float, y: float) -> void:
	(l.get_theme_font("font") as FontVariation).spacing_glyph = roundi(gap)
	l.reset_size()
	l.position = Vector2(-l.size.x / 2.0 + gap / 2.0, y)


func _draw() -> void:
	if _under: # weicher dunkler Schein, damit die Schrift auf jedem Hintergrund steht
		var room := Vector2(_tall * 11.0, _tall * 4.2)
		draw_texture_rect(_shade(), Rect2(-room / 2.0 + Vector2(0, _tall * 0.15), room), false)
	if _small == null or _open <= 0.0:
		return
	var y := _small.position.y + _small.size.y * 0.52
	for side: float in [-1.0, 1.0]:
		var from := side * (_small.size.x / 2.0 + 18.0)
		draw_line(Vector2(from, y), Vector2(from + side * 90.0 * _open, y), Color(1, 1, 1, 0.75), 2.5, true)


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


static var _soft: GradientTexture2D

static func _shade() -> Texture2D:
	if _soft == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(0.08, 0.03, 0.14, 0.5), Color(0.08, 0.03, 0.14, 0.32), Color(0.08, 0.03, 0.14, 0.0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 256
		_soft.height = 128
	return _soft


static var _bit: ImageTexture

## Kleines rundes Zuckerstäbchen.
static func _streusel() -> Texture2D:
	if _bit == null:
		var img := Image.create(28, 10, false, Image.FORMAT_RGBA8)
		for y in 10:
			for x in 28:
				var d := Vector2(maxf(absf(x - 13.5) - 9.0, 0.0), y - 4.5).length()
				img.set_pixel(x, y, Color(1, 1, 1, clampf(5.0 - d, 0.0, 1.0)))
		_bit = ImageTexture.create_from_image(img)
	return _bit


func leave() -> void:
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_callback(queue_free)
