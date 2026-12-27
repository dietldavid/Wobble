class_name Rezept
extends Node3D
## Rezeptkarte an der Wand: zeigt in kleinen Bildern ohne Worte, wie ein Raum aufgeht.
## Ein Bild: {solid, level 0..1, klecks, berry, bell, door, wall, rings, arrows: [[von, nach]], bang: Ort}
## Orte sind 0..1 im Bild, unten links ist (0, 0).

const BLUE := Color("#35bfe6")
const DEEP := Color("#1c86c4")
const YELLOW := Color("#ffc23a")
const INK := Color("#5a2438")
const PAPER := Color("#fff3df")

var _frames: Array


func _init(frames: Array, wide := 10.4) -> void:
	_frames = frames
	var n := frames.size()
	var pix := Vector2i(n * 320 + 20, 340)
	var port := SubViewport.new()
	port.size = pix
	port.transparent_bg = false
	port.disable_3d = true
	port.msaa_2d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(port)
	var sheet := Blatt.new()
	sheet.frames = frames
	sheet.size = pix
	port.add_child(sheet)
	var high := wide * pix.y / pix.x
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, high)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = port.get_texture()
	mat.roughness = 0.8
	mat.emission_enabled = true # im Dunkeln lesbar
	mat.emission_texture = port.get_texture()
	mat.emission_energy_multiplier = 0.35
	Kit.part(self, quad, mat, Vector3(0, 0, 0.16))
	var m := Teig.Masse.new()
	m.add(Teig.brick(Vector3(wide + 0.3, high + 0.3, 0.24), 0.1), Transform3D.IDENTITY, Teig.WAFER, Teig.KEKS)
	for side: float in [-1.0, 1.0]:
		m.add(Teig.brick(Vector3(wide + 0.9, 0.42, 0.5), 0.2), Transform3D(Basis.IDENTITY, Vector3(0, side * (high / 2 + 0.16), 0.08)), Color(1.0, 0.62, 0.7), Teig.GUSS)
		m.add(Teig.brick(Vector3(0.42, high + 0.6, 0.5), 0.2), Transform3D(Basis.IDENTITY, Vector3(side * (wide / 2 + 0.16), 0, 0.08)), Color(1.0, 0.62, 0.7), Teig.GUSS)
		for up: float in [-1.0, 1.0]:
			m.add(Kit.sphere(0.36), Transform3D(Basis.IDENTITY, Vector3(side * (wide / 2 + 0.16), up * (high / 2 + 0.16), 0.2)), Color(0.9, 0.12, 0.25), Teig.GUSS)
	Teig.show(self, m.mesh())


class Blatt extends Control:
	var frames: Array

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), PAPER)
		for i in frames.size():
			var box := Rect2(20 + i * 320, 20, 300, 300)
			_frame(box, frames[i])
			if i + 1 < frames.size(): # Pfeil zum nächsten Bild
				var c := box.position + Vector2(310, 150)
				draw_circle(c, 25, INK)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -13), c + Vector2(15, 0), c + Vector2(-9, 13)]), PAPER)

	func _at(box: Rect2, v: Vector2) -> Vector2:
		return box.position + Vector2(v.x, 1.0 - v.y) * box.size

	func _frame(box: Rect2, f: Dictionary) -> void:
		draw_rect(box, Color("#ffd9c9"))
		var solid: bool = f.get("solid", false)
		var level: float = f.get("level", 0.5)
		var top := box.end.y - level * box.size.y
		var pts := PackedVector2Array()
		for i in 31:
			pts.append(Vector2(box.position.x + i * 10.0, top + (0.0 if solid else 5.0 * sin(i * 0.9))))
		var fill := pts.duplicate()
		fill.append(box.end)
		fill.append(Vector2(box.position.x, box.end.y))
		if f.get("wall", false): # Schokodecke
			var y := _at(box, Vector2(0, 0.88)).y
			for i in 6:
				if f.has("bang") and i in [2, 3]:
					continue
				draw_rect(Rect2(box.position.x + 4 + i * 49, y, 45, 24), Color("#6b3420"))
		if f.has("door"):
			var d := _at(box, f.door)
			draw_rect(Rect2(d + Vector2(-26, -74), Vector2(56, 78)), INK)
			draw_rect(Rect2(d + Vector2(-18, -66), Vector2(48, 70)), Color("#7ee0a0") if f.get("open", false) else Color("#b48a78"))
			draw_rect(Rect2(d + Vector2(-34, 2), Vector2(70, 12)), INK)
		draw_colored_polygon(fill, YELLOW if solid else BLUE)
		draw_polyline(pts, Color.WHITE if not solid else Color("#fff3c4"), 9.0, true)
		if solid:
			for i in 3:
				draw_arc(box.position + Vector2(60 + i * 90, box.size.y - 40 - 18 * (i % 2)), 22, 0.4, 4.4, 20, Color("#fff0b0"), 8.0, true)
		if f.has("dish"):
			draw_arc(_at(box, Vector2(f.dish, 0.1)), 34, 0.0, PI, 20, PAPER, 10.0, true)
		if f.has("bell"):
			var c := _at(box, f.bell)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 14), c + Vector2(-15, -14), c + Vector2(0, -24), c + Vector2(15, -14), c + Vector2(26, 14)]), Color("#e8a01c"))
			draw_circle(c + Vector2(0, 19), 7, INK)
		if f.has("bang"):
			var c := _at(box, f.bang)
			for i in 9:
				var a := TAU * i / 9.0
				draw_line(c + Vector2.from_angle(a) * 34, c + Vector2.from_angle(a) * 54, Color("#ff5a3c"), 8.0, true)
		if f.has("berry"):
			var c := _at(box, f.berry)
			if f.get("shot", false):
				for k: float in [-15.0, 0.0, 15.0]:
					draw_line(c + Vector2(k, 38), c + Vector2(k, 96 - absf(k)), PAPER, 7.0, true)
			draw_circle(c, 29, INK)
			draw_circle(c, 24, Color("#ff2f58"))
			draw_circle(c + Vector2(-8, -9), 6, Color("#ffc4d0"))
			draw_line(c + Vector2(0, -24), c + Vector2(9, -38), Color("#3c9a3c"), 8.0, true)
		if f.has("klecks"):
			var c := _at(box, f.klecks)
			if f.get("rings", false):
				for r: float in [48.0, 68.0, 88.0]:
					draw_arc(c, r, -0.75, 0.75, 16, PAPER, 8.0, true)
			_klecks(c)
		for a: Array in f.get("arrows", []):
			_arrow(_at(box, a[0]), _at(box, a[1]))
		draw_rect(box, INK, false, 9.0)

	func _klecks(c: Vector2) -> void:
		draw_circle(c, 33, INK)
		draw_circle(c, 28, Color.WHITE)
		draw_circle(c + Vector2(0, 3), 18, Color("#1d2c44"))
		for s: float in [-7.0, 7.0]:
			draw_line(c + Vector2(s, -2), c + Vector2(s, 8), Color("#4df0df"), 6.0, true)
		draw_rect(Rect2(c + Vector2(-19, -39), Vector2(38, 11)), Color("#e8324e"))
		for s: float in [-13.0, 0.0, 13.0]:
			draw_circle(c + Vector2(s, -47), 13, INK)
		for s: float in [-13.0, 0.0, 13.0]:
			draw_circle(c + Vector2(s, -47), 9, Color.WHITE)

	func _arrow(a: Vector2, z: Vector2) -> void:
		var d := (z - a).normalized()
		var n := Vector2(-d.y, d.x)
		for pass_: Array in [[INK, 20.0, 6.0], [Color("#ff5a3c"), 10.0, 0.0]]:
			var more: float = pass_[2]
			draw_line(a - d * more, z - d * 14, pass_[0], pass_[1], true)
			draw_colored_polygon(PackedVector2Array([z + d * (6 + more * 1.6), z - d * (24 + more * 0.6) + n * (22 + more * 1.6), z - d * (24 + more * 0.6) - n * (22 + more * 1.6)]), pass_[0])
