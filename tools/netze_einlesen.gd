extends SceneTree
## Macht aus build/netze/*.netz (vom Bäcker) fertige Ressourcen in models/becken/. Läuft in einem leeren
## Hilfsprojekt, damit der Start kurz bleibt. Aufruf nur über: bash tools/werk.sh backen <bereich> [name ...]

const FLAGS := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

var _data: PackedByteArray
var _base := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var root_dir: String = args[0]
	if args[1] == "stoffe":
		_textures(root_dir)
		quit()
		return
	for file in FileAccess.get_file_as_string("%s/build/netze/_%s.txt" % [root_dir, args[1]]).split("\n", false):
		_read("%s/build/netze/%s.netz" % [root_dir, file], "%s/models/becken/%s.res" % [root_dir, file])
	quit()


func _part(at: Array) -> PackedByteArray:
	return _data.slice(_base + int(at[0]), _base + int(at[1]))


func _read(from: String, to: String) -> void:
	_data = FileAccess.get_file_as_bytes(from)
	var length := _data.decode_s32(4)
	var head: Dictionary = JSON.parse_string(_data.slice(8, 8 + length).get_string_from_utf8())
	_base = 8 + length
	var tiles: Array[ArrayMesh] = []
	for t: Dictionary in head.tiles:
		tiles.append(_mesh(t))
	var shapes: Array[ConcavePolygonShape3D] = []
	for w: Array in head.walk:
		var s := ConcavePolygonShape3D.new()
		s.set_faces(_part(w).to_vector3_array())
		shapes.append(s)
	var out: Resource = Resource.new() if head.land else tiles[0]
	if head.land:
		out.set_meta("tiles", tiles)
		out.set_meta("shapes", shapes)
	elif shapes:
		out.set_meta("shape", shapes[0])
	if head.hull:
		var hull := ConvexPolygonShape3D.new()
		hull.points = _part(head.hull).to_vector3_array()
		out.set_meta("hull", hull)
	if head.get("tint"):
		out.set_meta("tint", Color(str(head.tint)))
	var spots := {}
	for key: String in head.spots:
		spots[key] = _part(head.spots[key]).to_float32_array()
	var points := {}
	for key: String in head.points:
		var f := _part(head.points[key]).to_float32_array()
		points[key] = Transform3D(Vector3(f[0], f[1], f[2]), Vector3(f[3], f[4], f[5]), Vector3(f[6], f[7], f[8]), Vector3(f[9], f[10], f[11]))
	out.set_meta("spots", spots)
	out.set_meta("points", points)
	var error := ResourceSaver.save(out, to, ResourceSaver.FLAG_COMPRESS)
	if error:
		print("FEHLER beim Speichern von ", to, ": ", error_string(error))


func _mesh(t: Dictionary) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _part(t.p).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = _part(t.n).to_vector3_array()
	arrays[Mesh.ARRAY_COLOR] = _part(t.c).to_color_array()
	arrays[Mesh.ARRAY_CUSTOM0] = _part(t.x)
	arrays[Mesh.ARRAY_INDEX] = _part(t.i).to_int32_array()
	var lods := {}
	for l: Array in t.lods:
		lods[float(l[0])] = _part(l[1]).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods, FLAGS)
	var slim := [] # für Schatten und Tiefe genügen die Orte
	slim.resize(Mesh.ARRAY_MAX)
	slim[Mesh.ARRAY_VERTEX] = arrays[Mesh.ARRAY_VERTEX]
	slim[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
	var shadow := ArrayMesh.new()
	shadow.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, slim, [], lods)
	mesh.shadow_mesh = shadow
	return mesh


func _textures(root_dir: String) -> void:
	var data := FileAccess.get_file_as_bytes(root_dir + "/build/netze/stoffe.bin")
	var size := int(sqrt(data.size() / 64.0))
	var layers: Array[Image] = []
	for i in 16:
		var img := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data.slice(i * size * size * 4, (i + 1) * size * size * 4))
		img.generate_mipmaps()
		img.compress(Image.COMPRESS_BPTC)
		layers.append(img)
	var out := Resource.new() # Texture2DArray lässt sich ohne Grafikkarte nicht speichern; Konfekt setzt sie beim Laden zusammen
	out.set_meta("layers", layers)
	ResourceSaver.save(out, root_dir + "/models/becken/stoffe.res", ResourceSaver.FLAG_COMPRESS)
	print("models/becken/stoffe.res: ", layers.size(), " Ebenen, Format ", layers[0].get_format(), ", ", Time.get_ticks_msec(), " ms")
