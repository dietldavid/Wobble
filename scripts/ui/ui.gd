class_name Ui
## Gemeinsames Aussehen aller Menüs und Beschriftungen.

const DARK := Color(0.3, 0.03, 0.14)
const PINK := Color(1.0, 0.3, 0.5)
const GOLD := Color(1.0, 0.82, 0.2)
const CREAM := Color(1.0, 0.95, 0.9)

static var _fonts := {}


## Hausschrift, selbst gezeichnet (schrift.gd). Seltene Zeichen kommen aus der Notschrift.
static func font() -> Font:
	return _load_font("res://fonts/zuckerguss.ttf")


## Dieselbe Schrift, dick, für Titel.
static func bold() -> Font:
	return _load_font("res://fonts/zuckerguss_dick.ttf")


static func _load_font(path: String) -> Font:
	if not _fonts.has(path):
		var f := FontVariation.new()
		f.base_font = load(path)
		f.fallbacks = [ThemeDB.fallback_font]
		_fonts[path] = f
	return _fonts[path]


static func label(parent: Node, size: int, color: Color, text := "") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", DARK)
	l.add_theme_constant_override("outline_size", maxi(int(size / 4.0), 8))
	parent.add_child(l)
	return l


static func box(color: Color, corner := 22, border := 4, border_color := DARK) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(corner)
	s.corner_detail = 12
	s.set_border_width_all(border)
	s.border_color = border_color
	s.content_margin_left = 26
	s.content_margin_right = 26
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


static func style(b: Control, size := 30) -> void:
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", DARK)
	b.add_theme_color_override("font_hover_color", DARK)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(DARK, 0.4))
	b.add_theme_stylebox_override("normal", box(CREAM))
	b.add_theme_stylebox_override("hover", box(Color(1.0, 0.85, 0.88)))
	b.add_theme_stylebox_override("pressed", box(Color(0.8, 0.14, 0.34)))
	b.add_theme_stylebox_override("disabled", box(Color(0.8, 0.7, 0.72, 0.6)))
	b.add_theme_stylebox_override("focus", box(PINK, 22, 5, Color.WHITE))


static func button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(420, 62)
	style(b)
	# Der Fokusrahmen wird über den Text gezeichnet, deshalb wechselt der ganze Knopf die Farbe.
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.focus_entered.connect(func() -> void:
		b.pivot_offset = b.size / 2.0
		b.scale = Vector2(1.07, 0.93)
		b.create_tween().tween_property(b, "scale", Vector2(1.03, 1.03), 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		b.add_theme_stylebox_override("normal", box(PINK, 22, 5, Color.WHITE))
		b.add_theme_stylebox_override("hover", box(PINK, 22, 5, Color.WHITE))
		Sfx.play("select", 1.0, -18.0))
	b.focus_exited.connect(func() -> void:
		b.scale = Vector2.ONE
		b.add_theme_stylebox_override("normal", box(CREAM))
		b.add_theme_stylebox_override("hover", box(Color(1.0, 0.85, 0.88))))
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(func() -> void:
		Sfx.play("ok", 1.0, -12.0)
		action.call())
	parent.add_child(b)
	return b


## Senkrechte Liste in der Bildmitte mit Überschrift.
static func menu(parent: Node, title: String) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	center.add_child(list)
	if title:
		var head := label(list, 84, GOLD, title)
		head.add_theme_font_override("font", bold())
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Zuckertitel.glaze(head, 84)
	return list


## Verbindet die Knöpfe zum Ring: oben drüber landet man unten.
static func link(list: Container) -> void:
	var items: Array[Control] = []
	for c in list.get_children():
		if c is Control and (c as Control).focus_mode == Control.FOCUS_ALL:
			items.append(c)
	for i in items.size():
		var up := items[(i - 1 + items.size()) % items.size()].get_path()
		var down := items[(i + 1) % items.size()].get_path()
		items[i].focus_neighbor_top = up
		items[i].focus_neighbor_bottom = down
		items[i].focus_previous = up
		items[i].focus_next = down


## Zeichnet alle Buchstaben der eingeblendeten Schriftgrößen einmal hinter der geschlossenen
## Blende, sonst ruckelt die erste Meldung im Spiel.
static func prewarm(scene: Node) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	scene.add_child(layer)
	var y := 0.0
	for size: int in [60, 42, 30, 28]:
		var l := label(layer, size, Color.WHITE, "ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÜ\nabcdefghijklmnopqrstuvwxyzäöüß\n0123456789 .,:!?/„“–[]()'%")
		l.position.y = y
		y += size
	scene.get_tree().create_timer(0.12).timeout.connect(layer.queue_free)
