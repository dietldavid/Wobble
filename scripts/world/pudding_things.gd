class_name PuddingThings
## Bausteine des Puddingbeckens. Alle hören auf denselben Stoß: Er zerbricht, schiebt, verscheucht
## oder springt weiter.


static func solid(parent: Node3D, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	col.shape = s
	body.add_child(col)
	parent.add_child(body)
	return body


## Zuckerglas: zerspringt bei einem nahen Stoß, bei einem fernen zittert es nur.
class Glass extends Node3D:
	signal broken
	var prompt := false ## zeigt die Taste, sobald man nahe ist
	var _sign: Label3D
	var _light: OmniLight3D
	var _knock := 0.0
	var size := Vector3(6, 6, 0.4)
	var gone := false
	var _skin: MeshInstance3D

	func _init(area: Vector3) -> void:
		size = area

	func _ready() -> void:
		add_to_group("pulse")
		PuddingThings.solid(self, size)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/bubble.gdshader")
		m.set_shader_parameter("tone", Color(0.55, 0.95, 1.0))
		var b := BoxMesh.new()
		b.size = size
		_skin = Kit.part(self, b, m)
		_skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Sprünge zeigen: das hält nicht ewig
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var long := size.x if size.x > size.z else size.z
		for i in 7:
			var line := PackedVector3Array()
			var a := TAU * i / 7.0
			for k in 4:
				var r := (k + 0.3) / 3.6 * minf(long, size.y) * 0.5
				var u := cos(a + rng.randf_range(-0.2, 0.2)) * r
				var v := sin(a + rng.randf_range(-0.2, 0.2)) * r
				if size.y < 1.0: # liegende Scheibe
					line.append(Vector3(u, size.y * 0.55, v))
				else:
					line.append(Vector3(u, v, size.z * 0.55) if size.x > size.z else Vector3(size.x * 0.55, v, u))
			Kit.candy(self, Kit.tube(line, 0.05, 5), Color.WHITE, Vector3.ZERO, {"glow": 1.0})
		if size.y > 1.0 and minf(size.x, size.z) < 1.0: # goldener Rahmen und Licht: hier geht es weiter
			var wide := size.x > size.z
			var r := (maxf(size.x, size.z) + size.y) * 0.27
			var hoop := PackedVector3Array()
			for k in 36:
				var u := cos(TAU * k / 36.0) * r
				var v := sin(TAU * k / 36.0) * r
				hoop.append(Vector3(u, v, size.z * 0.5) if wide else Vector3(size.x * 0.5, v, u))
			Kit.candy(self, Kit.tube(hoop, 0.18, 8, true), Color(1, 0.8, 0.2), Vector3.ZERO, {"glow": 1.6})
		_light = OmniLight3D.new()
		_light.light_color = Color(0.6, 1.0, 1.0)
		_light.omni_range = 9.0
		_light.light_energy = 1.5
		_light.position = Vector3(0, 0, 1.5)
		add_child(_light)
		if prompt:
			_sign = PlayThings.sign_at(self, "", Vector3(0, 0, 1.2), 150)
			_sign.no_depth_test = true
			_sign.render_priority = 20
			_sign.alpha_cut = Label3D.ALPHA_CUT_DISABLED
			_sign.outline_render_priority = 19
			_sign.visible = false

	func _process(delta: float) -> void:
		var p := Player.current
		if p == null:
			return
		var near := p.global_position.distance_to(global_position)
		_light.light_energy = 1.5 + sin(Waves.time * 3.0) * 0.8
		if _sign:
			_sign.text = Hud.keys("{stomp}")
			_sign.visible = near < 11.0
			_sign.scale = Vector3.ONE * (1.0 + 0.12 * sin(Waves.time * 5.0))
		_knock -= delta
		var at := (to_local(p.global_position + Vector3.UP * 0.9).abs() - size * 0.5).max(Vector3.ZERO)
		if _knock <= 0.0 and at.length() < 1.0 and p.wish.length() > 0.3: # dagegen geschwommen: es klirrt und bebt
			_knock = 0.7
			Sfx.at("glass", global_position, 1.6, -9.0)
			Kit.ring(get_parent(), p.global_position + Vector3.UP * 0.9, Color(0.7, 1, 1), 1.6, 0.3)
			var t := create_tween()
			for i in 4:
				t.tween_property(_skin, "position", Vector3(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12), 0), 0.04)
			t.tween_property(_skin, "position", Vector3.ZERO, 0.04)

	func pulsed(from: Vector3, strength: float) -> void:
		if gone:
			return
		if strength < 0.3:
			Sfx.at("glass", global_position, 1.8, -16.0)
			return
		gone = true
		var push := (global_position - from).normalized()
		for i in 5:
			Kit.burst(get_parent(), global_position + Vector3(randf_range(-0.5, 0.5) * size.x, randf_range(-0.5, 0.5) * size.y, randf_range(-0.5, 0.5) * size.z) + push, Color(0.7, 1.0, 1.0), 22, 9.0, 0.16)
		Sfx.at("glass", global_position, 1.0, 0.0)
		Juice.freeze(0.05)
		Juice.add_shake(0.25)
		broken.emit()
		queue_free()


## Perle: einsammeln, sie folgt Klecks bis zum Tor. Ihr Lichtstrahl ist von Weitem zu sehen.
class Pearl extends Node3D:
	signal taken
	var guard := Callable() ## solange true, kommt man nicht heran
	var follow := -1 ## Platz in der Schlange, -1 = liegt noch
	var slot: Node3D
	var tone := Color(1, 0.55, 0.8)
	var _beam: MeshInstance3D

	func _ready() -> void:
		Kit.candy(self, Kit.sphere(0.7), tone, Vector3.ZERO, {"rough": 0.05, "glow": 1.2})
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(tone, 0.3)
		_beam = Kit.part(self, Kit.cyl(0.35, 0.35, 34.0), m, Vector3(0, 17, 0))
		_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func _physics_process(delta: float) -> void:
		var p := Player.current
		if p == null:
			return
		if slot:
			global_position = global_position.lerp(slot.global_position, 1.0 - exp(-5.0 * delta))
			return
		if follow < 0:
			if p.global_position.distance_to(global_position + Vector3.DOWN * 0.9) < 1.9 and not (guard.is_valid() and guard.call()):
				_beam.visible = false
				Sfx.play("ready", 1.3, -3.0)
				Kit.ring(get_parent(), global_position, tone, 3.0)
				taken.emit()
			return
		var back := p.velocity.limit_length(1.0) * -(1.6 + follow * 1.1)
		var goal := p.global_position + Vector3(0, 1.4 + 0.3 * sin(Waves.time * 2.0 + follow), 0) + back + Vector3(sin(follow * 2.1), 0.2 * follow, cos(follow * 2.1)) * 0.9
		global_position = global_position.lerp(goal, 1.0 - exp(-4.0 * delta))


## Schiebetor: verschwindet nach unten, auf Wunsch kommt es nach einiger Zeit zurück.
class Shutter extends Node3D:
	var size := Vector3(6, 6, 1)
	var stay := 0.0 ## > 0: schließt nach so vielen Sekunden wieder
	var open := false
	var _left := 0.0
	var _body: StaticBody3D
	var _skin: Node3D

	func _init(area: Vector3) -> void:
		size = area

	func _ready() -> void:
		_body = PuddingThings.solid(self, size)
		_skin = Node3D.new()
		add_child(_skin)
		var b := BoxMesh.new()
		b.size = size
		Kit.candy(_skin, Kit.uncolored(b), Color(1.0, 0.45, 0.6), Vector3.ZERO, {"rough": 0.3, "glow": 0.3})
		for y: float in [-0.3, 0.0, 0.3]:
			var s := BoxMesh.new()
			s.size = Vector3(size.x * 1.04, size.y * 0.1, size.z * 1.04)
			Kit.candy(_skin, Kit.uncolored(s), Color.WHITE, Vector3(0, y * size.y, 0), {"rough": 0.3, "glow": 0.3})

	func unlock() -> void:
		_left = stay
		if open:
			return
		open = true
		_body.collision_layer = 0
		Sfx.at("grow", global_position, 0.7, -2.0)
		Kit.ring(get_parent(), global_position, Color(1, 0.9, 0.6), maxf(size.y, 3.0))
		_slide(size.y * 0.96, 0.0)

	func _slide(down: float, tall: float) -> void:
		var t := create_tween().set_parallel()
		t.tween_property(_skin, "position:y", -down * 0.5, 0.45).set_trans(Tween.TRANS_BACK)
		t.tween_property(_skin, "scale:y", maxf(tall, 0.05), 0.45)

	func _physics_process(delta: float) -> void:
		if not open or stay <= 0.0:
			return
		_left -= delta
		if _left < 0.9: # kündigt das Schließen an
			_skin.position.x = sin(_left * 60.0) * 0.08
		if _left <= 0.0:
			var p := Player.current
			if p and p.global_position.distance_to(global_position) < maxf(size.y, size.z) * 0.5 + 1.0:
				return
			open = false
			_skin.position.x = 0.0
			_body.collision_layer = Walkable.LAYER_SOLID
			_slide(0.0, 1.0)
			Sfx.at("bonk", global_position, 0.6, -4.0)


## Schwarm, der eine Perle umkreist. Nur ein Stoß scheucht ihn weg.
class Swarm extends DiveThings.Fish:
	const R := 2.7

	func _init() -> void:
		shell = R

	func guards() -> bool:
		return _scare < 0.5

	func _physics_process(delta: float) -> void:
		var p := Player.current
		if p == null or not guards():
			return
		var d := p.global_position + Vector3.UP * 0.9 - global_position
		if d.length() < R + 0.8:
			p.global_position += d.normalized() * (R + 0.8 - d.length()) * minf(12.0 * delta, 1.0)
			p.velocity = p.velocity.slide(d.normalized()) + d.normalized() * 3.0


## Strom entlang einer Linie: zieht mit, hält einen sanft in der Mitte.
class River extends DiveThings.Current:
	var points := PackedVector3Array()
	var radius := 5.0

	func _init(line: PackedVector3Array, r := 5.0) -> void:
		super(Vector3.ONE, Vector3.FORWARD * 34.0)
		radius = r
		var c := Curve3D.new()
		for i in line.size():
			var before := line[maxi(i - 1, 0)]
			var after := line[mini(i + 1, line.size() - 1)]
			var arm := (after - before) / 6.0
			c.add_point(line[i], -arm, arm)
		c.bake_interval = 1.5
		points = c.get_baked_points()

	func _ready() -> void:
		add_to_group("current")
		most = 17.0
		for i in range(0, points.size() - 1, 6):
			var ring := PackedVector3Array()
			for k in 26:
				ring.append(Vector3(cos(TAU * k / 26.0), sin(TAU * k / 26.0), 0) * (radius + 0.4))
			var hoop := Kit.candy(self, Kit.tube(ring, 0.2, 8, true, func(_u: float, v: float) -> Color:
				return Color(1, 0.55, 0.2) if fmod(v * 10.0, 1.0) < 0.5 else Color(1, 1, 1)), Color.WHITE, points[i], {"glow": 0.4})
			hoop.look_at_from_position(points[i], points[i + 1])
			var fizz := Kit.particles(Color(1, 1, 1), 30, 13.0, 0.1)
			fizz.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			fizz.emission_sphere_radius = radius * 0.8
			fizz.direction = (points[i + 1] - points[i]).normalized()
			fizz.spread = 3.0
			fizz.gravity = Vector3.ZERO
			fizz.lifetime = 0.6
			fizz.position = points[i]
			add_child(fizz)

	func push(pos: Vector3, v := Vector3.ZERO) -> Vector3:
		var best := -1
		var near := INF
		for i in points.size() - 1:
			var d := points[i].distance_squared_to(pos)
			if d < near:
				near = d
				best = i
		if best < 0 or near > radius * radius * 1.3:
			return Vector3.ZERO
		var along := (points[best + 1] - points[best]).normalized()
		var off := pos - points[best]
		off -= along * off.dot(along)
		var out := -off * 9.0 * pow(off.length() / radius, 2.0) - (v - along * v.dot(along)) * 1.2
		if v.dot(along) < most:
			out += along * 34.0
		return out


## Riesige Gummibeere: ein Stoß schiebt sie. Bleibt sie liegen, treibt sie langsam nach Hause.
class Berry extends CharacterBody3D:
	const R := 1.1
	var home := Vector3.ZERO
	var socket: Socket
	var pen := Rect2() ## Raum der Beere: Strecke (-z) und Höhe; sie prallt am Rand ab, auch an offenen Türen
	var tone := Color(1, 0.2, 0.35)
	var _idle := 0.0
	var _skin: Node3D

	func _ready() -> void:
		add_to_group("pulse")
		add_to_group("berry")
		motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		collision_layer = Walkable.LAYER_SOLID
		collision_mask = Walkable.LAYER_SOLID
		var col := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = R
		col.shape = s
		add_child(col)
		home = global_position
		_skin = Node3D.new()
		add_child(_skin)
		Kit.candy(_skin, Kit.sphere(R), tone, Vector3.ZERO, {"rough": 0.1, "glow": 0.35})
		for i in 14:
			var y := 1.0 - 2.0 * (i + 0.5) / 14.0
			var a := i * 2.4
			Kit.candy(_skin, Kit.sphere(0.13), Color(1, 0.9, 0.5), Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y)) * R)

	func pulsed(from: Vector3, strength: float) -> void:
		if socket and socket.full:
			return
		var away := global_position - from
		var zone := ViewZone.at(global_position)
		if zone:
			away = zone.flatten(away)
		velocity = away.normalized() * (5.0 + 14.0 * strength)
		_idle = 0.0
		Sfx.at("bonk", global_position, 0.8, -6.0)

	func _physics_process(delta: float) -> void:
		if socket and socket.full:
			velocity = Vector3.ZERO
			global_position = global_position.lerp(socket.global_position, 1.0 - exp(-9.0 * delta))
			return
		velocity *= exp(-1.1 * delta)
		for c: DiveThings.Current in get_tree().get_nodes_in_group("current"):
			velocity += c.push(global_position, velocity) * 0.5 * delta
		if velocity.length() < 0.6:
			_idle += delta
			velocity = velocity.lerp((home - global_position).limit_length(1.0) * 2.2 if _idle > 7.0 else Vector3(0, sin(Waves.time * 1.7) * 0.25, 0), 1.0 - exp(-2.0 * delta))
			if _idle > 7.0 and global_position.distance_to(home) > 1.0: # hängt sie fest, geht sie durch die Wand heim
				global_position += (home - global_position).normalized() * 3.0 * delta
		var before := velocity
		if move_and_slide() and before.length() > 4.0:
			velocity = before.bounce(get_last_slide_collision().get_normal()) * 0.55
			Sfx.at("bonk", global_position, 0.6, -10.0)
		var zone := ViewZone.at(global_position)
		if zone:
			global_position = zone.hold(global_position)
		if pen.has_area():
			var at := Vector2(-global_position.z, global_position.y)
			var inside := at.clamp(pen.position, pen.end)
			if inside != at:
				global_position = Vector3(global_position.x, inside.y, -inside.x)
				velocity.z *= -0.5 if at.x != inside.x else 1.0
				velocity.y *= -0.5 if at.y != inside.y else 1.0
		_skin.rotate_z(-velocity.dot(zone.global_basis.x if zone else Vector3.RIGHT) * 0.5 * delta)
		if before.length() > 5.0:
			for e: Node3D in get_tree().get_nodes_in_group("enemy"):
				if e is Enemy and e.global_position.distance_to(global_position) < R + 1.0:
					Juice.freeze(0.05)
					Sfx.at("bonk", global_position, 1.2, -2.0)
					(e as Enemy).pop()
		if socket and global_position.distance_to(socket.global_position) < 1.9:
			socket.fill()


## Mulde, in die eine Beere gehört.
class Socket extends Node3D:
	signal filled
	var full := false
	var _ring: MeshInstance3D

	func _ready() -> void:
		var ring := PackedVector3Array()
		for k in 30:
			ring.append(Vector3(cos(TAU * k / 30.0), sin(TAU * k / 30.0), 0) * 1.45)
		_ring = Kit.candy(self, Kit.tube(ring, 0.2, 8, true), Color(1, 0.85, 0.3), Vector3.ZERO, {"glow": 1.2})

	func _process(_delta: float) -> void:
		_ring.scale = Vector3.ONE * (1.0 if full else 1.0 + 0.08 * sin(Waves.time * 4.0))

	func fill() -> void:
		if full:
			return
		full = true
		Sfx.at("ready", global_position, 1.0, -2.0)
		Kit.confetti(get_parent(), global_position, 40)
		Juice.add_shake(0.25)
		filled.emit()


## Brauseperle: getroffen vom Stoß, schickt sie kurz darauf selbst einen los.
class Echo extends Node3D:
	signal fired
	var reach := 8.5
	var asleep := false
	var _wait := 0.0
	var _fuse := -1.0
	var _skin: MeshInstance3D

	func _ready() -> void:
		add_to_group("pulse")
		_skin = Kit.candy(self, Kit.sphere(0.55), Color(0.55, 0.3, 1.0), Vector3.ZERO, {"rough": 0.05, "glow": 0.8})
		for i in 3:
			var ring := PackedVector3Array()
			for k in 20:
				ring.append(Vector3(cos(TAU * k / 20.0), 0, sin(TAU * k / 20.0)) * 0.85)
			var hoop := Kit.candy(self, Kit.tube(ring, 0.05, 6, true), Color(0.9, 0.8, 1.0), Vector3.ZERO, {"glow": 1.0})
			hoop.rotation = Vector3(i * 1.0, 0, i * 0.7)

	func pulsed(_from: Vector3, _strength: float) -> void:
		if not asleep and _wait <= 0.0 and _fuse < 0.0:
			_fuse = 0.2

	func _physics_process(delta: float) -> void:
		_wait -= delta
		visible = not asleep
		var glow := 0.8 + 0.3 * sin(Waves.time * 3.0)
		if _fuse >= 0.0:
			_fuse -= delta
			glow = 5.0
			_skin.scale = Vector3.ONE * 1.5
			if _fuse < 0.0:
				_wait = 1.4
				var w := Pulse.send(get_parent(), global_position, 18.0, reach, Color(0.8, 0.6, 1.0))
				w._hit[self] = true
				Sfx.at("pulse", global_position, 1.7, -6.0)
				fired.emit()
		else:
			_skin.scale = _skin.scale.lerp(Vector3.ONE, 1.0 - exp(-5.0 * delta))
		_skin.set_instance_shader_parameter("glow", glow)


## Gong oder Kitzelstelle: meldet jeden Stoß, der stark genug ankommt.
class Bell extends Node3D:
	signal rung
	var need := 0.35
	var tone := Color(1, 0.8, 0.2)
	var _swing := 0.0
	var _skin: Node3D

	func _ready() -> void:
		add_to_group("pulse")
		_skin = Node3D.new()
		add_child(_skin)
		Kit.candy(_skin, Kit.sphere(0.9), tone, Vector3.ZERO, {"rough": 0.1, "glow": 0.7}).scale = Vector3(1, 1, 0.35)
		Kit.candy(_skin, Kit.sphere(0.35), tone.darkened(0.3), Vector3(0, 0, 0.3), {"glow": 0.7})

	func pulsed(_from: Vector3, strength: float) -> void:
		if strength < need:
			return
		_swing = 1.0
		Sfx.at("gong", global_position, 1.3, -4.0)
		rung.emit()

	func _process(delta: float) -> void:
		_swing = move_toward(_swing, 0.0, delta * 0.7)
		_skin.rotation.x = sin(_swing * 40.0) * _swing * 0.6


## Blubberkuchen: pumpt unter Wasser im Takt, sobald Klecks nahe ist. Zeigt, was ein Stoß bewirkt.
class Pump extends Node3D:
	const EVERY := 2.6
	var _time := EVERY
	var _body: Node3D

	func _ready() -> void:
		_body = Node3D.new()
		add_child(_body)
		Kit.candy(_body, Kit.pillow(1.5, 1.3, 0.4), Color(1, 0.4, 0.6), Vector3.ZERO, {"rough": 0.3, "glow": 0.3})
		Kit.candy(_body, Kit.swirl(1.2, 1.2), Color(1, 0.96, 0.9), Vector3(0, 1.3, 0), {"rough": 0.5})

	func _physics_process(delta: float) -> void:
		var p := Player.current
		if p == null or p.global_position.distance_to(global_position) > 17.0 or not (p.form is DiveForm):
			_time = maxf(_time, 1.4)
			return
		_time -= delta
		var k := clampf(1.0 - _time / 0.8, 0.0, 1.0) # holt sichtbar Luft
		_body.scale = Vector3(1.0 + k * 0.25, 1.0 - k * 0.45, 1.0 + k * 0.25)
		if _time <= 0.0:
			_time = EVERY
			_body.scale = Vector3(0.8, 1.5, 0.8)
			Pulse.send(get_parent(), global_position + Vector3.UP * 1.2, 11.0, 15.0, Color(1, 0.75, 0.9))
			Sfx.at("pulse", global_position, 1.1, 0.0)


## Goldfisch, der vom Spieler zum nächsten Ziel vorausschwimmt. Erscheint nur, wenn man hängt.
class Guide extends Node3D:
	var goal := Vector3.INF
	var _k := 0.0
	var _trail: CPUParticles3D

	func _ready() -> void:
		var fish := Kit.surface(16, 12, func(u: float, v: float) -> Vector3:
			var a := -u * TAU
			var r := sin(minf(v * 1.25, 1.0) * PI) * 0.4 + smoothstep(0.78, 1.0, v) * 0.45
			return Vector3(cos(a) * r * 0.45, sin(a) * r, (v - 0.5) * 1.7))
		Kit.candy(self, fish, Color(1, 0.8, 0.15), Vector3.ZERO, {"rough": 0.05, "glow": 2.0})
		_trail = Kit.particles(Color(1, 0.9, 0.4), 40, 0.4, 0.13)
		_trail.gravity = Vector3.ZERO
		_trail.lifetime = 1.2
		add_child(_trail)
		visible = false

	func lead(to: Vector3, delta: float) -> void:
		var p := Player.current
		var from := p.global_position + Vector3.UP * 1.2
		var way := to - from
		if goal == Vector3.INF:
			_k = 0.0
		goal = to
		_k += delta / 1.8
		if _k > 1.25:
			_k = 0.0
		visible = _k < 1.0
		_trail.emitting = visible
		var ahead := way.limit_length(11.0)
		var at := from + ahead * smoothstep(0.0, 1.0, minf(_k, 1.0)) + Vector3.UP * sin(_k * 14.0) * 0.25
		if way.length() > 0.5 and absf(way.normalized().y) < 0.98:
			look_at_from_position(at, at + way)
		else:
			global_position = at

	func rest() -> void:
		goal = Vector3.INF
		visible = false
		_trail.emitting = false
