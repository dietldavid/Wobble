extends SceneTree
## Bilder gebackener Modelle im Licht des Spiels: je Modell zwei Ansichten auf einem Bogen shots/schau.png.
##   bash tools/werk.sh schau kirsche donut       zwei Modelle
##   … bild=meins       anderer Dateiname          … wasser          unter Wasser
##   … stimmung=8       Licht eines Abschnitts     … einzeln         große Zellen
##   … tint=#ff4488     einfärbbare Stellen        … name:sway=0.2   Werte für Konfekt.model
##   … land=riff kamera=20,12,30 blick=0,4,0       ein Gelände, mehrere kamera/blick-Paare möglich
##   … streu=liste:modell[:sway[:#farbe+#farbe]]  Streupunkte besetzen       … tempo   Bildrate mitmessen

var _look: Node3D ## Lichtwelt; hier dynamisch geladen, weil die Autoloads beim Übersetzen dieses Skripts noch fehlen
var _konfekt: GDScript
var _cam := Camera3D.new()
var _names: Array[String] = []
var _opt := {}
var _set := {}


func _initialize() -> void:
	(load("res://scripts/core/controls.gd") as GDScript).call("away", "1600x900")
	for a in OS.get_cmdline_user_args():
		if a.contains(":") and not a.begins_with("streu="):
			var part := a.split(":")
			_names.append(part[0])
			_set[part[0]] = {part[1].get_slice("=", 0): part[1].get_slice("=", 1).to_float()}
		elif a.contains("="):
			var key := a.get_slice("=", 0)
			_opt[key] = _opt.get(key, []) + [a.get_slice("=", 1)]
		elif a in ["wasser", "einzeln", "tempo"]:
			_opt[a] = true
		else:
			_names.append(a)
	_run.call_deferred()


func _run() -> void:
	create_timer(45.0).timeout.connect(quit) # falls ein Skriptfehler dazwischenkommt
	var light := load("res://scripts/becken/lichtwelt.gd") as GDScript
	if light and light.can_instantiate():
		_look = light.new()
	else: # gerade in Arbeit: ersatzweise das Licht der alten Level
		print("lichtwelt.gd lädt nicht, nehme WorldLook")
		_look = (load("res://scripts/world/world_look.gd") as GDScript).new("himmel")
	_konfekt = load("res://scripts/becken/konfekt.gd")
	root.add_child(_look)
	if _look.has_method("mood"):
		_look.mood(_opt.get("stimmung", ["1"])[0], 0.0)
	root.add_child(_cam)
	for layer: CanvasLayer in root.find_children("*", "CanvasLayer", true, false): # Blende des Spiels
		layer.visible = false
	_cam.fov = 40
	_cam.make_current()
	if _opt.has("land"):
		await _land()
	else:
		await _sheet()
	quit()


func _vec(s: String) -> Vector3:
	var f := s.split_floats(",")
	return Vector3(f[0], f[1], f[2])


func _under(sea_level: float) -> void:
	_look.set_process(false)
	if _look.has_method("mood"):
		_look.under = 1.0
		_look._show()
	RenderingServer.global_shader_parameter_set("wasser_hoehe", sea_level)
	RenderingServer.global_shader_parameter_set("wasser_klar", 1.0)
	RenderingServer.global_shader_parameter_set("sonne_richtung", _look.sun.global_basis.z)


func _shot() -> Image:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _save(img: Image) -> void:
	var file := "res://shots/%s.png" % _opt.get("bild", ["schau"])[0]
	img.save_png(file)
	print(file)


func _sheet() -> void:
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(400, 400)
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color(0.98, 0.84, 0.55)
	ground.roughness = 0.6
	var base := MeshInstance3D.new()
	base.mesh = floor_mesh
	base.material_override = ground
	_look.add_child(base)
	var cols := 2 if _opt.has("einzeln") else clampi(ceili(sqrt(_names.size() * 1.6)), 2, 5)
	var cell := Vector2i((1920 / cols) / 2 * 2, 900 / cols if _opt.has("einzeln") else 700 / cols + 60)
	var rows := ceili(float(_names.size()) / cols)
	var sheet := Image.create(cell.x * cols, cell.y * rows, false, Image.FORMAT_RGB8)
	if _opt.has("wasser"):
		_under(14.0)
	for i in 20:
		await process_frame
	for i in _names.size():
		var opt := {"tint": Color(_opt.tint[0])} if _opt.has("tint") else {}
		opt.merge(_set.get(_names[i], {}), true)
		var mi: MeshInstance3D = _konfekt.model(_look, _names[i], Vector3.ZERO, opt)
		var box := mi.mesh.get_aabb()
		mi.position.y = maxf(-box.position.y, 0.0)
		var mid := box.get_center() + mi.position
		var r := box.size.length() * 0.5
		for view in 2:
			var dir := Vector3(0.45, 0.42, 1.0).normalized() if view == 0 else Vector3(-1.0, 0.3, -0.55).normalized()
			_cam.look_at_from_position(mid + dir * r * 2.9, mid)
			var img := await _shot()
			var part := Vector2i(cell.x / 2, cell.y)
			var w := int(img.get_height() * float(part.x) / part.y)
			img = img.get_region(Rect2i((img.get_width() - w) / 2, 0, w, img.get_height()))
			img.resize(part.x, part.y, Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, part), Vector2i((i % cols) * cell.x + view * part.x, (i / cols) * cell.y))
		mi.free()
	_save(sheet)


func _land() -> void:
	var file: String = _opt.land[0]
	_konfekt.land(_look, file)
	for pair: String in _opt.get("streu", []):
		var part := pair.split(":")
		var opt := {"far": 90.0, "sway": part[2].to_float() if part.size() > 2 else 0.0}
		if part.size() > 3:
			opt.tints = Array(part[3].split("+")).map(func(c: String) -> Color: return Color(c))
		_konfekt.scatter(_look, part[1], _konfekt.spots(file, part[0]), opt)
	if _opt.has("wasser"):
		_under(float(_opt.get("pegel", [24.0])[0]))
	elif _opt.has("pegel"):
		_look.set_process(false)
		RenderingServer.global_shader_parameter_set("wasser_hoehe", float(_opt.pegel[0]))
		RenderingServer.global_shader_parameter_set("wasser_klar", 1.0)
	_cam.fov = 60
	for i in 20:
		await process_frame
	var shots: Array[Image] = []
	var cams: Array = _opt.get("kamera", ["30,20,40"])
	for i in cams.size():
		_cam.look_at_from_position(_vec(cams[i]), _vec(_opt.get("blick", ["0,0,0"])[mini(i, _opt.get("blick", [""]).size() - 1)]))
		if _opt.has("tempo"):
			await _shot()
			var t := Time.get_ticks_usec()
			for k in 200:
				await process_frame
			var ms := (Time.get_ticks_usec() - t) / 200000.0
			print("%.2f ms (%d FPS), %d Zeichenaufrufe, %d Dreiecke" % [ms, 1000.0 / ms, root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
				root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
		shots.append(await _shot())
	var cols := 1 if shots.size() == 1 else 2
	var size := Vector2i(1600, 900) if cols == 1 else Vector2i(960, 540)
	var sheet := Image.create(size.x * cols, size.y * ceili(float(shots.size()) / cols), false, Image.FORMAT_RGB8)
	for i in shots.size():
		shots[i].resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		shots[i].convert(Image.FORMAT_RGB8)
		sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, size), Vector2i((i % cols) * size.x, (i / cols) * size.y))
	_save(sheet)
