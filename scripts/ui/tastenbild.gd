class_name Tastenbild
extends Control
## Eine gezeichnete Taste, die vormacht, was zu tun ist: Tastenkappe, Maus oder Knopf am Gamepad.
## how: "" ruht, "tap" tippen, "hold" halten (der Balken füllt sich mit), "release" loslassen.

const TIDE := {"A": Color(0.25, 0.75, 0.35), "B": Color(0.95, 0.25, 0.3), "X": Color(0.2, 0.55, 0.95), "Y": Color(1.0, 0.75, 0.1)}
const SIDE := Color(0.86, 0.68, 0.7)

var action := ""
var how := ""
var tall := 50.0
var _t := 0.0
var _held := 0.0
var _word := ""


func _init(of: String, manner := "", height := 50.0) -> void:
	action = of
	how = manner
	tall = height
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	refresh()


## Eingabegerät gewechselt.
func refresh() -> void:
	_word = Controls.glyph(action)
	var wide := tall
	if _word.contains("Maus"):
		wide = tall * 0.78
	elif not TIDE.has(_word) and not _word.contains("Stick"):
		wide = maxf(tall, Ui.font().get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size()).x + tall * 0.62)
	custom_minimum_size = Vector2(wide, tall + (12.0 if how == "hold" else 0.0))
	queue_redraw()


func _font_size() -> int:
	return int(tall * 0.5)


func _process(delta: float) -> void:
	if how == "":
		return
	_t += delta
	_held = _held + delta if Input.is_action_pressed(action) else 0.0
	queue_redraw()


func _draw() -> void:
	var down := 0.0
	var k := 0.0
	match how:
		"tap":
			var c := fmod(_t, 0.85)
			down = smoothstep(0.0, 0.07, c) * smoothstep(0.26, 0.17, c)
		"hold":
			var c := fmod(_t, 1.5)
			k = clampf((_held if _held > 0.0 else c - 0.15) / 0.75, 0.0, 1.0)
			down = 1.0 if _held > 0.0 or c > 0.1 and c < 1.2 else 0.0
			if _held == 0.0 and c > 1.2:
				k = 0.0
		"release":
			down = 1.0 if fmod(_t, 0.7) < 0.3 else 0.0
	var w := size.x
	var lift := tall * 0.14
	var y := lift * down
	var font := Ui.font()
	var fs := _font_size()
	var up := font.get_ascent(fs) - font.get_height(fs) * 0.5
	if _word.contains("Maus"):
		var r := Rect2(0, 0, w, tall)
		draw_style_box(Ui.box(Ui.CREAM, int(w * 0.48), 4), r)
		var left := _word.begins_with("linke")
		if left or _word.begins_with("rechte"):
			var half := Rect2(5 if left else w / 2 + 1, 5 + 2.0 * down, w / 2 - 6, tall * 0.4)
			var b := Ui.box(Ui.PINK.darkened(0.2 * down), 0, 0)
			b.corner_radius_top_left = int(w * 0.36) if left else 3
			b.corner_radius_top_right = 3 if left else int(w * 0.36)
			b.corner_radius_bottom_left = 3
			b.corner_radius_bottom_right = 3
			draw_style_box(b, half)
		draw_line(Vector2(w / 2, 4), Vector2(w / 2, tall * 0.46), Ui.DARK, 2.5, true)
		draw_line(Vector2(4, tall * 0.48), Vector2(w - 4, tall * 0.48), Ui.DARK, 2.5, true)
	elif TIDE.has(_word) or _word.contains("Stick"):
		var c := Vector2(w / 2, tall / 2)
		var tone: Color = TIDE.get(_word, Color(0.45, 0.35, 0.45))
		draw_circle(c + Vector2(0, 3), tall * 0.5, Ui.DARK, true, -1.0, true)
		draw_circle(c + Vector2(0, 2), tall * 0.43, tone.darkened(0.35), true, -1.0, true)
		draw_circle(c + Vector2(0, -3 + 4 * down), tall * 0.42, tone, true, -1.0, true)
		if TIDE.has(_word):
			var wide := font.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs + 4).x
			draw_string(font, c + Vector2(-wide / 2, up + 4 * down - 1), _word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs + 4, Color.WHITE)
		else:
			draw_circle(c + Vector2(4.0 * sin(_t * 5.0), -3), tall * 0.22, Ui.CREAM, true, -1.0, true)
	else:
		draw_style_box(Ui.box(Ui.DARK, int(tall * 0.28), 0), Rect2(0, 0 + y * 0.5, w, tall - y * 0.5))
		draw_style_box(Ui.box(SIDE, int(tall * 0.24), 0), Rect2(3, 3 + y, w - 6, tall - 6 - y))
		draw_style_box(Ui.box(Ui.CREAM.darkened(0.06 * down), int(tall * 0.22), 0), Rect2(3, 3 + y, w - 6, tall - 6 - lift))
		var wide := font.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2((w - wide) / 2, 3 + y + (tall - 6 - lift) / 2 + up), _word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Ui.DARK)
	if how == "hold":
		var bar := Rect2(2, tall + 4, w - 4, 8)
		draw_style_box(Ui.box(Ui.DARK, 4, 0), bar)
		if k > 0.02:
			draw_style_box(Ui.box(Ui.PINK if k < 1.0 else Ui.GOLD, 3, 0), Rect2(bar.position + Vector2(2, 2), Vector2(maxf((bar.size.x - 4) * k, 5.0), 4)))
