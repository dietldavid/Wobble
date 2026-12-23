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
