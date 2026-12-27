extends BeckenProbe
## Klecks selbst: Rucksack, Düsenstoß, Kreisel und Eigenleben auf leerem Pudding.
##   werk.sh bot b88-werte       Höhen und Weiten
##   werk.sh bild b88-posen      Bilder jeder Haltung nach shots/b88_*.png

const START := Vector3(0, 90.2, -20)


func loads(_nr: int) -> Array:
	Becken.first = 1
	return [99]


func _begin(form := false) -> void:
	b.settle(true)
	Waves.active.clear()
	if form != (p.form != null):
		p.become(DiveForm.new(p) if form else null)
	p.place(START)
	t._go(Vector3.ZERO)
	await t._wait(0.6)


## Höchster Punkt über dem Boden, solange Klecks in der Luft ist.
func _top(seconds := 4.0) -> float:
	var top := 0.0
	var time := 0.0
	while time < seconds and (not p.grounded or time < 0.2):
		await get_tree().physics_frame
		time += 1.0 / 120.0
		top = maxf(top, p.global_position.y - START.y)
	return top


func werte() -> void:
	for form: bool in [false, true]:
		var who := "Glocke" if form else "pur"
		await _begin(form)
		await t._tap("jump", 0.1)
		var low := await _top()
		await _begin(form)
		Input.action_press("jump")
		var high := await _top()
		Input.action_release("jump")
		ok("%s: Rucksack trägt hoch" % who, high > 3.8 and high < 5.2, "Tippen %.1f m, Halten %.1f m" % [low, high])
		await _begin(form)
		t._go(Vector3.FORWARD)
		await t._wait(0.5)
		var from := p.global_position
		Input.action_press("jump")
		await _top()
		Input.action_release("jump")
		var wide := from.distance_to(p.global_position)
		await _begin(form)
		t._go(Vector3.FORWARD)
		await t._wait(0.5)
		from = p.global_position
		await t._tap("dash", 0.05)
		await t._wait(0.5)
		var pushed := from.distance_to(p.global_position)
		await _begin(form)
		t._go(Vector3.FORWARD)
		await t._wait(0.5)
		from = p.global_position
		await t._tap("dash", 0.03)
		await t._wait(0.12)
		Input.action_press("jump")
		await _top()
		Input.action_release("jump")
		var flat := from.distance_to(p.global_position)
		await _begin(form)
		t._go(Vector3.FORWARD)
		await t._wait(0.5)
		from = p.global_position
		Input.action_press("jump")
		await t._wait(0.5)
		await t._tap("dash", 0.05)
		await _top()
		Input.action_release("jump")
		var both := from.distance_to(p.global_position)
		print("   %s Weiten: Sprung+Schub %.1f m, Stoß am Boden %.1f m, Stoß+Sprung %.1f m, Sprung+Stoß in der Luft %.1f m" % [who, wide, pushed, flat, both])
		ok("%s: Stoß bringt voran" % who, pushed > 6.0, "%.1f m" % pushed)
	# Wellensprung: Höhe wie bisher
	await _begin()
	t._go(Vector3.FORWARD)
	await t._tap("stomp", 0.05)
	await t._until(func() -> bool: return p.surfing, 3.0)
	await t._wait(0.2)
	Input.action_press("jump")
	var wave := await _top()
	Input.action_release("jump")
	ok("Wellensprung unverändert hoch", wave > 5.2 and wave < 7.0, "%.1f m" % wave)
	# Kreisel
	await _begin()
	Input.action_press("whirl")
	var turning := 0.0
	for i in 300:
		await get_tree().physics_frame
		if p.whirl_left > 0.0:
			turning += 1.0 / 120.0
	Input.action_release("whirl")
	await t._wait(0.5)
	ok("Kreisel hält an und hört auf", turning > 1.3 and turning < 2.3, "%.2f s" % turning)
	for i in 3: # drei Gegner im Kreis
		var g := Gummidrop.new(b.sea_high.skin, 9.0)
		g.position = START + Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0)) * 2.4
		b.add_child(g)
	await t._wait(0.3)
	Input.action_press("whirl")
	await t._wait(1.2)
	Input.action_release("whirl")
	var left := get_tree().get_nodes_in_group("enemy").filter(func(e: Enemy) -> bool: return not e.tossed and not e.is_queued_for_deletion()).size()
	ok("Kreisel räumt drei Gegner", left == 0, "%d übrig" % left)
	await _begin()
	var foe := Gummidrop.new(b.sea_high.skin, 9.0)
	foe.position = START + Vector3(0, 0, -5)
	b.add_child(foe)
	t._go(Vector3.FORWARD)
	await t._wait(0.05)
	await t._tap("dash", 0.05)
	await t._wait(0.5)
	t._go(Vector3.ZERO)
	ok("Stoß fegt den Gegner weg, ohne Treffer", (not is_instance_valid(foe) or foe.tossed) and p.hearts == p.max_hearts, "%d Herzen" % p.hearts)


# --- Bilder ---

func _cam(yaw: float, high := 1.3, far := 3.6) -> void:
	b.camera.stage = func(_d: float) -> Transform3D:
		var at := p.get_global_transform_interpolated().origin + Vector3.UP * 0.85
		return Transform3D(Basis.IDENTITY, at + Vector3(sin(yaw), 0, cos(yaw)) * far + Vector3.UP * (high - 0.85)).looking_at(at, Vector3.UP)
	b.camera._mix = 1.0


func _foto(file: String) -> void:
	await t._shot("b88_" + file)


func posen() -> void:
	await _begin()
	p.visual.face(PI)
	_cam(0.5)
	await t._wait(0.4)
	await _foto("hinten")
	_cam(PI - 0.5)
	await t._wait(0.3)
	await _foto("vorn")
	_cam(0.7, 1.1)
	t._go(Vector3.FORWARD)
	await t._wait(0.7)
	await _foto("lauf")
	Input.action_press("jump")
	await t._wait(0.62)
	await _foto("schub")
	await t._wait(0.35)
	await _foto("schub_ende")
	Input.action_release("jump")
	await t._wait(1.2)
	_cam(1.2, 1.2, 4.2)
	await t._tap("dash", 0.05)
	await t._wait(0.1)
	await _foto("stoss")
	await t._wait(0.8)
	t._go(Vector3.ZERO)
	_cam(0.4, 1.9, 5.5)
	Input.action_press("whirl")
	await t._wait(0.9)
	await _foto("kreisel")
	Input.action_release("whirl")
	await t._wait(0.45)
	await _foto("drehwurm")
	_cam(PI - 0.35, 1.2, 3.2)
	await t._wait(1.0)
	p.visual.face(PI)
	for what: int in [KlecksLeben.Act.WAVE, KlecksLeben.Act.JUGGLE, KlecksLeben.Act.TAP, KlecksLeben.Act.POLISH, KlecksLeben.Act.STRETCH, KlecksLeben.Act.NAP]:
		p.visual.life._stop()
		p.visual.life._begin(what)
		if what == KlecksLeben.Act.WAVE:
			p.visual.life.turn = PI - 0.35
		await t._wait(1.0 if what != KlecksLeben.Act.NAP else 3.6)
		await _foto("ruhe_%d" % what)
		p.visual.life._stop()
		p.visual.face(PI)
	await _begin(true)
	_cam(0.5, 1.5, 4.4)
	await t._wait(0.4)
	await _foto("glocke")


## Schattenproben: Vorlauf und Sonnengröße im Vergleich, vergrößerter Ausschnitt um Klecks (b88-schatten).
func schatten() -> void:
	await _begin()
	p.visual.face(PI)
	_cam(0.7, 1.1)
	await t._wait(0.5)
	var sun: DirectionalLight3D = b.look.sun
	for s: Array in [["alt", 60.0, 1.2, 1.4], ["neu", sun.directional_shadow_pancake_size, sun.light_angular_distance, sun.shadow_blur]]:
		sun.directional_shadow_pancake_size = s[1]
		sun.light_angular_distance = s[2]
		sun.shadow_blur = s[3]
		await t._wait(0.3)
		var img := t.get_viewport().get_texture().get_image()
		var w := img.get_width()
		var h := img.get_height()
		var cut := img.get_region(Rect2i(int(w * 0.33), int(h * 0.55), int(w * 0.33), int(h * 0.4)))
		cut.save_png("res://shots/schatten_%s.png" % s[0])
		print("  %s: %.2f ms" % [s[0], await gpu_time()])
