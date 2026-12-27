class_name BeckenProbe
extends Proben
## Grundlage der Testläufe im Puddingbecken: t01.gd bis t10.gd je Abschnitt, t00.gd fürs ganze Level.
## Aufruf: bash tools/werk.sh bot b03-weg-1. b03 = Abschnitt 3, weg = Funktion, der Rest über arg(0) …
## b03-views und b03-tempo benutzen spots(). Endung -bild: mit Fenster und Bilderfolge (werk.sh bild).

var b: Becken
var through := false ## Teil eines ganzen Durchlaufs (t00.gd): nicht versetzen, sondern hinlaufen


## Welche Abschnitte dieser Test lädt; leer = alle.
func loads(nr: int) -> Array:
	return [nr]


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

func views(_id := "") -> void:
	for s: Dictionary in spots():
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


func tempo() -> void:
	var all: Array[float] = []
	for s: Dictionary in spots():
		await _set_up(s)
		var times: Array[float] = []
		var last := Time.get_ticks_usec()
		for i in 150:
			p.invincible = 1.0
			if s.has("at"):
				b.camera.yaw += 0.02
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
		b.camera.stage = Callable()
		all.append_array(times)
		times.sort()
		print("  %s: Mitte %.1f ms, langsamste 2 %% %.1f ms, %d Aufrufe, %.2f Mio. Dreiecke" % [s.name, times[75], times[147],
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	all.sort()
	var mean: float = all.reduce(func(x: float, y: float) -> float: return x + y) / all.size()
	var slow := all[int(all.size() * 0.98)]
	ok("60 FPS bei 1920x1080", slow < 16.7, "im Mittel %.0f FPS, langsamste 2 %% %.1f ms" % [1000.0 / mean, slow])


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

func _process(_delta: float) -> void:
	if t == null or through or not t._group.ends_with("-film") or Waves.time < _pic_at:
		return
	_pic_at = Waves.time + 3.0
	get_viewport().get_texture().get_image().save_jpg("res://shots/film_%s_%02d.jpg" % [t._group.get_slice("-", 0) + t._group.get_slice("-", 1), _pic], 0.9)
	_pic += 1
