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

	## Fläche aus einem Raster: at(i, j) -> Ort. light(i, j) dunkelt Ecken ab. flip dreht die Vorderseite.
	func sheet(nu: int, nv: int, at: Callable, color: Color, stoff: int, light := Callable(), flip := false) -> void:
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
				colors.append(Color(color, 1.0))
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
