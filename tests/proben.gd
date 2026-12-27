class_name Proben
extends Node
## Tests der Verwandlungen und der Arena. Wird von autotest.gd mit Gruppen "raum_x-n" aufgerufen.

const SHOTS := {
	"raum_kugel": [[Vector3(0, 17, 60), 0.0], [Vector3(6, 8, 30), 0.0], [Vector3(0, 0.5, -14), 0.0], [Vector3(30, 14, 30), 0.7]],
	"raum_glocke": [[Vector3(0, 25.5, 12), 0.0], [Vector3(0, 14, -10), 0.0], [Vector3(16, 12, -14), 0.0], [Vector3(-8, 6, -40), 0.6]],
	"raum_lasso": [[Vector3(0, 1, -5), 0.0], [Vector3(0, 1, -62), 0.0], [Vector3(0, 11, -86), 0.0], [Vector3(0, 28, -108), 0.0]],
	"raum_wind": [[Vector3(0, 1, -4), 0.0], [Vector3(0, 22, -46), 0.0], [Vector3(-3, 20, -88), 0.0]],
	"raum_lampe": [[Vector3(0, 13, 46), 0.0], [Vector3(0, 13, 18), 0.0], [Vector3(0, 13, -9), 0.0], [Vector3(0, 13, -52), 0.0]],
	"raum_sahne": [[Vector3(0, 1, 22), 0.0], [Vector3(0, 1, -34), 0.0], [Vector3(0, 12, -62), 0.0], [Vector3(0, 13, -98), 0.0]],
	"raum_arena": [[Vector3(0, 1, 34), 0.0], [Vector3(6, 1, 33), -0.7], [Vector3(0, 1, 6), 0.0]],
	"raum_becken": [[Vector3(0, 30, -2), 0.0], [Vector3(-1, 24, -7), 0.0], [Vector3(0, 21.5, -21), 0.0], [Vector3(0, 35.6, 22), 0.0], [Vector3(0, 24, -8), 0.0], [Vector3(0, 20, -42), 0.0], [Vector3(-12, 16, -56), 0.6], [Vector3(0, 18, -118), 0.0], [Vector3(0, 19, -172), 0.0], [Vector3(0, 11, -190), 0.0], [Vector3(-14, 16, -234), 0.0], [Vector3(4, 17, -240), 0.0], [Vector3(200, 14, -10), 0.0], [Vector3(200, 14, -60), 0.0], [Vector3(0, 25, -340), 0.0]],
	"raum_kipp": [[Vector3(0, 26, 6), 0.0], [Vector3(-6, 25, -14), 0.3], [Vector3(-4, 23, -42), 0.0], [Vector3(0, 18, -40), 0.0], [Vector3(0, 23, -80), 0.0], [Vector3(0, 23, -120), 0.0]],
	"raum_hafen": [[Vector3(0, 27, 40), 0.0], [Vector3(-12, 26, 30), 0.9], [Vector3(-40, 28, 14), 1.2], [Vector3(-20, 15, 4), 0.5], [Vector3(6, 23, 0), 3.14], [Vector3(38, 28, 24), 0.9], [Vector3(0, 40.5, -29.6), 3.14]],
	"spielplatz": [[Vector3(0, 1, 6), 0.0]],
}

var t: Node ## autotest.gd
var level: Level
var p: Player


## Bilder jedes Raums aus der Spielkamera, mit angelegter Verwandlung.
func views(id: String) -> void:
	await t._shot(id + "_0")
	var room_level := level as Room
	if room_level and room_level.form_kind:
		p.become(room_level.form_kind.new(p))
	var n := 1
	for spot: Array in SHOTS[id]:
		p.place(spot[0])
		p.invincible = 0.0
		level.camera.yaw = spot[1]
		level.camera.pitch = Tuning.CAM_PITCH
		level.camera.snap()
		await t._wait(0.7)
		await t._shot("%s_%d" % [id, n])
		n += 1


# --- Hilfen ---

func ok(what: String, good: bool, info: Variant = "") -> void:
	t._check(what, good, info)


## In den Ofen springen, wie es ein Spieler tut.
func bake() -> void:
	Balance.level = 1
	Game.data.options.difficulty = 1
	var o := (level as Room).oven
	await t._until(func() -> bool: return p.grounded, 3.0)
	for i in 600:
		if p.form or not p.visible:
			break
		t._go(t._toward(o.global_position))
		if p.grounded and t._flat_dist(o.global_position) < 3.6:
			Input.action_press("jump")
		await get_tree().physics_frame
	Input.action_release("jump")
	t._go(Vector3.ZERO)
	var done: bool = await t._until(func() -> bool: return p.form != null and p.visible, 3.0)
	ok("Ofen verwandelt", done, p.form.title if p.form else "")
	p.invincible = 0.0


func look_at_point(target: Vector3) -> void:
	var d: Vector3 = target - (p.global_position + Vector3.UP * 0.9)
	level.camera.yaw = atan2(-d.x, -d.z)
	level.camera.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.1, 1.1)
	level.camera._idle = 0.0


func press(action: String, seconds := 0.05) -> void:
	await t._tap(action, seconds)


func tick() -> void:
	await get_tree().physics_frame


func finished() -> bool:
	return (level as Room).reached()


# --- Bonbonkugel ---

func fahrt() -> void:
	await bake()
	var form := p.form as BallForm
	var room := level as RoomBall
	var start := Time.get_ticks_msec()
	var top := 0.0
	var free := 0.0
	var on := false
	var looped := false
	var log_line := ""
	for i in 120 * 40:
		if finished():
			break
		if form.track:
			on = true
			t._go(form.track.dir_at(form.ride.x) * Vector3(1, 0, 1))
			if form.ride.x > 12.0 + 29.0:
				looped = true
		elif looped:
			t._go(t._toward(room.goal_at))
		else:
			t._go(Vector3((9.0 - p.global_position.x) * 0.25, 0, -1).normalized())
			free = maxf(free, p.velocity.length())
			if p.global_position.z < 14.0 and p.global_position.z > 9.0:
				Input.action_press("whirl")
			else:
				Input.action_release("whirl")
		top = maxf(top, p.velocity.length())
		if i % 120 == 0:
			log_line += "%s v%.0f%s | " % [p.global_position.round(), p.velocity.length(), " s%.0f" % form.ride.x if form.track else ""]
		await tick()
	t._go(Vector3.ZERO)
	ok("Abfahrt bringt über 20 m/s", free > 20.0, "%.1f m/s" % free)
	ok("Kugel fährt auf die Bahn", on, "")
	ok("Looping geschafft", looped, "" if looped else log_line)
	ok("Ziel erreicht", finished(), "%.1f s Echtzeit" % ((Time.get_ticks_msec() - start) / 1000.0) if finished() else log_line)


func kugel() -> void:
	await bake()
	var form := p.form as BallForm
	# Tempo aus eigener Kraft im flachen Tal
	p.place(Vector3(-18, 1.0, 4))
	await t._wait(0.5)
	t._go(Vector3.FORWARD)
	var time: float = await t._time_until(func() -> bool: return p.velocity.length() > 9.0, 4.0)
	ok("rollt in unter 1,2 s auf 9 m/s", time < 1.2, "%.2f s" % time)
	t._go(Vector3.RIGHT)
	time = await t._time_until(func() -> bool: return p.velocity.normalized().x > 0.8, 4.0)
	ok("lenkt in unter 1,1 s um 90 Grad", time < 1.1, "%.2f s" % time)
	t._go(Vector3.ZERO)
	# Hang: Aufprall wird zu Tempo
	var speeds: Array[float] = []
	for slam: bool in [false, true]:
		p.place(Vector3(-8, RoomBall.shape(-8, 46) + 2.5, 46))
		if slam:
			await press("stomp")
		await t._until(func() -> bool: return p.grounded, 3.0)
		var after := 0.0
		for i in 40:
			after = maxf(after, p.velocity.length())
			await tick()
		print("Hang ", slam, " ", p.global_position, " ", p.velocity, " ", after)
		speeds.append(after)
	ok("Aufprall am Hang macht schneller", speeds[1] > speeds[0] + 4.0, "%.1f statt %.1f m/s" % [speeds[1], speeds[0]])
	# Welle als Rampe
	p.place(Vector3(-18, 2.0, 0))
	await t._until(func() -> bool: return p.grounded, 3.0)
	await press("jump")
	var low: float = await t._apex()
	await t._until(func() -> bool: return p.grounded, 3.0)
	await t._wait(0.3)
	p.place(Vector3(-18, 1.0, 6))
	await press("stomp")
	await t._until(func() -> bool: return p.grounded, 3.0)
	t._go(Vector3.FORWARD)
	var rode: bool = await t._until(func() -> bool: return p.surfing, 3.0)
	await press("jump")
	var high: float = await t._apex()
	t._go(Vector3.ZERO)
	ok("Kugel holt die eigene Welle ein und springt höher", rode and high > low + 1.8, "%.1f statt %.1f m" % [high, low])
	# Streusel
	var before := form.radius
	for c: Node in level.get_children().filter(func(n: Node) -> bool: return n is BallThings.Crumbs):
		if true:
			p.place((c as Node3D).global_position + Vector3.UP * 0.3)
			await t._wait(0.15)
	ok("Streusel machen größer", form.radius > before + 0.4, "%.2f auf %.2f m" % [before, form.radius])
	form.crumbs = 0
	form._resize()
	# Mauern
	var walls: Array[Node] = level.get_children().filter(func(n: Node) -> bool: return n is BallThings.Wall)
	var results := ""
	for c: Array in [[0, 13.0, 0, true], [1, 13.0, 0, false], [1, 24.0, 0, true], [2, 24.0, 0, false], [2, 24.0, 10, true]]:
		var w := walls[c[0]] as BallThings.Wall
		w._back = 0.0
		w.visible = true
		w._body.collision_layer = Walkable.LAYER_SOLID
		form.crumbs = c[2]
		form._resize()
		p.place(w.global_position + Vector3(0, 0.3, 7))
		p.velocity = Vector3.FORWARD * float(c[1])
		t._go(Vector3.FORWARD * 0.8)
		await t._wait(1.0)
		if w.visible == c[3]:
			results += "Mauer %d bei %d m/s; " % [c[0], c[1]]
	t._go(Vector3.ZERO)
	ok("Mauern brechen je nach Tempo und Größe", results == "", results)
	form.crumbs = 0
	form._resize()
	# Kegel
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	await tick()
	for i in 6:
		var pin := Gummidrop.new((level as RoomBall).ground, 9.0)
		pin.position = Vector3(-10 + [0.0, -1.3, 1.3, -2.6, 0.0, 2.6][i], 0, -6 - [0, 1, 1, 2, 2, 2][i] * 2.4)
		level.add_child(pin)
	var pins := 6
	p.place(Vector3(-10, 0.6, 3))
	t._go(Vector3.ZERO)
	p.velocity = Vector3.ZERO
	await t._wait(1.5) # der Boden schwingt noch vom Mauertest, eine Welle würde die Kugel ablenken
	p.place(Vector3(-10, 0.2, -1.8)) # hinter dem Buckel bei z 0, sonst springt sie über die Kegel
	p.velocity = Vector3.FORWARD * 18.0
	t._go(Vector3.FORWARD)
	await t._wait(2.2)
	t._go(Vector3.ZERO)
	var left := get_tree().get_nodes_in_group("enemy").size()
	ok("Kegel fallen", pins - left >= 3, "%d von %d" % [pins - left, pins])


# --- Taucherglocke ---

func swim_to(target: Vector3, near: float, timeout: float) -> bool:
	for i in int(timeout * 120):
		if (p.global_position + Vector3.UP * 0.9).distance_to(target) < near:
			break
		look_at_point(target)
		level.camera.pitch -= 0.28
		Input.action_press("forward")
		await tick()
	Input.action_release("forward")
	return (p.global_position + Vector3.UP * 0.9).distance_to(target) < near + 0.5


func tauchen() -> void:
	await bake()
	var form := p.form as DiveForm
	var room := level as RoomDive
	level.camera.yaw = 0.0
	t._go(Vector3.FORWARD)
	var wet: bool = await t._until(func() -> bool: return form.swimming, 6.0)
	t._go(Vector3.ZERO)
	ok("springt ins Becken und schwimmt", wet, p.global_position)
	p.place(Vector3(0, 12, -10))
	await t._wait(0.3)
	ok("schwimmt frei in alle Richtungen", await swim_to(Vector3(-6, 17, -16), 1.2, 6.0) and await swim_to(Vector3(4, 8, -8), 1.2, 6.0), p.global_position)
	# Schub und Ritt auf der Druckwelle
	var far: Array[float] = []
	for ride: bool in [false, true]:
		p.place(Vector3(-20, 14, -10))
		await t._wait(0.9)
		look_at_point(Vector3(-20, 15, -70))
		level.camera.pitch = -0.28
		var from := p.global_position
		if ride:
			await press("stomp")
			await t._wait(0.22)
		Input.action_press("forward")
		await press("whirl")
		await t._wait(1.2)
		Input.action_release("forward")
		far.append(p.global_position.distance_to(from))
	ok("Druckwelle reiten bringt viel weiter als der Schub", far[1] > far[0] + 7.0, "%.1f statt %.1f m" % [far[1], far[0]])
	# Muschel
	var clam: DiveThings.Clam = null
	for c in level.get_children():
		if c is DiveThings.Clam and clam == null:
			clam = c
	p.place(clam.global_position + Vector3(3, 3, 0))
	await t._wait(0.8)
	await press("stomp")
	await t._wait(1.0)
	ok("Druckwelle öffnet Muscheln", clam.open, "")
	# Qualle in Stacheln schieben
	var q := get_tree().get_nodes_in_group("enemy")[0] as Qualle
	var spikes := get_tree().get_nodes_in_group("spikes")[0] as Node3D
	q._v = Vector3.ZERO
	q.global_position = q._home
	q._switch(Qualle.State.DRIFT, 3.0)
	var away := (q.global_position - spikes.global_position).normalized()
	p.place(q.global_position + away * 3.4)
	p.invincible = 0.0
	await t._wait(0.2)
	await press("stomp")
	await t._wait(1.5)
	ok("Druckwelle schiebt die Qualle in die Stacheln", not is_instance_valid(q), "")
	q = get_tree().get_nodes_in_group("enemy")[0] as Qualle
	p.place(q.global_position + Vector3(0, -0.6, 4.0))
	p.invincible = 0.0
	p.hearts = 3
	var zapped: bool = await t._until(func() -> bool: return p.hearts < 3, 6.0)
	ok("wer zögert, bekommt Brause ab", zapped, "")
	# Blase trägt nach oben
	var b: DiveThings.Bubble = null
	for c in level.get_children():
		if c is DiveThings.Bubble and b == null:
			b = c
	p.place(b.global_position + Vector3(0, -1.0, 1.0))
	var y := p.global_position.y
	await t._wait(2.0)
	ok("Blase trägt hoch", form.bubble != null and p.global_position.y > y + 4.0, "%.1f m" % (p.global_position.y - y))
	await press("jump")
	ok("Sprung platzt heraus", form.bubble == null, "")
	# aus dem Wasser aufs Ziel
	p.place(Vector3(0, 19, -72))
	await t._wait(0.3)
	for i in 120 * 8:
		if finished() or (p.grounded and not form.swimming and t._flat_dist(room.goal_at) < 1.5):
			break
		level.camera.yaw = 0.0
		level.camera.pitch = 0.2
		level.camera._idle = 0.0
		Input.action_press("forward")
		if form.swimming and p.global_position.z < -75.0 and i % 20 == 0:
			Input.action_press("jump")
		elif i % 20 == 10:
			Input.action_release("jump")
		await tick()
	Input.action_release("forward")
	Input.action_release("jump")
	ok("springt aus dem Wasser ans Ziel", finished(), p.global_position)


# --- Karamell-Lasso ---

## Hängt sich an den nächsten Haken und lässt bei passender Lage los.
func swing(gold: bool) -> float:
	var form := p.form as LassoForm
	await press("whirl")
	if form.state != LassoForm.State.SWING:
		return 0.0
	if gold:
		await press("stomp")
	for i in 120 * 5:
		t._go(Vector3.FORWARD)
		var v := p.velocity
		var good := v.z < -6.0 and v.y > 1.5 and p.global_position.z < form._anchor.z - 1.0
		if gold:
			if form.gold > 0.0 and v.z < -6.0 and v.y > 0.0:
				break
			if form.gold <= 0.0 and form._wave < 0.0:
				# Welle so abschicken, dass sie beim nächsten Vorschwung zurück ist
				if v.z < 0.0 and p.global_position.z > form._anchor.z and v.y < 0.0:
					Input.action_press("stomp")
				else:
					Input.action_release("stomp")
		elif good:
			break
		await tick()
	Input.action_release("stomp")
	await press("jump")
	return p.velocity.length()


func schwung() -> void:
	await bake()
	var form := p.form as LassoForm
	var room := level as RoomLasso
	var info := ""
	var across := false
	for tries in 3:
		p.place(Vector3(0, 0.6, -2))
		level.camera.yaw = 0.0
		await t._wait(0.4)
		t._go(Vector3.FORWARD)
		await t._until(func() -> bool: return p.global_position.z < -7.6, 3.0)
		await press("jump", 0.2)
		await t._until(func() -> bool: return form.target != null, 1.0)
		for n in 3:
			info += "%.0f m/s " % await swing(false)
			await t._until(func() -> bool: return form.target != null and String(form.target.lasso_kind()) == "hook" and form.target.global_position.z < p.global_position.z - 4.0, 0.7)
		t._go(Vector3.FORWARD)
		await t._until(func() -> bool: return p.grounded or p.dead, 4.0)
		across = p.global_position.z < -53.0 and not p.dead
		info += "%s | " % p.global_position.round()
		if across:
			break
	ok("drei Schwünge tragen zur zweiten Insel", across, info)
	# Weite mit und ohne Gold
	var far: Array[float] = []
	for gold: bool in [false, true]:
		form.reset()
		p.place(Vector3(0, 1.8, -8))
		await tick()
		p.velocity = Vector3(0, 6, -9)
		await t._wait(0.1)
		var v := await swing(gold)
		far.append(v)
	ok("Loslassen bei Gold ist viel schneller", far[1] > far[0] * 1.2, "%.1f statt %.1f m/s" % [far[1], far[0]])


func wirbeln() -> void:
	await bake()
	var form := p.form as LassoForm
	var room := level as RoomLasso
	level.camera.yaw = 0.0
	var n := get_tree().get_nodes_in_group("enemy").size()
	p.place(room.arena.global_position + Vector3(0, 0.5, 4))
	await t._wait(0.3)
	p.invincible = 20.0
	t._go(Vector3.FORWARD * 0.25)
	await t._until(func() -> bool: return form.target is Gummidrop, 2.0)
	await press("whirl")
	await t._wait(0.7)
	ok("Gegner hängt am Faden und wirbelt", form.state == LassoForm.State.FLAIL, form.state)
	await t._until(func() -> bool:
		var e := get_tree().get_nodes_in_group("enemy").filter(func(x: Node) -> bool: return x != form.tied and x is Gummidrop)
		if e.is_empty():
			return true
		t._go(t._toward((e[0] as Node3D).global_position) * 0.7)
		return get_tree().get_nodes_in_group("enemy").size() < n, 6.0)
	await press("whirl")
	t._go(Vector3.ZERO)
	await t._wait(1.8)
	var left := get_tree().get_nodes_in_group("enemy").size()
	ok("der Wurfgegner reißt andere mit", n - left >= 2, "%d von %d" % [n - left, n])


func klettern() -> void:
	await bake()
	var form := p.form as LassoForm
	var room := level as RoomLasso
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	level.camera.yaw = 0.0
	var up := false
	for tries in 3:
		p.place(room.arena.global_position + Vector3(0, 0.5, -5))
		await t._wait(0.3)
		t._go(Vector3.FORWARD)
		await t._until(func() -> bool: return form.target != null, 1.0)
		await press("whirl")
		up = await t._until(func() -> bool:
			t._go(Vector3.FORWARD)
			return p.grounded and p.global_position.y > 9.0, 4.0)
		if up:
			break
	t._go(Vector3.ZERO)
	ok("läuft die Karamellwand hinauf", up, p.global_position)
	# Schacht
	var top := false
	for tries in 3:
		p.place(room.high.global_position + Vector3(0, 0.5, -5.5))
		await t._wait(0.3)
		t._go(Vector3.FORWARD)
		await press("jump", 0.1)
		await t._until(func() -> bool: return form.target is LassoThings.Wall, 1.0)
		for k in 6:
			await press("whirl")
			await t._until(func() -> bool: return form.state == LassoForm.State.CLIMB, 1.0)
			var n: Vector3 = form._wall.normal() if form._wall else Vector3.ZERO
			await t._until(func() -> bool:
				t._go((-n + Vector3.FORWARD * 0.35).normalized())
				return form._climb_left < 0.25 or form.state != LassoForm.State.CLIMB, 2.0)
			if form.state == LassoForm.State.CLIMB:
				await press("jump")
				await t._wait(0.12)
			t._go(Vector3.FORWARD)
			if p.global_position.y > 26.5:
				break
		top = await t._until(func() -> bool:
			t._go(Vector3.FORWARD)
			return p.grounded and p.global_position.y > 26.0, 3.0)
		if top:
			break
	t._go(Vector3.ZERO)
	ok("Wandsprünge führen durch den Schacht", top, p.global_position)
	# Hebel
	p.place(room.last.global_position + Vector3(3, 0.5, -3))
	level.camera.yaw = -1.3
	await t._wait(0.4)
	t._go(Vector3(1, 0, -0.2) * 0.4)
	await t._until(func() -> bool: return form.target is LassoThings.Lever, 1.0)
	await press("whirl")
	t._go(Vector3.ZERO)
	ok("Hebel aus der Ferne", level.get_children().any(func(c: Node) -> bool: return c is LassoThings.Lever and (c as LassoThings.Lever).on), "")
	# goldener Absprung über die weite Lücke
	level.camera.yaw = 0.0
	var reach: Array[Vector3] = []
	for tries in 4:
		p.place(room.last.global_position + Vector3(0, 0.5, -3))
		await t._wait(0.3)
		t._go(Vector3.FORWARD)
		await t._until(func() -> bool: return p.global_position.z < -116.5, 2.0)
		await press("jump", 0.2)
		await t._until(func() -> bool: return form.target != null, 1.0)
		await swing(true)
		Input.action_press("jump")
		await t._until(func() -> bool:
			t._go(t._toward(room.goal_at))
			return p.dead or finished() or p.grounded, 6.0)
		Input.action_release("jump")
		if p.grounded and not finished():
			await t._until(func() -> bool:
				t._go(t._toward(room.goal_at))
				return finished(), 3.0)
		reach.append(p.global_position.round())
		if finished():
			break
		await t._until(func() -> bool: return not p.dead, 2.0)
	ok("goldener Absprung schafft die weite Lücke", finished(), reach)


# --- Windbeutel ---

## Bläst sich auf, steigt und gleitet zum Ziel.
func float_to(target: Vector3, timeout: float) -> bool:
	for i in int(timeout * 120):
		if p.grounded and t._flat_dist(target) < 4.5 and absf(p.global_position.y - target.y) < 3.0 and i > 60:
			break
		t._go(t._toward(target) * clampf(t._flat_dist(target) - 0.5, 0.0, 1.0))
		if p.global_position.y < target.y + 5.0 and t._flat_dist(target) > 2.0:
			if p.grounded and Input.is_action_pressed("jump"):
				Input.action_release("jump")
			else:
				Input.action_press("jump")
		else:
			Input.action_release("jump")
		await tick()
	Input.action_release("jump")
	t._go(Vector3.ZERO)
	return p.grounded and t._flat_dist(target) < 5.5


func fliegen() -> void:
	await bake()
	var form := p.form as PuffForm
	var room := level as RoomPuff
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	level.camera.yaw = 0.0
	ok("aufblasen und zur nächsten Wolke gleiten", await float_to(room.clouds[1].global_position, 9.0), p.global_position)
	ok("Aufwind trägt 15 m hoch zur dritten Wolke", await _through_draft(Vector3(0, 0, -37), room.clouds[2].global_position), p.global_position)
	# Düse: prall gefüllt weiter als halb voll
	var far: Array[float] = []
	for hold: float in [0.35, 0.95]:
		p.place(room.clouds[2].global_position + Vector3(0, 1, -3))
		await t._wait(0.5)
		await press("jump", 0.1)
		Input.action_press("jump")
		await t._until(func() -> bool: return form.fill > hold, 2.0)
		var from := p.global_position
		t._go(Vector3.FORWARD)
		level.camera.pitch = -0.42
		await press("whirl")
		Input.action_release("jump")
		await t._until(func() -> bool: return form.jet <= 0.0, 2.0)
		far.append(from.distance_to(p.global_position))
	ok("je praller, desto weiter der Schuss", far[1] > far[0] + 6.0, "%.1f und %.1f m" % [far[0], far[1]])
	# über die weite Lücke
	p.place(room.clouds[2].global_position + Vector3(0, 1, -4))
	await t._wait(0.5)
	await press("jump", 0.1)
	Input.action_press("jump")
	t._go(Vector3.FORWARD)
	await t._until(func() -> bool: return p.global_position.y > room.clouds[2].global_position.y + 6.0, 3.0)
	level.camera.pitch = -0.42
	await press("whirl")
	await t._wait(0.1)
	ok("Steigen, schießen, gleiten über 35 m", await float_to(room.clouds[3].global_position, 9.0), p.global_position)
	# Bö dreht die Mühle, Aufwind führt zum Ziel
	for i in 3:
		p.place(room.mill.global_position + Vector3(-2.2, 1.6, 1.5))
		await t._wait(0.3)
		await press("stomp")
		await t._wait(1.3)
	ok("Bö treibt die Windmühle an", room.mill.done, "%.1f" % room.mill.spin)
	ok("neuer Aufwind trägt ans Ziel", await _through_draft(Vector3(0, 0, -106), room.goal_at) and finished(), p.global_position)


func _through_draft(column: Vector3, target: Vector3) -> bool:
	for tries in 3:
		var high := false
		for i in 120 * 9:
			high = (high or p.global_position.y > target.y + 2.0) and p.global_position.y > target.y - 1.0
			t._go(t._toward(target if high else column) * clampf(t._flat_dist(target if high else column), 0.0, 1.0))
			if p.grounded:
				Input.action_release("jump")
				if t._flat_dist(target) < 4.0 and i > 60:
					break
			elif not (high and t._flat_dist(target) < 3.0):
				Input.action_press("jump")
			else:
				Input.action_release("jump")
			if p.grounded and i % 8 == 4:
				Input.action_press("jump")
			await tick()
		if p.grounded and t._flat_dist(target) < 5.0:
			break
	Input.action_release("jump")
	t._go(Vector3.ZERO)
	return p.grounded and t._flat_dist(target) < 6.0


func boe() -> void:
	await bake()
	var form := p.form as PuffForm
	var room := level as RoomPuff
	var foes := get_tree().get_nodes_in_group("enemy")
	level.camera.yaw = 0.0
	# Bö trägt höher als der eigene Atem
	p.place(room.clouds[0].global_position + Vector3(0, 1.5, 0))
	await press("stomp")
	await t._until(func() -> bool: return p.grounded, 2.0)
	t._go(Vector3.FORWARD)
	await press("jump", 0.1)
	Input.action_press("jump")
	var top := 0.0
	for i in 240:
		top = maxf(top, p.velocity.y)
		await tick()
	Input.action_release("jump")
	t._go(Vector3.ZERO)
	ok("Klecks reitet auf der Bö nach oben", top > 7.5, "%.1f m/s" % top)
	# Pustewolke wirft einen ohne Ausweichen von der Wolke
	var cloudy := foes.filter(func(e: Node) -> bool: return e is Pustewolke)[0] as Pustewolke
	for e in foes:
		if e != cloudy:
			e.queue_free()
	p.place(cloudy.global_position + Vector3(-4, 0.5, 3))
	p.invincible = 0.0
	var from := p.global_position
	var pushed: bool = await t._until(func() -> bool: return p.global_position.distance_to(from) > 4.0, 6.0)
	ok("Pustewolke schiebt weg", pushed, "%.1f m" % p.global_position.distance_to(from))
	await t._until(func() -> bool: return not p.dead, 2.0)
	# Düse erledigt sie
	p.place(cloudy.global_position + Vector3(0, 2.5, 7))
	await tick()
	form.fill = 1.0
	level.camera.pitch = -0.85
	t._go(Vector3.FORWARD)
	await tick()
	await press("whirl")
	await t._wait(1.5)
	t._go(Vector3.ZERO)
	ok("davonschießen fegt sie weg", not is_instance_valid(cloudy) or cloudy.tossed, "")


# --- Knisterlampe ---

func mine() -> void:
	await bake()
	var form := p.form as LampForm
	var room := level as RoomLamp
	level.camera.yaw = 0.0
	# Spur zünden, Tor öffnet
	await t._walk(Vector3(4, 0, 42.5), 1.0)
	await press("whirl")
	ok("Blitz zündet die Knisterspur", room.fuse.lit, p.global_position)
	var open: bool = await t._until(func() -> bool: return room.gate.position.y < RoomLamp.Y - 8.0, 8.0)
	ok("Spur brennt ab und öffnet das Felstor", open, "")
	# Munkel in die Grube treiben
	var foes := get_tree().get_nodes_in_group("enemy")
	var m := foes[0] as Munkel
	var who: WeakRef = weakref(m)
	for e in foes:
		if e != m:
			e.queue_free()
	var pit := get_tree().get_nodes_in_group("trap")[0] as Node3D
	m.global_position = pit.global_position + Vector3(0, 0, 3.5)
	m.state = Munkel.State.CREEP
	p.place(pit.global_position + Vector3(0, 0.5, 9))
	p.invincible = 0.0
	t._go(Vector3.FORWARD * 0.35)
	await t._until(func() -> bool: return who.get_ref() == null, 5.0)
	t._go(Vector3.ZERO)
	ok("Licht treibt den Munkel in die Fallgrube", not is_instance_valid(m), "")
	# verborgene Platten
	p.place(Vector3(0, RoomLamp.Y + 1.5, -9.5))
	await t._wait(0.3)
	var before := room.plates[2]._mesh.visible
	await press("stomp")
	await t._wait(1.6)
	ok("Echo zeigt die verborgenen Platten", not before and room.plates[2]._mesh.visible, "")
	var fell := false
	for q: Vector3 in room.plates.map(func(x: CaveThings.Plate) -> Vector3: return x.global_position) + [Vector3(0, RoomLamp.Y, -42.5)]:
		Input.action_press("jump")
		await t._wait(0.12)
		for i in 240:
			t._go(t._toward(q) * clampf(t._flat_dist(q), 0.0, 1.0))
			await tick()
			if i > 10 and p.grounded:
				break
		Input.action_release("jump")
		fell = fell or p.dead
		await t._wait(0.05)
	t._go(Vector3.ZERO)
	ok("über die Platten auf die andere Seite", not fell and p.global_position.z < -40.0, p.global_position)
	# Lore
	p.place(room.cart.global_position + Vector3.UP * 3.0)
	await t._until(func() -> bool: return form.cart != null, 2.0)
	ok("springt in die Lore", form.cart != null, "")
	p.hearts = 3
	p.invincible = 0.0
	var time := 0.0
	while form.cart and time < 25.0:
		var s := room.cart._s
		var near := false
		for b in room.cart.bars:
			near = near or (b - s > 0.5 and b - s < 3.4)
		if near:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		time += 1.0 / 120.0
		await tick()
	Input.action_release("jump")
	ok("Lorenfahrt mit Sprüngen ohne Treffer", form.cart == null and p.hearts == 3, "%.1f s, %d Herzen" % [time, p.hearts])
	for i in 600:
		if finished():
			break
		t._go(t._toward(room.goal_at))
		await tick()
	t._go(Vector3.ZERO)
	ok("Ziel erreicht", finished(), p.global_position)


# --- Spritzbeutel ---

## Zielt mit der Kamera auf einen Punkt und schießt, bis die Bedingung gilt.
func shoot_at(point: Callable, done: Callable, timeout: float) -> bool:
	Input.action_press("aim")
	await t._wait(0.35)
	Input.action_press("shoot")
	for i in int(timeout * 120):
		if done.call():
			break
		var target: Vector3 = point.call()
		var cam := level.camera
		var d := target - cam.global_position
		var yaw := atan2(-d.x, -d.z)
		cam.yaw = lerp_angle(cam.yaw, yaw, 0.12)
		cam.pitch = lerpf(cam.pitch, clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.0, 0.85), 0.12)
		cam._idle = 0.0
		await tick()
	Input.action_release("shoot")
	Input.action_release("aim")
	await t._wait(0.1)
	return done.call()


func sahne() -> void:
	await bake()
	var room := level as RoomCream
	level.camera.yaw = 0.0
	# Eis: langer Bremsweg
	p.place(Vector3(0, 1.0, 14))
	await t._wait(0.4)
	t._go(Vector3.FORWARD)
	await t._wait(1.2)
	t._go(Vector3.ZERO)
	var from := p.global_position
	await t._wait(1.0)
	ok("Eis ist rutschig", from.distance_to(p.global_position) > 2.0, "%.1f m" % from.distance_to(p.global_position))
	# Welle schleudert Brocken hoch, in der Luft treffen
	var chunk: CreamThings.Chunk = null
	for c in level.get_children():
		if c is CreamThings.Chunk and chunk == null:
			chunk = c
	p.place(chunk.global_position + Vector3(0, 1.0, 7))
	await t._wait(0.4)
	await press("stomp")
	var up: bool = await t._until(func() -> bool: return chunk.cream_ready(), 2.0)
	var hit := await shoot_at(func() -> Vector3: return chunk.cream_point(), func() -> bool: return chunk._gone > 0.0, 1.6)
	ok("Welle wirft Eisbrocken hoch, Sahne trifft ihn in der Luft", up and hit, "")
	# Gegner einsahnen, als Tritt benutzen
	var foes := get_tree().get_nodes_in_group("enemy")
	var drop := foes.filter(func(e: Node) -> bool: return e is Gummidrop)[0] as Gummidrop
	var frost := foes.filter(func(e: Node) -> bool: return e is Frostel)[0] as Frostel
	p.place(drop.global_position + Vector3(0, 0.5, 9))
	p.invincible = 60.0
	await t._wait(0.2)
	hit = await shoot_at(func() -> Vector3: return drop.cream_point(), func() -> bool: return drop.held, 4.0)
	ok("drei Treffer packen den Gegner in Sahne", hit, "")
	p.place(drop.global_position + Vector3.UP * 3.0)
	await t._wait(0.7)
	ok("die Sahnestatue trägt", p.grounded and p.surface is CreamStatue, "")
	# Frostel: Schild hält Sahne ab, Welle bricht ihn
	p.place(frost.global_position + Vector3(0, 0.5, 6))
	await t._wait(0.2)
	await press("stomp")
	await t._wait(1.7)
	ok("Welle zerbricht den Eisschild", not is_instance_valid(frost) or not frost.armored, "")
	hit = await shoot_at(func() -> Vector3: return frost.cream_point() if is_instance_valid(frost) else p.global_position, func() -> bool: return not is_instance_valid(frost) or frost.held, 4.0)
	ok("dann sitzt die Sahne", hit, "")
	# Eiswand
	var wall: CreamThings.IceWall = null
	for c in level.get_children():
		if c is CreamThings.IceWall:
			wall = c
	p.place(Vector3(0, 1, -21))
	await t._wait(0.3)
	await press("stomp")
	await t._wait(1.2)
	ok("Welle sprengt die Eiswand", not is_instance_valid(wall), "")


func bauen() -> void:
	await bake()
	var room := level as RoomCream
	p.invincible = 60.0
	level.camera.yaw = 0.0
	# Stufen an der Steilwand hoch
	p.place(Vector3(0, 0.6, -36))
	await t._wait(0.4)
	var grown := 0
	for i in 6:
		var s := room.spots[i]
		if await shoot_at(func() -> Vector3: return s.global_position, func() -> bool: return not s.cream_ready(), 3.0):
			grown += 1
	ok("sechs Stufen wachsen", grown == 6, grown)
	for i in 6:
		await _hop_to(room.spots[i]._pad.global_position)
	await _hop_to(Vector3(6.0, 11, -52))
	ok("über die Stufen auf das Plateau", p.grounded and p.global_position.y > 10.0, p.global_position)
	# Sprungkissen
	# Brücke
	p.place(Vector3(0, 11.6, -63.5))
	await t._wait(0.4)
	grown = 0
	for i in range(7, 11):
		var s := room.spots[i]
		if await shoot_at(func() -> Vector3: return s.global_position, func() -> bool: return not s.cream_ready(), 3.0):
			grown += 1
	ok("Brücke wächst", grown == 4, grown)
	for i in range(7, 11):
		await _hop_to(room.spots[i]._pad.global_position)
	await _hop_to(Vector3(0, 12, -88))
	ok("über die Brücke", p.grounded and p.global_position.z < -84.0, p.global_position)
	# Zielscheiben
	p.place(Vector3(0, 12.6, -97))
	await t._wait(0.4)
	var hits := 0
	for b in room.targets:
		if await shoot_at(func() -> Vector3: return b.cream_point(), func() -> bool: return b.down > 0.0, 4.0):
			hits += 1
	ok("drei bewegte Scheiben getroffen", hits == 3, hits)
	for i in 4:
		await _hop_to(Vector3(0, 12.2, -105.0 - i * 3.9))
	for i in 600:
		if finished():
			break
		t._go(t._toward(room.goal_at))
		if p.surface is Cookie and i % 60 == 0:
			Input.action_press("jump")
		elif i % 60 == 20:
			Input.action_release("jump")
		await tick()
	Input.action_release("jump")
	t._go(Vector3.ZERO)
	ok("Ziel erreicht", finished(), p.global_position)


func _hop_to(target: Vector3) -> void:
	t._go(t._toward(target))
	Input.action_press("jump")
	for i in 300:
		t._go(t._toward(target) * clampf(t._flat_dist(target) * 1.2 - 0.2, 0.0, 1.0))
		await tick()
		if i > 14 and p.grounded:
			break
	Input.action_release("jump")
	t._go(Vector3.ZERO)
	await t._wait(0.15)


# --- Zuckerrausch, Rezepte, Schwierigkeit, Schwarzweiß-Dinge der Arena ---

func regeln() -> void:
	var room := level as RoomArena
	# Schwierigkeit
	for i in 3:
		p.place(room._levels[i].global_position + Vector3.UP * 2.0)
		await t._wait(0.8)
		ok("Knopf wählt %s" % Balance.NAMES[i], Balance.level == i and p.hearts == int(Balance.TABLE.hearts[i]), "%d Herzen" % p.hearts)
	p.place(room._levels[1].global_position + Vector3.UP * 2.0)
	await t._wait(0.8)
	# Rezepte
	var table: PlayThings.Table = null
	for c in level.get_children():
		if c is PlayThings.Table:
			table = c
	for id: String in Balance.REZEPTE:
		var had: Dictionary = (Game.data.pantry as Dictionary).duplicate()
		p.place((table._knobs[id] as Node3D).global_position + Vector3.UP * 2.0)
		await t._wait(0.8)
		var paid := true
		for z: String in Balance.REZEPTE[id].cost:
			paid = paid and int(Game.data.pantry[z]) == int(had[z]) - int(Balance.REZEPTE[id].cost[z])
		ok("Backen: " + String(Balance.REZEPTE[id].name), p.snack.id == id and paid, Game.data.pantry)
	# Wirkung
	p.snack.take("sahne")
	p.place(Vector3(0, 1, 8))
	await t._wait(0.4)
	Waves.clear()
	await press("stomp")
	await t._wait(1.2)
	ok("Doppelte Sahne schickt zwei Wellen", Waves.active.filter(func(w: Waves.Wave) -> bool: return w.by_player).size() == 2, Waves.active.size())
	await t._wait(1.0)
	p.snack.take("brause")
	await press("jump", 0.2)
	await t._wait(0.15)
	var y := p.global_position.y
	await press("jump", 0.25)
	var top: float = await t._apex()
	ok("Brausepulver: zweiter Sprung in der Luft", top > y + 1.2, "%.1f m über dem ersten" % (top - y))
	await t._landed()
	p.snack.take("guss")
	p.invincible = 0.0
	p.hurt(p.global_position + Vector3.RIGHT)
	var kept := p.hearts
	p.invincible = 0.0
	p.hurt(p.global_position + Vector3.RIGHT)
	ok("Zuckerguss fängt genau einen Treffer ab", kept == p.max_hearts and p.hearts == kept - 1, p.hearts)
	await t._landed()
	# Zuckerrausch
	p.rush.stop()
	ok("leere Leiste löst nichts aus", not p.rush.start(), "")
	for k: String in ["gummi", "keks", "sahne", "honig"]:
		p.rush.beaten(k)
	ok("vier verschiedene Gegner in Folge füllen die Leiste", p.rush.fill >= 1.0, "%.2f" % p.rush.fill)
	p.snack.take("")
	p.place(Vector3(0, 1, 8))
	await t._wait(0.4)
	Waves.clear()
	await press("rush")
	ok("Rausch startet", p.rush.active(), "")
	await press("stomp")
	await t._until(func() -> bool: return p.grounded, 2.0)
	await tick()
	ok("goldene Riesenwelle", not Waves.active.is_empty() and Waves.active[-1].amp >= Balance.RUSH_AMP, Waves.active[-1].amp if Waves.active else 0.0)
	await t._wait(0.4)
	p.place(Vector3(14, 0.8, 0))
	t._go(Vector3.RIGHT)
	await t._until(func() -> bool: return p.global_position.x > 24.0, 3.0)
	t._go(Vector3.ZERO)
	ok("Rausch bricht die rissige Zuckerwand", p.global_position.x > 23.0, p.global_position)
	var left := p.rush.left
	await t._wait(maxf(left, 0.0) + 0.3)
	ok("Rausch endet nach etwa 8 s", not p.rush.active() and p.rush.fill == 0.0, "")
	# Knacker rammt die Keksmauer
	var knacker := Knacker.new(room.ring)
	knacker.position = Vector3(-8, 0, 0)
	level.add_child(knacker)
	p.place(Vector3(-15, 0.6, 0))
	p.invincible = 30.0
	var broke: bool = await t._until(func() -> bool:
		if p.global_position.x > -14.5:
			p.place(Vector3(-15, 0.6, 0))
		return level.get_children().any(func(c: Node) -> bool: return c is BallThings.Wall and not (c as BallThings.Wall).visible), 12.0)
	ok("angelockter Knacker rennt die Keksmauer ein", broke, "")


# --- Zwei automatische Spieler in der Arena ---

## Gruppe raum_arena-stur-<grad>-<n> und raum_arena-klug-<grad>-<n>.
func stur() -> void:
	await _fight(false)


func klug() -> void:
	await _fight(true)


func _fight(clever: bool) -> void:
	var room := level as RoomArena
	var grade: int = t._group.get_slice("-", 2).to_int()
	seed(97 * (t._group.get_slice("-", 3).to_int() + 1))
	room._choose(grade)
	var games := 1 if t._group.ends_with("-bild") else 3
	var wins := 0
	var info := ""
	for g in games:
		var over := [0]
		var on_win := func() -> void: over[0] = 1
		var on_loss := func() -> void: over[0] = 2
		room.won.connect(on_win)
		room.lost.connect(on_loss)
		p.place(Vector3(0, 2.0, 0))
		p.hearts = p.max_hearts
		if clever and grade == 2: # auf Meisterbäcker nimmt man eine Leckerei mit
			p.snack.take("guss")
		p.rush.stop()
		room.begin()
		var fighter := Fighter.new(self, clever)
		var steps := 0
		var hits := 0
		var reached_wave := 0
		var seen := p.hearts
		while over[0] == 0 and steps < 120 * 150:
			fighter.step()
			steps += 1
			reached_wave = maxi(reached_wave, room.wave)
			if p.hearts < seen:
				hits += 1
				info += _culprit() + " "
			seen = p.hearts
			await tick()
		fighter.release()
		wins += int(over[0] == 1)
		info += "%s Runde %d, %d Treffer, %.0f s; " % [["Zeit um", "gewonnen", "verloren"][over[0]], reached_wave + 1, hits, steps / 120.0]
		room.won.disconnect(on_win)
		room.lost.disconnect(on_loss)
		room._stop()
		await t._until(func() -> bool: return not p.dead, 2.0)
		await t._wait(0.3)
	print("ERGEBNIS %s Grad %d: %d von %d gewonnen  %s" % ["klug" if clever else "stur", grade, wins, games, info])
	if clever:
		ok("reagierender Spieler kann gewinnen", wins >= 1, info)
	elif grade >= 1:
		ok("sturer Spieler verliert", wins == 0, info)


## Wer hat eben getroffen? Nächster Gegner mit Zustand, zum Auswerten.
func _culprit() -> String:
	var best := ""
	var near := 4.0
	for e: Node in get_tree().get_nodes_in_group("enemy"):
		var d := (e as Node3D).global_position.distance_to(p.global_position)
		if d < near:
			near = d
			best = "%s%s:%s" % [(e as Enemy).kind, "!" if (e as Enemy).strong else "", str(e.get("state"))]
	return best if best else "Klecks"


## Simulierter Spieler. stur: rennt zum nächsten Gegner und drückt den Schneebesen.
## klug: hält Abstand, wartet Angriffe ab, weicht mit 0,2 s Reaktionszeit aus, nutzt Wellen und Rausch.
class Fighter:
	var o: Proben
	var clever := false
	var clock := 0
	var hold := {}
	var plan := ""
	var plan_left := 0
	var side := 1.0
	var seen_danger := 0

	func _init(owner_node: Proben, smart: bool) -> void:
		o = owner_node
		clever = smart

	func release() -> void:
		o.t._go(Vector3.ZERO)
		for a: String in ["jump", "stomp", "whirl", "rush"]:
			Input.action_release(a)

	func tap(action: String, ticks := 6) -> void:
		if hold.get(action, 0) <= -4:
			hold[action] = ticks
			Input.action_press(action)

	func step() -> void:
		clock += 1
		for a: String in ["jump", "stomp", "whirl", "rush"]:
			hold[a] = maxi(int(hold.get(a, -10)) - 1, -10)
			if hold[a] == 0:
				Input.action_release(a)
		var p := o.p
		if p.dead:
			return
		var foes: Array[Enemy] = []
		for e: Node in o.get_tree().get_nodes_in_group("enemy"):
			if e is Enemy and not (e as Enemy).tossed:
				foes.append(e)
		if foes.is_empty():
			o.t._go(-p.global_position.normalized() * 0.4 if p.global_position.length() > 6.0 else Vector3.ZERO)
			return
		foes.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_squared_to(p.global_position) < b.global_position.distance_squared_to(p.global_position))
		if clever:
			think(foes)
		else:
			var e := foes[0]
			o.t._go(o.t._toward(e.global_position))
			if o.t._flat_dist(e.global_position) < 2.3:
				tap("whirl")

	func think(foes: Array[Enemy]) -> void:
		var p := o.p
		var me := p.global_position
		if p.rush.fill >= 1.0 and foes.size() >= 2:
			tap("rush")
		# 1. Gefahr erkennen
		var flee := Vector3.ZERO
		var leap := false
		for b: Node in o.get_tree().get_nodes_in_group("hittable"):
			if b is CreamBlob and not (b as CreamBlob)._returned:
				var d := me - (b as CreamBlob)._goal
				d.y = 0
				if d.length() < 1.8 and (b as CreamBlob)._left < 0.9:
					flee += (d.normalized() if d.length() > 0.1 else Vector3.RIGHT) * 2.0
		for e in foes:
			var d := me - e.global_position
			d.y = 0
			var far := d.length()
			var away := d.normalized()
			if e is Knacker:
				var k := e as Knacker
				if k.state == Knacker.State.ANGRY and far < 9.0:
					flee += away.rotated(Vector3.UP, side) * 1.2
				elif k.state == Knacker.State.CHARGE and k._dir.dot(away) > 0.6 and far < 10.0:
					flee += k._dir.cross(Vector3.UP) * (1.0 if k._dir.cross(Vector3.UP).dot(away) >= 0.0 else -1.0) * 3.0
					leap = leap or far < 3.2
			elif e is Brummer:
				var k := e as Brummer
				if k.state == Brummer.State.DIVE and (me - k._target).length() < 4.5:
					var off := me - k._target
					off.y = 0
					flee += (off.normalized() if off.length() > 0.3 else away.cross(Vector3.UP) * side) * 3.0
				elif k.state == Brummer.State.AIM and far < 9.0:
					flee += away.cross(Vector3.UP) * side * 2.5
			elif e is Spritzer:
				if (e as Spritzer)._puff > 0.0 and far < 5.0:
					flee += away * 3.0
			elif e is Gummidrop:
				if (e as Gummidrop)._air and far < 3.4:
					flee += away * 2.0
				elif far < 1.9:
					flee += away
		if flee.length() > 0.4:
			seen_danger += 1
		else:
			seen_danger = 0
		var rim := Vector3(me.x, 0, me.z).length()
		if seen_danger > 24: # 0,2 s Reaktionszeit
			if rim > 15.0:
				flee -= me.normalized() * 2.5
			o.t._go(flee.normalized())
			if leap:
				tap("jump", 14)
			return
		if clock % 240 == 0:
			side = 1.0 if randf() < 0.5 else -1.0
		# 2. Gelegenheit nutzen
		for e in foes:
			var far: float = o.t._flat_dist(e.global_position)
			var open := false
			if e is Knacker:
				open = (e as Knacker).state == Knacker.State.FLIPPED
				if (e as Knacker).state == Knacker.State.TIRED and far < 5.0 and p.grounded:
					o.t._go(o.t._toward(e.global_position))
					if far < 2.2:
						tap("stomp")
					return
			elif e is Brummer:
				open = (e as Brummer).state == Brummer.State.STUNNED
			elif e is Spritzer:
				open = ((e as Spritzer)._rest > 0.3 or Balance.level == 0) and (e as Spritzer)._puff <= 0.0
				if not open and far < 9.0 and far > 4.6 and (e as Spritzer)._puff <= 0.0 and not _guarded(foes, e):
					# Sahnering herauslocken: kurz hinein und wieder weg
					o.t._go(o.t._toward(e.global_position))
					return
			elif e is Gummidrop:
				open = ((e as Gummidrop)._skip > 0.4 or Balance.level == 0) and not (e as Gummidrop)._air
			if open and far < 8.0:
				o.t._go(o.t._toward(e.global_position))
				if far < 2.0:
					tap("whirl")
				return
		# 3. Sonst Wellen schicken und auf Abstand bleiben
		var near := foes[0]
		var gap: float = o.t._flat_dist(near.global_position)
		if p.grounded and gap > 2.8 and gap < 8.0 and not near is Brummer and int(hold.get("stomp", -10)) <= -4 and clock % 50 == 0:
			tap("stomp")
		var want: Vector3 = o.t._toward(near.global_position)
		var dir := want.cross(Vector3.UP) * side
		if gap < 4.5:
			dir -= want
		elif gap > 7.0:
			dir += want
		if rim > 14.0:
			dir -= me.normalized() * 1.5
		o.t._go(dir.normalized() * 0.85)

	func _guarded(foes: Array[Enemy], me: Enemy) -> bool:
		for e in foes:
			if e != me and e.global_position.distance_to(o.p.global_position) < 5.0:
				return true
		return false


# --- Bilder aus der Bewegung und Bildrate ---

## Gruppe raum_x-<test>-bild: fotografiert die Spielkamera, während der Test läuft.
func film(every := 1.6, most := 10) -> void:
	for i in most:
		await t._wait(every)
		await t._shot("film_%s_%02d" % [t._group.get_slice("-", 1), i])


func tempo() -> void:
	var room := level as Room
	if room and room.form_kind:
		p.become(room.form_kind.new(p))
	if level is RoomArena:
		(level as RoomArena).wave = 2
		(level as RoomArena)._send()
		p.place(Vector3(0, 1, 5))
	var spots: Array = SHOTS[t._group.get_slice("-", 0)]
	var times: Array[float] = []
	for spot: Array in spots:
		p.place(spot[0])
		level.camera.yaw = spot[1]
		level.camera.snap()
		await t._wait(0.3)
		var last := Time.get_ticks_usec()
		for i in 160:
			p.invincible = 1.0
			t._go(Vector3.FORWARD.rotated(Vector3.UP, i * 0.05) * 0.6)
			if i == 20:
				t._tap("stomp", 0.05)
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
	t._go(Vector3.ZERO)
	times.sort()
	var mean: float = times.reduce(func(a: float, b: float) -> float: return a + b) / times.size()
	var slow := times[int(times.size() * 0.98)]
	ok("60 FPS bei 1920x1080", slow < 16.7, "im Mittel %.0f FPS, langsamste 2 %% %.1f ms" % [1000.0 / mean, slow])


# --- Puddingbecken (Rohbau) ---

func _start_becken() -> RoomBecken:
	Balance.level = 1
	Game.data.options.difficulty = 1
	return level as RoomBecken


func _dive_at(pos: Vector3) -> void:
	if p.form == null:
		p.become(DiveForm.new(p))
	p.place(pos)
	p.invincible = 0.0
	level.camera.snap()
	await t._wait(0.3)


## Schwimmt mit den echten Tasten, in Kamerazonen nach deren Steuerung.
func _steer_to(target: Vector3) -> void:
	var d := target - p.global_position - Vector3.UP * 0.8
	var zone := ViewZone.at(p.global_position)
	var form := p.form as DiveForm
	form._kept_input = Vector2.ZERO
	if zone and zone.kind == ViewZone.Kind.SIDE:
		_stick(Vector2(d.dot(zone.global_basis.x), -d.y).limit_length(1.0))
	elif zone and zone.kind == ViewZone.Kind.TOP:
		_stick(Vector2(d.dot(zone.global_basis.x), d.dot(zone.global_basis.z)).limit_length(1.0))
	elif zone:
		var local := d.rotated(Vector3.UP, -zone.yaw(p.global_position))
		_stick(Vector2(local.x, local.z).limit_length(1.0))
	else:
		look_at_point(target)
		level.camera.pitch -= 0.28
		_stick(Vector2(0, -1) if d.length() > 0.4 else Vector2.ZERO)


func _stick(v: Vector2) -> void:
	for pair: Array in [["left", -v.x], ["right", v.x], ["forward", -v.y], ["back", v.y]]:
		if float(pair[1]) > 0.05:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func reach(target: Vector3, near := 1.2, timeout := 8.0) -> bool:
	for i in int(timeout * 120):
		if (p.global_position + Vector3.UP * 0.8).distance_to(target) < near:
			_stick(Vector2.ZERO)
			return true
		_steer_to(target)
		await tick()
	_stick(Vector2.ZERO)
	return false


func along(points: Array, near := 1.3) -> bool:
	for at: Vector3 in points:
		if not await reach(at, near):
			return false
	return true


func _coast(seconds: float) -> void:
	_stick(Vector2.ZERO)
	await t._wait(seconds)


## Oberfläche, Ofen, Lagune: ein ganzer Anfang ohne Versetzen.
func oben() -> void:
	var room := _start_becken()
	for at: Vector3 in [Vector3(0, 0, 54), Vector3(-2, 0, 47), Vector3(-2, 0, 32), Vector3(0, 0, 23)]:
		for i in 120 * 8:
			p.hearts = 3
			var d := Vector2(at.x - p.global_position.x, at.z - p.global_position.z)
			if d.length() < 1.6 and p.grounded:
				break
			t._go(Vector3(d.x, 0, d.y).normalized())
			var edge := p.grounded and p.surface and p.surface.edge_distance(p.global_position + Vector3(d.x, 0, d.y).normalized() * 1.2) < 0.0
			if edge:
				Input.action_press("jump")
			elif p.velocity.y < -8.0 or p.grounded:
				Input.action_release("jump")
			await tick()
	Input.action_release("jump")
	ok("über die Schokolade bis zum Ofen", p.global_position.z < 26.0 and p.global_position.y > RoomBecken.TOP - 2.0, p.global_position)
	await bake()
	Balance.level = 1
	t._go(Vector3.FORWARD)
	var form := p.form as DiveForm
	ok("taucht in die Lagune", await t._until(func() -> bool: return form != null and form.swimming, 7.0), p.global_position)
	t._go(Vector3.ZERO)
	await reach(Vector3(0, 24, -8), 1.5, 9.0)
	ok("der Blubberkuchen zerbricht die erste Scheibe vor den Augen", await t._until(func() -> bool: return not is_instance_valid(room.demo_glass), 6.0), p.global_position)
	await along([Vector3(0, 23.5, -18), Vector3(0, 21, -24)], 1.5)
	await t._wait(1.0)
	ok("die zweite Scheibe bleibt heil, die Taste steht dran", is_instance_valid(room.first_glass) and room.first_glass._sign.visible, "")
	ok("Glas hält ohne Stoß", not await reach(Vector3(0, 21, -36), 1.5, 3.0), "")
	await t._wait(8.0)
	ok("wer hängt, bekommt den nächsten Schritt gesagt", room.help.contains("Glas"), room.help)
	ok("danach schwimmt der Goldfisch voraus", await t._until(func() -> bool: return room.guide.visible, 9.0), "%.1f" % room.stage_time)
	await press("stomp")
	await t._wait(0.6)
	ok("nach dem Stoß ist der Weg frei", await reach(Vector3(0, 20, -36), 1.5, 5.0), p.global_position)
	ok("Checkpoint im Riff", room._station == 0, room._station)


func riff() -> void:
	var room := _start_becken()
	await _dive_at(Vector3(0, 18, -40))
	ok("Tor ist ohne Perlen zu", not room.gate.open, "")
	# Muschel
	await reach(room.pearls[0].global_position + Vector3(4, 4, 3), 1.5, 10.0)
	await press("stomp")
	await t._wait(0.8)
	ok("erste Perle: Muschel", await reach(room.pearls[0].global_position + Vector3.UP * 0.5, 0.9, 6.0) and room.pearls[0].follow >= 0, p.global_position)
	# Kuppel
	p.hearts = 3
	await along([Vector3(0, 24, -58), Vector3(15, 24, -70)])
	await press("stomp")
	await t._wait(0.6)
	await reach(room.pearls[1].global_position, 0.8, 6.0)
	ok("zweite Perle: Glaskuppel", room.pearls[1].follow >= 0, p.global_position)
	# Schwarm
	p.hearts = 3
	await along([Vector3(2, 24, -86), Vector3(-6, 19, -86)])
	await reach(room.pearls[2].global_position, 0.8, 2.5)
	ok("Schwarm lässt niemanden durch", room.pearls[2].follow < 0, p.global_position)
	await press("stomp")
	await t._wait(0.35)
	await reach(room.pearls[2].global_position, 0.8, 2.5)
	ok("dritte Perle: Schwarm verscheucht", room.pearls[2].follow >= 0, p.global_position)
	await reach(Vector3(0, 18, -101), 1.5, 8.0)
	ok("drei Perlen öffnen das Tor", await t._until(func() -> bool: return room.gate.open, 4.0), "")
	ok("durch das Tor", await reach(Vector3(0, 18, -114), 1.6, 6.0), p.global_position)
	# Strom: nur mitschwimmen und lenken
	var from := Time.get_ticks_msec()
	var best := 0.0
	var steps := 0
	for i in 120 * 14:
		if p.global_position.z < -167.0:
			break
		_steer_to(Vector3(0, 19.5, p.global_position.z - 12.0) if p.global_position.z < -155.0 else p.global_position + Vector3(0, 0.8, -8))
		best = maxf(best, p.velocity.length())
		steps += 1
		await tick()
	_stick(Vector2.ZERO)
	ok("Strom trägt bis zur Konditorei", p.global_position.z < -166.0, "%s nach %.1f s, bis %.0f m/s (%d)" % [p.global_position, steps / 120.0, best, from])


## Stößt eine Beere von from aus an, bis fertig() gilt.
func _shove(b: PuddingThings.Berry, from: Vector3, done: Callable, tries := 4) -> bool:
	for i in tries:
		if done.call():
			return true
		await reach(b.global_position + from, 0.9, 5.0)
		await press("stomp")
		_stick(Vector2.ZERO)
		await t._until(done, 1.6)
	return done.call()


func haus() -> void:
	var room := _start_becken()
	await _dive_at(Vector3(0, 19, -164))
	ok("Kamera wechselt zur Seite", await reach(Vector3(0, 19.5, -171), 1.2, 5.0) and ViewZone.at(p.global_position) != null, p.global_position)
	await t._wait(1.0)
	ok("Kamera steht seitlich", level.camera.global_position.x > 15.0, level.camera.global_position)
	var a := room.berries[0]
	ok("Raum A: geradeaus", await _shove(a, Vector3(0, 0, 3.2), func() -> bool: return a.socket.full), a.global_position)
	await t._wait(0.7)
	ok("Tür A offen", await along([Vector3(0, 16, -179), Vector3(0, 15.8, -186)]), p.global_position)
	# Raum B
	p.hearts = 3
	var b := room.berries[1]
	await reach(Vector3(0, 8.6, -190), 1.2, 5.0)
	ok("Raum B: nach oben und gegen den Strom", await _shove_at(b, b.socket.global_position, Rect2(183.8, 7.8, 11.4, 22), func() -> bool: return b.socket.full, 9), b.global_position)
	await t._wait(0.7)
	ok("Tür B offen", await along([Vector3(0, 21, -186), Vector3(0, 28.5, -190), Vector3(0, 28.6, -198.4)]), p.global_position)
	# Raum C
	p.hearts = 3
	var c := room.berries[2]
	await press("stomp")
	await t._wait(0.8)
	ok("Raum C: über die Kante", await _shove_at(c, Vector3(0, 26.5, -209.5), Rect2(197.8, 23.8, 13, 6.4), func() -> bool: return c.global_position.z < -207.6 or c.socket.full, 6), c.global_position)
	ok("Raum C: hinunter in die Mulde", await _shove_at(c, c.socket.global_position, Rect2(197.8, 8, 13, 22.4), func() -> bool: return c.socket.full, 8), c.global_position)
	await t._wait(0.7)
	ok("Ausgang", await along([Vector3(0, 21.2, -208.5), Vector3(0, 21.2, -215)]), p.global_position)


func keller() -> void:
	var room := _start_becken()
	await _dive_at(Vector3(0, 17.5, -171.5))
	await press("stomp")
	await t._wait(0.8)
	ok("Glasboden bricht, Konditor im Keller erreichbar", await along([Vector3(0, 10, -172), Vector3(0, 9, -178.8)], 1.6), p.global_position)
	# Ritt auf der Druckwelle zum hohen Keks
	await _dive_at(Vector3(14, 20, -76))
	level.camera.yaw = 0.0
	look_at_point(Vector3(14, 38, -86))
	level.camera.pitch -= 0.28
	await press("stomp")
	await t._wait(0.2)
	Input.action_press("forward")
	await press("whirl")
	await t._until(func() -> bool: return not (p.form as DiveForm).swimming, 2.0)
	Input.action_press("jump")
	for i in 120 * 3:
		if p.grounded:
			break
		t._go(t._toward(Vector3(14, 41, -92)))
		await tick()
	Input.action_release("jump")
	t._go(Vector3.ZERO)
	ok("Versteck über dem Riff mit dem Ritt erreichbar", p.grounded and p.global_position.y > RoomBecken.TOP + 5.0, p.global_position)
	# Niederlage: zurück zum letzten Checkpoint, Glocke bleibt
	await _dive_at(Vector3(0, 16, -186))
	await t._wait(0.3)
	p.hearts = 1
	p.invincible = 0.0
	p.hurt(p.global_position + Vector3.UP)
	await t._wait(2.2)
	ok("nach der Niederlage am Checkpoint, noch mit Glocke", not p.dead and p.form is DiveForm and p.global_position.distance_to(p.checkpoint) < 5.0 and p.checkpoint.z < -160.0, "%s %s" % [p.global_position, p.checkpoint])
	ok("Raum bleibt heil", is_instance_valid(room), "")


func krawall() -> void:
	var room := _start_becken()
	await _dive_at(RoomBecken.ARENA + Vector3(3, -0.5, 3))
	var won := false
	var hits := 0
	var seen := p.hearts
	player_safe(true)
	await press("stomp")
	await t._until(func() -> bool: return room.arena_wave >= 0, 2.0)
	ok("Gong startet den Kampf", room.arena_wave == 0, room.arena_wave)
	await t._wait(1.0)
	ok("Blick von oben", level.camera.global_position.y > RoomBecken.ARENA.y + 12.0, level.camera.global_position)
	player_safe(false)
	seen = p.hearts
	var wait := 0
	var round_at: Array[int] = []
	for i in 120 * 55:
		if room.arena_done or p.dead:
			break
		if round_at.size() <= room.arena_wave:
			round_at.append(i / 120)
		if p.hearts < seen:
			hits += 1
		seen = p.hearts
		wait -= 1
		var near: Qualle = null
		for e in room.arena_foes:
			var q := e as Qualle
			if near == null or q.global_position.distance_to(p.global_position) < near.global_position.distance_to(p.global_position):
				near = q
		if near:
			var off := p.global_position - near.global_position
			off.y = 0
			var aim := RoomBecken.ARENA - near.global_position # von innen nach außen stoßen
			aim.y = 0
			var goal := near.global_position + (aim.normalized() if aim.length() > 1.0 else off.normalized()) * 3.4
			if near.state == Qualle.State.STUNNED and near._v.length() < 4.0:
				goal = near.global_position
				if off.length() < 4.0 and wait <= 20:
					_do_tap("whirl")
					wait = 60
			if near.state == Qualle.State.SWELL and off.length() < 4.6:
				goal = p.global_position + off.normalized() * 4.0
			_steer_to(goal + Vector3.UP * 0.8)
			if wait <= 0 and off.length() < 4.6 and near.state != Qualle.State.STUNNED:
				_do_tap("stomp")
				wait = 90
		await tick()
	for e in room.arena_foes:
		print("Rest ", e.global_position, " ", (e as Qualle).state, " Klecks ", p.global_position, " gefroren ", p.frozen)
	won = room.arena_done
	_stick(Vector2.ZERO)
	ok("Arena mit Stößen gewonnen", won, "%d Treffer, Runde %d, Herzen %d, Rundenbeginn %s s, tot %s" % [hits, room.arena_wave + 1, p.hearts, round_at, p.dead])


func player_safe(on: bool) -> void:
	p.invincible = 999.0 if on else 0.0


func _do_tap(action: String) -> void:
	Input.action_press(action)
	get_tree().create_timer(0.05, true, true).timeout.connect(func() -> void: Input.action_release(action))


func wal() -> void:
	var room := _start_becken()
	await _dive_at(Vector3(4, 17, -240))
	for i in 120 * 8:
		if p.global_position.x > 100.0:
			break
		_steer_to(room.whale.mouth())
		await tick()
	_stick(Vector2.ZERO)
	await t._wait(1.2)
	ok("der Wal verschluckt Klecks", p.global_position.x > 100.0 and not p.frozen, p.global_position)
	var x := RoomBecken.BELLY_X
	await reach(Vector3(x, 18, -10), 1.2, 6.0)
	ok("Tor 1 ist zu", not room.belly_doors[0].open, "")
	await press("stomp")
	ok("Kette öffnet Tor 1", await t._until(func() -> bool: return room.belly_doors[0].open, 4.0), "")
	await t._wait(0.6)
	ok("weiter", await reach(Vector3(x, 16, -27), 1.3, 6.0), p.global_position)
	await reach(Vector3(x, 14, -29.5), 1.2, 4.0)
	await press("stomp")
	await t._wait(3.0)
	ok("Kette mit Lücke reicht nicht", not room.belly_doors[1].open, "")
	var b := room.loose
	ok("Perle in die Lücke geschoben", await _shove_to(b, b.socket, 10), b.global_position)
	await reach(Vector3(x, 14, -30), 1.2, 5.0)
	await press("stomp")
	ok("ganze Kette öffnet Tor 2", await t._until(func() -> bool: return room.belly_doors[1].open, 5.0), "")
	await t._wait(0.6)
	ok("weiter zum Wettlauf", await reach(Vector3(x, 16, -57), 1.3, 9.0), p.global_position)
	await press("stomp")
	var raced: bool = await reach(Vector3(x, 14, -86.5), 1.5, 8.0)
	ok("Wettlauf gegen die Kette gewonnen", raced, p.global_position)
	await reach(Vector3(x, 15, -89), 1.2, 4.0)
	await press("stomp")
	ok("der Wal niest", await t._until(func() -> bool: return room.riding, 4.0), "")
	await t._wait(3.0)
	var y := p.global_position.y
	ok("reitet auf dem Wal", p.global_position.distance_to(room.whale.global_position) < 8.0, "%.1f" % y)
	ok("Wal bringt Klecks zum Boss", await t._until(func() -> bool: return not room.riding and room.boss.state != Blubber.State.SLEEP, 16.0), p.global_position)


## Schiebt Beere b in die Mulde s: stellt sich immer auf die Gegenseite.
func _shove_to(b: PuddingThings.Berry, s: PuddingThings.Socket, tries: int) -> bool:
	return await _shove_at(b, s.global_position, Rect2(24, 9, 26, 14), func() -> bool: return s.full, tries)


func _shove_at(b: PuddingThings.Berry, goal: Vector3, area: Rect2, done: Callable, tries: int) -> bool:
	for i in tries:
		if done.call():
			break
		var way := goal - b.global_position
		var spot := b.global_position - way.normalized() * clampf(9.0 - way.length() * 0.5, 2.8, 6.0)
		var flat := Vector2(-spot.z, spot.y).clamp(area.position, area.end)
		spot = Vector3(spot.x, flat.y, -flat.x)
		var side := Vector3(0, way.normalized().z, -way.normalized().y) * 2.6 # um die Beere herum
		if (p.global_position - b.global_position).dot(way) > 0.0:
			await reach(b.global_position + side, 1.2, 2.0)
		await reach(spot, 0.8, 3.0)
		await press("stomp")
		_stick(Vector2.ZERO)
		await t._until(done, 1.3)
	return done.call()


## Gruppe raum_becken-blubber-<grad>-<n>: reagierender Spieler, raum_becken-dumm-<grad>-<n>: sturer.
func blubber() -> void:
	await _boss_fight(true)


func dumm() -> void:
	await _boss_fight(false)


func _boss_fight(clever: bool) -> void:
	var room := _start_becken()
	var grade: int = t._group.get_slice("-", 2).to_int()
	seed(31 * (t._group.get_slice("-", 3).to_int() + 1))
	Balance.level = grade
	p.max_hearts = Balance.of("hearts")
	p.hearts = p.max_hearts
	await _dive_at(RoomBecken.BOSS + Vector3(0, 0, 16))
	var foe := room.boss
	var over := [0]
	foe.beaten.connect(func() -> void: over[0] = 1)
	p.defeated.connect(func() -> void: over[0] = 2 if over[0] == 0 else over[0])
	var hits := 0
	var seen := p.hearts
	var wait := 0
	var steps := 0
	var info := ""
	for i in 120 * 62:
		if over[0]:
			break
		steps += 1
		wait -= 1
		if p.hearts < seen:
			hits += 1
			info += Blubber.State.keys()[foe.state] + " "
		seen = p.hearts
		var to := foe.global_position - p.global_position
		to.y = 0
		var flat := to.normalized()
		var goal := foe.global_position
		if clever:
			goal = foe.global_position - flat * 9.5 # Abstand halten
			for th: Node3D in get_tree().get_nodes_in_group("thorn"):
				var thorn := th as Blubber.Thorn
				if not thorn.back and thorn.global_position.distance_to(p.global_position) < 5.5 and wait <= 0:
					_do_tap("stomp")
					wait = 88
			match foe.state:
				Blubber.State.PUFF, Blubber.State.ROLL:
					goal = p.global_position + flat.cross(Vector3.UP) * 6.0 * (1.0 if (p.global_position - RoomBecken.BOSS).dot(flat.cross(Vector3.UP)) < 0.0 else -1.0)
					if foe.state == Blubber.State.ROLL and to.length() < 8.0 and wait <= 0:
						_do_tap("whirl")
						wait = 60
				Blubber.State.DIZZY:
					goal = foe.global_position - flat * 4.4
					if to.length() < 6.5 and wait <= 0:
						_do_tap("stomp")
						wait = 88
				Blubber.State.INHALE:
					goal = p.global_position - flat * 6.0
					if to.length() < 8.5 and wait <= 0:
						_do_tap("stomp")
						wait = 88
				Blubber.State.LEAK:
					goal = foe.global_position
					if to.length() < 5.0 and wait <= 0:
						_do_tap("whirl")
						wait = 92
		elif wait <= 0:
			_do_tap("whirl")
			wait = 95
		_steer_to(goal + Vector3.UP * 0.8)
		await tick()
	_stick(Vector2.ZERO)
	print("BOSS %s Grad %d: %s, %d Treffer, %d Leben übrig, %.0f s, %s" % ["klug" if clever else "stur", grade, ["Zeit um", "gewonnen", "verloren"][over[0]], hits, foe.lives, steps / 120.0, info])
	if over[0] == 1:
		await t._wait(2.6)
		await along([Vector3(0, 30, -368), Vector3(0, 34, -374)], 1.8)
		for i in 120 * 6:
			if finished():
				break
			t._go(t._toward(room.goal_at)) if not (p.form as DiveForm).swimming else _steer_to(Vector3(0, 40, -380))
			if int(i / 40.0) % 2 == 0:
				Input.action_press("jump")
			else:
				Input.action_release("jump")
			await tick()
		_stick(Vector2.ZERO)
		Input.action_release("jump")
		ok("Ziel erreichbar", finished(), p.global_position)
	ok("reagierender Spieler gewinnt" if clever else "sturer Spieler gewinnt nicht", (over[0] == 1) == clever, "")


## Sucht Bremsen: misst die Bildzeit, während je ein Teil des Levels unsichtbar ist.
func bremse() -> void:
	p.become(DiveForm.new(p))
	p.invincible = 999.0
	p.place(Vector3(0, 20, -42))
	level.camera.snap()
	await t._wait(1.0)
	var parts := {"nichts": []}
	for c in level.get_children():
		if c is Node3D and not (c is Player or c is Camera3D):
			var s := c.get_script() as Script
			var kind: String = s.get_global_name() if s and s.get_global_name() else (s.resource_path.get_file() + ":" + str(s.get_instance_id() % 1000) if s else c.get_class())
			if not parts.has(kind):
				parts[kind] = []
			parts[kind].append(c)
	for kind: String in parts:
		for n: Node3D in parts[kind]:
			n.visible = false
		var from := Time.get_ticks_usec()
		var n := 0
		while n < 40 and Time.get_ticks_usec() - from < 1500000:
			await get_tree().process_frame
			n += 1
		print("BREMSE ohne %-22s %3d Stück  %.1f ms, Zeichenaufrufe %d, Physik %.1f ms" % [kind, (parts[kind] as Array).size(), (Time.get_ticks_usec() - from) / 1000.0 / n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
		for n2: Node3D in parts[kind]:
			n2.visible = true
	ok("gemessen", true, "")


## Ahnungsloser Spieler: kennt das Level nicht und folgt nur der eingeblendeten Hilfe.
## Gruppe raum_becken-ahnungslos-<abschnitt>: 0 ab dem Ofen, 1 ab der Konditorei, 2 ab dem Wal.
func ahnungslos() -> void:
	var room := _start_becken()
	var part: int = t._group.get_slice("-", 2).to_int()
	await _dive_at([Vector3(0, 30, 2), Vector3(0, 19, -164), Vector3(0, 18, -225)][part])
	var last: String = ["strom", "wal", ""][part]
	var log_line := ""
	var seen := ""
	var since := 0
	var wait := 0
	var stuck := 0
	var spot := p.global_position
	var detour := Vector3.ZERO
	var steps := 0
	var done := false
	for i in 120 * 200:
		steps = i
		p.hearts = 3 # hier geht es um den Weg, nicht ums Überleben
		p.max_hearts = 3
		if room.stage != seen:
			if seen:
				log_line += "%s %.0f s, " % [seen, (i - since) / 120.0]
			seen = room.stage
			since = i
		if (last and room.stage == last) or room.riding:
			done = true
			break
		wait -= 1
		stuck -= 1
		if i % 150 == 149: # kommt nicht voran: ausweichen wie jeder Mensch
			if spot.distance_to(p.global_position) < 0.8 and room.stage_goal != Vector3.INF and p.global_position.distance_to(room.stage_goal) > 2.0:
				stuck = 90
				detour = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * 6.0
			spot = p.global_position
		if p.frozen or room.stage_goal == Vector3.INF:
			_stick(Vector2.ZERO)
		else:
			var goal := p.global_position + detour if stuck > 0 else room.stage_goal
			var near := (p.global_position + Vector3.UP * 0.8).distance_to(room.stage_goal)
			if near > 1.0 or stuck > 0:
				_steer_to(goal)
			else:
				_stick(Vector2.ZERO)
			var reach_at := 1.6 if room.stage.begins_with("beere") or room.stage == "luecke" else 5.0
			if room.stage_text.contains("{stomp}") and near < reach_at and wait <= 0:
				_do_tap("stomp")
				wait = 150
		await tick()
	_stick(Vector2.ZERO)
	log_line += "%s %.0f s" % [seen, (steps - since) / 120.0]
	print("WEG ", log_line)
	ok("nur mit der eingeblendeten Hilfe durch", done, "%s, %s" % [p.global_position, log_line])
	p.max_hearts = 3


# --- Das Meer kippt ---

func _start_kipp(at := Vector3.INF) -> RoomKipp:
	Balance.level = 1
	Game.data.options.difficulty = 1
	if at != Vector3.INF:
		p.become(DiveForm.new(p))
		p.place(at)
		p.invincible = 0.0
		level.camera.snap()
		await t._wait(0.5)
	return level as RoomKipp


## Stampfen halten (echte Zeit wie am Rechner: 120 Schritte je Sekunde) und loslassen.
func hold_tip(seconds := 0.7) -> void:
	Input.action_press("stomp")
	for i in int(seconds * 120):
		await tick()
	Input.action_release("stomp")
	await tick()
	await tick()


## Regeln: tippen, halten, abbrechen, Korken, versperrter Weg, eigene Woge.
func kippen() -> void:
	var top := RoomKipp.TOP
	var room: RoomKipp = await _start_kipp(Vector3(10, top + 0.6, -20))
	var sea := room.seas[0]
	ok("steht auf der Puddinghaut", p.grounded and p.surface == sea.skin, p.global_position)
	await press("stomp", 0.1)
	await t._wait(0.6)
	ok("Tippen: Welle, Meer bleibt fest", sea.solid and Waves.active.size() > 0, Waves.active.size())
	Waves.clear()
	Input.action_press("stomp")
	await t._until(func() -> bool: return (p.form as DiveForm).charging, 1.0)
	for i in 30:
		await tick()
	ok("Halten: Zeitlupe", Engine.time_scale < 0.3 and (p.form as DiveForm).armed, Engine.time_scale)
	await press("whirl", 0.05)
	ok("Schneebesen bricht ab, Zeit läuft normal", not (p.form as DiveForm).charging and is_equal_approx(Engine.time_scale, 1.0), Engine.time_scale)
	Input.action_release("stomp")
	await t._wait(0.3)
	ok("nach dem Abbruch bleibt es fest", sea.solid)
	await hold_tip()
	ok("Loslassen kippt: flüssig", not sea.solid)
	await t._wait(0.8)
	ok("Klecks bricht ein und schwimmt", (p.form as DiveForm).swimming, p.global_position)
	ok("nur dieses Becken kippt", not room.seas[1].solid and not room.seas[2].solid)
	# tief tauchen, dann Korken
	await reach(Vector3(8, top - 7.0, -20), 1.5, 5.0)
	await t._wait(0.3)
	var deep := p.global_position.y
	await hold_tip()
	ok("fest", sea.solid)
	await t._until(func() -> bool: return not (p.form as DiveForm)._cork, 1.5)
	await t._until(func() -> bool: return p.grounded, 3.0)
	ok("Korken: aus der Tiefe auf die Haut", p.grounded and p.global_position.y > top - 1.0 and deep < top - 5.0, "%.1f -> %.1f" % [deep, p.global_position.y])
	ok("Zeit läuft wieder normal", is_equal_approx(Engine.time_scale, 1.0), Engine.time_scale)
	# unter dem Damm ist kein Platz
	await hold_tip()
	await t._wait(0.5)
	p.place(Vector3(0, RoomKipp.HOLE_Y - 0.8, -30.5))
	await t._wait(0.2)
	await hold_tip()
	ok("unter dem Damm versperrt", not sea.solid and (p.form as DiveForm).swimming, p.global_position)
	# eigene Woge an der Oberfläche
	p.place(Vector3(9, top - 1.2, -20))
	await t._wait(0.4)
	Input.action_press("stomp")
	await t._wait(0.02)
	for i in 200:
		await tick()
	Input.action_release("stomp")
	await tick()
	await tick()
	var best := 0.0
	var best_at := Vector3.ZERO
	for a in 16:
		for r in 30:
			var at := Vector3(9, top, -20) + Vector3(cos(TAU * a / 16.0), 0, sin(TAU * a / 16.0)) * r * 0.4
			if sea.skin.edge_distance(at) > 0.0 and sea.level(at) - top > best:
				best = sea.level(at) - top
				best_at = at
	ok("eigene Woge steht als Hügel, über 2,5 m", sea.solid and best > 2.5, "%.2f m, Radius %.1f" % [best, Vector2(best_at.x - 9, best_at.z + 20).length()])
	await t._until(func() -> bool: return p.grounded, 3.0)
	var peak := 0.0
	for i in 240:
		t._go(t._toward(best_at + (best_at - Vector3(9, top, -20)) * 0.0))
		peak = maxf(peak, p.global_position.y - top if p.grounded else 0.0)
		if p.grounded and p.surface == sea.skin:
			var gap := absf(p.global_position.y - p.surface.height(p.global_position))
			if gap > 0.05:
				ok("steht auf dem, was man sieht", false, gap)
				break
		await tick()
	t._go(Vector3.ZERO)
	ok("Klecks läuft auf die Woge", peak > best - 0.5, "%.2f von %.2f m" % [peak, best])
	var before := sea.swells[0].age
	await t._wait(0.5)
	ok("eingefroren bleibt eingefroren", is_equal_approx(before, sea.swells[0].age))
	await hold_tip()
	await t._wait(0.3)
	ok("geschmolzen läuft sie weiter", sea.swells.is_empty() or sea.swells[0].age > before)


## Wie oft passt der Moment? Anteil der Zeit, in der Fontänen und Fischzug eine Treppe bilden.
func fenster() -> void:
	var room: RoomKipp = await _start_kipp()
	var top := RoomKipp.TOP
	var fits := 0
	var longest := 0
	var run := 0
	for i in 1000:
		var s := i / 1000.0 * room.geysers[0].beat * 2.0
		var good := steps_fit(room.geysers.map(func(g: TipThings.Geyser) -> float: return g.at_time(s)), RoomKipp.DAM + 0.3)
		run = run + 1 if good else 0
		longest = maxi(longest, run)
		fits += 1 if good else 0
	var window := longest / 1000.0 * room.geysers[0].beat * 2.0
	print("FENSTER Fontänen: %.0f %% der Zeit, längstes %.2f s, in Zeitlupe %.1f s" % [fits / 10.0, window, window / Tuning.TIP_SLOW])
	ok("Fontänen: Fenster mindestens 0,8 s", window >= 0.8, window)
	var tr := room.train
	fits = 0
	run = 0
	longest = 0
	for i in 1000:
		tr.clock = i / 1000.0 * tr.cycle()
		var good := arch_fits(tr, top)
		run = run + 1 if good else 0
		longest = maxi(longest, run)
		fits += 1 if good else 0
	window = longest / 1000.0 * tr.cycle()
	print("FENSTER Fischzug: %.0f %% der Zeit, längstes %.2f s" % [fits / 10.0, window])
	ok("Fischzug: Fenster mindestens 0,8 s", window >= 0.8, window)


func steps_fit(tops: Array, goal: float) -> bool:
	var at := 0.0
	for h: float in tops + [goal]:
		if h - at > 2.35 or h < at - 0.8:
			return false
		at = h
	return true


## Reicht der eingefrorene Zug vom Meer bis über den Damm?
func arch_fits(tr: TipThings.Train, top: float) -> bool:
	var at := top
	for i in range(tr.N - 1, -1, -1):
		var k := tr.share(i)
		if k <= 0.0 or k >= 1.0:
			continue
		var h := tr.spot(k).y + 0.42
		if h - at > 2.4:
			return false
		if at >= top + RoomKipp.DAM - 1.0:
			return true
		at = h
	return at >= top + RoomKipp.DAM - 1.0


## Der ganze Weg vom Start bis zur Torte ohne Versetzen.
func weg() -> void:
	var room: RoomKipp = await _start_kipp()
	var top := RoomKipp.TOP
	var clock := 0
	var stamp := func(what: String) -> void: print("WEG %s bei z %.0f, y %.1f" % [what, p.global_position.z, p.global_position.y - top])
	await t._until(func() -> bool: return p.grounded, 3.0)
	await bake()
	await t._until(func() -> bool: return p.grounded, 3.0)
	await walk_to(Vector3(3, top, -18), 6.0)
	stamp.call("über die Haut")
	await hold_tip()
	await t._wait(0.5)
	ok("eingebrochen", (p.form as DiveForm).swimming, p.global_position)
	ok("unter dem Damm durch", await along([Vector3(0, RoomKipp.HOLE_Y, -25), Vector3(0, RoomKipp.HOLE_Y, -34), Vector3(-4, top - 1.0, -45)], 1.5), p.global_position)
	stamp.call("Becken 2")
	# Fontänen: warten, halten, im passenden Moment loslassen
	await _wait_then_tip(func() -> bool: return steps_fit(room.geysers.map(func(g: TipThings.Geyser) -> float: return g.tall), RoomKipp.DAM + 0.3))
	await t._until(func() -> bool: return p.grounded, 3.0)
	for g in room.geysers:
		if g.tall < 1.0:
			continue
		ok("auf Fontäne %.1f m" % g.tall, await hop_to(Vector3(g.global_position.x, top + g.tall, g.global_position.z), 1.2), p.global_position)
	if not await hop_to(Vector3(0.5, top + RoomKipp.DAM + 0.3, -70.5), 1.4):
		ok("auf dem Damm", false, p.global_position)
		return
	await snap_shot("damm")
	stamp.call("Damm 2")
	await walk_to(Vector3(0, top, -78), 5.0)
	await t._wait(1.2)
	stamp.call("Becken 3")
	await reach(Vector3(-11, top - 0.6, -88), 1.5, 5.0)
	await _wait_then_tip(func() -> bool: return arch_fits(room.train, top) and room.train.share(0) > 0.6)
	await t._until(func() -> bool: return p.grounded, 3.0)
	var climbed := true
	for i in range(TipThings.Train.N - 1, -1, -1):
		var f := room.train.fish[i]
		if not f.on or f.global_position.z > -90.0 or f.global_position.z < -108.0:
			continue
		climbed = climbed and await hop_to(f.global_position + Vector3.UP * 0.42, 0.8)
	await snap_shot("fischweg")
	ok("über den Fischzug geklettert", climbed, p.global_position)
	await hop_to(Vector3(-0.8, top + RoomKipp.DAM + 0.3, -110.5), 1.6)
	if p.global_position.y < top + RoomKipp.DAM or p.global_position.z > -108.0:
		ok("auf dem zweiten Damm", false, p.global_position)
		return
	stamp.call("Damm 3")
	await walk_to(Vector3(0, top, -118), 5.0)
	await t._wait(1.2)
	await reach(Vector3(0, top - 0.6, -139), 1.3, 10.0)
	stamp.call("Becken 4")
	Input.action_press("stomp")
	await t._until(func() -> bool: return (p.form as DiveForm).armed, 2.0)
	await t._until(func() -> bool: return room.seas[3].level(Vector3(0, 0, -142.8)) > top + 2.6, 4.0)
	Input.action_release("stomp")
	await t._until(func() -> bool: return p.grounded, 3.0)
	await t._wait(0.2)
	await snap_shot("woge")
	stamp.call("Woge steht, %.1f m am Turm" % (room.seas[3].level(Vector3(0, 0, -142.8)) - top))
	await walk_to(Vector3(0, top, -142.9), 3.0)
	ok("von der eigenen Woge auf den Turm", await hop_to(Vector3(0, top + 5.2, -146), 1.6), p.global_position)
	await walk_to(room.goal_at, 3.0)
	await t._wait(0.3)
	ok("Ziel erreicht", finished(), p.global_position)
	ok("kein Sturz, keine Zeitlupe übrig", is_equal_approx(Engine.time_scale, 1.0) and p.hearts == p.max_hearts, "%s %s" % [Engine.time_scale, p.hearts])


## Bild aus einem bestimmten Moment, nur in Gruppen mit der Endung -bild.
func snap_shot(what: String) -> void:
	if t._group.ends_with("-bild"):
		await t._shot("kipp_" + what)


func _wait_then_tip(good: Callable) -> void:
	_stick(Vector2.ZERO)
	for i in 120 * 25: # Moment abwarten, dann drücken und zielen
		if good.call():
			break
		await tick()
	Input.action_press("stomp")
	await t._until(func() -> bool: return (p.form as DiveForm).armed, 2.0)
	for i in 120 * 12:
		if good.call():
			break
		await tick()
	_shots_taken += 1
	await snap_shot("%d_zielen" % _shots_taken)
	Input.action_release("stomp")
	await tick()
	await tick()
	await snap_shot("%d_kippt" % _shots_taken)
	await t._until(func() -> bool: return p.grounded, 3.0)
	await t._wait(0.5)
	await snap_shot("%d_fest" % _shots_taken)


var _shots_taken := 0


func walk_to(at: Vector3, timeout := 5.0) -> bool:
	for i in int(timeout * 120):
		if t._flat_dist(at) < 0.5 or (p.form as DiveForm).swimming:
			break
		t._go(t._toward(at))
		await tick()
	t._go(Vector3.ZERO)
	return t._flat_dist(at) < 1.0


## Mit gehaltenem Sprung auf eine Stelle, notfalls mehrere Versuche.
func hop_to(at: Vector3, near: float) -> bool:
	for tries in 3:
		await t._until(func() -> bool: return p.grounded, 3.0)
		level.camera.yaw = atan2(p.global_position.x - at.x, p.global_position.z - at.z)
		await tick()
		var run: float = t._flat_dist(at)
		while run > 4.2 and p.grounded:
			t._go(t._toward(at))
			await tick()
			run = t._flat_dist(at)
		Input.action_press("jump")
		for i in 260:
			t._go(t._toward(at) * clampf(t._flat_dist(at) * 0.8, 0.0, 1.0))
			await tick()
			if i > 12 and p.grounded:
				break
		Input.action_release("jump")
		t._go(Vector3.ZERO)
		await t._until(func() -> bool: return p.grounded, 3.0)
		if t._flat_dist(at) < near and absf(p.global_position.y - at.y) < 1.0:
			return true
	return false


## Gezeichnete Wogen gegen gerechnete, 40000 Punkte.
func wogenformel() -> void:
	var sea := Sea.new(Vector3(40, 10, 40))
	sea.position = Vector3(0, 200, 0)
	level.add_child(sea)
	for spec: Array in [[Vector3(-5, 0, 3), 3.4, 1.2], [Vector3(8, 0, -6), 2.6, 2.4], [Vector3(2, 0, 9), 3.0, 0.5]]:
		sea.swell(spec[0], spec[1])
		sea.swells.back().age = spec[2]
	sea.solid = true
	var size := 200
	var mat := ShaderMaterial.new()
	mat.shader = load("res://tests/swell_formula.gdshader")
	var list := PackedVector4Array()
	list.resize(Sea.SWELLS)
	for i in sea.swells.size():
		var w := sea.swells[i]
		list[i] = Vector4(w.origin.x, w.origin.z, w.radius_at(w.age), w.height_at(w.age))
	mat.set_shader_parameter("swell", list)
	mat.set_shader_parameter("swell_count", sea.swells.size())
	mat.set_shader_parameter("swell_width", Tuning.SWELL_WIDTH)
	var rect := ColorRect.new()
	rect.size = Vector2(size, size)
	rect.material = mat
	var view := SubViewport.new()
	view.size = Vector2i(size, size)
	view.use_hdr_2d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(rect)
	add_child(view)
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := view.get_texture().get_image()
	var worst := 0.0
	for y in size:
		for x in size:
			var px := (x + 0.5) / size * 40.0 - 20.0
			var pz := (y + 0.5) / size * 40.0 - 20.0
			worst = maxf(worst, absf(img.get_pixel(x, y).r - sea.swell_at(px, pz)))
	ok("Wogen: Shader = Logik, Abweichung unter 5 mm", worst < 0.005, "%.5f m" % worst)


## Wildes Drücken: nie im festen Pudding eingeschlossen, nie in Zeitlupe hängen geblieben.
## Gruppe raum_kipp-chaos-<startwert>
func chaos() -> void:
	var rng := RandomNumberGenerator.new()
	var run: int = t._group.get_slice("-", 2).to_int()
	rng.seed = 77 + run
	var room: RoomKipp = await _start_kipp(Vector3(0, RoomKipp.TOP + 1.0, [-20.0, -40.0, -85.0, -125.0][run % 4]))
	var trapped := 0
	var worst := 0
	var slow := 0
	var slowest := 0
	var tips := [0]
	for s in room.seas:
		s.tipped.connect(func(_on: bool) -> void: tips[0] += 1)
	var last_free := p.global_position
	var lost := 0
	var dry := 0
	for i in 120 * 45:
		if i % 25 == 0:
			_stick(Vector2.from_angle(rng.randf() * TAU) * rng.randf())
			level.camera.pitch = rng.randf_range(-1.0, 0.6)
			for action: Array in [["jump", 0.4, 0.6], ["whirl", 0.06, 1.0], ["stomp", 0.5, 0.25]]: # Name, drücken, loslassen
				if not Input.is_action_pressed(action[0]) and rng.randf() < action[1]:
					Input.action_press(action[0])
				elif Input.is_action_pressed(action[0]) and rng.randf() < action[2]:
					Input.action_release(action[0])
		await tick()
		var me := p.global_position
		var sea := Sea.near(me)
		var form := p.form as DiveForm
		var inside := sea != null and sea.solid and form._cork == null and me.y < sea.level(me) - 1.2 and not p.dead
		trapped = trapped + 1 if inside else 0
		if trapped == 60:
			print("GEFANGEN ", me, " vorher frei ", last_free)
		if not inside:
			last_free = me
		lost = lost + 1 if sea == null and not p.dead else 0
		if form.swimming and Water.here(me + Vector3.DOWN) == null and form._cork == null and not p.dead:
			dry += 1
		if lost > 120 * 3: # am Rand oder auf der Startinsel: zurück ins Becken
			lost = 0
			var s := room.seas[rng.randi() % 4]
			p.place(s.position + Vector3(rng.randf_range(-12, 12), 2.0, rng.randf_range(-10, 10)))
		worst = maxi(worst, trapped)
		slow = slow + 1 if Engine.time_scale < 0.9 and not form.charging else 0
		slowest = maxi(slowest, slow)
		if not me.is_finite() or me.y < Tuning.SEA_Y - 2.0:
			ok("Position bleibt gültig", false, me)
			return
	_stick(Vector2.ZERO)
	for action: String in ["jump", "whirl", "stomp"]:
		Input.action_release(action)
	await t._wait(1.0)
	ok("nie im festen Pudding eingeschlossen", worst < 60, "%d Schritte, %d-mal gekippt" % [worst, tips[0]])
	ok("oft genug gekippt, damit der Test etwas sagt", tips[0] >= 5, tips[0])
	ok("schwimmt nie in der Luft", dry < 5, "%d Schritte" % dry)
	ok("Zeitlupe endet immer", slowest < 40 and is_equal_approx(Engine.time_scale, 1.0), "%d Schritte" % slowest)


# --- Hafen ---

func _start_hafen(at := Vector3.INF) -> RoomHafen:
	Balance.level = 1
	Game.data.options.difficulty = 1
	if at != Vector3.INF:
		p.place(at)
		p.invincible = 0.0
	level.camera.snap()
	await t._wait(0.4)
	return level as RoomHafen


func _view(name_it: String, at: Vector3, yaw: float, wait := 0.8, pitch := Tuning.CAM_PITCH) -> void:
	p.place(at)
	p.invincible = 0.0
	level.camera.yaw = yaw
	level.camera.pitch = pitch
	level.camera.snap()
	await t._wait(wait)
	await t._shot("hafen_" + name_it)


## Bilder der wichtigsten Zustände: festes Meer, Plumps, Abend, Walsprung, Fest.
func zustand() -> void:
	var h := await _start_hafen()
	var top := RoomHafen.TOP
	h.sea.tip(Vector3(0, top, 20))
	await t._wait(6.0)
	await _view("fest", Vector3(4, top + 1.0, 26), 0.2, 1.0)
	await _view("ball", Vector3(-12, top + 1.0, 24), 1.4, 1.0)
	h.sea.tip(Vector3(0, top, 20))
	await t._wait(0.7)
	await t._shot("hafen_plumps")
	h._night_goal = 0.5
	h.set_night(0.5)
	await _view("abend", RoomHafen.TOWER * Vector3(1, 0, 0) + h.shore(60, 3.0) + Vector3.UP, 1.0, 1.0)
	h.done = {"a": 1, "b": 1, "c": 1}
	h._night_goal = 0.8
	h.set_night(0.8)
	h.whale.wake()
	await t._until(func() -> bool: return h.whale.leap() > 0.42, 15.0)
	h.sea.tip(Vector3(0, top, 0))
	await _view("sprung", Vector3(-10, top + 1.0, 2), -0.25, 1.0, -0.1)
	p.place(Vector3(0, RoomHafen.GALLERY + 0.3, RoomHafen.TOWER.z + 3.0))
	await t._wait(3.0)
	await t._shot("hafen_party1")
	ok("Fest läuft, auch nach dem Versetzen aus dem Wasser", h.festival, p.grounded)
	await t._wait(4.5)
	await t._shot("hafen_party2")


## Meer in den gewünschten Zustand kippen, mit den echten Tasten.
func _make(h: RoomHafen, solid: bool) -> bool:
	for tries in 4:
		if h.sea.solid == solid:
			break
		await t._until(func() -> bool: return p.grounded or (p.form as DiveForm).swimming, 3.0)
		await hold_tip()
		await t._wait(0.4)
	return h.sea.solid == solid


## Läuft oder schwimmt an der Oberfläche zu einem Punkt.
func _go_to(at: Vector3, near := 1.5, timeout := 14.0) -> bool:
	for i in int(timeout * 120):
		if t._flat_dist(at) < near:
			_stick(Vector2.ZERO)
			return true
		if (p.form as DiveForm).swimming:
			_steer_to(Vector3(at.x, RoomHafen.TOP - 0.2, at.z))
		else:
			_stick(Vector2.ZERO)
			t._go(t._toward(at))
		await tick()
	_stick(Vector2.ZERO)
	t._go(Vector3.ZERO)
	return false


func _play_enten(h: RoomHafen) -> bool:
	await _make(h, true)
	for d in h.ducks:
		for i in 120 * 14:
			if d.state != HafenThings.Ente.State.FREI:
				break
			t._go(t._toward(d.global_position))
			await tick()
	t._go(Vector3.ZERO)
	var got := h.ducks.filter(func(d: HafenThings.Ente) -> bool: return d.state != HafenThings.Ente.State.FREI).size()
	var oma: Vector3 = h.who["enten"].global_position
	await _go_to(oma, 4.0, 20.0)
	await t._wait(0.6)
	print("HAFEN Entchen gefangen %d, daheim %d" % [got, h.home_ducks])
	return h.done.has("enten")


func _play_ball(h: RoomHafen) -> bool:
	await _make(h, true)
	var tries := 0
	for i in 120 * 70:
		if h.goals >= 3:
			break
		var b := h.ball.global_position
		var aim := Vector3(RoomHafen.GOAL.x, b.y, RoomHafen.GOAL.z + (3.0 if h.kickers[0].global_position.z < RoomHafen.GOAL.z else -3.0))
		var dir := (aim - b)
		dir.y = 0
		var behind := b - dir.normalized() * 2.6
		var side := (p.global_position - b)
		side.y = 0
		if side.normalized().dot(-dir.normalized()) > 0.985 and side.length() < 4.5:
			t._go(t._toward(b))
			if side.length() < 2.0 and Input.is_action_pressed("whirl") == false:
				Input.action_press("whirl")
				tries += 1
		else:
			Input.action_release("whirl")
			if side.normalized().dot(dir.normalized()) > 0.2: # erst um den Ball herum
				behind += Vector3(-dir.z, 0, dir.x).normalized() * 3.0
			t._go(t._toward(behind))
		await tick()
	Input.action_release("whirl")
	t._go(Vector3.ZERO)
	print("HAFEN Tore %d nach %d Schüssen" % [h.goals, tries])
	return h.done.has("ball")


func _play_wrack(h: RoomHafen) -> bool:
	await _go_to(Vector3(-14, 0, 4), 2.5, 16.0)
	await _make(h, false)
	await t._wait(0.5)
	var box := h.chest.global_position
	for i in 120 * 16: # Quallen kommen zu nah: wegstoßen, wie ein Mensch
		if h.chest.open:
			break
		_steer_to(box + Vector3(2.5, 2.5, 1.0))
		var threat := h.quallen.any(func(q: Variant) -> bool: return is_instance_valid(q) and q.state != Qualle.State.STUNNED and q.global_position.distance_to(p.global_position) < 5.0)
		if threat or p.global_position.distance_to(box) < 6.0:
			Input.action_press("stomp")
			await tick()
			await tick()
			Input.action_release("stomp")
		await tick()
	await t._wait(0.9)
	var found := h.get_node_or_null("Fund") as Node3D
	if found:
		await reach(found.global_position, 1.0, 6.0)
	await t._wait(0.2)
	print("HAFEN Kiste offen %s, trägt '%s', Herzen %d" % [h.chest.open, h.carry, p.hearts])
	await reach(Vector3(-14, RoomHafen.TOP - 1.0, 14), 2.0, 10.0)
	await _go_to(Vector3(-4.0, 0, 32), 1.5, 14.0)
	await t._wait(0.4)
	return h.done.has("wrack")


func _climb(tops: Array) -> bool:
	for w: Walkable in tops:
		var at := w.global_position
		at.y = w.height(at)
		if at.y < p.global_position.y - 0.8 or at.y < RoomHafen.TOP + 0.4:
			continue
		if not await hop_to(at, 1.5):
			print("HAFEN hängt vor Stufe %s bei %s" % [at, p.global_position])
			return false
	return true


func _play_brief(h: RoomHafen) -> bool:
	await _make(h, false)
	await _go_to(Vector3(6, 0, -13), 1.5, 14.0)
	for tries in 3:
		await _make(h, false)
		await _wait_then_tip(func() -> bool: return steps_fit(h.geysers.map(func(g: TipThings.Geyser) -> float: return g.tall), RoomHafen.ROCK_TOP))
		if await _climb(h.geysers):
			break
		await _go_to(Vector3(6, 0, -13), 1.5, 14.0)
	await hop_to(Vector3(33.6, RoomHafen.TOP + RoomHafen.ROCK_TOP, -5.6), 1.6)
	await walk_to(Vector3(36.4, 0, -6), 3.0)
	await t._wait(0.3)
	print("HAFEN trägt '%s' auf %.1f m" % [h.carry, p.global_position.y - RoomHafen.TOP])
	await _go_to(h.who["brief"].global_position, 4.0, 16.0)
	await t._wait(0.4)
	return h.done.has("brief")


func _play_piraten(h: RoomHafen) -> bool:
	await _make(h, true)
	for round_no in 7:
		if h.done.has("piraten"):
			break
		await _go_to(RoomHafen.RAFT + Vector3(-7, 0, -5), 3.0, 14.0)
		await _make(h, false)
		await t._wait(0.5)
		await _make(h, true)
		await t._until(func() -> bool: return p.grounded, 2.0)
		for i in 120 * 5:
			var best: Pirat = null
			for e: Pirat in h.pirates:
				if is_instance_valid(e) and e.sunk and not e.tossed and (best == null or t._flat_dist(e.global_position) < t._flat_dist(best.global_position)):
					best = e
			if best == null:
				break
			t._go(t._toward(best.global_position))
			await tick()
		for bit: Node in get_tree().get_nodes_in_group("enemy"): # Teilstücke des Anführers
			for i in 120 * 6:
				if not is_instance_valid(bit) or bit is Pirat or bit is Qualle or (bit as Enemy).tossed:
					break
				t._go(t._toward((bit as Enemy).global_position))
				if t._flat_dist((bit as Enemy).global_position) < 2.0 and i % 40 < 20:
					Input.action_press("whirl")
				else:
					Input.action_release("whirl")
				await tick()
		Input.action_release("whirl")
	t._go(Vector3.ZERO)
	await t._wait(0.5)
	print("HAFEN Piraten übrig %d, Herzen %d" % [h.pirates.size(), p.hearts])
	return h.done.has("piraten")


func _play_finale(h: RoomHafen) -> bool:
	for tries in 4:
		await _go_to(Vector3(-17, 0, -5), 1.5, 16.0)
		await _make(h, false)
		await t._until(func() -> bool: return h.whale.leap() > 0.0 and h.whale.leap() < 0.1, 12.0)
		Input.action_press("stomp")
		await t._until(func() -> bool: return h.whale.leap() > 0.5, 25.0)
		Input.action_release("stomp")
		await t._until(func() -> bool: return p.grounded, 3.0)
		await t._wait(0.3)
		if not h.sea.solid or not await _climb(h.crown):
			continue
		var w := h.whale.global_position
		var at := Vector3(clampf(p.global_position.x, -3, 3), 0, w.z + 1.0)
		at.y = h.whale.height(at)
		print("HAFEN letzte Stufe %.1f m, Walrücken %.1f m, Balkon %.1f m" % [p.global_position.y - RoomHafen.TOP, at.y - RoomHafen.TOP, RoomHafen.GALLERY - RoomHafen.TOP])
		if not await hop_to(at, 2.0):
			continue
		var edge := Vector3(clampf(p.global_position.x, -2, 2), 0, w.z - 1.5)
		await walk_to(edge, 2.0)
		if await hop_to(Vector3(0, RoomHafen.GALLERY, RoomHafen.TOWER.z + 2.6), 1.8):
			break
	await t._wait(0.5)
	return h.festival


func enten() -> void:
	ok("Entchen heimgebracht", await _play_enten(await _start_hafen()), p.global_position)


func ball() -> void:
	ok("drei Tore geschossen", await _play_ball(await _start_hafen()), p.global_position)


func wrack() -> void:
	ok("Laterne aus dem Wrack geholt", await _play_wrack(await _start_hafen()), p.global_position)


func brief() -> void:
	ok("Päckchen aus dem Nest geholt", await _play_brief(await _start_hafen()), p.global_position)


func piraten() -> void:
	ok("Piraten versenkt", await _play_piraten(await _start_hafen()), p.global_position)


func finale() -> void:
	var h := await _start_hafen()
	ok("Wal schläft am Anfang", not h.whale.awake)
	for quest: String in ["enten", "ball", "wrack"]:
		h.lantern(quest, "")
	ok("Fest auf dem Leuchtturm", await _play_finale(h), p.global_position)
	await t._wait(11.0)
	ok("nach dem Fest geht es weiter", not p.frozen and not level.camera.stage.is_valid(), p.frozen)


## Alles am Stück, ohne ein einziges Versetzen.
func ganz() -> void:
	var h := await _start_hafen()
	ok("Entchen", await _play_enten(h))
	ok("Fußball", await _play_ball(h))
	ok("Wrack", await _play_wrack(h))
	ok("Fest", await _play_finale(h), p.global_position)


## Andere Zufallswerte: raum_hafen-elfer-<startwert>
func elfer() -> void:
	seed(t._group.get_slice("-", 2).to_int() * 77 + 1)
	ok("drei Tore geschossen", await _play_ball(await _start_hafen()), p.global_position)


## Aus dem Wasser versetzt (Neustart): steht danach fest auf festem Boden und kann springen.
func neustart() -> void:
	var h := await _start_hafen(Vector3(8, RoomHafen.TOP - 5.0, 8))
	ok("taucht", (p.form as DiveForm).swimming)
	p.to_checkpoint()
	p.place(Vector3(0, RoomHafen.TOP + 1.8, 36))
	await t._wait(0.6)
	ok("steht auf dem Steg", p.grounded and not (p.form as DiveForm).swimming, p.global_position)
	var y := p.global_position.y
	Input.action_press("jump")
	await t._wait(0.3)
	Input.action_release("jump")
	ok("kann dort springen", p.global_position.y > y + 0.8, p.global_position.y - y)
	ok("Leute sind da", h.folk.size() >= 16, h.folk.size())


## Wildes Drücken im Hafen: raum_hafen-wild-<startwert>. Nie eingeschlossen, nie draußen, nie Zeitlupe übrig.
func wild() -> void:
	var rng := RandomNumberGenerator.new()
	var run: int = t._group.get_slice("-", 2).to_int()
	rng.seed = 500 + run
	var h := await _start_hafen()
	if run % 2: # die Hälfte der Läufe am Abend mit springendem Wal
		for quest: String in ["enten", "ball", "wrack"]:
			h.lantern(quest, "")
	var tips := [0]
	h.sea.tipped.connect(func(_on: bool) -> void: tips[0] += 1)
	var trapped := 0
	var worst := 0
	var stuck := 0
	var stuck_most := 0
	var last := p.global_position
	var way := 0.0
	for i in 120 * 45:
		if i % 25 == 0:
			_stick(Vector2.from_angle(-PI / 2 + rng.randf_range(-1.2, 1.2)) * rng.randf_range(0.5, 1.0))
			if i % 300 == 0:
				var to := Vector3(rng.randf_range(-25, 25), 0, rng.randf_range(-20, 25)) - p.global_position # auf eine Stelle im Meer zu, sonst klebt er am Ufer
				level.camera.yaw = atan2(-to.x, -to.z) if i % 600 == 0 else rng.randf() * TAU
			level.camera.pitch = rng.randf_range(-1.0, 0.5)
			for action: Array in [["jump", 0.35, 0.6], ["whirl", 0.08, 1.0], ["stomp", 0.4, 0.3]]:
				if not Input.is_action_pressed(action[0]) and rng.randf() < action[1]:
					Input.action_press(action[0])
				elif Input.is_action_pressed(action[0]) and rng.randf() < action[2]:
					Input.action_release(action[0])
		await tick()
		var me := p.global_position
		way += me.distance_to(last)
		stuck = stuck + 1 if me.distance_to(last) < 0.002 and not p.frozen else 0
		stuck_most = maxi(stuck_most, stuck)
		last = me
		var form := p.form as DiveForm
		var inside: bool = h.sea.solid and form._cork == null and me.y < maxf(h.sea.level(me), h.ground(me)) - 1.2 and not p.dead
		trapped = trapped + 1 if inside else 0
		if trapped == 60:
			print("GEFANGEN ", me)
		worst = maxi(worst, trapped)
		if not me.is_finite() or Vector2(me.x, me.z).length() > 71.0 or me.y < h.ground(me) - 3.0 or me.y > RoomHafen.TOP + 60.0:
			ok("bleibt in der Schüssel", false, "%s Boden %.1f" % [me, h.ground(me)])
			return
	_stick(Vector2.ZERO)
	for action: String in ["jump", "whirl", "stomp"]:
		Input.action_release(action)
	await t._wait(1.0)
	ok("nie eingeschlossen", worst < 60, "%d Schritte, %d-mal gekippt, %.0f m unterwegs" % [worst, tips[0], way])
	ok("oft genug gekippt und weit genug herumgekommen", tips[0] >= 4 and way > 100.0, "%d, %.0f m" % [tips[0], way])
	ok("hängt nirgends", stuck_most < 240, stuck_most)
	ok("Zeit läuft normal", is_equal_approx(Engine.time_scale, 1.0), Engine.time_scale)


## Das Tor zurück: hindurchlaufen tut nichts, stehen bleiben schon.
func tor() -> void:
	await _start_hafen(Vector3(0, RoomHafen.TOP + 3.0, 54))
	var door: Backstube.Door = level.get_children().filter(func(c: Node) -> bool: return c is Backstube.Door)[0]
	var at := door.global_position
	await t._until(func() -> bool: return p.grounded, 2.0)
	t._go(Vector3.BACK)
	await t._until(func() -> bool: return p.global_position.z > at.z + 1.2, 3.0)
	t._go(Vector3.ZERO)
	ok("lief durch das Tor", p.global_position.z > at.z + 1.0, p.global_position)
	await t._wait(0.5)
	ok("Hindurchlaufen verlässt den Hafen nicht", not door._used)
	p.place(at + Vector3.UP * 0.3)
	await t._wait(0.7)
	ok("noch nicht nach 0,7 s", not door._used)
	await t._until(func() -> bool: return door._used, 1.5)
	ok("Stehenbleiben geht zurück", door._used)
