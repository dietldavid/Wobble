class_name Bahn
extends RefCounted
## Raumkurve mit Querneigung für schnelle Strecken: Stromschnelle, Walritt, Strudel.
## s = Meter entlang der Bahn, x = Meter nach rechts, h = Meter über der Bahnfläche.

const STEP := 1.0

var length := 0.0
var points := PackedVector3Array()
var ahead := PackedVector3Array() ## Richtung je Stützpunkt
var right := PackedVector3Array()
var up := PackedVector3Array()
var width := PackedFloat32Array() ## halbe Breite


## stops: je Halt [Punkt, halbe Breite, Querneigung in Grad (positiv = rechts tiefer)]; Breite und Neigung dürfen fehlen.
func _init(stops: Array, half_width := 5.0) -> void:
	var curve := Curve3D.new()
	curve.bake_interval = 0.4
	for i in stops.size():
		var a: Vector3 = stops[maxi(i - 1, 0)][0]
		var b: Vector3 = stops[mini(i + 1, stops.size() - 1)][0]
		curve.add_point(stops[i][0], (a - b) / 6.0, (b - a) / 6.0)
	length = curve.get_baked_length()
	var marks := PackedFloat32Array()
	for stop: Array in stops:
		marks.append(curve.get_closest_offset(stop[0]))
	var n := int(ceilf(length / STEP)) + 1
	var k := 0
	for i in n:
		var s := minf(i * STEP, length)
		points.append(curve.sample_baked(s, true))
		while k < marks.size() - 2 and s > marks[k + 1]:
			k += 1
		var f := smoothstep(marks[k], marks[k + 1], s)
		var a: Array = stops[k]
		var b: Array = stops[k + 1]
		width.append(lerpf(a[1] if a.size() > 1 else half_width, b[1] if b.size() > 1 else half_width, f))
		up.append(Vector3(0, 0, deg_to_rad(lerpf(a[2] if a.size() > 2 else 0.0, b[2] if b.size() > 2 else 0.0, f))))
	for i in n:
		var t := (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized()
		ahead.append(t)
		var side := t.cross(Vector3.UP).normalized().rotated(t, up[i].z)
		right.append(side)
		up[i] = side.cross(t).normalized()


func _mix(list: PackedVector3Array, s: float) -> Vector3:
	var x := clampf(s / STEP, 0.0, list.size() - 1.001)
	return list[int(x)].lerp(list[int(x) + 1], x - int(x))


func at(s: float, x := 0.0, h := 0.0) -> Vector3:
	return _mix(points, s) + _mix(right, s) * x + _mix(up, s) * h


func dir(s: float) -> Vector3:
	return _mix(ahead, s).normalized()


func half(s: float) -> float:
	var x := clampf(s / STEP, 0.0, width.size() - 1.001)
	return lerpf(width[int(x)], width[int(x) + 1], x - int(x))


## Ausrichtung: -Z in Fahrtrichtung, Y senkrecht zur Bahn.
func frame(s: float) -> Basis:
	var t := dir(s)
	var n := _mix(up, s)
	return Basis(t.cross(n).normalized(), n.normalized(), -t).orthonormalized()


## Nächste Stelle der Bahn; around >= 0 sucht nur in der Nähe (schnell).
func locate(pos: Vector3, around := -1.0) -> float:
	var from := 0
	var to := points.size()
	if around >= 0.0:
		from = clampi(int(around / STEP) - 12, 0, to - 1)
		to = mini(from + 25, to)
	var best := from
	var best_d := INF
	for i in range(from, to, 1 if around >= 0.0 else 3):
		var d := points[i].distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best = i
	return clampf(best * STEP + (pos - points[best]).dot(ahead[best]), 0.0, length)


## Band entlang der Bahn als Netz. shape(k, s) liefert für k = -1 … 1 (links nach rechts) Vector2(x, h).
## UV in Metern: u quer, v entlang. from/to in Metern, cell = Länge einer Reihe.
func ribbon(shape: Callable, across := 16, from := 0.0, to := INF, cell := 1.0) -> ArrayMesh:
	to = minf(to, length)
	var rows := maxi(int((to - from) / cell), 1)
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	for j in rows + 1:
		var s := lerpf(from, to, float(j) / rows)
		var origin := at(s)
		var f := frame(s)
		for i in across + 1:
			var p: Vector2 = shape.call(2.0 * i / across - 1.0, s)
			verts.append(origin + f.x * p.x + f.y * p.y)
			uvs.append(Vector2(p.x, s))
	var w := across + 1
	for j in rows:
		for i in across:
			var a := j * w + i
			index.append_array([a, a + w, a + 1, a + 1, a + w, a + w + 1])
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for i in range(0, index.size(), 3):
		var n := (verts[index[i + 2]] - verts[index[i]]).cross(verts[index[i + 1]] - verts[index[i]])
		for c in 3:
			normals[index[i + c]] += n
	for i in normals.size():
		normals[i] = normals[i].normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
