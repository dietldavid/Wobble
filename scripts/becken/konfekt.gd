class_name Konfekt
## Gebackene Modelle und Gelände aus models/becken/ einsetzen. Erzeugt werden sie von tools/baecker
## (Anleitung: tools/baecker/LIESMICH.md). Alles teilt sich zwei Materialien; Farbe und Stoff stecken im Netz.
##
## opt für model, body und scatter:
##   tint (Color) Farbe der einfärbbaren Stellen (ohne: die Grundfarbe des Modells)     glow (0..1) leuchtet von innen
##   scale (float oder Vector3), turn (rad um Y oder Vector3), xform (Transform3D statt pos)
##   shadow (false = wirft keinen), far (Meter, ab da unsichtbar)
##   sway (m) wiegt sich, weicht Klecks und Druckwellen aus    wobble (0..1) zittert wie Gelee
##   on_wave (0..1) und base_y: reitet auf der Puddinghaut     fade (m) wird nahe der Kamera löchrig

const DIR := "res://models/becken/"
const LIVING := ["sway", "wobble", "on_wave", "fade"] ## braucht das Material, das Punkte bewegt
const LOOK := ["tint", "glow", "flash", "sway", "wobble", "on_wave", "base_y", "fade", "tall"]
const TILE := 24.0 ## Kantenlänge der Kacheln beim Streuen

static var _files := {}
static var _mats: Array[ShaderMaterial] = []


## Gemeinsames Material: 0 starr, 1 beweglich.
static func material(living := false) -> ShaderMaterial:
	if _mats.is_empty():
		var tex := Texture2DArray.new()
		tex.create_from_images((load(DIR + "stoffe.res") as Resource).get_meta("layers"))
		for shader: Shader in [preload("res://shaders/becken/konfekt.gdshader"), preload("res://shaders/becken/konfekt_lebendig.gdshader")]:
			var m := ShaderMaterial.new()
			m.shader = shader
			m.set_shader_parameter("struktur", tex)
			_mats.append(m)
		Waves.register(_mats[1]) # bleibt angemeldet, weil sich viele Knoten das Material teilen
	return _mats[1 if living else 0]


static func has(name: String) -> bool:
	return ResourceLoader.exists(DIR + name + ".res")


## Ein Modell. Nachträglich ändern mit look().
static func model(parent: Node, name: String, pos := Vector3.ZERO, opt := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh(name)
	_place(mi, pos, opt)
	look(mi, opt)
	parent.add_child(mi)
	return mi


static func mesh(name: String) -> ArrayMesh:
	return _file(name) as ArrayMesh


## Aussehen setzen oder ändern: tint, glow, flash, sway, wobble, on_wave, base_y, fade.
static func look(node: GeometryInstance3D, opt: Dictionary) -> void:
	var living := node.material_override != null and node.material_override == material(true)
	for key: String in LIVING:
		if opt.get(key, 0.0) and not living:
			living = true
			var m := (node as MeshInstance3D).mesh if node is MeshInstance3D else (node as MultiMeshInstance3D).multimesh.mesh
			node.set_instance_shader_parameter("tall", maxf(m.get_aabb().end.y, 0.1))
	var m0 := (node as MeshInstance3D).mesh if node is MeshInstance3D else (node as MultiMeshInstance3D).multimesh.mesh
	if node.material_override == null and not opt.has("tint") and m0.has_meta("tint"):
		node.set_instance_shader_parameter("tint", m0.get_meta("tint"))
	node.material_override = material(living)
	for key: String in LOOK:
		if opt.has(key) and (living or key in ["tint", "glow", "flash"]):
			node.set_instance_shader_parameter(key, opt[key])
	if opt.has("shadow"):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if opt.shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if opt.has("far"):
		node.visibility_range_end = opt.far
		node.visibility_range_end_margin = opt.far * 0.1


## Fester Körper mit Modell. opt zusätzlich: layer (Ebenen), hull (true = einfache Hülle statt genauer Form)
static func body(parent: Node, name: String, pos := Vector3.ZERO, opt := {}) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = name
	b.collision_layer = opt.get("layer", Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA)
	b.collision_mask = 0
	_place(b, pos, opt)
	var size := b.scale
	b.scale = Vector3.ONE # Körper vertragen keine Skalierung, die Form darin schon
	var plain := opt.duplicate()
	for key: String in ["turn", "xform"]:
		plain.erase(key)
	plain.scale = size
	model(b, name, Vector3.ZERO, plain)
	var col := CollisionShape3D.new()
	col.shape = hull(name) if opt.get("hull", false) else shape(name)
	col.scale = size
	b.add_child(col)
	parent.add_child(b)
	return b


## Viele gleiche Modelle, z. B. mit spots(). In Kacheln geteilt, damit Sichtprüfung, LOD und far greifen.
## opt zusätzlich: tints (Array[Color], zufällig verteilt), tile (Kantenlänge in m)
static func scatter(parent: Node, name: String, spots_: Array[Transform3D], opt := {}) -> Node3D:
	var holder := Node3D.new()
	holder.name = name + "_streu"
	var tiles := {}
	var size: float = opt.get("tile", TILE)
	for at in spots_:
		var key := Vector3i((at.origin / size).floor())
		if not tiles.has(key):
			tiles[key] = []
		tiles[key].append(at)
	var tints: Array = opt.get("tints", [])
	var plain := opt.duplicate()
	plain.shadow = opt.get("shadow", false)
	for key: Vector3i in tiles:
		var list: Array = tiles[key]
		var mid := (Vector3(key) + Vector3.ONE * 0.5) * size
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = not tints.is_empty()
		mm.mesh = mesh(name)
		mm.instance_count = list.size()
		for i in list.size():
			var at: Transform3D = list[i]
			at.origin -= mid
			mm.set_instance_transform(i, at)
			if tints:
				var c := (tints[hash(at.origin) % tints.size()] as Color).srgb_to_linear()
				mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, 1.0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = mid
		look(mi, plain)
		holder.add_child(mi)
	parent.add_child(holder)
	return holder


## Gelände mit Kollision (Wände und Kamera). opt: pos, layer, solid (false = nur Bild), shadow, fade
static func land(parent: Node, name: String, opt := {}) -> Node3D:
	var holder := StaticBody3D.new()
	holder.name = name
	holder.position = opt.get("pos", Vector3.ZERO)
	holder.collision_layer = opt.get("layer", Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA)
	holder.collision_mask = 0
	var file := _file(name)
	for m: ArrayMesh in file.get_meta("tiles", []):
		var mi := MeshInstance3D.new()
		mi.mesh = m
		look(mi, opt)
		holder.add_child(mi)
	if opt.get("solid", true):
		for s: Shape3D in file.get_meta("shapes", []):
			var col := CollisionShape3D.new()
			col.shape = s
			holder.add_child(col)
	parent.add_child(holder)
	return holder


## Streupunkte eines Geländes, in dessen Koordinaten. share = Anteil 0..1
static func spots(name: String, list: String, share := 1.0) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var f: PackedFloat32Array = (_file(name).get_meta("spots", {}) as Dictionary).get(list, PackedFloat32Array())
	if f.is_empty():
		push_warning("Konfekt: %s hat keine Streupunkte %s" % [name, list])
	for i in int(f.size() / 12.0 * share):
		var k := i * 12
		out.append(Transform3D(Vector3(f[k], f[k + 1], f[k + 2]), Vector3(f[k + 3], f[k + 4], f[k + 5]), Vector3(f[k + 6], f[k + 7], f[k + 8]), Vector3(f[k + 9], f[k + 10], f[k + 11])))
	return out


## Benannte Stelle eines Modells oder Geländes.
static func point(name: String, key: String) -> Transform3D:
	var all: Dictionary = _file(name).get_meta("points", {})
	if not all.has(key):
		push_warning("Konfekt: %s hat keinen Punkt %s, nur %s" % [name, key, all.keys()])
	return all.get(key, Transform3D.IDENTITY)


## Genaue Form für feste Körper.
static func shape(name: String) -> Shape3D:
	return _file(name).get_meta("shape") if _file(name).has_meta("shape") else hull(name)


## Einfache Hülle, auch für bewegte Körper (RigidBody3D).
static func hull(name: String) -> Shape3D:
	return _file(name).get_meta("hull") if _file(name).has_meta("hull") else BoxShape3D.new()


static func _place(node: Node3D, pos: Vector3, opt: Dictionary) -> void:
	node.position = pos
	if opt.has("turn"):
		node.rotation = opt.turn if opt.turn is Vector3 else Vector3(0, opt.turn, 0)
	if opt.has("scale"):
		node.scale = opt.scale if opt.scale is Vector3 else Vector3.ONE * float(opt.scale)
	if opt.has("xform"):
		node.transform = opt.xform


static func _file(name: String) -> Resource:
	if not _files.has(name):
		if has(name):
			_files[name] = load(DIR + name + ".res")
		else:
			push_error("Konfekt: Modell %s fehlt. Backen mit: bash tools/werk.sh backen <bereich> %s" % [name, name])
			var box := BoxMesh.new() # sichtbarer Ersatz
			_files[name] = Kit.uncolored(box)
	return _files[name]
