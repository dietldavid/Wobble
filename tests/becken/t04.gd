extends BeckenProbe
## Strömung: weg-<Grad> fährt bis zum Wasserfall, blind-<Startwert> drückt wahllos.

func spots() -> Array:
	return [{"name": "von_oben", "cam": Vector3(60, 150, -640), "look": Vector3(0, 72, -680), "near": Vector3(0, 90, -402)}]


func _start() -> Fluss:
	await t._until(func() -> bool: return b.sections[4].fluss.on, 3.0)
	return b.sections[4].fluss


func weg() -> void:
	grade(arg(0, 1))
	var f := await _start()
	var hits: Array = []
	f.crashed.connect(func(o: Fluss.Hurdle) -> void: hits.append(snappedf(o.from.x, 1.0)))
	var from := Waves.time
	var flips := [0]
	f.flipped.connect(func(_s: bool) -> void: flips[0] += 1)
	while f.on and Waves.time - from < 90.0:
		_ride(f, 1.0)
		await tick()
	Input.action_release("stomp")
	t._go(Vector3.ZERO)
	ok("Fahrt bis zum Wasserfall ohne Treffer", hits.is_empty() and Waves.time - from < 60.0, "%.1f s, %.0f m, %d Wechsel, Treffer bei %s" % [Waves.time - from, f.track.length, flips[0], hits])
	await t._until(func() -> bool: return p.global_position.y < Karte.LOW + 1.0, 6.0)
	ok("landet in der unteren Schüssel", p.global_position.z < -915.0 and p.global_position.z > -975.0, p.global_position)


## Vorausschauender Spieler: sieht lead Sekunden weit.
func _ride(f: Fluss, lead: float) -> void:
	var next: Array[Fluss.Hurdle] = []
	for o in f.hurdles:
		if o.to.x > f.s - 1.0 and o.from.x < f.s + f.speed * lead and not o.done:
			next.append(o)
	var goal := 0.0
	var solid := f.solid()
	var want := solid
	for o in next:
		if o.from.z > -1.0: # Schranke oben
			want = false
		elif o.to.z < 1.0: # Gitter unten
			want = true
		elif o.from.y < -2.0 and o.to.y < 1.0:
			goal = 2.6
		elif o.to.y > 2.0:
			goal = -2.6
		else:
			goal = 3.6
	for a: String in ["left", "right"]:
		Input.action_release(a)
	if absf(goal - f.x) > 0.4:
		Input.action_press("right" if goal > f.x else "left")
	if want != solid and not Input.is_action_pressed("stomp") and f._wait <= 0.0 and (not next.is_empty()) and next[0].from.x > f.s:
		Input.action_press("stomp")
	else:
		Input.action_release("stomp")
