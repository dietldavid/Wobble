class_name Player
extends CharacterBody3D
## Klecks, der Konditor-Roboter: Bewegung und Regeln. Aussehen und Animation stehen
## in player_visual.gd, alle Zahlen in tuning.gd. Ursprung = Füße.

signal coins_changed(value: int)
signal hearts_changed(value: int)
signal wave_jumped(height: float)
signal respawned
signal form_changed
signal defeated ## alle Herzen verloren
signal went_back ## über das Pausenmenü zurück zum Rückkehrpunkt, noch bevor Klecks dort steht

enum Stomp { NONE, WINDUP, FALL }

static var current: Player

var camera_yaw := 0.0
var coins := 0
var hearts := Tuning.HEARTS ## siehe max_hearts
var checkpoint := Vector3.ZERO

# Zustand, den Darstellung, Kamera und Tests lesen
var surface: Walkable ## Fläche unter den Füßen, null in der Luft oder auf festem Boden
var grounded := false
var stomp := Stomp.NONE
var hovering := false
var surfing := false
var chasing := false
var crest: Waves.Crest ## nächster Wellenkamm, falls einer in Reichweite ist
var whirl_left := 0.0
var long_whirl := 0.0 ## Sekunden im langen Kreisel
var spin_turn := 0.0 ## Drehwinkel beim Wirbeln
var dash_left := 0.0 ## > 0: Düsenstoß
var invincible := 0.0
var dead := false
var teetering := false
var wish := Vector3.ZERO
var ground_y := 0.0 ## Boden unter Klecks (nur gültig, wenn over_ground)
var ground_normal := Vector3.UP
var over_ground := false
var can_wave_jump := false
var frozen := false ## keine Eingaben, z. B. in kurzen Szenen
var sliding := false
var gust := Vector3.ZERO ## Wind, der Klecks schiebt (m/s); klingt von selbst ab
var max_hearts := Tuning.HEARTS
var form: Form ## Verwandlung, null = Klecks pur
var ride: Fahrt ## führt Klecks gerade (Strömung, Walrücken), sonst null
var rush: Rush
var snack := Snack.new(self)
var shape: CollisionShape3D

var visual: PlayerVisual

var _coyote := 0.0
var _buffer := 0.0
var _hover := 0.0
var _stomp_top := 0.0
var _can_cut := false
var _air_time := 0.0
var _air_speed := Tuning.RUN_SPEED
var _ride_memory := 0.0
var _ride_height := 0.0
var _ride_dir := Vector3.ZERO
var _whirl_wait := 0.0
var _whirl_lift := true
var _dash_dir := Vector3.FORWARD
var _dash_wait := 0.0
var _air_dash := true ## einmal pro Sprung
var _gentle := false ## nach einem Wellensprung schwebt er nur, der Schub käme sonst obendrauf
var _jetting := false ## Schub läuft, bis die Taste losgelassen wird oder der Tank leer ist
var _spin_on := false ## die Taste wird seit dem Schlag gehalten
var _dead_time := 0.0
var _safe := Vector3.ZERO
var _safe_wait := 0.0
var _was_surfing := false
var _stomped := false ## die letzte Landung war ein Stampfer


func _ready() -> void:
	current = self
	collision_layer = 0
	collision_mask = Walkable.LAYER_SOLID
	floor_snap_length = 0.2
	shape = CollisionShape3D.new()
	add_child(shape)
	normal_body()
	max_hearts = Balance.of("hearts")
	hearts = max_hearts
	rush = Rush.new(self)
	add_child(rush)
	visual = PlayerVisual.new(self)
	add_child(visual)
	add_child(LandingMarker.new(self))
	_safe = global_position
	checkpoint = global_position


func _physics_process(delta: float) -> void:
	if dead:
		_dead_time -= delta
		if _dead_time <= 0.0:
			_come_back()
		return

	if surface:
		global_position += surface.carry()
	var input := Vector2.ZERO if frozen else Input.get_vector("left", "right", "forward", "back")
	wish = Vector3(input.x, 0, input.y).rotated(Vector3.UP, camera_yaw)
	_buffer = Tuning.JUMP_BUFFER if _pressed("jump") else _buffer - delta
	_coyote = Tuning.COYOTE_TIME if grounded else _coyote - delta
	_air_time = 0.0 if grounded else _air_time + delta
	invincible = maxf(invincible - delta, 0.0)
	Waves.feet = global_position
	snack.tick(delta)
	if _pressed("rush"):
		rush.start()
	if ride and ride.drive(self, delta):
		return
	if form and form.drive(delta):
		return

	_sense_waves(delta)
	_dash(delta)
	_move_flat(delta)
	_move_vertical(delta)
	_whirl(delta)

	if stomp == Stomp.NONE and _buffer > 0.0 and _coyote > 0.0:
		_jump()
	elif stomp == Stomp.NONE and _pressed("jump") and not grounded and snack.try_air_jump():
		_air_jump()
	elif _pressed("stomp") and stomp == Stomp.NONE and not (form and form.stomp()):
		_start_stomp()

	var before := global_position.y
	var fall_speed := -velocity.y
	move_and_slide()
	if dash_left > 0.0 and is_on_wall() and get_wall_normal().dot(_dash_dir) < -0.75:
		_bump()
	_resolve_ground(before, fall_speed)
	_sense_ground(delta)
	check_sea()


func check_sea() -> void:
	if global_position.y < Tuning.SEA_Y + 0.3:
		_fell()


# --- Wellen ---

func _sense_waves(delta: float) -> void:
	_ride_memory -= delta
	crest = null
	surfing = false
	chasing = false
	if grounded and surface and surface.carries_waves:
		crest = Waves.crest_near(global_position, surface.wave_base(), Tuning.CHASE_RANGE, wish)
		_feel_spikes(surface)
	if crest:
		var along := wish.normalized().dot(crest.dir) if wish.length() > 0.15 else 0.0
		var on_crest := absf(crest.offset) < Tuning.RIDE_WINDOW
		surfing = on_crest and along > 0.4
		chasing = not on_crest and crest.offset < 0.0 and along > 0.5
		# Wer von hinten aufholt, darf schon kurz vor dem Kamm abspringen.
		var closing := maxf(velocity.dot(crest.dir) - crest.wave.speed, 0.0)
		if crest.offset > -Tuning.RIDE_WINDOW - closing * Tuning.RIDE_LEAD and crest.offset < Tuning.RIDE_WINDOW:
			var ride := clampf(velocity.dot(crest.dir) / crest.wave.speed, 0.0, 1.0)
			_ride_height = (Tuning.WAVE_JUMP_BASE + Tuning.WAVE_JUMP_PER_AMP * crest.amp) * lerpf(Tuning.WAVE_JUMP_STILL, 1.0, ride)
			_ride_dir = crest.dir if ride > 0.4 else Vector3.ZERO
			_ride_memory = Tuning.RIDE_MEMORY
	can_wave_jump = _ride_memory > 0.0 and _coyote > 0.0
	var glow := 1.0 if can_wave_jump else 0.0
	Waves.hot = Vector3(global_position.x, global_position.z, move_toward(Waves.hot.z, glow, delta * 9.0))
	if surfing and not _was_surfing:
		Sfx.play("catch", 1.0, -14.0)
		Juice.rumble(0.25, 0.0, 0.12)
	_was_surfing = surfing
	Sfx.loop("surf", surfing, delta, 1.0 + velocity.length() * 0.03, -20.0)


func _move_flat(delta: float) -> void:
	if dash_left > 0.0:
		velocity.x = _dash_dir.x * Tuning.DASH_SPEED
		velocity.z = _dash_dir.z * Tuning.DASH_SPEED
		sliding = false
		return
	var flat := Vector3(velocity.x, 0, velocity.z)
	var slow := surface.speed_factor if surface else 1.0
	var boost := rush.speed() * (form.speed() if form else 1.0)
	if long_whirl > 0.0:
		boost *= Tuning.WHIRL_LONG_SPEED
	var target := wish * (Tuning.RUN_SPEED * slow if grounded else _air_speed) * boost
	if gust != Vector3.ZERO:
		target += gust
		gust = gust.move_toward(Vector3.ZERO, 45.0 * delta)
	var accel := Tuning.GROUND_ACCEL if grounded else Tuning.AIR_ACCEL
	if stomp == Stomp.FALL:
		target *= Tuning.STOMP_STEER
	elif grounded and target.dot(flat) < 0.0:
		accel = Tuning.TURN_ACCEL
	if grounded and surface:
		accel *= surface.grip
	elif form and not grounded:
		accel *= form.air_grip()
	if surfing:
		# Quer zur Welle bleibt die Steuerung frei, längs trägt sie Klecks auf dem Kamm.
		var sideways := target - crest.dir * target.dot(crest.dir)
		var carry := crest.wave.speed + clampf(-crest.offset * Tuning.RIDE_PULL, -3.0, 4.0)
		target = sideways + crest.dir * carry
	elif chasing:
		target = wish.normalized() * lerpf(Tuning.RUN_SPEED, Tuning.CHASE_SPEED, clampf(wish.length(), 0, 1)) * lerpf(1.0, slow, 0.35) * boost
	sliding = surface is Slide
	if sliding:
		flat = (surface as Slide).steer(global_position, flat, wish, delta)
	else:
		flat = flat.move_toward(target, accel * delta)
	if grounded and surface and surface.carries_waves and not surfing:
		var n := surface.normal(global_position)
		flat += Vector3(n.x, 0, n.z).limit_length(0.8) * 12.0 * delta # Wellen schubsen
	velocity.x = flat.x
	velocity.z = flat.z


func _move_vertical(delta: float) -> void:
	if not Input.is_action_pressed("jump") or grounded or stomp != Stomp.NONE:
		_jetting = false
	hovering = false
	match stomp:
		Stomp.WINDUP:
			velocity.y -= Tuning.STOMP_WINDUP_GRAVITY * delta
			if velocity.y < 0.0:
				stomp = Stomp.FALL
				_stomp_top = global_position.y
		Stomp.FALL:
			velocity.y = -Tuning.STOMP_SPEED
		_:
			if grounded:
				velocity.y = 0.0 if surface else -1.0
				return
			if form and form.lift(delta):
				Sfx.loop("hover", false, delta)
				return
			if dash_left > 0.0: # der Stoß hält ihn auf gleicher Höhe
				velocity.y = move_toward(velocity.y, 0.0, 70.0 * delta)
				Sfx.loop("hover", true, delta, 1.5, -14.0)
				return
			var held := Input.is_action_pressed("jump") and not frozen
			var g := Tuning.GRAVITY
			if velocity.y > 0.0 and _can_cut and not held:
				g *= Tuning.CUT_GRAVITY
			elif absf(velocity.y) < Tuning.HANG_SPEED and held:
				g *= Tuning.HANG_GRAVITY
			elif velocity.y < 0.0:
				g *= Tuning.FALL_GRAVITY
			velocity.y = maxf(velocity.y - g * delta, -Tuning.MAX_FALL)
			if held and velocity.y < (0.3 if _gentle else Tuning.JET_START) and _hover > 0.0 and not (form and form.plain) or hovering_on(held):
				_hover -= delta
				var push := 0.0 if _gentle else smoothstep(0.0, 0.9, _hover / Tuning.HOVER_TIME)
				velocity.y = move_toward(velocity.y, lerpf(Tuning.HOVER_RISE, Tuning.JET_RISE, push), 90.0 * delta)
				_jetting = true
				hovering = true
	Sfx.loop("hover", hovering, delta, 1.0 + (1.0 - _hover / Tuning.HOVER_TIME) * 0.5, -16.0)


## Einmal gezündet, trägt der Schub auch über JET_START hinaus.
func hovering_on(held: bool) -> bool:
	return _jetting and held and _hover > 0.0 and not _gentle


# --- Aktionen ---

func _jump() -> void:
	_buffer = 0.0
	var on_wave := _ride_memory > 0.0
	_gentle = on_wave or surface != null and surface.jump_factor < 1.0 # Klebriges hält auch den Schub fest
	var from_dash := dash_left > 0.0 and not on_wave
	dash_left = 0.0
	if on_wave:
		velocity.y = sqrt(2.0 * Tuning.GRAVITY * _ride_height)
		_can_cut = false
		_air_speed = Tuning.WAVE_JUMP_SPEED
		if _ride_dir != Vector3.ZERO and wish.length() > 0.3:
			var flat := wish.normalized() * maxf(Vector2(velocity.x, velocity.z).length(), Tuning.RUN_SPEED)
			velocity.x = flat.x
			velocity.z = flat.z
		Kit.burst(get_parent(), global_position, Color(1, 0.85, 0.3), 34, 10.0)
		Kit.ring(get_parent(), global_position, Color(1, 0.9, 0.5), 3.6)
		Sfx.play("super", 0.92 + _ride_height * 0.02, -5.0)
		Juice.freeze(0.06)
		Juice.add_shake(0.18)
		Juice.rumble(0.7, 0.5, 0.25)
		wave_jumped.emit(_ride_height)
	else:
		velocity.y = sqrt(2.0 * Tuning.GRAVITY * Tuning.JUMP_HEIGHT * (surface.jump_factor if surface else 1.0))
		_can_cut = true
		if from_dash: # flach und weit, dafür mit halbem Tank
			_air_speed = Tuning.WAVE_JUMP_SPEED
			_hover = Tuning.HOVER_TIME * Tuning.DASH_JUMP_FUEL
		Kit.burst(get_parent(), global_position, Color(1, 0.8, 0.85), 6, 3.0, 0.07)
		Sfx.play("jump")
	if surface:
		surface.touched(global_position, 0.1)
	_ride_memory = 0.0
	visual.jumped(on_wave)
	_leave_ground()


## Düsenstoß: Der Rucksack schiebt waagrecht, der Schneebesen fegt voraus. In der Luft kostet er Tank.
func _dash(delta: float) -> void:
	_dash_wait -= delta
	dash_left = maxf(dash_left - delta, 0.0)
	if _pressed("dash") and _dash_wait <= 0.0 and stomp == Stomp.NONE and not surface is Slide and not (form and not form.hands_free):
		if not grounded and (not _air_dash or _hover < 0.15):
			return
		var flat := Vector3(sin(visual.yaw()), 0, cos(visual.yaw()))
		_dash_dir = wish.normalized() if wish.length() > 0.25 else flat
		dash_left = Tuning.DASH_TIME
		_dash_wait = Tuning.DASH_TIME + Tuning.DASH_WAIT
		whirl_left = 0.0
		_can_cut = false
		if not grounded:
			_air_dash = false
			_hover = maxf(_hover - Tuning.HOVER_TIME * Tuning.DASH_FUEL, 0.0)
		Kit.ring(get_parent(), global_position + Vector3.UP * 0.7 - _dash_dir * 0.6, Color(1, 0.75, 0.82), 1.7, 0.25)
		Kit.burst(get_parent(), global_position + Vector3.UP * 0.6 - _dash_dir * 0.7, Color(1, 0.94, 0.95), 14, 5.0, 0.12)
		Sfx.play("k_duese", 1.0, -9.0)
		visual.life.say("hepp", 1.2)
		Juice.rumble(0.35, 0.2, 0.18)
	if dash_left <= 0.0:
		return
	if wish.length() > 0.3 and _dash_dir.dot(wish.normalized()) > -0.5:
		_dash_dir = _dash_dir.slerp(wish.normalized(), minf(5.0 * delta, 1.0)).normalized()
	if grounded and surface:
		surface.touched(global_position, 0.05)
	for e: Node3D in get_tree().get_nodes_in_group("hittable"):
		var d := e.global_position - global_position - _dash_dir * 0.6
		if Vector2(d.x, d.z).length() < Tuning.DASH_REACH and absf(d.y) < 1.8:
			e.whirled(global_position - _dash_dir)


## Frontal gegen eine Wand: Er prallt ab.
func _bump() -> void:
	dash_left = 0.0
	velocity = -_dash_dir * 5.0
	bounce(4.5)
	_hover = 0.0 # sonst klettert man mit Stößen jede Wand hoch
	Kit.burst(get_parent(), global_position + _dash_dir * 0.5 + Vector3.UP * 0.8, Color(1, 0.9, 0.4), 10, 5.0, 0.09)
	Sfx.play("bonk", 1.2, -10.0)
	Juice.add_shake(0.12)
	visual.dizzy()


## Zweiter Sprung aus Brausepulver.
func _air_jump() -> void:
	_buffer = 0.0
	velocity.y = sqrt(2.0 * Tuning.GRAVITY * Balance.BRAUSE_HEIGHT)
	_can_cut = true
	_hover = Tuning.HOVER_TIME
	Kit.burst(get_parent(), global_position, Color(0.3, 0.95, 0.8), 24, 6.0, 0.09)
	Kit.ring(get_parent(), global_position, Color(0.5, 1, 0.9), 1.8, 0.25)
	Sfx.play("fizz", 1.0, -8.0)
	visual.jumped(true)


func _start_stomp() -> void:
	stomp = Stomp.WINDUP
	_can_cut = false
	velocity.y = Tuning.STOMP_HOP if grounded else Tuning.STOMP_AIR_HOP
	whirl_left = 0.0
	Sfx.play("windup", 1.0, -14.0)
	_leave_ground()


func _whirl(delta: float) -> void:
	_whirl_wait -= delta
	if _pressed("whirl") and form and form.whirl():
		pass
	elif _pressed("whirl") and _whirl_wait <= 0.0 and stomp == Stomp.NONE:
		whirl_left = Tuning.WHIRL_TIME
		spin_turn = TAU * 2.0
		_spin_on = true
		long_whirl = 0.0
		dash_left = 0.0
		_whirl_wait = Tuning.WHIRL_TIME + Tuning.WHIRL_COOLDOWN
		if not grounded and _whirl_lift: # kleiner Rettungshüpfer, einmal pro Sprung
			_whirl_lift = false
			velocity.y = maxf(velocity.y, 3.5)
			_can_cut = false
		Sfx.play("whirl", 1.0, -13.0)
		Juice.rumble(0.3, 0.0, 0.15)
	if whirl_left <= 0.0:
		long_whirl = 0.0
		return
	var rate := TAU * 2.0 / Tuning.WHIRL_TIME
	whirl_left -= delta
	spin_turn -= rate * delta
	_spin_on = _spin_on and Input.is_action_pressed("whirl") and long_whirl < Tuning.WHIRL_LONG
	if whirl_left < 0.12 and _spin_on and stomp == Stomp.NONE and not frozen and not (form and not form.hands_free):
		whirl_left = 0.12 # Taste gehalten: Er kreiselt weiter
		long_whirl += delta
		Sfx.loop("k_kreisel", true, delta, 0.9 + long_whirl * 0.25, -17.0)
	elif long_whirl > 0.0:
		if long_whirl > 0.7:
			visual.dizzy()
		_whirl_wait = 0.4
		long_whirl = 0.0
		spin_turn = fposmod(spin_turn, TAU)
		whirl_left = maxf(spin_turn / rate, 0.02)
		Sfx.loop("k_kreisel", false, 1.0)
	for e: Node3D in get_tree().get_nodes_in_group("hittable"):
		var d := e.global_position - global_position
		if Vector2(d.x, d.z).length() < whirl_reach() and absf(d.y) < 1.8:
			e.whirled(global_position)


func whirl_reach() -> float:
	return lerpf(Tuning.WHIRL_RADIUS, Tuning.WHIRL_LONG_RADIUS, clampf(long_whirl * 3.0, 0.0, 1.0))


func bounce(strength: float) -> void:
	_gentle = false
	dash_left = 0.0
	stomp = Stomp.NONE
	velocity.y = strength
	_can_cut = false
	_hover = Tuning.HOVER_TIME
	_leave_ground()


func collect() -> void:
	coins += 1
	visual.cheer(0.5)
	coins_changed.emit(coins)


func hurt(from: Vector3) -> void:
	if invincible > 0.0 or stomp == Stomp.FALL or dead:
		return
	invincible = Tuning.INVINCIBLE_TIME
	if (form and form.shields(from)) or snack.absorbs():
		return
	rush.hit()
	var away := global_position - from
	away.y = 0
	velocity = away.normalized() * 10.0
	bounce(7.0)
	Sfx.play("hurt")
	Juice.freeze(0.08)
	Juice.add_shake(0.3)
	Juice.rumble(0.5, 0.8, 0.25)
	visual.hurt()
	_lose_heart()


# --- Boden ---

func _leave_ground() -> void:
	grounded = false
	surface = null
	_coyote = 0.0
	_air_time = 0.0


func _resolve_ground(before: float, fall_speed: float) -> void:
	var was := surface
	var was_grounded := grounded
	var feet := global_position.y
	var best: Walkable = null
	var best_h := -INF
	if was_grounded or _air_time > 0.08 or stomp == Stomp.FALL:
		for w in Walkable.all:
			if w.edge_distance(global_position) < 0.0:
				continue
			var h := w.height(global_position)
			var ok := was_grounded and was == w
			if not ok and velocity.y <= 0.01:
				ok = feet <= h + 0.02 and before > h - Tuning.LEDGE_HELP
			elif not ok and w.carries_waves:
				ok = feet < h - 0.05 and feet > h - 1.2 # eine Welle holt Klecks von unten ein
			if ok and h > best_h:
				best = w
				best_h = h
	var solid := is_on_floor()
	if solid and best is Sea.Haut and global_position.y > best_h + 0.06: # Riff oder Keks ragt aus der Puddinghaut
		best = null
	surface = best
	grounded = best != null or solid
	if not grounded:
		return
	if best:
		if not was_grounded:
			visual.smooth_step(best_h - feet)
		global_position.y = best_h
	if not was_grounded:
		_land(fall_speed)
	if surface and surface.bounce > 0.0:
		var power := surface.bounce * (1.25 if _stomped else 1.0)
		bounce(power)
		visual.jumped(false)
		_air_speed = Tuning.WAVE_JUMP_SPEED
		return
	velocity.y = 0.0
	_hover = Tuning.HOVER_TIME
	_whirl_lift = true
	_air_dash = true
	_gentle = false
	_air_speed = Tuning.SLIDE_SPEED if surface is Slide else Tuning.RUN_SPEED


func _land(fall_speed: float) -> void:
	var hit := clampf(fall_speed / 26.0, 0.0, 1.0)
	_stomped = stomp == Stomp.FALL
	if stomp == Stomp.FALL:
		_stomp_landed()
	else:
		if surface:
			surface.touched(global_position, hit * 0.6)
		if hit > 0.3:
			Kit.burst(get_parent(), global_position, Color(1, 0.75, 0.82), 8, 3.5, 0.08)
		Sfx.play("land", 1.0, -16.0 + hit * 6.0)
	stomp = Stomp.NONE
	visual.landed(hit)


func _stomp_landed() -> void:
	var drop := maxf(_stomp_top - global_position.y, 0.0)
	var power := clampf(Tuning.STOMP_AMP + maxf(drop - 1.0, 0.0) * Tuning.STOMP_AMP_PER_METER, 0.0, Tuning.STOMP_AMP_MAX)
	if surface:
		surface.touched(global_position, 1.0)
		if surface.carries_waves:
			var wide := Tuning.WAVE_WIDTH
			if rush.active():
				power = Balance.RUSH_AMP
				wide = Balance.RUSH_WIDTH
			Waves.add(surface.wave_origin(global_position), power, true, Tuning.WAVE_SPEED, wide)
			snack.stomped(global_position, power)
	Kit.burst(get_parent(), global_position, Color(1, 0.5, 0.65), 24 + int(power * 8), 7.0 + power * 2.0)
	Sfx.play("stomp", 1.25 - power * 0.2, -3.0)
	Juice.freeze(0.035 + power * 0.015)
	Juice.add_shake(0.15 + power * 0.14)
	Juice.rumble(0.4, 0.9, 0.2)
	get_tree().call_group("hittable", "stomped_at", global_position)
	if form:
		form.stomped(power)


func _sense_ground(delta: float) -> void:
	var probe := _probe(global_position)
	over_ground = probe.w > 0.5
	if over_ground:
		ground_y = probe.y
		var w := Walkable.below(global_position)
		ground_normal = w.normal(global_position) if w and absf(w.height(global_position) - ground_y) < 0.01 else Vector3.UP
	# Balancieren: stehen und direkt vor oder neben den Füßen ist nichts
	teetering = false
	var steady := grounded
	if grounded:
		for i in 4:
			var side := Vector3.FORWARD.rotated(Vector3.UP, i * PI / 2.0)
			var p := _probe(global_position + side * 0.75)
			if p.w < 0.5 or p.y < global_position.y - 1.2:
				steady = false
	teetering = grounded and not steady and wish.length() < 0.1 and Vector2(velocity.x, velocity.z).length() < 1.0
	var solid_spot := surface == null or (surface.safe and not surface is Slide)
	_safe_wait = _safe_wait + delta if steady and solid_spot else 0.0
	if _safe_wait > 0.25:
		_safe = global_position


## Boden unter einem Punkt: y = Höhe, w = 1 wenn es einen gibt.
func _probe(pos: Vector3) -> Vector4:
	var w := Walkable.below(pos, 0.7)
	var y := w.height(pos) if w else -INF
	var ray := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.6, pos + Vector3.DOWN * 40.0, Walkable.LAYER_SOLID)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and hit.position.y > y + 0.6: # knapp darunter ist es nur der Stützkörper der Fläche
		y = hit.position.y
	return Vector4(pos.x, y, pos.z, 1.0 if y > -INF else 0.0)


# --- Fehler und Neustart ---

func _fell() -> void:
	dead = true
	_dead_time = Tuning.FALL_PAUSE
	velocity = Vector3.ZERO
	surfing = false
	hovering = false
	dash_left = 0.0
	long_whirl = 0.0
	Sfx.loop("k_kreisel", false, 1.0)
	can_wave_jump = false
	Waves.hot = Vector3.ZERO
	Sfx.loop("surf", false, 1.0)
	Sfx.loop("hover", false, 1.0)
	Kit.burst(get_parent(), Vector3(global_position.x, Tuning.SEA_Y, global_position.z), Color(0.3, 0.13, 0.06), 44, 11.0, 0.18)
	Sfx.play("splash", 1.0, -4.0)
	Juice.add_shake(0.3)
	Juice.rumble(0.6, 0.6, 0.3)
	_lose_heart()


func _come_back() -> void:
	place(_safe + Vector3.UP * 2.2)
	invincible = Tuning.INVINCIBLE_TIME
	Kit.burst(get_parent(), global_position + Vector3.UP * 0.7, Color(0.8, 1, 0.95), 16, 5.0)
	respawned.emit()


## Setzt Klecks sofort an eine Stelle (Neustart, Checkpoint).
func place(pos: Vector3) -> void:
	dead = false
	gust = Vector3.ZERO
	global_position = pos
	velocity = Vector3.ZERO
	stomp = Stomp.NONE
	whirl_left = 0.0
	long_whirl = 0.0
	dash_left = 0.0
	_ride_memory = 0.0
	_buffer = 0.0
	_leave_ground()
	if form:
		form.reset()
	reset_physics_interpolation()


func to_checkpoint() -> void:
	hearts = max_hearts
	hearts_changed.emit(hearts)
	went_back.emit()
	_safe = checkpoint
	_come_back()


func _lose_heart() -> void:
	hearts -= 1
	if hearts <= 0:
		defeated.emit()
		hearts = max_hearts
		_safe = checkpoint
		if not dead:
			dead = true
			_dead_time = Tuning.FALL_PAUSE
	hearts_changed.emit(hearts)


func heal() -> void:
	hearts = mini(hearts + 1, max_hearts)
	hearts_changed.emit(hearts)


func _pressed(action: String) -> bool:
	return not frozen and Input.is_action_just_pressed(action)


## Stachelige Wellen der Baronesse muss man überspringen.
func _feel_spikes(on: Walkable) -> void:
	for w in Waves.active:
		if not w.harm or w.age < 0.25:
			continue
		var d := Vector2(global_position.x - w.origin.x, global_position.z - w.origin.z).length() - w.radius_at(w.age)
		if absf(d) < 0.75 and w.strength_at(w.age) * Waves.reach(w.origin.y, on.wave_base()) > 0.2:
			hurt(global_position - Vector3(global_position.x - w.origin.x, 0, global_position.z - w.origin.z).normalized())
			return


# --- Verwandlung ---

func normal_body() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.5
	shape.shape = capsule
	shape.position = Vector3(0, 0.75, 0)
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED


## Neue Gestalt annehmen; null verwandelt zurück.
func become(next: Form) -> void:
	if form:
		form.leave()
		form.queue_free()
		normal_body()
		visual.basis = Basis.IDENTITY
	form = next
	for cam: FollowCamera in get_tree().get_nodes_in_group("follow_camera"):
		cam.pitch_range = Vector2(-1.25, 0.15)
		cam.slow = 1.0
	if form:
		add_child(form)
		form.enter()
	form_changed.emit()
