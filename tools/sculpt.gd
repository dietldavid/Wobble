class_name Sculpt
extends RefCounted
## Modelliert Figuren aus weich verschmelzenden Grundformen (Distanzfeld) und macht daraus
## ein glattes Mesh. Farbe steckt in den Vertexfarben; Alpha 0 = im Spiel einfärbbar.

enum Op { JOIN, CUT, PAINT }

var _kind: PackedInt32Array = []
var _op: PackedInt32Array = []
var _a: PackedVector3Array = []
var _b: PackedVector3Array = []
var _r: PackedVector3Array = []
var _k: PackedFloat32Array = []
var _color: PackedColorArray = []
var _inv: Array[Basis] = []
var _paint := Color.WHITE
var _band := 0.012 ## Breite der Farbübergänge

var smooth := 0.05
var op := Op.JOIN


func _add(kind: int, a: Vector3, b: Vector3, r: Vector3, color: Color, rot := Vector3.ZERO) -> Sculpt:
	_kind.append(kind)
	_op.append(op)
	_a.append(a)
	_b.append(b)
	_r.append(r)
	_k.append(maxf(smooth, 0.0001))
	_color.append(color)
	_inv.append(Basis.from_euler(rot * PI / 180.0).inverse())
	return self


func ball(pos: Vector3, r: float, color: Color) -> Sculpt:
	return _add(0, pos, Vector3.ZERO, Vector3(r, 0, 0), color)


func egg(pos: Vector3, radii: Vector3, color: Color, rot := Vector3.ZERO) -> Sculpt:
	return _add(1, pos, Vector3.ZERO, radii, color, rot)


## Verjüngte Wurst von a (Radius ra) nach b (Radius rb).
func limb(a: Vector3, b: Vector3, ra: float, rb: float, color: Color) -> Sculpt:
	return _add(2, a, b, Vector3(ra, rb, 0), color)


## Ring um die lokale Y-Achse.
func ring(pos: Vector3, big: float, small: float, color: Color, rot := Vector3.ZERO) -> Sculpt:
	return _add(3, pos, Vector3.ZERO, Vector3(big, small, 0), color, rot)


func box(pos: Vector3, half: Vector3, rounding: float, color: Color, rot := Vector3.ZERO) -> Sculpt:
	return _add(4, pos, half - Vector3.ONE * rounding, Vector3(rounding, 0, 0), color, rot)


## Scheibe oder Zylinder mit runden Kanten, Achse = lokales Y.
func disc(pos: Vector3, r: float, half_h: float, rounding: float, color: Color, rot := Vector3.ZERO) -> Sculpt:
	return _add(5, pos, Vector3.ZERO, Vector3(r - rounding, half_h - rounding, rounding), color, rot)


func with(mode: Op, k := 0.05) -> Sculpt:
	op = mode
	smooth = k
	return self


func dist(p: Vector3, want_color := false) -> float:
	var d := 1e9
	for i in _kind.size():
		var q := p - _a[i]
		var r := _r[i]
		var e := 0.0
		match _kind[i]:
			0:
				e = q.length() - r.x
			1:
				q = _inv[i] * q
				var k0 := (q / r).length()
				var k1 := (q / (r * r)).length()
				e = k0 * (k0 - 1.0) / k1 if k1 > 1e-6 else -minf(r.x, minf(r.y, r.z))
			2:
				var ba := _b[i] - _a[i]
				var h := clampf(q.dot(ba) / ba.length_squared(), 0.0, 1.0)
				e = (q - ba * h).length() - lerpf(r.x, r.y, h)
			3:
				q = _inv[i] * q
				e = Vector2(Vector2(q.x, q.z).length() - r.x, q.y).length() - r.y
			4:
				q = (_inv[i] * q).abs() - _b[i]
				e = q.max(Vector3.ZERO).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0) - r.x
			5:
				q = _inv[i] * q
				var w := Vector2(Vector2(q.x, q.z).length() - r.x, absf(q.y) - r.y)
				e = w.max(Vector2.ZERO).length() + minf(maxf(w.x, w.y), 0.0) - r.z
		var k := _k[i]
		match _op[i]:
			Op.JOIN:
				if want_color:
					_paint = _color[i] if d > 1e8 else _paint.lerp(_color[i], smoothstep(-_band, _band, d - e))
				var h := clampf(0.5 + 0.5 * (e - d) / k, 0.0, 1.0)
				d = lerpf(e, d, h) - k * h * (1.0 - h)
			Op.CUT:
				if want_color:
					_paint = _paint.lerp(_color[i], smoothstep(-_band, _band, -e - d))
				var h := clampf(0.5 - 0.5 * (d + e) / k, 0.0, 1.0)
				d = lerpf(d, -e, h) + k * h * (1.0 - h)
			Op.PAINT:
				if want_color:
					_paint = _paint.lerp(_color[i], smoothstep(_band, -_band, e))
	return d


## Oberflächennetz (Surface Nets) im angegebenen Kasten.
func bake(from: Vector3, to: Vector3, cell: float) -> ArrayMesh:
	_band = cell * 0.75
	var n := Vector3i(((to - from) / cell).ceil()) + Vector3i.ONE * 2
	var field := PackedFloat32Array()
	field.resize(n.x * n.y * n.z)
	const B := 5
	for bz in range(0, n.z, B):
		for by in range(0, n.y, B):
			for bx in range(0, n.x, B):
				var mid := from + Vector3(bx + B * 0.5, by + B * 0.5, bz + B * 0.5) * cell
				var dm := dist(mid)
				var far := absf(dm) > cell * B * 1.3 + 0.04
				for z in range(bz, mini(bz + B, n.z)):
					for y in range(by, mini(by + B, n.y)):
						for x in range(bx, mini(bx + B, n.x)):
							field[x + n.x * (y + n.y * z)] = dm if far else dist(from + Vector3(x, y, z) * cell)
	var index := {}
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var tris := PackedInt32Array()
	var sy := n.x
	var sz := n.x * n.y
	for z in n.z - 1:
		for y in n.y - 1:
			for x in n.x - 1:
				var o := x + sy * y + sz * z
				var mask := 0
				for c in 8:
					if field[o + (c & 1) + sy * ((c >> 1) & 1) + sz * (c >> 2)] < 0.0:
						mask |= 1 << c
				if mask == 0 or mask == 255:
					continue
				var sum := Vector3.ZERO
				var count := 0
				for c in 8:
					for axis in 3:
						var c2 := c | (1 << axis)
						if c2 == c or ((mask >> c) & 1) == ((mask >> c2) & 1):
							continue
						var f1 := field[o + (c & 1) + sy * ((c >> 1) & 1) + sz * (c >> 2)]
						var f2 := field[o + (c2 & 1) + sy * ((c2 >> 1) & 1) + sz * (c2 >> 2)]
						var p := Vector3(c & 1, (c >> 1) & 1, c >> 2)
						p[axis] = f1 / (f1 - f2)
						sum += p
						count += 1
				var pos := from + (Vector3(x, y, z) + sum / count) * cell
				var g := Vector3.ZERO
				var e := cell * 0.5
				for s: Vector3 in [Vector3(1, -1, -1), Vector3(-1, -1, 1), Vector3(-1, 1, -1), Vector3(1, 1, 1)]:
					g += s * dist(pos + s * e)
				g = g.normalized()
				pos -= g * dist(pos, true) * 0.9
				index[o] = verts.size()
				verts.append(pos)
				normals.append(g)
				colors.append(_paint)
	for z in range(1, n.z - 1):
		for y in range(1, n.y - 1):
			for x in range(1, n.x - 1):
				var o := x + sy * y + sz * z
				var inside := field[o] < 0.0
				for axis in 3:
					var step: int = [1, sy, sz][axis]
					if inside == (field[o + step] < 0.0):
						continue
					var u: int = [sy, sz, 1][axis]
					var v: int = [sz, 1, sy][axis]
					var q := [index.get(o - u - v), index.get(o - v), index.get(o), index.get(o - u)]
					if q.has(null):
						continue
					var order: Array = [0, 2, 1, 0, 3, 2] if inside else [0, 1, 2, 0, 2, 3]
					for i: int in order:
						tris.append(q[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = tris
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
