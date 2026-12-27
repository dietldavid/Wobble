class_name BallForm
extends Form
## Bonbonkugel: Klecks rollt mit Schwung. Hänge geben Tempo, ein Stampfer in der Luft wird am
## Hang zu Schub, Wellen sind Rampen. Streusel machen die Kugel größer, schwerer und dienen
## als Schutz. Auf Bahnen (Track) fährt sie Loopings.

var radius := Tuning.BALL_RADIUS
var crumbs := 0
var track: Track
var ride := Vector4.ZERO ## Lage auf der Bahn, siehe Track.ride()
var up := Vector3.UP

var _dir := Vector3.FORWARD
var _wait := 0.0
var _off := 0.0 ## Sperre, bis die Kugel wieder auf eine Bahn darf
var _air := 0.0
var _top := 0.0
var _grow := 1.0
var _ball: Node3D
var _shell: MeshInstance3D
var _dots: MultiMeshInstance3D


func enter() -> void:
	title = "Bonbonkugel"
	hands_free = false
	facing = PI
	_ball = Node3D.new()
	_ball.top_level = true
	_ball.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	add_child(_ball)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bubble.gdshader")
	m.set_shader_parameter("tone", Color(1.0, 0.45, 0.65))
	_shell = Kit.part(_ball, Kit.sphere(1.0), m)
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 3: # Zuckerbänder, an denen man das Rollen sieht
		var band := PackedVector3Array()
		var tilt := Basis(Vector3(1, 0, 0.4).normalized(), PI * i / 3.0)
		for k in 40:
			var a := TAU * k / 40.0
			band.append(tilt * Vector3(cos(a), 0, sin(a)))
		Kit.candy(_ball, Kit.tube(band, 0.035, 8, true), [Color(1, 0.3, 0.5), Color(1, 0.8, 0.2), Color(0.3, 0.8, 1)][i], Vector3.ZERO, {"glow": 0.3})
	_dots = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bit := CapsuleMesh.new()
	bit.radius = 0.055
	bit.height = 0.3
	bit.radial_segments = 6
	bit.rings = 2
	var paint := Kit.mat(Color.WHITE, 0.3, 0.4)
	paint.vertex_color_use_as_albedo = true
	bit.material = paint
	mm.mesh = bit
	mm.instance_count = 260
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in mm.instance_count:
		var n := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var t := n.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(t.cross(n), t, n), n * 1.0))
		mm.set_instance_color(i, WorldLook.STREUSEL[rng.randi() % WorldLook.STREUSEL.size()])
	mm.visible_instance_count = 0
	_dots.multimesh = mm
	_ball.add_child(_dots)
	_resize()
	p.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING


func leave() -> void:
	Sfx.loop("roll", false, 1.0)


func reset() -> void:
	track = null
	up = Vector3.UP
	_off = 0.0


func _resize() -> void:
	radius = minf(Tuning.BALL_RADIUS + crumbs * Tuning.BALL_GROW, Tuning.BALL_RADIUS_MAX)
	var s := SphereShape3D.new()
	s.radius = radius * 0.97
	p.shape.shape = s
	p.shape.position = Vector3(0, radius, 0)
	_dots.multimesh.visible_instance_count = mini(crumbs * 26, 260)


## Wucht eines Aufpralls: Tempo mal Gewicht.
func power() -> float:
	var weight := radius / Tuning.BALL_RADIUS
	return p.velocity.length() * weight * weight


func collect_crumbs() -> void:
	crumbs = mini(crumbs + 1, 10)
	_grow = 1.12
	_resize()


func drive(delta: float) -> bool:
	_wait -= delta
	_off -= delta
	if track:
		_on_track(delta)
	else:
		_free(delta)
	if p.dead:
		return true
	_bowl()
	_paint(delta)
	p._sense_ground(delta)
	p.teetering = false
	p.check_sea()
	return true


# --- Frei rollen ---

func _free(delta: float) -> void:
	var v := p.velocity
	var wish := p.wish
	var top := Tuning.BALL_SPEED * p.rush.speed()
	var n := Vector3.UP
	p.crest = null
	p.surfing = false
	if p.grounded and p.surface:
		n = p.surface.normal(p.global_position)
		v += (Vector3.DOWN * Tuning.BALL_GRAVITY).slide(n) * delta
		var push := wish.slide(n)
		if v.dot(wish) < top * wish.length():
			v += push * Tuning.BALL_ACCEL * delta
		if wish.length() > 0.2: # quer zur Wunschrichtung schneller abbauen: lenkbar trotz Schwung
			var w := push.normalized()
			var across := v - w * v.dot(w)
			v -= across * minf(1.5 * delta, 1.0)
		v -= v * (Tuning.BALL_DRAG if wish.length() > 0.2 else Tuning.BALL_BRAKE) * delta
		v = _surf(v, delta)
	else:
		v.y -= Tuning.BALL_GRAVITY * delta
		v += wish * Tuning.BALL_AIR_ACCEL * delta
	v = v.limit_length(Tuning.BALL_MAX)
	v = _actions(v)
	if p.stomp == Player.Stomp.WINDUP and v.y < 0.0:
		p.stomp = Player.Stomp.FALL
		_top = p.global_position.y
	if p.stomp == Player.Stomp.FALL:
		v.y = minf(v.y, -Tuning.BALL_SLAM)
	p.velocity = v
	var before := v
	p.move_and_slide()
	v = p.velocity
	for i in p.get_slide_collision_count():
		var hit := p.get_slide_collision(i)
		v = _bump(before, v, hit)
	_ground(v, delta)
	if _off <= 0.0:
		_catch()


func _surf(v: Vector3, delta: float) -> Vector3:
	if not p.surface.carries_waves:
		return v
	p.crest = Waves.crest_near(p.global_position, p.surface.wave_base(), Tuning.CHASE_RANGE, v)
	if p.crest and absf(p.crest.offset) < Tuning.RIDE_WINDOW + 0.6 and v.dot(p.crest.dir) > 2.0:
		p.surfing = true
		if v.dot(p.crest.dir) < Tuning.BALL_WAVE_SPEED:
			v += p.crest.dir * Tuning.BALL_WAVE_PUSH * delta
	p.can_wave_jump = p.surfing
	Waves.hot = Vector3(p.global_position.x, p.global_position.z, move_toward(Waves.hot.z, 1.0 if p.surfing else 0.0, delta * 9.0))
	return v


func _actions(v: Vector3) -> Vector3:
	if p._buffer > 0.0 and p._coyote > 0.0 and p.stomp == Player.Stomp.NONE:
		p._buffer = 0.0
		p._coyote = 0.0
		if p.surfing:
			v.y = Tuning.BALL_WAVE_JUMP + Vector2(v.x, v.z).length() * 0.15
			Kit.ring(p.get_parent(), p.global_position, Color(1, 0.9, 0.5), 4.0)
			Kit.burst(p.get_parent(), p.global_position, Color(1, 0.85, 0.3), 34, 10.0)
			Sfx.play("super", 0.95, -5.0)
			Juice.add_shake(0.2)
			p.wave_jumped.emit(0.0)
		else:
			v.y = maxf(v.y, 0.0) + Tuning.BALL_JUMP
			Sfx.play("jump", 0.75)
		_grow = 0.9
		_lift_off()
	elif p._pressed("stomp") and p.stomp == Player.Stomp.NONE:
		p.stomp = Player.Stomp.WINDUP
		v.y = Tuning.STOMP_HOP if p.grounded else minf(v.y, 2.0)
		Sfx.play("windup", 0.8, -14.0)
		_lift_off()
	return _boost(v)


func _boost(v: Vector3) -> Vector3:
	if p._pressed("whirl") and _wait <= 0.0:
		_wait = Tuning.BALL_BOOST_WAIT
		var way := p.wish.normalized() if p.wish.length() > 0.2 else _dir
		if track:
			ride.z += Tuning.BALL_BOOST * signf(ride.z if absf(ride.z) > 1.0 else way.dot(track.dir_at(ride.x)))
		else:
			v += way * Tuning.BALL_BOOST
		p.whirl_left = 0.25 # zieht Taler an und wehrt Kleckse ab
		Kit.ring(p.get_parent(), p.global_position + up * radius, Color(1, 0.7, 0.85), radius * 2.0, 0.3)
		Sfx.play("whirl", 0.8, -9.0)
		Juice.rumble(0.4, 0.2, 0.15)
	p.whirl_left = maxf(p.whirl_left - 1.0 / Engine.physics_ticks_per_second, 0.0)
	return v


func _lift_off() -> void:
	p.grounded = false
	p.surface = null
	_air = 1.0


## Feste Wände: zerbrechen oder abprallen.
func _bump(before: Vector3, v: Vector3, hit: KinematicCollision3D) -> Vector3:
	var n := hit.get_normal()
	var into := -before.dot(n)
	var body := hit.get_collider() as Node
	var wall: Node = body.get_parent() if body else null
	if wall and wall.has_method("smash") and wall.smash(power(), before):
		return before * 0.88
	if into > 4.0:
		Sfx.play("bonk", 1.2 - into * 0.015, -14.0 + minf(into * 0.4, 8.0))
		Juice.add_shake(minf(into * 0.012, 0.3))
		_grow = 0.88
		return v + n * into * Tuning.BALL_BOUNCE
	return v


func _ground(v: Vector3, delta: float) -> void:
	var pos := p.global_position
	var best: Walkable = null
	var best_h := -INF
	var was := p.grounded
	for w in Walkable.all:
		if w.edge_distance(pos) < 0.0:
			continue
		var h := w.height(pos)
		var n := w.normal(pos)
		h += radius * (1.0 / maxf(n.y, 0.4) - 1.0)
		if pos.y <= h + 0.12 and pos.y - p.velocity.y * delta > h - 1.4 and h > best_h:
			best = w
			best_h = h
	if best == null:
		_air += delta
		if _air > 0.07:
			p.grounded = false
			p.surface = null
			p.can_wave_jump = false
			p.surfing = false
		p.velocity = v
		return
	var normal := best.normal(pos)
	var into := v.dot(normal)
	if pos.y <= best_h:
		p.global_position.y = best_h
		if into < 0.0:
			var spring := 0.0 if p.stomp == Player.Stomp.FALL or into > -7.0 else Tuning.BALL_BOUNCE * 0.6
			if p.stomp == Player.Stomp.FALL: # am Hang wird Wucht zu Tempo
				var slid := v.slide(normal)
				v = Vector3(v.x, 0, v.z).slide(normal).lerp(slid, Tuning.BALL_SLAM_KEEP)
			else:
				v -= normal * into * (1.0 + spring)
	elif not was:
		p.velocity = v
		return
	_air = 0.0
	p.surface = best
	p.grounded = true
	if not was:
		_landed(-into)
	if best.bounce > 0.0:
		v.y = best.bounce
		_lift_off()
	p.velocity = v


func _landed(hit: float) -> void:
	if p.stomp == Player.Stomp.FALL:
		var drop := maxf(_top - p.global_position.y, 0.0)
		var amp := clampf(Tuning.STOMP_AMP * radius / Tuning.BALL_RADIUS + maxf(drop - 1.0, 0.0) * Tuning.STOMP_AMP_PER_METER, 0.0, Tuning.STOMP_AMP_MAX)
		if p.rush.active():
			amp = Balance.RUSH_AMP
		if p.surface.carries_waves:
			Waves.add(p.global_position, amp, true, Tuning.WAVE_SPEED * 1.5)
			p.snack.stomped(p.global_position, amp)
		p.surface.touched(p.global_position, 1.0)
		Kit.burst(p.get_parent(), p.global_position, Color(1, 0.5, 0.65), 34, 9.0 + amp * 2.0)
		Sfx.play("stomp", 0.95, -2.0)
		Juice.freeze(0.05)
		Juice.add_shake(0.3 + amp * 0.12)
		Juice.rumble(0.5, 1.0, 0.25)
		get_tree().call_group("hittable", "stomped_at", p.global_position)
		get_tree().call_group("smashable", "shaken", p.global_position, power() + 12.0)
	elif hit > 3.0:
		p.surface.touched(p.global_position, minf(hit / 20.0, 0.9))
		Sfx.play("bonk", 0.8, -20.0 + minf(hit, 12.0))
	p.stomp = Player.Stomp.NONE
	_grow = 0.86


# --- Bahn ---

func _catch() -> void:
	for t: Track in get_tree().get_nodes_in_group("track"):
		if t.rails:
			continue
		var at := t.catch_at(p.global_position, p.velocity)
		if at.x >= 0.0:
			track = t
			ride = Vector4(at.x, at.y, p.velocity.dot(t.dir_at(at.x)), p.velocity.dot(t.side_at(at.x)))
			p.stomp = Player.Stomp.NONE
			Sfx.play("land", 0.8, -14.0)
			return


func _on_track(delta: float) -> void:
	var along := track.dir_at(ride.x)
	var across := track.side_at(ride.x)
	var steer := Vector2(p.wish.dot(along), p.wish.dot(across))
	if track.up_at(ride.x).y < 0.3: # kopfüber: Knüppel nach vorne heißt weiter nach vorne
		steer = Vector2(p.wish.length() * signf(ride.z), 0.0)
	if ride.z * steer.x > Tuning.BALL_SPEED * 1.15:
		steer.x = 0.0
	ride = track.ride(ride, Vector2(steer.x * Tuning.BALL_ACCEL * 0.8, steer.y * 17.0), Tuning.BALL_GRAVITY, delta)
	ride.z = clampf(ride.z, -Tuning.BALL_MAX, Tuning.BALL_MAX)
	along = track.dir_at(ride.x)
	across = track.side_at(ride.x)
	var n := track.normal(ride.x, ride.y)
	p.velocity = along * ride.z + across * ride.w
	p.grounded = true
	p.surface = null
	p.surfing = false
	var jump := p._buffer > 0.0 and n.y > 0.35
	if ride.x <= 0.0 or ride.x >= track.length or jump or track.press(ride.x, ride.z, Tuning.BALL_GRAVITY) < -1.0:
		p.global_position = track.point(ride.x, ride.y) + n * 0.05
		track = null
		_off = 0.3
		_lift_off()
		if jump:
			p._buffer = 0.0
			p.velocity += n * Tuning.BALL_JUMP
			Sfx.play("jump", 0.75)
		return
	p.global_position = track.point(ride.x, ride.y)
	up = up.slerp(n, 1.0 - exp(-14.0 * delta)).normalized() if up.dot(n) > -0.95 else n
	_boost(Vector3.ZERO)


# --- Gegner ---

func _bowl() -> void:
	var center := p.global_position + up * radius
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var foe := e as Enemy
		if foe == null or foe.tossed or foe.held:
			continue
		var d := foe.global_position + Vector3.UP * 0.6 - center
		if d.length() > radius + 0.75 or p.velocity.length() < 5.5:
			continue
		var way := Vector3(p.velocity.x, 0, p.velocity.z).normalized()
		if foe.bowled((way + Vector3(d.x, 0, d.z).normalized() * 0.6).normalized(), power()):
			Juice.freeze(0.05)
			Juice.add_shake(0.2)
			Sfx.play("bonk", 1.5, -6.0)
			p.invincible = maxf(p.invincible, 0.3)
		else:
			p.velocity = -p.velocity * 0.6 + Vector3.UP * 5.0
			p.invincible = maxf(p.invincible, 0.5)
			Sfx.play("clang", 0.8, -6.0)
			Juice.add_shake(0.25)


## Streusel fangen Treffer ab.
func shields(from: Vector3) -> bool:
	var away := p.global_position - from
	away.y = 0
	p.velocity = away.normalized() * 9.0 + Vector3.UP * 5.0
	Juice.add_shake(0.25)
	if crumbs < 2:
		return false
	crumbs = maxi(crumbs - 3, 0)
	_resize()
	Kit.confetti(p.get_parent(), p.global_position + Vector3.UP * radius, 50)
	Sfx.play("crumble", 1.3, -6.0)
	return true


# --- Bild ---

func _paint(delta: float) -> void:
	var v := p.velocity
	if track == null:
		up = up.slerp(Vector3.UP, 1.0 - exp(-7.0 * delta)).normalized() if up.y > -0.95 else Vector3.UP
	if v.length() > 0.8:
		var want := v.slide(up).normalized()
		if want.length() > 0.5:
			_dir = _dir.slerp(want, 1.0 - exp(-12.0 * delta)).normalized() if _dir.dot(want) > -0.95 else want
	var flat := _dir.slide(up).normalized()
	if flat.length() > 0.5:
		p.visual.basis = Basis.looking_at(flat, up)
	_grow = lerpf(_grow, 1.0, 1.0 - exp(-9.0 * delta))
	var spin := up.cross(v)
	var turned := _ball.global_basis.orthonormalized()
	if spin.length() > 0.05:
		turned = Basis(spin.normalized(), v.length() / radius * delta) * turned
	_ball.global_transform = Transform3D(turned.orthonormalized().scaled(Vector3.ONE * radius * _grow), p.global_position + up * radius)
	Sfx.loop("roll", p.grounded and v.length() > 1.5, delta, 0.5 + v.length() * 0.045, -26.0 + minf(v.length() * 0.45, 9.0))


func pose() -> Dictionary:
	if not p.grounded:
		return {"arm_l": Vector2(0, 1.7), "arm_r": Vector2(0, 1.7), "mood": PlayerVisual.Mood.STAR}
	return {"mood": PlayerVisual.Mood.STAR if p.velocity.length() > 15.0 else PlayerVisual.Mood.CALM}


func camera(cam: FollowCamera, delta: float) -> bool:
	var fast := p.velocity.length()
	var at := p.get_global_transform_interpolated().origin
	if up.y > 0.35:
		cam.follow_behind(p.velocity if fast > 3.0 else Vector3.ZERO, 3.6 if track else 1.7, delta, -0.36)
	var lean := 0.0
	if track:
		lean = clampf(-track.curve_at(ride.x).dot(track.side_at(ride.x)) * fast * 0.25, -0.16, 0.16)
	cam.orbit(at + up * radius + p.velocity * 0.09, 8.0 + radius + fast * 0.14, delta, {"wide": 62.0 + fast * 0.75, "roll": lean, "quick": 14.0})
	return true
