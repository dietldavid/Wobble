class_name Teig
## Selbst berechnete Formen (Kit, Bahn, eigene Netze) in den Backwaren-Materialien der Modellier-Werkstatt.
## Masse sammelt viele Teile zu einem einzigen Netz, das spart Zeichenaufrufe.

enum { GUSS, GUMMI, ZUCKER, SAHNE, BISKUIT, KEKS, WAFFEL, SCHOKO, KANDIS, KARAMELL, METALL, PORZELLAN, SAND, BAISER, HAUT, LICHT }

const CREAM := Color(1.0, 0.965, 0.9)
const SPONGE := Color(0.96, 0.78, 0.45)
const BERRY := Color(0.96, 0.45, 0.55)
const COCOA := Color(0.42, 0.22, 0.13)
const DARK := Color(0.28, 0.13, 0.08)
const WAFER := Color(0.9, 0.62, 0.28)
const FLAGS := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT


## Ein Netz einfärben. color ohne Deckkraft (Alpha 0) lässt die Punktfarben des Netzes stehen.
static func wear(mesh: Mesh, color: Color, stoff: int, thick := 0.6) -> ArrayMesh:
	var m := Masse.new()
	m.add(mesh, Transform3D.IDENTITY, color, stoff, thick)
	return m.mesh()


static func part(parent: Node, mesh: Mesh, color: Color, stoff: int, pos := Vector3.ZERO, opt := {}) -> MeshInstance3D:
	return show(parent, wear(mesh, color, stoff, opt.get("thick", 0.6)), pos, opt)


## Fertiges Netz aus Masse zeigen. opt: glow, shadow, far
static func show(parent: Node, mesh: ArrayMesh, pos := Vector3.ZERO, opt := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	Konfekt.look(mi, opt)
	parent.add_child(mi)
	return mi


## Gebackenes Modell auf eine Größe bringen (längste Kante in Metern).
static func fit(name: String, size: float) -> float:
	return size / Konfekt.mesh(name).get_aabb().get_longest_axis_size()


static func block(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


class Masse:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var custom := PackedByteArray()
	var index := PackedInt32Array()

	func add(mesh: Mesh, at: Transform3D, color: Color, stoff: int, thick := 0.6) -> void:
		var turn := at.basis.inverse().transposed()
		for s in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var c: Variant = a[Mesh.ARRAY_COLOR]
			var from := verts.size()
			for i in v.size():
				verts.append(at * v[i])
				normals.append((turn * n[i]).normalized())
				var tone := color
				if color.a == 0.0 and c != null:
					tone = c[i]
				tone.a = 1.0
				colors.append(tone)
				_note(stoff, 1.0, 0.0, thick)
			var ids: Variant = a[Mesh.ARRAY_INDEX]
			if ids == null or (ids as PackedInt32Array).is_empty():
				for i in v.size():
					index.append(from + i)
			else:
				for i: int in ids:
					index.append(from + i)

	func _note(stoff: int, light: float, edge: float, thick: float) -> void:
		custom.append(stoff)
		custom.append(int(clampf(light, 0, 1) * 255))
		custom.append(int(clampf(edge * 0.5 + 0.5, 0, 1) * 255))
		custom.append(int(clampf(thick, 0, 1) * 255))

	## Fläche aus einem Raster: at(i, j) -> Ort. light(i, j) dunkelt Ecken ab. paint(i, j) -> Farbe je Punkt. flip dreht die Vorderseite.
	func sheet(nu: int, nv: int, at: Callable, color: Color, stoff: int, light := Callable(), flip := false, paint := Callable()) -> void:
		var from := verts.size()
		var here := PackedVector3Array()
		for j in nv + 1:
			for i in nu + 1:
				here.append(at.call(i, j))
		var ns := PackedVector3Array()
		ns.resize(here.size())
		var w := nu + 1
		for j in nv:
			for i in nu:
				var a := j * w + i
				var quad := [a, a + w, a + 1, a + 1, a + w, a + w + 1] if not flip else [a, a + 1, a + w, a + 1, a + w + 1, a + w]
				for k in [0, 3]:
					var n := (here[quad[k + 2]] - here[quad[k]]).cross(here[quad[k + 1]] - here[quad[k]])
					for c in 3:
						ns[quad[k + c]] += n
				for q: int in quad:
					index.append(from + q)
		for j in nv + 1:
			for i in nu + 1:
				var k := j * w + i
				verts.append(here[k])
				normals.append(ns[k].normalized())
				colors.append(Color(paint.call(i, j) as Color if paint.is_valid() else color, 1.0))
				_note(stoff, light.call(i, j) if light.is_valid() else 1.0, 0.0, 0.6)

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = verts
		a[Mesh.ARRAY_NORMAL] = normals
		a[Mesh.ARRAY_COLOR] = colors
		a[Mesh.ARRAY_CUSTOM0] = custom
		a[Mesh.ARRAY_INDEX] = index
		var m := ArrayMesh.new()
		if verts.size():
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, FLAGS)
		return m


## Quader mit runden Kanten, Mitte im Ursprung. round = Rundung in Metern.
static func brick(size: Vector3, round := 0.18) -> ArrayMesh:
	var r := minf(round, minf(size.x, minf(size.y, size.z)) * 0.48)
	return Kit.cached("brick%s%.3f" % [size.snappedf(0.001), r], func() -> Mesh: return _brick(size, r)) as ArrayMesh


static func _brick(size: Vector3, r: float) -> ArrayMesh:
	var inner := size / 2.0 - Vector3.ONE * r
	var steps := [-1.0, -0.78, -0.4, 0.4, 0.78, 1.0] # auf jeder Seite drei Stützpunkte für die Rundung
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	for side in 6:
		var n := Vector3.ZERO
		n[side / 2] = 1.0 if side % 2 == 0 else -1.0
		var u := Vector3.ZERO
		u[(side / 2 + 1) % 3] = 1.0
		var v := n.cross(u)
		var from := verts.size()
		for j in 6:
			for i in 6:
				var a: float = steps[i]
				var b: float = steps[j]
				var bend := (n + u * _corner(a) + v * _corner(b)).normalized() # Richtung der Rundung
				var core := n * absf(inner.dot(n.abs())) + u * signf(a) * inner.dot(u.abs()) + v * signf(b) * inner.dot(v.abs())
				verts.append(core + bend * r)
				normals.append(bend)
		for j in 5:
			for i in 5:
				var q := from + j * 6 + i
				index.append_array([q, q + 6, q + 1, q + 1, q + 6, q + 7])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


static func _corner(k: float) -> float:
	return signf(k) * (1.0 if absf(k) > 0.9 else 0.45 if absf(k) > 0.6 else 0.0)


## Kandiskristall: sechs flache Seiten, schiefe Spitze, unten satt und oben hell. Fuß bei y = 0.
static func kristall(r: float, h: float, tone: Color, dice: int, tip := 1.1) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low := Color(tone.darkened(0.22), 0.0)
	low.s = minf(low.s * 1.25, 1.0)
	var mid := Color(tone, 0.0)
	var top := Color(tone.lerp(Color.WHITE, 0.45), 0.0)
	var foot: Array[Vector3] = []
	var rim: Array[Vector3] = []
	var turn := rng.randf() * TAU
	for i in 6:
		var a := turn + TAU * i / 6.0 + rng.randf_range(-0.14, 0.14)
		var out := Vector3(cos(a), 0, sin(a)) * r * rng.randf_range(0.88, 1.1)
		foot.append(out)
		rim.append(out * 0.9 + Vector3.UP * (h - r * tip * rng.randf_range(0.65, 1.2)))
	var peak := Vector3(rng.randf_range(-0.3, 0.3) * r, h, rng.randf_range(-0.3, 0.3) * r)
	for i in 6:
		var k := (i + 1) % 6
		_facet(st, [foot[i], foot[k], rim[k]], [low, low, mid])
		_facet(st, [foot[i], rim[k], rim[i]], [low, mid, mid])
		_facet(st, [rim[i], rim[k], peak], [mid, mid, top])
	return st.commit()


static func _facet(st: SurfaceTool, p: Array, c: Array) -> void:
	var n: Vector3 = ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).normalized()
	var out: Vector3 = (p[0] + p[1] + p[2]) / 3.0 * Vector3(1, 0, 1)
	var flip := n.dot(out) < 0.0
	if flip:
		n = -n
	for i: int in ([0, 1, 2] if flip else [0, 2, 1]): # Godot: Vorderseite im Uhrzeigersinn
		st.set_color(c[i])
		st.set_normal(n)
		st.add_vertex(p[i])
