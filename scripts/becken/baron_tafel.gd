class_name BaronTafel
extends Control
## Bildtafel im Kampf gegen Baron Blubber: drei Schritte je Phase, der gerade gefragte leuchtet. Sie bleibt
## bis zum ersten Treffer der Phase stehen und kommt wieder, wenn zwei Angriffe lang nichts gelingt.

const CELL := 146.0
const GAP := 30.0
const BARON := Color("#ff9d2b")

const PAGES := {
	1: [
		{"level": 0.42, "klecks": Vector2(0.27, 0.5), "arrows": [[Vector2(0.44, 0.56), Vector2(0.12, 0.8)]], "baron": Vector2(0.72, 0.18), "word": "Ausweichen"},
		{"solid": true, "level": 0.36, "klecks": Vector2(0.24, 0.44), "baron": Vector2(0.68, 0.76), "word": "Er ist oben: fest machen!"},
		{"solid": true, "level": 0.42, "klecks": Vector2(0.62, 0.86), "baron": Vector2(0.62, 0.3), "dizzy": true, "arrows": [[Vector2(0.3, 0.92), Vector2(0.3, 0.62)]], "word": "Auf den Hut stampfen"}],
	2: [
		{"solid": true, "level": 0.36, "klecks": Vector2(0.24, 0.46), "baron": Vector2(0.72, 0.5), "suck": true, "word": "Fest stehen bleiben"},
		{"solid": true, "level": 0.5, "klecks": Vector2(0.24, 0.6), "baron": Vector2(0.72, 0.16), "mark": Vector2(0.72, 0.5), "arrows": [[Vector2(0.42, 0.84), Vector2(0.12, 0.84)]], "word": "Weg vom roten Kreis"},
		{"level": 0.36, "klecks": Vector2(0.24, 0.46), "rings": true, "baron": Vector2(0.78, 0.52), "thorn": Vector2(0.52, 0.74), "word": "Stampfen: Stacheln zurück"}],
	3: [
		{"solid": true, "level": 0.3, "klecks": Vector2(0.2, 0.4), "baron": Vector2(0.68, 0.58), "big": 1.7, "arrows": [[Vector2(0.42, 0.88), Vector2(0.12, 0.88)]], "word": "Ausweichen"},
		{"solid": true, "level": 0.36, "klecks": Vector2(0.24, 0.46), "rings": true, "pearls": 1, "word": "Neben einer Perle stampfen"},
		{"solid": true, "level": 0.3, "baron": Vector2(0.5, 0.56), "big": 1.5, "dizzy": true, "pearls": 2, "word": "Alle Perlen treffen ihn"}]}

var fight: BaronKampf
var _on := 0.0
var _phase := 0
var _bright: Array[float] = [0.0, 0.0, 0.0]
var _cells: Array[Bild] = []
var _words: Array[Label] = []


func _init(of: BaronKampf) -> void:
	fight = of
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	custom_minimum_size = Vector2(3 * CELL + 2 * GAP + 36, CELL + 84)
	size = custom_minimum_size
	position = Vector2(get_parent_area_size().x - size.x - 18.0, 122.0)
	pivot_offset = Vector2(size.x, 0)
	for i in 3:
		var pic := Bild.new()
		pic.position = Vector2(18 + i * (CELL + GAP), 16)
		pic.scale = Vector2.ONE * CELL / 300.0
		pic.size = Vector2(300, 300)
		add_child(pic)
		_cells.append(pic)
		var l := Ui.label(self, 19, Rezept.INK)
		l.add_theme_font_override("font", Ui.bold())
		l.add_theme_constant_override("outline_size", 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = Vector2(18 + i * (CELL + GAP) - 12, CELL + 20)
		l.size = Vector2(CELL + 24, 60)
		_words.append(l)
	modulate.a = 0.0


## Welcher Schritt gerade dran ist, -1 = keiner.
func step() -> int:
	match fight.state:
		BaronKampf.LURK, BaronKampf.WARN, BaronKampf.RISE, BaronKampf.BIG_AIM, BaronKampf.BIG_ROLL, BaronKampf.INHALE: return 0
		BaronKampf.HOVER, BaronKampf.DROP, BaronKampf.DRILL, BaronKampf.BURST, BaronKampf.BIG_REST: return 1
		BaronKampf.STUCK, BaronKampf.AIM, BaronKampf.SPIT: return 2
	return -1


func _process(delta: float) -> void:
	if not is_instance_valid(fight):
		queue_free()
		return
	if fight.phase != _phase:
		_phase = fight.phase
		for i in 3:
			_cells[i].frame = PAGES[_phase][i]
			_cells[i].queue_redraw()
			_words[i].text = PAGES[_phase][i].word
	var want := fight.lost() and not fight.level.in_scene
	_on = move_toward(_on, 1.0 if want else 0.0, delta * 3.5)
	visible = _on > 0.0
	modulate.a = _on
	scale = Vector2.ONE * lerpf(0.85, 1.0, _on)
	var now := step()
	for i in 3:
		_bright[i] = move_toward(_bright[i], 1.0 if i == now else 0.0, delta * 6.0)
		_cells[i].modulate = Color.WHITE.lerp(Color(0.8, 0.74, 0.76), 1.0 - _bright[i])
	queue_redraw()


func _draw() -> void:
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Rezept.PAPER
	sheet.border_color = Color(1.0, 0.5, 0.65)
	sheet.set_border_width_all(6)
	sheet.set_corner_radius_all(26)
	draw_style_box(sheet, Rect2(Vector2.ZERO, size))
	for i in 3:
		var box := Rect2(18 + i * (CELL + GAP), 16, CELL, CELL)
		if _bright[i] > 0.0:
			var beat := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
			draw_rect(box.grow(9.0), Color(1.0, 0.36, 0.2, _bright[i] * beat))
		if i < 2:
			var c := Vector2(box.end.x + GAP / 2.0, box.get_center().y)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -11), c + Vector2(10, 0), c + Vector2(-7, 11)]), Rezept.INK)


## Ein Bild wie auf den Rezeptkarten, dazu Baron, Stacheln, Perlen.
class Bild extends Rezept.Blatt:
	var frame := {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var box := Rect2(0, 0, 300, 300)
		if frame.is_empty():
			return
		_frame(box, frame)
		if frame.has("mark"):
			var m := _at(box, frame.mark)
			draw_set_transform(m, 0.0, Vector2(1.0, 0.32))
			draw_circle(Vector2.ZERO, 66, Color("#ff3b2a"))
			draw_circle(Vector2.ZERO, 44, Color("#ff9a7a"))
			draw_set_transform(Vector2.ZERO)
		for i in 5 if frame.get("pearls", 0) == 2 else 2 * int(frame.has("pearls")):
			var c := _at(box, Vector2(0.56 + 0.3 * i, 0.44) if frame.pearls == 1 else Vector2(0.1 + 0.2 * i, 0.2 + 0.05 * absf(i - 2.0)))
			if frame.pearls == 2:
				_bolt(c, _at(box, frame.baron))
			draw_circle(c, 27, INK)
			draw_circle(c, 21, Color("#8ff3ff"))
			draw_circle(c + Vector2(-7, -7), 6, Color.WHITE)
		if frame.has("baron"):
			_baron(_at(box, frame.baron), frame.get("big", 1.0), frame.get("dizzy", false), frame.get("suck", false))
		if frame.get("suck", false):
			for k: float in [-26.0, 0.0, 26.0]:
				draw_line(_at(box, Vector2(0.38, 0.52)) + Vector2(0, k * 1.5), _at(box, Vector2(0.54, 0.52)) + Vector2(0, k * 0.5), Color.WHITE, 8.0, true)
		if frame.has("thorn"):
			var c := _at(box, frame.thorn)
			_arrow(c + Vector2(-34, 6), c + Vector2(44, 22))
		draw_rect(box, INK, false, 9.0)

	func _bolt(a: Vector2, z: Vector2) -> void:
		var n := (z - a).orthogonal().normalized() * 12.0
		draw_polyline(PackedVector2Array([a, a.lerp(z, 0.35) + n, a.lerp(z, 0.6) - n, z]), Color.WHITE, 9.0, true)
		draw_polyline(PackedVector2Array([a, a.lerp(z, 0.35) + n, a.lerp(z, 0.6) - n, z]), Color("#28c8ff"), 5.0, true)

	func _baron(c: Vector2, big: float, dizzy: bool, suck: bool) -> void:
		var r := 44.0 * big
		for i in 12: # Stacheln
			var a := TAU * i / 12.0
			draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a) * (r + 20), c + Vector2.from_angle(a + 0.2) * r, c + Vector2.from_angle(a - 0.2) * r]), INK)
		draw_circle(c, r + 5, INK)
		draw_circle(c, r, BARON)
		draw_circle(c + Vector2(0, r * 0.38), r * 0.55, Color("#fff4e4"))
		var hat := c + Vector2(0, -r * 0.9)
		draw_rect(Rect2(hat + Vector2(-r * 0.72, -7), Vector2(r * 1.44, 14)), Color("#6b2d1a"))
		draw_rect(Rect2(hat + Vector2(-r * 0.44, -r * 0.8), Vector2(r * 0.88, r * 0.8)), Color("#6b2d1a"))
		draw_rect(Rect2(hat + Vector2(-r * 0.44, -r * 0.28), Vector2(r * 0.88, r * 0.18)), Color("#ffc23a"))
		for s: float in [-1.0, 1.0]:
			var e := c + Vector2(s * r * 0.36, -r * 0.22)
			draw_circle(e, r * 0.24, Color.WHITE)
			if dizzy:
				draw_line(e + Vector2(-8, -8), e + Vector2(8, 8), INK, 5.0, true)
				draw_line(e + Vector2(8, -8), e + Vector2(-8, 8), INK, 5.0, true)
			else:
				draw_circle(e + Vector2(-3, 2), r * 0.11, INK)
				draw_line(e + Vector2(-s * r * 0.24, -r * 0.14), e + Vector2(s * r * 0.24, -r * 0.34), INK, 6.0, true)
		if suck:
			draw_circle(c + Vector2(-r * 0.35, r * 0.4), r * 0.34, INK)
		draw_arc(c + Vector2(r * 0.36, -r * 0.22), r * 0.3, 0.0, TAU, 20, Color("#ffd257"), 5.0, true) # Monokel
		for s: float in [-1.0, 1.0]: # Schnurrbart
			draw_arc(c + Vector2(s * r * 0.3, r * 0.02), r * 0.32, 0.35 if s > 0.0 else PI * 0.42, PI * 0.58 if s > 0.0 else PI - 0.35, 10, INK, 9.0, true)
