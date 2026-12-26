extends BeckenProbe
## Der Gummiwal: b92-wal, b92-mienen, b92-skulptur (Bilder, werk.sh bild), b92-klettern[-Neigung] (Skulptur bis zur Nase, werk.sh bot), b92-ruecken.

var w: Wal


func loads(_nr: int) -> Array:
	return [1]


func _whale(at: Vector3, turn := Vector3.ZERO) -> void:
	w = Wal.new()
	b.add_child(w)
	w.lead(Transform3D(Basis.from_euler(turn), at))


func _cam(from: Vector3, to: Vector3, fov := 50.0) -> void:
	b.camera.stage = func(_d: float) -> Transform3D: return Transform3D(Basis.IDENTITY, from).looking_at(to, Vector3.UP)
	b.camera._mix = 1.0
	b.camera.stage_fov = fov


func wal(_id := "") -> void:
	p.place(Vector3(20, 91, -40))
	p.invincible = 99.0
	_whale(Vector3(0, 100, -50), Vector3(0, PI, 0)) # Nase nach +Z
	var eye := Node3D.new()
	b.add_child(eye)
	w.gaze = eye
	var way := Curve3D.new()
	for a in 9:
		way.add_point(Vector3(sin(a * TAU / 8) * 24, 101 + 3 * sin(a * 1.6), -50 + cos(a * TAU / 8) * 24), Vector3(-cos(a * TAU / 8), 0, sin(a * TAU / 8)) * 9, Vector3(cos(a * TAU / 8), 0, -sin(a * TAU / 8)) * 9)
	eye.global_position = Vector3(12, 103, -20)
	w.mood("froh")
	await t._wait(1.4)
	_cam(Vector3(15, 104, -24), Vector3(0.5, 99.6, -44))
	await t._wait(0.4)
	await t._shot("b92_froh")
	eye.global_position = Vector3(0, 101, -20)
	w.mood("staunend")
	w.mouth(1.0)
	_cam(Vector3(4, 100.5, -22), Vector3(0, 99, -42))
	await t._wait(1.6)
	await t._shot("b92_maul")
	w.mouth(0.0)
	w.mood("")
	w.swim(way, 8.0, {"loop": true, "start": 20.0})
	_cam(Vector3(0, 122, -14), Vector3(0, 100, -50), 60.0)
	await t._wait(2.0)
	await t._shot("b92_schwimmt")
	w.rest()
	w.lead(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 100, -50)))
	eye.global_position = Vector3(-30, 100, -20)
	await t._wait(1.0)
	w.flap()
	_cam(Vector3(10, 104, -20), Vector3(2, 100, -50), 60.0)
	await t._wait(0.5)
	await t._shot("b92_ausholen")
	await t._wait(0.32)
	await t._shot("b92_schlag")
	await t._wait(1.0)
	w.sing(1)
	w.spout()
	_cam(Vector3(-26, 104, -30), Vector3(-6, 100.5, -50), 60.0)
	await t._wait(0.75)
	await t._shot("b92_singt")
	await t._wait(2.0)
	b.camera.stage = Callable()


func mienen(_id := "") -> void:
	p.place(Vector3(20, 91, -40))
	_whale(Vector3(0, 100, -50), Vector3(0, PI * 0.5, 0))
	var eye := Node3D.new()
	b.add_child(eye)
	w.gaze = eye
	for i in 6: # Stimmungen nah
		w.mood(["muede", "angestrengt", "kitzlig", "neugierig", "krank", "froh"][i])
		eye.global_position = Vector3(-20, 101, -36)
		_cam(Vector3(-20, 101.5, -37), Vector3(-8.6, 100, -49), 42.0)
		await t._wait(0.9)
		if i == 5:
			w.wink()
			await t._wait(0.25)
		await t._shot("b92_mood%d" % i)
	b.camera.stage = Callable()


func skulptur(_id := "") -> void:
	_whale(Vector3(0, 100, -50))
	w.lead(Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, deg_to_rad(76)), Vector3(0, 101.5, -50)))
	await t._wait(0.5)
	w.harden(true)
	await t._wait(0.15)
	_cam(Vector3(24, 105, -22), Vector3(-1, 102, -50), 60.0)
	await t._shot("b92_erstarrt0")
	await t._wait(1.2)
	p.place(w.steps[mini(6, w.steps.size() - 1)] + Vector3.UP * 0.1)
	await t._wait(0.4)
	await t._shot("b92_erstarrt")
	p.place(w.steps[w.steps.size() - 1] + Vector3.UP * 0.1)
	_cam(Vector3(12, 118, -38), Vector3(-2, 112, -50), 55.0)
	await t._wait(0.5)
	await t._shot("b92_nase")
	b.camera.stage = Callable()


## Von der Puddinghaut über Stufen bis auf die Nase, mit echten Tasten.
func klettern(_id := "") -> void:
	var tilt := arg(0, 78)
	p.place(Vector3(20, 91, -40))
	_whale(Vector3(0, 90 + 11.0 * sin(deg_to_rad(tilt)), -50), Vector3(0, 0.6, 0))
	await t._wait(0.8)
	w.lead(Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, deg_to_rad(tilt)), w.position))
	await t._wait(0.1)
	var from := Time.get_ticks_usec()
	w.harden(true)
	print("Erstarren dauert %.1f ms, %d Stufen" % [(Time.get_ticks_usec() - from) / 1000.0, w.steps.size()])
	await t._wait(0.3)
	var worst := 0.0
	for i in range(1, w.steps.size()):
		worst = maxf(worst, w.steps[i].y - w.steps[i - 1].y)
	ok("Stufen höchstens 1,7 m auseinander", worst < 1.7, "%.2f" % worst)
	var first := 0
	while w.steps[first].y < 90.6:
		first += 1
	p.place(w.steps[first] + Vector3.UP * 0.2)
	await t._wait(0.4)
	var misses := 0
	for i in range(first + 1, w.steps.size()):
		for tries in 3:
			await _hop_to(w.steps[i])
			if p.global_position.y > w.steps[i].y - 0.35:
				break
			misses += 1
			if p.global_position.y < w.steps[i - 1].y - 0.6: # heruntergefallen: noch einmal von der Stufe davor
				p.place(w.steps[i - 1] + Vector3.UP * 0.2)
				await t._wait(0.3)
		if p.global_position.y < w.steps[i].y - 0.35:
			ok("Stufe %d erreicht" % i, false, "%s statt %s" % [p.global_position, w.steps[i]])
			return
	ok("steht auf der Nase", p.global_position.distance_to(w.steps[w.steps.size() - 1]) < 1.6, p.global_position)
	ok("höchstens zwei Fehlsprünge", misses <= 2, misses)
	w.harden(false)
	await t._wait(0.3)
	ok("lebt wieder, trägt nicht mehr", not w.stiff and w.steps.is_empty(), "")


## back() liegt auf der sichtbaren Form: in der Haltung des Schwimmens erstarren und nachmessen.
func ruecken(_id := "") -> void:
	_whale(Vector3(0, 110, -50), Vector3(0.1, 0.7, 0))
	var way := Curve3D.new()
	for at: Vector3 in [Vector3(-40, 108, -20), Vector3(-10, 112, -45), Vector3(10, 109, -80), Vector3(50, 110, -100)]:
		way.add_point(at, Vector3(-9, 0, 9), Vector3(9, 0, -9))
	w.swim(way, 9.0)
	await t._wait(4.0)
	w.harden(true)
	await t._wait(0.2)
	var off := 0.0
	var n := 0
	for f: float in [0.05, 0.2, 0.4, 0.6, 0.8, 0.95]:
		for side: float in [-0.8, -0.4, 0.0, 0.4, 0.8]:
			var at := w.back(f, side)
			var hit := w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3, at + Vector3.DOWN * 3, 1))
			if hit:
				n += 1
				var d := absf((hit.position as Vector3).y - at.y)
				if d > 0.3:
					print("  f %.2f side %.1f: %.2f m" % [f, side, d])
				off = maxf(off, d)
	ok("back() trifft die Form", n == 30 and off < 0.3, "%d Punkte, größter Abstand %.2f m" % [n, off])
