class_name BeckenProbe
extends Proben
## Grundlage der Testläufe im Puddingbecken: t01.gd bis t10.gd je Abschnitt, t00.gd fürs ganze Level.
## Aufruf: bash tools/werk.sh bot b03-weg-1. b03 = Abschnitt 3, weg = Funktion, der Rest über arg(0) …
## b03-views und b03-tempo benutzen spots(). Endung -bild: mit Fenster und Bilderfolge (werk.sh bild).

var b: Becken
var through := false ## Teil eines ganzen Durchlaufs (t00.gd): nicht versetzen, sondern hinlaufen


## Welche Abschnitte dieser Test lädt; leer = alle.
func loads(nr: int) -> Array:
	return [nr] if not t._group.contains("-seite-") else [maxi(nr - 1, 1), nr, nr + 1]


## Orte für Bilder und Bildrate. Aus Klecks' Sicht: {name, at (Füße), yaw, pitch, solid, wait}
## oder mit freier Kamera: {name, cam, look, solid, wait}
func spots() -> Array:
	return []


func arg(i: int, other := 0) -> int:
	return t._group.get_slice("-", i + 2).to_int() if t._group.get_slice_count("-") > i + 2 else other


func grade(level_of_care: int) -> void:
	Balance.level = level_of_care
	Game.data.options.difficulty = level_of_care


func nr() -> int:
	return t._group.substr(1, 2).to_int()


# --- Bilder und Bildrate ---

## Alle Blickpunkte, oder nur die genannten: b05-views-8-10
func views(_id := "") -> void:
	var only: PackedStringArray = (t._group as String).split("-").slice(2)
	var list := spots()
	for i in list.size():
		if only and not str(i) in only:
			continue
		var s: Dictionary = list[i]
		await _set_up(s)
		await t._shot("b%02d_%s" % [nr(), s.name])
		b.camera.stage = Callable()


func _set_up(s: Dictionary) -> void:
	if s.has("solid") and b.is_solid() != s.solid:
		b.settle(s.solid)
	if s.has("at"):
		p.place(s.at)
		p.invincible = 0.0
		b.camera.yaw = s.get("yaw", 0.0)
		b.camera.pitch = s.get("pitch", Tuning.CAM_PITCH)
		b.camera.snap()
		b.camera._idle = 0.0
	else:
		if s.has("near"): # Klecks weckt den Abschnitt, die Kamera steht frei
			p.place(s.near)
		b.camera.stage = func(_d: float) -> Transform3D: return Transform3D(Basis.IDENTITY, s.cam).looking_at(s.look, Vector3.UP)
		b.camera._mix = 1.0
	await t._wait(float(s.get("wait", 1.0)))


func film(every := 1.2, most := 24) -> void:
	for i in most:
		await t._wait(every)
		await t._shot("b%02d_%s_%02d" % [nr(), t._group.get_slice("-", 1), i])


## Bildrate bei 1920x1080. b01-tempo misst mit dem Sicherheitsnetz Schaerfe, b01-tempo-0 ohne.
func tempo() -> void:
	(load("res://scripts/world/schaerfe.gd") as GDScript).set("on", arg(0, 1) == 1)
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var all: Array[float] = []
	var worst := 0.0
	for s: Dictionary in spots():
		await _set_up(s)
		var times: Array[float] = []
		var gpu: Array[float] = []
		var sums := [0.0, 0.0, 0.0]
		var ticks := Engine.get_physics_frames()
		var last := Time.get_ticks_usec()
		for i in 120:
			p.invincible = 1.0
			if s.has("at"):
				b.camera.yaw += 0.02
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
			sums[0] += RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
			sums[1] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			sums[2] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		ticks = Engine.get_physics_frames() - ticks
		b.camera.stage = Callable()
		all.append_array(times)
		times.sort()
		gpu.sort()
		worst = maxf(worst, gpu[117])
		print("  %s: Bild %.1f ms, langsamste 2 %% %.1f ms | Grafikkarte %.1f, Zeichnen %.1f, _process %.1f, Physik %.1f (%.1f Schritte je Bild) | %d Aufrufe, %.2f Mio. Dreiecke | %s" % [s.name, times[60], times[117],
				gpu[60], sums[0] / 120, sums[1] / 120, sums[2] / 120, ticks / 120.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, _pipelines()])
	all.sort()
	var mean: float = all.reduce(func(x: float, y: float) -> float: return x + y) / all.size()
	var slow := all[int(all.size() * 0.98)]
	ok("60 FPS bei 1920x1080", slow < 16.7, "im Mittel %.0f FPS, langsamste 2 %% %.1f ms, Grafikkarte höchstens %.1f ms, innere Auflösung zuletzt %.2f" % [1000.0 / mean, slow, worst, get_viewport().scaling_3d_scale])


## Misst die Bildrate, während der Testspieler den Abschnitt wirklich spielt: werk.sh tempo b08-lauf-1
func lauf() -> void:
	(load("res://scripts/world/schaerfe.gd") as GDScript).set("on", true)
	var m := Messung.new()
	add_child(m)
	var fight: bool = (get_script() as Script).resource_path.get_file() in ["t06.gd", "t10.gd"] # beide Wege gibt es überall, sonst aber nur geerbt
	var over := [false]
	(func() -> void:
		await call("klug" if fight else "weg")
		over[0] = true).call()
	var from := Time.get_ticks_msec()
	while not over[0] and Time.get_ticks_msec() - from < 62000: # eine Minute genügt, der Bosskampf dauert länger
		await get_tree().process_frame
	m.report(self)


class Messung extends Node:
	var times: Array[float] = []
	var gpu: Array[float] = []
	var slow: Array[String] = [] ## die langsamsten Sekunden und wo Klecks dabei war
	var _last := 0
	var _part: Array[float] = []
	var _low := 1.0
	var _view: RID

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_view = get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(_view, true)
		_last = Time.get_ticks_usec()

	func _process(_delta: float) -> void:
		var now := Time.get_ticks_usec()
		var ms := (now - _last) / 1000.0
		_last = now
		times.append(ms)
		_part.append(ms)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_view))
		_low = minf(_low, get_viewport().scaling_3d_scale)
		if _part.size() < 60:
			return
		var worst: float = _part.max()
		var mean: float = _part.reduce(func(x: float, y: float) -> float: return x + y) / _part.size()
		if mean > 15.5 or worst > 33.0:
			var p := Player.current
			slow.append("    %.0f FPS, längstes Bild %.0f ms, Grafikkarte %.1f ms bei %s" % [1000.0 / mean, worst, gpu[-1], p.global_position.snappedf(1.0) if p else Vector3.ZERO])
		_part.clear()

	func report(to: BeckenProbe) -> void:
		times.sort()
		gpu.sort()
		var mean: float = times.reduce(func(x: float, y: float) -> float: return x + y) / times.size()
		for line in slow.slice(0, 14):
			print(line)
		to.ok("60 FPS beim Spielen", times[int(times.size() * 0.98)] < 16.7, "im Mittel %.0f FPS, langsamste 2 %% %.1f ms, längstes Bild %.0f ms, Grafikkarte Mitte %.1f und Spitze %.1f ms, kleinste innere Auflösung %.2f" % [1000.0 / mean, times[int(times.size() * 0.98)], times[-1], gpu[gpu.size() / 2], gpu[int(gpu.size() * 0.98)], _low])


## Übersetzte Shader seit Start: beim Laden, beim ersten Zeichnen, im Hintergrund (bis dahin zeichnet eine langsame Universalfassung)
func _pipelines() -> String:
	return "Shader: Netze %d, Flächen %d, Zeichnen %d, Hintergrund %d, %.0f s seit Start" % [Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION), Time.get_ticks_msec() / 1000.0]


## Rechenzeit der Skripte ohne Grafik (werk.sh bot b03-rechnen): je Blick Mittel und Spitze pro Schritt in ms.
func rechnen() -> void:
	for s: Dictionary in spots():
		await _set_up(s)
		var physics: Array[float] = []
		var process: Array[float] = []
		var began := Time.get_ticks_usec()
		for i in 240:
			p.invincible = 1.0
			await get_tree().physics_frame
			physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
			process.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		var whole := (Time.get_ticks_usec() - began) / 240000.0
		b.camera.stage = Callable()
		physics.sort()
		process.sort()
		print("  %s: ein Schritt samt Bild %.2f ms | Höchstwerte: Physik %.2f ms (Spitze %.2f), _process %.2f ms (Spitze %.2f), %d Knoten" % [s.name, whole, physics[120], physics[235], process[120], process[235], Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])


## Reine Rechenzeit der Grafikkarte je Bild in ms.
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


## Was kostet welcher Teil? Schaltet beim Blick arg(0) nacheinander Dinge ab (werk.sh tempo b01-kosten-4).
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
		"Abschnitte": func(on: bool) -> void:
			for n: Node3D in b.sections.values():
				n.visible = on,
		"Himmel": func(on: bool) -> void: env.background_mode = Environment.BG_SKY if on else Environment.BG_COLOR,
		"MSAA": func(on: bool) -> void: get_viewport().msaa_3d = Viewport.MSAA_4X if on else Viewport.MSAA_DISABLED,
	}
	for key: String in tests:
		tests[key].call(false)
		var ms := await gpu_time()
		print("  ohne %s: %.2f ms, kostet %.2f ms" % [key, ms, full - ms])
		tests[key].call(true)
	for key: String in ["Meer", "Abschnitte", "Welt", "SSAO", "Leuchten", "MSAA", "Schatten", "Himmel"]: # nacheinander alles weg
		tests[key].call(false)
		print("  dann auch ohne %s: %.2f ms" % [key, await gpu_time()])

## Was kostet jede Stufe des Sicherheitsnetzes beim Blick arg(0)? Dazwischen immer wieder voll, weil die Karte schwankt.
func sparen() -> void:
	var net := load("res://scripts/world/schaerfe.gd") as GDScript
	net.set("on", false)
	await _set_up(spots()[arg(0)])
	var view := get_viewport()
	var put := func(s: Array) -> void:
		b.look.save_power(s[1])
		view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if float(s[0]) < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
		view.scaling_3d_scale = s[0]
	var steps: Array = net.get_script_constant_map().STEPS
	put.call(steps[0])
	var before := await gpu_time(30)
	for s: Array in steps.slice(1):
		put.call(s)
		var ms := await gpu_time(30)
		await t._shot("sparen_%d_%d" % [roundi(float(s[0]) * 100), s[1]])
		put.call(steps[0])
		var after := await gpu_time(30)
		print("  %.2f Ausstattung %d: %.1f ms = %.2f von voll, eingetragen %.2f (voll %.1f / %.1f)" % [s[0], s[1], ms, ms * 2.0 / (before + after), s[2], before, after])
		before = after


# --- Steuern ---

## Kippt mit echten Tasten, bis die Welt in diesem Zustand ist.
func make(solid: bool) -> bool:
	for i in 4:
		if b.is_solid() == solid:
			return true
		await hold_tip()
		await t._wait(0.3)
	return b.is_solid() == solid


## Zu Fuß durch mehrere Punkte.
func run_along(points: Array, near := 1.2, timeout := 8.0) -> bool:
	for at: Vector3 in points:
		if not await walk_to_near(at, near, timeout):
			return false
	return true


## Wartet wie ein Spieler: Kommt ein Gegner nahe, schlägt er mit dem Schneebesen zu.
func wait_alert(cond: Callable, timeout: float) -> bool:
	var again := 0.0
	var end: float = Waves.time + timeout
	while Waves.time < end:
		if cond.call():
			return true
		if Waves.time > again:
			for e: Node3D in p.get_tree().get_nodes_in_group("enemy"):
				if e.global_position.distance_to(p.global_position) < 3.0:
					again = Waves.time + 0.6
					await press("whirl", 0.05)
					break
		await tick()
	return false


## Hängt er an einer Stufe, springt er wie jeder Spieler (steht im Protokoll).
func walk_to_near(at: Vector3, near := 1.2, timeout := 8.0) -> bool:
	var was := p.global_position
	var stuck := 0
	for i in int(timeout * 120):
		if t._flat_dist(at) < near:
			break
		t._go(t._toward(at))
		await tick()
		stuck = stuck + 1 if p.grounded and t._flat_dist(was) < 0.12 else 0
		if stuck == 0:
			was = p.global_position
		elif stuck > 40:
			stuck = 0
			print("   (springt an einer Stufe bei ", p.global_position, ")")
			await press("jump", 0.25)
	t._go(Vector3.ZERO)
	return t._flat_dist(at) < near + 0.4


## Endung -film: alle paar Sekunden ein Bild aus dem laufenden Spiel, film_<Teil>_<nn>.png
var _pic := 0
var _pic_at := 1.0

## Wie weg oder klug, aber mitten in jeder geführten Fahrt wählt jemand im Pausenmenü "Zum Checkpoint".
var _menu_rides: Array = []
var _menu_on := false
var _menu_time := 0.0

func fahrtmenue() -> void:
	_menu_on = true
	await call("klug" if nr() == 10 else "weg")
	ok("Pausenmenü in jeder Fahrt probiert", _menu_rides.size() > 0, _menu_rides)


func _physics_process(delta: float) -> void:
	if not _menu_on or p == null:
		return
	var name_of: String = p.ride.get_script().get_global_name() if p.ride else &""
	if p.ride == null or p.ride is Wurf or p.ride in _menu_rides:
		_menu_time = 0.0
		return
	_menu_time += delta
	if _menu_time > 0.5:
		_menu_rides.append(p.ride)
		print("  Menü während der Fahrt ", name_of, " bei ", p.global_position)
		p.to_checkpoint()

func _process(_delta: float) -> void:
	if t == null or through or not t._group.ends_with("-film") or Waves.time < _pic_at:
		return
	_pic_at = Waves.time + 3.0
	get_viewport().get_texture().get_image().save_jpg("res://shots/film_%s_%02d.jpg" % [t._group.get_slice("-", 0) + t._group.get_slice("-", 1), _pic], 0.9)
	_pic += 1


## Was bringt eine leichtere Darstellung, wenn die Grafikkarte gedrosselt ist? Dazwischen immer wieder die volle, falls die Drosselung schwankt.
func stufen() -> void:
	await _set_up(spots()[arg(0)])
	var view := get_viewport()
	var tests := {
		"0,7 FSR": func() -> void:
			view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			view.scaling_3d_scale = 0.7,
		"0,7 einfach": func() -> void: view.scaling_3d_scale = 0.7,
		"0,5 einfach": func() -> void: view.scaling_3d_scale = 0.5,
		"ohne Tiefenschärfe": func() -> void: b.look._attributes.dof_blur_far_enabled = false,
		"MSAA 2x": func() -> void: view.msaa_3d = Viewport.MSAA_2X,
		"ohne SSAO": func() -> void: b.look.env.ssao_enabled = false,
		"alles, 0,6": func() -> void:
			view.scaling_3d_scale = 0.6
			view.msaa_3d = Viewport.MSAA_2X
			b.look._attributes.dof_blur_far_enabled = false
			b.look.env.ssao_enabled = false,
	}
	for key: String in tests:
		var full := await gpu_time()
		tests[key].call()
		await t._wait(0.3)
		var less := await gpu_time()
		print("  %-20s %.1f statt %.1f ms, %.0f %%" % [key, less, full, 100.0 * less / full])
		view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		b.look.apply_quality()
		await t._wait(0.3)


## So sieht die niedrigste Stufe des Sicherheitsnetzes aus, daneben die volle.
func stufenbild() -> void:
	await _set_up(spots()[arg(0)])
	await t._shot("b_stufe_voll")
	var code: GDScript = load("res://scripts/world/schaerfe.gd")
	for net in b.look.get_children():
		if net.get_script() == code:
			net.call("_set_step", 7)
	await t._wait(0.4)
	await t._shot("b_stufe_tief")
	ok("niedrigste Stufe", get_viewport().scaling_3d_scale < 0.55, get_viewport().scaling_3d_scale)


## Kommt man seitlich an einem Hindernis vorbei? Läuft auf fester Haut an vielen Stellen gegen die Linie z = arg(0).
## b02-luecke-200 (Betrag von z), Ergebnis: alle x, an denen Klecks dahinter ankommt.
func luecke() -> void:
	var line := -float(arg(0))
	var through_at := []
	for x in range(-72, 73, 8):
		b.settle(true)
		p.place(Vector3(x, Karte.sea_at(Vector3(x, 0, line)) + 1.0, line + 9.0))
		await t._wait(0.1)
		var side := 1.0 if x < 0 else -1.0
		for i in 5:
			t._go(Vector3(side * [0.0, 0.0, 0.5, -0.5, 0.0][i], 0, -1).normalized())
			t._tap("jump", 0.4)
			await t._wait(0.55)
		if p.global_position.z < line - 2.0 and p.global_position.y > Karte.sea_at(Vector3(x, 0, line)) - 1.0:
			through_at.append([x, p.global_position.round()])
	t._go(Vector3.ZERO)
	print("   hinter z = %.0f bei: %s" % [line, through_at])


## Kommt man seitlich vom Weg? b01-seite-10-100: läuft und springt alle 12 m zwischen z = -10 und -100 nach beiden Seiten.
func seite() -> void:
	var out := []
	for z in range(arg(0), arg(1), 12):
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * 10.0, 0, -z)
			b.settle(true)
			p.place(at + Vector3.UP * (Karte.sea_at(at) + 1.0))
			await t._wait(0.1)
			for i in 6:
				t._go(Vector3(side, 0, [0.0, 0.3, -0.3, 0.0, 0.2, -0.2][i]).normalized())
				t._tap("jump", 0.5)
				await t._wait(0.7)
			out.append([-z, side, p.global_position.round()])
	t._go(Vector3.ZERO)
	for o: Array in out:
		if absf((o[2] as Vector3).x) > 31.0:
			print("   vom Weg bei z = %d: %s" % [o[0], o[2]])
	print("   weiteste Stelle: %.0f" % out.map(func(o: Array) -> float: return absf((o[2] as Vector3).x)).max())


## Überfliegt man ein Hindernis mit Anlauf, Sprung und vollem Schub? b01-flug-58: gegen die Linie z = -58,
## an fünf Stellen, je einmal nur mit Schub und einmal mit Düsenstoß in der Luft.
func flug() -> void:
	var line := -float(arg(0))
	var over := []
	for x: int in [-20, -10, 0, 10, 20]:
		for push: bool in [false, true]:
			for back: float in [5.0, 8.0]:
				b.settle(true)
				p.place(Vector3(x, Karte.sea_at(Vector3(x, 0, line)) + 0.6, line + back + 5.0))
				await t._wait(0.25)
				t._go(Vector3.FORWARD)
				await t._until(func() -> bool: return p.global_position.z < line + back, 1.5)
				Input.action_press("jump")
				await t._wait(0.9)
				if push:
					await t._tap("dash", 0.05)
				await t._wait(1.1)
				Input.action_release("jump")
				if p.global_position.z < line - 1.5:
					over.append([x, push, back, p.global_position.round()])
	t._go(Vector3.ZERO)
	print("   über z = %.0f: %d von 20 %s" % [line, over.size(), over.slice(0, 3)])
