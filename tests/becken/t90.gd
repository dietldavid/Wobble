extends BeckenProbe
## Wasser, Licht, Himmel und Welt des Puddingbeckens, ohne die Abschnitte.
##   werk.sh bild b90-views       die wichtigsten Blicke
##   werk.sh bild b90-satz-3      nur ein Satz Blicke, siehe sets()
##   werk.sh bild b90-formel      Höhe im Shader gegen Höhe in der Logik
##   werk.sh tempo b90-tempo      Grafikzeit je Blick und Stufe
##   werk.sh bild b90-backen-1    Texturen neu backen (scripts/becken/licht_backen.gd)

const Backen := preload("res://scripts/becken/licht_backen.gd")

var look: Lichtwelt


func loads(_nr: int) -> Array:
	Becken.first = 1
	return [99] # keinen Abschnitt


func spots() -> Array:
	return [
		{"name": "start_fest", "at": Vector3(0, 90.5, 14), "solid": true, "mood": "1"},
		{"name": "start_fluessig", "at": Vector3(0, 90.5, 14), "pitch": -0.2, "solid": false, "mood": "1", "dive": true},
		{"name": "unten", "at": Vector3(0, 82, -20), "pitch": 0.1, "solid": false, "mood": "2", "dive": true},
	]


func sets() -> Array:
	return [
		spots(),
		[ # 1: Buckel, dünne Haut, Löcher, Band
			{"name": "buckel", "at": Vector3(0, 90.5, -30), "solid": true, "mood": "1", "with": "buckel"},
			{"name": "duenn", "at": Vector3(0, 90.5, -30), "solid": true, "mood": "1", "with": "duenn"},
			{"name": "loch", "at": Vector3(0, 90.5, -30), "solid": true, "mood": "1", "with": "loch"},
			{"name": "zimmer", "cam": Vector3(12, 93, -26), "look": Vector3(0, 88, -40), "near": Vector3(0, 90.5, -30), "solid": false, "mood": "1", "with": "zimmer"},
			{"name": "zimmer_fest", "cam": Vector3(12, 93, -26), "look": Vector3(0, 88, -40), "near": Vector3(0, 90.5, -30), "solid": true, "mood": "1", "with": "zimmer"},
			{"name": "band", "cam": Vector3(6, 101, -26), "look": Vector3(0, 94, -40), "near": Vector3(0, 90.5, -10), "solid": false, "mood": "1", "with": "band"},
			{"name": "band_fest", "cam": Vector3(6, 101, -26), "look": Vector3(0, 94, -40), "near": Vector3(0, 90.5, -10), "solid": true, "mood": "1", "with": "band"},
		],
		[ # 2: Wasser von allen Seiten
			{"name": "a1", "at": Vector3(0, 90.5, 14), "solid": true, "mood": "1"},
			{"name": "a2", "cam": Vector3(3, 91.6, -30), "look": Vector3(-3, 90.0, -46), "near": Vector3(0, 90.5, -36), "solid": true, "mood": "1", "with": "fels"},
			{"name": "a3", "at": Vector3(0, 90.5, 14), "pitch": -0.2, "solid": false, "mood": "1", "dive": true},
			{"name": "a4", "at": Vector3(0, 80, -40), "pitch": 0.1, "solid": false, "mood": "2", "dive": true},
			{"name": "a5", "cam": Vector3(0, 80, -40), "look": Vector3(-4, 92, -54), "near": Vector3(0, 81, -46), "solid": false, "mood": "2", "dive": true},
			{"name": "a6", "cam": Vector3(0, 90.02, -40), "look": Vector3(-1, 89.8, -56), "near": Vector3(0, 88.5, -46), "solid": false, "mood": "3", "dive": true},
		],
		[ # 3: Stimmungen
			{"name": "m4", "cam": Vector3(8, 93, -350), "look": Vector3(0, 88, -420), "near": Vector3(0, 90, -360), "solid": false, "mood": "4", "dive": true},
			{"name": "m5", "at": Vector3(0, 34, -1000), "pitch": 0.05, "solid": false, "mood": "5", "dive": true},
			{"name": "m7", "at": Vector3(0, 34, -1100), "pitch": 0.15, "solid": false, "mood": "7", "dive": true},
			{"name": "m8", "cam": Vector3(0, 47, -1400), "look": Vector3(0, 46, -1460), "near": Vector3(0, 42, -1412), "solid": false, "mood": "8"},
			{"name": "m9", "cam": Vector3(0, 60, -1900), "look": Vector3(0, 62, -1960), "near": Vector3(0, 41, -1910), "solid": true, "mood": "9"},
			{"name": "m10", "cam": Vector3(0, 48, -1985), "look": Vector3(6, 54, -2040), "near": Vector3(0, 41, -1996), "solid": false, "mood": "10"},
		],
		[ # 4: große Welt, die drei Pflichtblicke zuerst
			{"name": "w1", "cam": Vector3(0, 96, 24), "look": Vector3(0, 93, -100), "near": Vector3(0, 90.5, 14), "solid": true, "mood": "1"},
			{"name": "w2", "cam": Vector3(0, 95, -398), "look": Vector3(0, 60, -700), "near": Vector3(0, 90.5, -390), "solid": false, "mood": "4", "dive": true},
			{"name": "w3", "cam": Vector3(0, 68, -1985), "look": Vector3(0, 260, -1100), "near": Vector3(0, 41, -1990), "solid": false, "mood": "9"},
			{"name": "w4", "cam": Vector3(-26, 101, -366), "look": Vector3(4, 88, -412), "near": Vector3(0, 90.5, -380), "solid": true, "mood": "3"},
			{"name": "w5", "cam": Vector3(-420, 170, -560), "look": Vector3(60, 60, -240), "near": Vector3(0, 90.5, -330), "solid": true, "mood": "3"},
			{"name": "w6", "cam": Vector3(0, 74, -30), "look": Vector3(70, 72, -120), "near": Vector3(0, 74, -40), "solid": false, "mood": "2", "dive": true},
		],
		[ # 5: Kippen und Auftauchen
			{"name": "k1", "at": Vector3(0, 90.5, -30), "solid": true, "mood": "1", "tip": 0.18},
			{"name": "k2", "at": Vector3(0, 90.5, -30), "solid": true, "mood": "1", "aim": 0.85},
			{"name": "k3", "at": Vector3(0, 90.5, -30), "solid": false, "mood": "1", "dive": true, "tip": 0.2},
			{"name": "k4", "at": Vector3(0, 90.5, -30), "solid": false, "mood": "1", "dive": true, "tip": 0.55},
			{"name": "k5", "at": Vector3(0, 82, -30), "pitch": 0.2, "solid": false, "mood": "2", "dive": true, "aim": 0.85},
			{"name": "k6", "at": Vector3(0, 90.5, -30), "solid": false, "mood": "1", "dive": true, "lens": 0.5},
			{"name": "k7", "at": Vector3(0, 90.5, -30), "solid": true, "mood": "1", "waves": true},
		],
	]


# --- Aufstellen ---

var _extras: Array[Node] = []


## Beispiele für die Sonderformen des Meers.
func _extra(what: String) -> void:
	var sea := b.sea_high
	sea.bumps.clear()
	sea.bump_speed.clear()
	sea.thin.clear()
	sea.round_holes.clear()
	sea.holes.clear()
	sea.dry.clear()
	for n in _extras:
		n.queue_free()
	_extras.clear()
	match what:
		"fels":
			_extras.append(Kit.candy(b, Kit.sphere(1.1), Color(0.95, 0.3, 0.45), Vector3(2.2, 90.2, -36.5)))
			_extras.append(Kit.candy(b, Kit.sphere(0.5), Color(0.3, 0.75, 0.6), Vector3(-1.8, 90.1, -35.0)))
		"buckel":
			sea.bumps.append(Vector4(1.0, -44.0, 9.0, 3.4))
			sea.bump_speed.append(Vector3(3, 0, 6))
		"duenn":
			sea.thin.append(Vector4(-4.0, -36.0, 3.2, 0.0))
			sea.thin.append(Vector4(4.0, -37.0, 3.2, 0.5))
			sea.thin.append(Vector4(0.0, -44.0, 3.6, 1.0))
		"loch":
			sea.round_holes.append(Vector3(-3.0, -37.0, 2.6))
			sea.holes.append(Rect2(2, -40, 4, 3))
		"zimmer":
			sea.dry.append(AABB(Vector3(-6, 80, -46), Vector3(12, 14, 12)))
			var r := Meer.room(Vector3(12, 5, 12), sea.solid)
			r.position = Vector3(0, 87, -40)
			b.add_child(r)
			_extras.append(r)
		"band":
			var track := Bahn.new([[Vector3(-14, 97, -34), 3.0], [Vector3(0, 94.5, -40), 3.5], [Vector3(14, 91, -44), 3.0]])
			var mesh := track.ribbon(func(k: float, s: float) -> Vector2: return Vector2(k * track.half(s), 0.0), 16)
			_extras.append(Meer.flow_band(b, mesh, 9.0, 3.2))


func _set_up(s: Dictionary) -> void:
	look = b.look as Lichtwelt
	b.hud.visible = s.get("hud", false)
	if s.get("dive", false) != (p.form != null):
		p.become(DiveForm.new(p) if s.get("dive", false) else null)
	if s.has("mood"):
		look.mood(s.mood, 0.0)
	if s.has("solid") and b.is_solid() != s.solid:
		b.settle(s.solid)
	_extra(s.get("with", ""))
	await super(s)


func views(_id := "") -> void:
	await _shoot(spots())


func satz() -> void:
	await _shoot(sets()[arg(0)])


func _shoot(list: Array) -> void:
	for s: Dictionary in list:
		await _set_up(s)
		var sea := b.sea_high if b.sea_high.global_position.distance_to(p.global_position) < 260.0 else b.sea_low
		if s.has("tip"):
			Meer.tip_world(not sea.solid, p.global_position)
			await t._wait(s.tip)
		if s.has("waves"):
			Waves.add(p.global_position + Vector3(0, -0.5, -1), 1.3, true)
			Waves.add(p.global_position + Vector3(7, -0.5, -14), 1.3, false)
			await t._wait(0.55)
		sea.aim = s.get("aim", 0.0)
		if s.has("lens"):
			look.dive._dry = s.lens
		await t._shot("b90_%s" % s.name)
		b.camera.stage = Callable()


# --- Formel ---

## Höhe der Oberfläche: Shader gegen Logik, fest und flüssig, mit Wogen, Buckeln und Stampfwellen.
func formel() -> void:
	p.frozen = true
	var sea := b.sea_high
	var size := 160
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/becken/meer_formel.gdshader")
	var rect := ColorRect.new()
	rect.size = Vector2(size, size)
	rect.material = mat
	var view := SubViewport.new()
	view.size = Vector2i(size, size)
	view.use_hdr_2d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(rect)
	add_child(view)
	Waves.register(mat)
	for solid: bool in [false, true]:
		if not solid:
			b.settle(false)
			sea.swell(Vector3(-6, 90, 4), 3.0)
			sea.swell(Vector3(8, 90, -7), 2.0)
			sea.bumps.assign([Vector4(3, -4, 9, 3.2), Vector4(-9, 8, 6, 1.5)])
			await t._wait(0.7)
		else: # Wogen bleiben beim Festwerden stehen
			sea.turn(true, Vector3.ZERO)
			sea._front.z = 99999.0
		Waves.add(Vector3(2, 90, -3), 1.2, true)
		await t._wait(0.5)
		get_tree().paused = true
		await get_tree().process_frame
		await get_tree().process_frame
		for key: String in ["base_y", "sway", "swell", "swell_count", "swell_width", "bump", "bump_count"]:
			mat.set_shader_parameter(key, sea._mats[1 if solid else 0].get_shader_parameter(key))
		mat.set_shader_parameter("solid", 1.0 if solid else 0.0)
		Waves.set_process(false)
		Waves.upload(0.0)
		if not solid: # ohne Zwischenbild der Interpolation
			var list := PackedVector4Array()
			list.resize(Sea.SWELLS)
			for i in sea.swells.size():
				var w := sea.swells[i]
				list[i] = Vector4(w.origin.x, w.origin.z, w.radius_at(w.age), w.height_at(w.age))
			mat.set_shader_parameter("swell", list)
		for i in 3:
			await RenderingServer.frame_post_draw
		var img := view.get_texture().get_image()
		var worst := 0.0
		var tall := 0.0
		for y in size:
			for x in size:
				var at := Vector3((x + 0.5) / size * 40.0 - 20.0, 90, (y + 0.5) / size * 40.0 - 20.0)
				var want := (sea.skin.height(at) if solid else sea.level(at)) - 90.0
				worst = maxf(worst, absf(img.get_pixel(x, y).r - want))
				tall = maxf(tall, want)
		ok("Meer %s: Shader = Logik, unter 5 mm" % ("fest" if solid else "flüssig"), worst < 0.005, "%.5f m bei Höhen bis %.2f m" % [worst, tall])
		Waves.set_process(true)
		get_tree().paused = false
	Waves.unregister(mat)


## Ein Buckel trägt Klecks mit, Löcher tragen nicht, das Zimmer hat seinen eigenen Pegel.
func regeln() -> void:
	b.settle(true)
	var sea := b.sea_high
	p.place(Vector3(0, 90.4, -30))
	await t._wait(0.6)
	sea.bumps.assign([Vector4(0, -30, 9, 3.0)])
	sea.bump_speed.assign([Vector3(6, 0, 0)])
	var x := p.global_position.x
	for i in 60:
		sea.bumps[0].x += 6.0 / 120.0
		await tick()
	ok("Buckel hebt und trägt Klecks", p.global_position.x - x > 2.5 and p.global_position.y > 92.8, "%.2f m weiter, Höhe %.2f" % [p.global_position.x - x, p.global_position.y])
	sea.bumps.clear()
	sea.bump_speed.clear()
	sea.round_holes.assign([Vector3(20, -30, 2.0)])
	ok("rundes Loch trägt nicht", sea.skin.edge_distance(Vector3(20.5, 90, -30)) < 0.0 and sea.skin.edge_distance(Vector3(23, 90, -30)) > 0.0)
	sea.round_holes.clear()
	_extra("zimmer")
	var r := _extras[0] as Meer
	b.settle(false)
	await t._wait(0.1)
	ok("Zimmer: große Schüssel ist hier trocken", sea.depth(Vector3(0, 86, -40)) < 0.0 and Sea.near(Vector3(0, 86, -40)) == r)
	ok("Zimmer: eigenes Wasser", absf(r.depth(Vector3(0, 86, -40)) - 1.0) < 0.2, r.depth(Vector3(0, 86, -40)))
	r.position.y += 1.5
	ok("Pegel wandert", absf(r.depth(Vector3(0, 86, -40)) - 2.5) < 0.2, r.depth(Vector3(0, 86, -40)))
	Meer.tip_world(true, Vector3.ZERO)
	ok("Zimmer kippt mit", r.solid and sea.solid and b.sea_low.solid)
	p.place(Vector3(0, 89.2, -40))
	await t._wait(0.5)
	ok("steht auf dem Zimmerpudding", p.grounded and p.surface == r.skin, p.global_position)
	p.place(Vector3(0, 90.5, 0))
	await t._wait(0.2)
	_extra("")


# --- Grafikzeit ---

## Zeit der Grafikkarte je Bild in Millisekunden, gemessen vom RenderingServer.
func gpu_time(frames := 40) -> float:
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	for i in 6:
		await get_tree().process_frame
	var times: Array[float] = []
	for i in frames:
		await get_tree().process_frame
		times.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
	times.sort()
	return times[int(times.size() * 0.4)]


func tempo() -> void:
	for q: int in [2, 0]:
		WorldLook.quality = q
		b.look.apply_quality()
		for s: Dictionary in spots():
			await _set_up(s)
			var ms := await gpu_time()
			print("  Stufe %d  %s: Grafik %.2f ms, %d Aufrufe, %.2f Mio. Dreiecke" % [q, s.name, ms,
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
			b.camera.stage = Callable()


## Was kostet welcher Teil? Schaltet am ersten Blick nacheinander Dinge ab.
func kosten() -> void:
	await _set_up(spots()[arg(0)])
	var env := b.look.env
	var full := await gpu_time()
	print("  alles: %.2f ms" % full)
	var tests := {
		"SSAO": func(on: bool) -> void: env.ssao_enabled = on,
		"Leuchten": func(on: bool) -> void: env.glow_enabled = on,
		"Tiefenschärfe": func(on: bool) -> void: b.look._attributes.dof_blur_far_enabled = on,
		"Schatten": func(on: bool) -> void: b.look.sun.shadow_enabled = on,
		"Meer": func(on: bool) -> void:
			b.sea_high.visible = on
			b.sea_low.visible = on,
		"Welt": func(on: bool) -> void:
			for n in b.get_children():
				if n is Etagere:
					n.set_process(on)
					(n as Etagere).visible = on,
		"Himmel": func(on: bool) -> void: env.background_mode = Environment.BG_SKY if on else Environment.BG_COLOR,
		"MSAA": func(on: bool) -> void: get_viewport().msaa_3d = Viewport.MSAA_4X if on else Viewport.MSAA_DISABLED,
	}
	for key: String in tests:
		tests[key].call(false)
		var ms := await gpu_time()
		print("  ohne %s: %.2f ms, kostet %.2f ms" % [key, ms, full - ms])
		tests[key].call(true)
	for key: String in ["Meer", "Welt", "SSAO", "Leuchten", "MSAA", "Schatten", "Himmel"]: # nacheinander alles weg
		tests[key].call(false)
		print("  dann auch ohne %s: %.2f ms" % [key, await gpu_time()])

# --- Backen ---

func backen() -> void:
	var oven := Backen.new()
	add_child(oven)
	await oven.bake(arg(0))
