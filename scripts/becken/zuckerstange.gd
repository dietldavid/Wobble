class_name Zuckerstange
## Gerade Zuckerstange mit glattem Umriss. Das Netz steigt mit den Streifen an, statt sich zu verdrehen: Kit.cane dreht
## je Ring um mehr als eine Seite, seine Flächen schneiden dabei nach innen und der Rand wirkt von nahem gezackt.

const SIDES := 24


## Höhe, Halbmesser, Höhe einer Streifenrunde; Fuß bei y = 0
static func mesh(h: float, r: float, pitch: float, red := Color(1, 0.3, 0.42), white := Color(1, 0.97, 0.94)) -> Mesh:
	return Kit.cached("stange%.2f_%.2f_%.2f_%s%s" % [h, r, pitch, red.to_html(), white.to_html()], func() -> Mesh: return _build(h, r, pitch, red, white))


static func _build(h: float, r: float, pitch: float, red: Color, white: Color) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	var rows := 0
	for turn in range(-1, ceili(h / pitch) + 1):
		for edge: Array in [[0.0, white], [0.07, red], [0.5, red], [0.57, white]]:
			for i in SIDES + 1:
				var a := TAU * i / SIDES
				var out := Vector3(cos(a), 0, sin(a))
				verts.append(out * r + Vector3.UP * clampf((turn + float(edge[0]) + float(i) / SIDES) * pitch, 0.0, h))
				normals.append(out)
				colors.append(edge[1])
			rows += 1
	for j in rows - 1:
		for i in SIDES:
			var a := j * (SIDES + 1) + i
			var b := a + SIDES + 1
			if verts[a].y < verts[b].y or verts[a + 1].y < verts[b + 1].y: # sonst liegt das Stück ganz außerhalb
				index.append_array([a, a + 1, b, a + 1, b + 1, b])
	for y: float in [0.0, h]: # Deckel
		var from := verts.size()
		var out := Vector3.UP if y > 0.0 else Vector3.DOWN
		for i in SIDES:
			var a := TAU * i / SIDES * (1.0 if y > 0.0 else -1.0)
			verts.append(Vector3(cos(a) * r, y, sin(a) * r))
			normals.append(out)
			colors.append(white)
		for i in range(1, SIDES - 1):
			index.append_array([from, from + i, from + i + 1])
	var list := []
	list.resize(Mesh.ARRAY_MAX)
	list[Mesh.ARRAY_VERTEX] = verts
	list[Mesh.ARRAY_NORMAL] = normals
	list[Mesh.ARRAY_COLOR] = colors
	list[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, list)
	return m
