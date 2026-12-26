extends BeckenProbe
## Walritt: weg-<Grad> nimmt jeden Taler, blind lenkt nicht, wild-<Start>, bilder-<Sekunde>-<Abstand>.


func a() -> Node:
	return b.sections[8]


func _ride_on(steer: Callable, until := 999.0) -> void:
	var s := a()
	ok("Ritt beginnt", await t._until(func() -> bool: return s.ride.on, 8.0))
	while s.ride.on and s.ride.t < until:
		steer.call(s)
		await tick()
	for key: String in ["left", "right", "jump", "stomp"]:
		Input.action_release(key)


func _follow(s: Node) -> void:
	var r: Walritt = s.ride
	var want: float = s.lane(r.t + 0.25) - r.x
	for key: Array in [["left", -want], ["right", want]]:
		if key[1] > 0.4:
			Input.action_press(key[0])
		else:
			Input.action_release(key[0])
	for j: float in s.JUMPS:
		if absf(r.t - j) < 0.02:
			t._tap("jump", 0.05)
	for d: float in s.DIVES:
		if absf(r.t - d) < 0.02:
			t._tap("stomp", 0.05)


func weg() -> void:
	grade(arg(0, 1))
	var from := Waves.time
	await _ride_on(_follow)
	var r: Walritt = a().ride
	ok("alle Hindernisse gemieden", r.bumps == 0, "%d Treffer" % r.bumps)
	ok("fast alle Noten", r.got >= 100, "%d von %d, längste Serie %d" % [r.got, r.spots.size(), r.best])
	ok("Ankunft am Wall", a().done, "%.1f s, %s" % [Waves.time - from, p.global_position])
	await t._wait(1.0)


func blind() -> void:
	await _ride_on(func(_s: Node) -> void: pass)
	var r: Walritt = a().ride
	ok("wer nichts tut, kommt trotzdem an, aber ohne Melodie", a().done and r.got < 70, "%d Noten, %d Stöße" % [r.got, r.bumps])


func wild() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = arg(0, 1)
	var next := [0.0]
	await _ride_on(func(s: Node) -> void:
		if s.ride.t > next[0]:
			next[0] = s.ride.t + 0.4
			Input.action_release("left")
			Input.action_release("right")
			Input.action_press(["left", "right"][rng.randi() % 2])
			t._tap(["jump", "stomp", "whirl"][rng.randi() % 3], 0.1))
	ok("kommt an", a().done, "%d Noten, %d Stöße" % [a().ride.got, a().ride.bumps])


## Vier Bilder ab Sekunde n im Stück; spult vor, statt so lange zu fahren.
func bilder() -> void:
	var s := a()
	await t._until(func() -> bool: return s.ride.on, 8.0)
	var from := float(arg(0, 5))
	Music.restart(maxf(from - 1.5, 0.0))
	s.ride.t = maxf(from - 1.5, 0.0)
	s.ride.x = s.lane(s.ride.t)
	var i := 0
	while i < 4 and s.ride.on:
		_follow(s)
		if s.ride.t > from + i * arg(1, 10) / 10.0:
			await t._shot("b08_ritt_%d_%d" % [int(from), i])
			i += 1
		await tick()
	for key: String in ["left", "right", "jump", "stomp"]:
		Input.action_release(key)


func start() -> void:
	for i in 4:
		await t._wait(0.75)
		await t._shot("b08_start_%d" % i)


func loads(nr_: int) -> Array:
	return [8, 9] if "weiter" in t._group else super(nr_)


## Das Ende des Ritts bis aufs Floß vor dem Wall.
func weiter() -> void:
	var s := a()
	await t._until(func() -> bool: return s.ride.on, 8.0)
	Music.restart(60.0)
	s.ride.t = 60.0
	s.ride.x = s.lane(60.0)
	await t._until(func() -> bool: return s.done, 14.0)
	var after: Node = b.sections[9]
	for i in 5:
		await t._wait(0.95)
		if DisplayServer.get_name() != "headless":
			await t._shot("b08_weiter_%d" % i)
	ok("steht auf dem Floß", await t._until(func() -> bool: return after.running and p.grounded and p.global_position.distance_to(after.RAFT) < 4.0, 6.0), p.global_position)
	ok("Abschnitt 9 läuft", b.here == 9 and Music.song == "becken_sprung", "%d %s" % [b.here, Music.song])
	ok("der Wal springt", await t._until(func() -> bool: return after.phase == 1, 10.0), "")
