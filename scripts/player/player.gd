class_name Player
extends CharacterBody3D
## Klecks, der Konditor-Roboter: Bewegung und Regeln. Aussehen und Animation stehen
## in player_visual.gd, alle Zahlen in tuning.gd. Ursprung = Füße.

signal coins_changed(value: int)
signal hearts_changed(value: int)
signal wave_jumped(height: float)
signal respawned

enum Stomp { NONE, WINDUP, FALL }

static var current: Player

var camera_yaw := 0.0
var coins := 0
var hearts := Tuning.HEARTS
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
var invincible := 0.0
var dead := false
var teetering := false
var wish := Vector3.ZERO
var ground_y := 0.0 ## Boden unter Klecks (nur gültig, wenn over_ground)
var ground_normal := Vector3.UP
var over_ground := false
var can_wave_jump := false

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
var _dead_time := 0.0
var _safe := Vector3.ZERO
var _safe_wait := 0.0
var _was_surfing := false


func _ready() -> void:
	current = self
	collision_layer = 0
	collision_mask = Walkable.LAYER_SOLID
	floor_snap_length = 0.2
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.5
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 0.75
	add_child(col)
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

	var input := Input.get_vector("left", "right", "forward", "back")
	wish = Vector3(input.x, 0, input.y).rotated(Vector3.UP, camera_yaw)
	_buffer = Tuning.JUMP_BUFFER if Input.is_action_just_pressed("jump") else _buffer - delta
	_coyote = Tuning.COYOTE_TIME if grounded else _coyote - delta
	_air_time = 0.0 if grounded else _air_time + delta
	invincible = maxf(invincible - delta, 0.0)

	_sense_waves(delta)
	_move_flat(delta)
	_move_vertical(delta)
	_whirl(delta)

	if stomp == Stomp.NONE and _buffer > 0.0 and _coyote > 0.0:
		_jump()
	elif Input.is_action_just_pressed("stomp") and stomp == Stomp.NONE:
		_start_stomp()

	var before := global_position.y
	var fall_speed := -velocity.y
	move_and_slide()
	_resolve_ground(before, fall_speed)
	_sense_ground(delta)
	if global_position.y < Tuning.SEA_Y + 0.3:
		_fell()


# --- Wellen ---

func _sense_waves(delta: float) -> void:
	_ride_memory -= delta
	crest = null
	surfing = false
	chasing = false
	if grounded and surface and surface.carries_waves:
		crest = Waves.crest_near(global_position, surface.global_position.y, Tuning.CHASE_RANGE, wish)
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
	var flat := Vector3(velocity.x, 0, velocity.z)
	var target := wish * (Tuning.RUN_SPEED if grounded else _air_speed)
	var accel := Tuning.GROUND_ACCEL if grounded else Tuning.AIR_ACCEL
	if stomp == Stomp.FALL:
		target *= Tuning.STOMP_STEER
	elif grounded and target.dot(flat) < 0.0:
		accel = Tuning.TURN_ACCEL
	if surfing:
		# Quer zur Welle bleibt die Steuerung frei, längs trägt sie Klecks auf dem Kamm.
		var sideways := target - crest.dir * target.dot(crest.dir)
		var carry := crest.wave.speed + clampf(-crest.offset * Tuning.RIDE_PULL, -3.0, 4.0)
		target = sideways + crest.dir * carry
	elif chasing:
		target = wish.normalized() * lerpf(Tuning.RUN_SPEED, Tuning.CHASE_SPEED, clampf(wish.length(), 0, 1))
	flat = flat.move_toward(target, accel * delta)
	if grounded and surface and surface.carries_waves and not surfing:
		var n := surface.normal(global_position)
		flat += Vector3(n.x, 0, n.z).limit_length(0.8) * 12.0 * delta # Wellen schubsen
	velocity.x = flat.x
	velocity.z = flat.z


func _move_vertical(delta: float) -> void:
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
			var held := Input.is_action_pressed("jump")
			var g := Tuning.GRAVITY
			if velocity.y > 0.0 and _can_cut and not held:
				g *= Tuning.CUT_GRAVITY
			elif absf(velocity.y) < Tuning.HANG_SPEED and held:
				g *= Tuning.HANG_GRAVITY
			elif velocity.y < 0.0:
				g *= Tuning.FALL_GRAVITY
			velocity.y = maxf(velocity.y - g * delta, -Tuning.MAX_FALL)
			if held and velocity.y < 0.3 and _hover > 0.0:
				_hover -= delta
				velocity.y = move_toward(velocity.y, Tuning.HOVER_RISE, 90.0 * delta)
				hovering = true
	Sfx.loop("hover", hovering, delta, 1.0 + (1.0 - _hover / Tuning.HOVER_TIME) * 0.5, -16.0)


# --- Aktionen ---

func _jump() -> void:
	_buffer = 0.0
	var on_wave := _ride_memory > 0.0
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
		velocity.y = sqrt(2.0 * Tuning.GRAVITY * Tuning.JUMP_HEIGHT)
		_can_cut = true
		Kit.burst(get_parent(), global_position, Color(1, 0.8, 0.85), 6, 3.0, 0.07)
		Sfx.play("jump")
	if surface:
		surface.touched(global_position, 0.1)
	_ride_memory = 0.0
	visual.jumped(on_wave)
	_leave_ground()


func _start_stomp() -> void:
	stomp = Stomp.WINDUP
	_can_cut = false
	velocity.y = Tuning.STOMP_HOP if grounded else Tuning.STOMP_AIR_HOP
	whirl_left = 0.0
	Sfx.play("windup", 1.0, -14.0)
	_leave_ground()


func _whirl(delta: float) -> void:
	_whirl_wait -= delta
	if Input.is_action_just_pressed("whirl") and _whirl_wait <= 0.0 and stomp == Stomp.NONE:
		whirl_left = Tuning.WHIRL_TIME
		_whirl_wait = Tuning.WHIRL_TIME + Tuning.WHIRL_COOLDOWN
		if not grounded and _whirl_lift: # kleiner Rettungshüpfer, einmal pro Sprung
			_whirl_lift = false
			velocity.y = maxf(velocity.y, 3.5)
			_can_cut = false
		Sfx.play("whirl", 1.0, -13.0)
		Juice.rumble(0.3, 0.0, 0.15)
	if whirl_left <= 0.0:
		return
	whirl_left -= delta
	for e: Gummidrop in get_tree().get_nodes_in_group("enemy"):
		var d := e.global_position - global_position
		if Vector2(d.x, d.z).length() < Tuning.WHIRL_RADIUS and absf(d.y) < 1.6:
			e.whirled(global_position)


func bounce(strength: float) -> void:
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
	velocity.y = 0.0
	_hover = Tuning.HOVER_TIME
	_whirl_lift = true
	_air_speed = Tuning.RUN_SPEED


func _land(fall_speed: float) -> void:
	var hit := clampf(fall_speed / 26.0, 0.0, 1.0)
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
			Waves.add(global_position, power, true)
	Kit.burst(get_parent(), global_position, Color(1, 0.5, 0.65), 24 + int(power * 8), 7.0 + power * 2.0)
	Sfx.play("stomp", 1.25 - power * 0.2, -3.0)
	Juice.freeze(0.035 + power * 0.015)
	Juice.add_shake(0.15 + power * 0.14)
	Juice.rumble(0.4, 0.9, 0.2)
	get_tree().call_group("enemy", "stomped_at", global_position)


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
	_safe_wait = _safe_wait + delta if steady else 0.0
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
	global_position = pos
	velocity = Vector3.ZERO
	stomp = Stomp.NONE
	whirl_left = 0.0
	_ride_memory = 0.0
	_buffer = 0.0
	_leave_ground()
	reset_physics_interpolation()


func to_checkpoint() -> void:
	hearts = Tuning.HEARTS
	hearts_changed.emit(hearts)
	_safe = checkpoint
	_come_back()


func _lose_heart() -> void:
	hearts -= 1
	if hearts <= 0:
		hearts = Tuning.HEARTS
		_safe = checkpoint
		if not dead:
			dead = true
			_dead_time = Tuning.FALL_PAUSE
	hearts_changed.emit(hearts)
