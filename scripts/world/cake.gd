class_name Cake
extends Node3D
## Die Festtagstorte aus vier Teilen: Boden, Mitte, Haube, Kerze mit Stern.

const NAMES: Array[String] = ["Erdbeerboden", "Puddingmitte", "Sirupglasur", "Sternkerze"]

var _parts: Array[Node3D] = []


func _ready() -> void:
	Kit.candy(self, Kit.pillow(3.6, 0.3, 0.12), Color(0.98, 0.95, 0.9))
	for i in 4:
		var p := part_model(i)
		p.position.y = [0.3, 1.8, 3.1, 4.2][i]
		add_child(p)
		_parts.append(p)


func show_parts(count: int) -> void:
	for i in 4:
		_parts[i].visible = i < count


func part_node(i: int) -> Node3D:
	return _parts[i]


static func part_model(i: int) -> Node3D:
	var n := Node3D.new()
	var white := Color(1, 0.96, 0.92)
	match i:
		0:
			_layer(n, 3.0, 1.5, Color(1.0, 0.5, 0.62), white, "strawberry", 8)
		1:
			_layer(n, 2.2, 1.3, Color(0.35, 0.5, 1.0), Color(1, 0.88, 0.5), "cream", 7)
		2:
			_layer(n, 1.5, 1.1, Color(1.0, 0.6, 0.1), white, "cream", 6)
		3:
			Kit.candy(n, Kit.cane(1.6, 0.17, 0.02, Color(1, 0.2, 0.4), white), white)
			var star := Kit.candy(n, _star(), Color(1, 0.8, 0.15), Vector3(0, 2.1, 0), {"glow": 1.6, "rough": 0.1})
			star.name = "Star"
	return n


static func _layer(n: Node3D, r: float, h: float, dough: Color, ice: Color, top: String, count: int) -> void:
	Kit.candy(n, Kit.pillow(r, h, 0.22), dough, Vector3.ZERO, {"rough": 0.6, "coat": 0.1, "sugar_amount": 0.4})
	# Guss mit Nasen, die über den Rand laufen
	var icing := Kit.cached("icing%.1f" % r, func() -> Mesh:
		return Kit.surface(120, 14, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var drip := 0.32 + 0.24 * sin(a * 9.0) + 0.12 * sin(a * 14.0 + 1.0)
			if v < 0.5:
				var k := v * 2.0 * (r - 0.12)
				return Vector3(cos(a) * k, h + 0.1, sin(a) * k)
			var s := (v - 0.5) * 2.0
			var b := minf(s * 3.0, 1.0) * PI / 2
			var out := r - 0.12 + sin(b) * 0.22 - smoothstep(0.85, 1.0, s) * 0.14
			return Vector3(cos(a) * out, h - 0.12 + cos(b) * 0.22 - maxf(s - 0.33, 0.0) / 0.67 * drip * h * 0.8, sin(a) * out)))
	Kit.candy(n, icing, ice, Vector3.ZERO, {"rough": 0.18, "coat": 1.0})
	for i in count:
		var a := TAU * i / count
		var at := Vector3(cos(a) * (r - 0.45), h + 0.08, sin(a) * (r - 0.45))
		if top == "strawberry":
			var s := Kit.model(n, "strawberry", Color.WHITE, at + Vector3.UP * 0.62)
			s.scale = Vector3.ONE * 0.45
			s.rotation.x = PI
		else:
			Kit.candy(n, Kit.swirl(0.7, 1.15), Color(1, 0.97, 0.94), at, {"rough": 0.5}).scale = Vector3.ONE * 0.42


static func _star() -> Mesh:
	return Kit.cached("star", func() -> Mesh:
		return Kit.surface(80, 24, func(u: float, v: float) -> Vector3:
			var a := -u * TAU
			var s := v * PI
			var k := 0.72 + 0.28 * cos(a * 5.0 - PI / 2 * 5.0)
			return Vector3(cos(a) * sin(s) * k, sin(a) * sin(s) * k, cos(s) * 0.26) * 0.62))
