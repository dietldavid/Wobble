class_name Walritt
extends Fahrt
## Ritt auf dem Gummiwal. Der Ort auf der Bahn folgt der Zeit im Stück, darum liegt jeder Taler auf
## seiner Note. Lenken quer, Springen lässt den Wal springen, Stampfen lässt ihn tauchen.

signal arrived
signal bumped

const SIDE := 15.0 ## m/s quer
const LEAP := 13.2 ## Absprung; mit PULL ergibt das 2,4 s und 7,9 m
const PULL := 11.0
const DIVE := 2.2
const DEEP := 8.5
const END := 65.0 ## s im Stück, ab hier bremst der Wal
const STOP := 3.6
const BACK := 21.0 ## Abstand der Kamera hinter der Walmitte
const REACH := Vector2(4.4, 3.8) ## so weit daneben zählt ein Taler noch (quer, hoch)

class Block: ## Hindernis: Zeit, quer, Radius, Höhe von … bis über dem Meer
	var t := 0.0
	var x := 0.0
	var r := 2.0
	var low := -2.0
	var high := 3.0
	var done := false

var track: Bahn
var whale: Wal
var notes: Array = [] ## [Zeit, Tonhöhe, Länge]
var spots: PackedVector3Array = [] ## je Note Zeit, quer, Höhe
var taken: PackedByteArray = []
var blocks: Array[Block] = []
var pace := 20.0
var on := false
var t := 0.0
var x := 0.0
var h := 0.0
var streak := 0
var best := 0
var got := 0
var bumps := 0
var crowd := Vector4.ZERO ## Buckel im Meer, den der Wal vor sich herschiebt
var _vx := 0.0
var _vh := 0.0
var _dive := -1.0
var _was := Vector4.ZERO ## t, x, h, vh des letzten Schritts
var _now := Vector4.ZERO
var _next := 0
var _ouch := 0.0
var _level: Becken
var _eye := Vector3.INF
var _aim := Vector3.ZERO
var _spray: Array[CPUParticles3D] = []
var _over := false
var _bar := -1
var _wish_jump := 0.0


func _init(level: Becken, along: Bahn, who: Wal) -> void:
	_level = level
	track = along
	whale = who
	pace = along.length / way_time(END + STOP)


## Weg in Sekunden bei vollem Tempo: Anfahren und Bremsen sind eingerechnet.
static func way_time(at: float) -> float:
	var s := maxf(at, 0.0)
	s = minf(s, END) - 0.8 * (1.0 - exp(-minf(s, END) / 0.8))
	var u := clampf(at - END, 0.0, STOP)
	return s + u - u * u / (2.0 * STOP)


func place_at(time: float) -> float:
	return way_time(time) * pace


func start(p: Player) -> void:
	begin(p)
	on = true
	t = 0.0
	_over = false
	_next = 0
	_now = Vector4.ZERO
	_was = _now
	taken.resize(spots.size())
	taken.fill(0)
	for b in blocks:
		b.done = false
	var form := p.form as DiveForm
	if form:
		form.reset()
		form.held = true
	_level.camera.stage_fov = 68.0
	_level.camera.stage = _look
	_eye = Vector3.INF
	for i in 2:
		var s := Kit.particles(Color(1.0, 0.93, 0.8), 60, 9.0, 0.2)
		s.direction = Vector3(1.0 if i else -1.0, 0.9, 0.3)
		s.spread = 24.0
		s.lifetime = 0.9
		s.emitting = true
		whale.add_child(s)
		s.position = Vector3(2.6 if i else -2.6, 0.2, -5.0)
		_spray.append(s)


func stop(p: Player, push := Vector3.ZERO) -> void:
	if not on:
		return
	on = false
	for s in _spray:
		s.queue_free()
	_spray.clear()
	var form := p.form as DiveForm
	if form:
		form.held = false
	p.sliding = false
	_level.camera.stage = Callable()
	_level.sea_low.bumps.clear()
	super.finish(p, push)


func finish(p: Player, push := Vector3.ZERO) -> void:
	stop(p, push)


func _pose(q: Vector4) -> Transform3D:
	var s := place_at(q.x)
	var f := track.frame(s)
	var fast := pace * (0.3 if q.x < 1.0 else 1.0)
	var turn := Basis(Vector3.UP, clampf(-_vx / 34.0, -0.45, 0.45)) * Basis(Vector3.RIGHT, clampf(atan2(q.w, fast), -0.34, 0.6)) * Basis(Vector3.BACK, clampf(-_vx / 30.0, -0.5, 0.5))
	return Transform3D(f * turn, track.at(s, q.y, q.z + 0.7 + 0.2 * sin(q.x * 2.9)))


func drive(p: Player, delta: float) -> bool:
	if not on:
		return false
	_was = _now
	t = maxf(Music.song_time(), t) if Music.song == "becken_walritt" else t + delta
	_ouch -= delta
	_steer(p, delta)
	_height(p, delta)
	_now = Vector4(t, x, h, _vh)
	whale.lead(_pose(_now))
	var before := p.global_position
	p.global_position = whale.back(0.36) + Vector3.UP * 0.05
	p.velocity = (p.global_position - before) / maxf(delta, 0.001)
	p.grounded = true
	p.sliding = true
	p.surface = null
	p.over_ground = false
	p.visual.basis = p.visual.basis.orthonormalized().slerp(whale.global_basis.orthonormalized(), 1.0 - exp(-12.0 * delta))
	if p.form:
		p.form.basis = p.visual.basis
	_collect(p)
	_hit()
	_wake()
	if t >= END + STOP and not _over:
		_over = true
		arrived.emit()
	return true


func _steer(p: Player, delta: float) -> void:
	var want := 0.0 if p.frozen or t > END else Input.get_axis("left", "right")
	if t > END:
		x = lerpf(x, 0.0, 1.0 - exp(-1.5 * delta))
	_vx = move_toward(_vx, want * SIDE, (52.0 if want != 0.0 else 30.0) * delta)
	x += _vx * delta
	var edge := track.half(place_at(t))
	if absf(x) > edge:
		x = clampf(x, -edge, edge)
		_vx = 0.0


func _height(p: Player, delta: float) -> void:
	_wish_jump -= delta
	if p._buffer > 0.0:
		p._buffer = 0.0
		_wish_jump = 0.35
	var low := h <= 0.02 and _dive < 0.0
	if t < END:
		if _wish_jump > 0.0 and (low or _dive > DIVE * 0.55):
			_wish_jump = 0.0
			_dive = -1.0
			_vh = LEAP + maxf(-h, 0.0) * 0.4 # aus der Tiefe springt er höher
			h = maxf(h, 0.03) if h > -0.5 else h
			whale.flap()
			p.visual.jumped(true)
			Sfx.play("wal_3", 1.1, -7.0)
			_splash(1.0)
		elif p._pressed("stomp") and _dive < 0.0 and h < 3.0:
			_dive = 0.0
			_vh = minf(_vh, 0.0)
			Sfx.play("wal_1", 1.2, -7.0)
			_splash(0.7)
	if _dive >= 0.0:
		_dive += delta
		var before := h
		var goal := -DEEP * pow(sin(PI * clampf(_dive / DIVE, 0.0, 1.0)), 0.8)
		h = lerpf(h, goal, 1.0 - exp(-14.0 * delta))
		_vh = (h - before) / maxf(delta, 0.001)
		if _dive >= DIVE:
			_dive = -1.0
			h = 0.0
			_vh = 0.0
			_splash(0.8)
			whale.spout(1.0)
		return
	if h > 0.0 or _vh > 0.0:
		_vh -= PULL * delta
		h += _vh * delta
		if h <= 0.0 and _vh < 0.0:
			if _vh < -5.0:
				_splash(1.6)
				Juice.add_shake(0.35)
				Juice.rumble(0.5, 0.7, 0.25)
			h = 0.0
			_vh = 0.0


func _splash(strength: float) -> void:
	var at := whale.global_position
	at.y = Karte.LOW + 0.3
	_crown(at, strength)
	Sfx.play("splash", 0.75, -3.0 + 2.0 * strength)
	_level.sea_low.swell(at, 1.7 * strength)


## Kranz aus Tropfen rund um den Wal.
func _crown(at: Vector3, strength: float) -> void:
	for k in 2:
		var drops := Kit.particles(Color(1, 0.95, 0.86), int(90 * strength), (9.0 + 5.0 * k) * strength, 0.42 - 0.18 * k)
		drops.one_shot = true
		drops.explosiveness = 0.92
		drops.lifetime = 1.1
		drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		drops.emission_ring_axis = Vector3.UP
		drops.emission_ring_height = 0.4
		drops.emission_ring_radius = 5.0
		drops.emission_ring_inner_radius = 3.4
		drops.direction = Vector3.UP
		drops.spread = 38.0
		drops.emitting = true
		get_parent().add_child(drops)
		drops.global_position = at
		drops.finished.connect(drops.queue_free)


func _collect(p: Player) -> void:
	while _next < spots.size() and spots[_next].x < t - 0.12:
		if taken[_next] == 0:
			streak = 0
		_next += 1
	for i in range(_next, mini(_next + 3, spots.size())):
		var q := spots[i]
		if taken[i] or absf(q.x - t) > 0.12 or absf(q.y - x) > REACH.x or absf(q.z - h) > REACH.y:
			continue
		taken[i] = 1
		got += 1
		streak += 1
		best = maxi(best, streak)
		Music.sing(float(notes[i][2]) + 0.05)
		p.collect()
		Kit.burst(get_parent(), track.at(place_at(q.x), q.y, q.z + 5.0), Color(1, 0.85, 0.35), 12 + mini(streak, 30), 6.0, 0.1)
		if streak in [12, 24, 48]:
			whale.wink()
			whale.mood("froh")
			Kit.confetti(get_parent(), p.global_position + Vector3.UP * 2.0, 40)


func _hit() -> void:
	if _ouch > 0.0:
		return
	for b in blocks:
		if b.done or absf(b.t - t) > 0.25:
			continue
		if absf(b.x - x) < b.r + 2.3 and h + 4.0 > b.low and h - 1.0 < b.high:
			b.done = true
			_ouch = 1.2
			streak = 0
			bumps += 1
			_vx = signf(x - b.x + 0.01) * 14.0
			Sfx.play("bonk", 0.7, 0.0)
			Sfx.play("wal_ha", 0.7, -4.0)
			Juice.add_shake(0.6)
			Juice.freeze(0.05)
			Juice.rumble(0.7, 0.9, 0.3)
			whale.mood("staunend")
			get_tree().create_timer(1.4).timeout.connect(func() -> void: whale.mood("froh"))
			if OS.is_debug_build() and DisplayServer.get_name() == "headless":
				print("   Stoß bei ", snappedf(b.t, 0.1), " s, x ", x, " h ", h)
			bumped.emit()


func _wake() -> void:
	var under := h < -2.0
	for s in _spray:
		s.emitting = h < 1.0 and not under and t > 0.6
	var at := track.at(place_at(t + 0.12), x)
	var high := 1.5 * clampf(1.0 - absf(h) / 4.0, 0.0, 1.0)
	_level.sea_low.bumps = [Vector4(at.x, at.z, 11.0, high)] as Array[Vector4]
	_level.sea_low.bump_speed = [track.dir(place_at(t)) * pace] as Array[Vector3]
	var bar := int(Music.beat() / 4.0)
	if bar != _bar:
		_bar = bar
		if bar % 2 == 0 and h > -1.0:
			whale.spout(0.8)


## Zwischen zwei Physikschritten gezeichnet, sonst zittert der Wal.
func _process(_delta: float) -> void:
	if on:
		whale.lead(_pose(_was.lerp(_now, Engine.get_physics_interpolation_fraction())))


func _look(delta: float) -> Transform3D:
	var q := _was.lerp(_now, Engine.get_physics_interpolation_fraction())
	var s := place_at(q.x)
	var tall := q.z * 0.72 if q.z > 0.0 else q.z * 0.95
	var from := track.at(maxf(s - BACK, 0.0), q.y * 0.72, 13.0 + tall) - track.dir(0.0) * maxf(BACK - s, 0.0)
	var to := track.at(minf(s + 15.0, track.length), q.y * 0.6, 3.0 + q.z * 0.8)
	if t > END - 1.0: # am Ende den Wall hinaufschauen
		to = to.lerp(track.at(track.length, 0.0, 17.0) + track.dir(track.length) * 30.0, smoothstep(END - 1.0, END + STOP, t) * 0.75)
	if _eye == Vector3.INF:
		_eye = from
		_aim = to
	_eye = _eye.lerp(from, 1.0 - exp(-7.0 * delta))
	_aim = _aim.lerp(to, 1.0 - exp(-9.0 * delta))
	return Transform3D(Basis.IDENTITY, _eye).looking_at(_aim, Vector3.UP.rotated(track.dir(s), clampf(_vx * 0.006, -0.1, 0.1)))


func facing() -> float:
	var d := track.dir(place_at(t))
	return atan2(-d.x, -d.z)
