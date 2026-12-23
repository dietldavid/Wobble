class_name CaveThings
## Bausteine der Lakritzmine: Felswände, Kristalle, verborgene Platten, Knisterspuren, Lore.

static var _rock: ShaderMaterial


## Gemeinsames Wandmaterial; Field versorgt es mit den laufenden Echos.
static func rock() -> ShaderMaterial:
	if _rock == null:
		_rock = ShaderMaterial.new()
		_rock.shader = preload("res://shaders/cave.gdshader")
		_rock.set_shader_parameter("moves", 0.0)
	return _rock


static func wall(parent: Node3D, pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)
	body.position = pos
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = rock()
	body.add_child(mi)
	parent.add_child(body)
	return body


## Gibt die Echos (Pulse) an alle Felsflächen weiter.
class Field extends Node:
	var mats: Array[ShaderMaterial] = []

	func _process(_delta: float) -> void:
		var a := PackedVector4Array()
		var b := PackedFloat32Array()
		a.resize(8)
		b.resize(8)
		var n := 0
		for e in Pulse.active:
			if n < 8:
				var o := e.global_position
				a[n] = Vector4(o.x, o.y, o.z, e.radius())
				b[n] = sqrt(e.strength())
				n += 1
		for m: ShaderMaterial in mats + [CaveThings.rock()]:
			m.set_shader_parameter("echo_a", a)
			m.set_shader_parameter("echo_b", b)
			m.set_shader_parameter("echo_count", n)


## Kristallgruppe: glimmt schwach, strahlt nach dem Echo.
class Crystal extends Node3D:
	var tone := Color(0.3, 0.9, 1.0)
	var _glow := 0.0
	var _parts: Array[MeshInstance3D] = []
	var _light: OmniLight3D

	func _init(color := Color(0.3, 0.9, 1.0)) -> void:
		tone = color

	func _ready() -> void:
		add_to_group("pulse")
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(position)
		for i in 5:
			var h := rng.randf_range(0.7, 1.9)
			var c := Kit.candy(self, Kit.cached("crystal", func() -> Mesh:
				var prof: Array[Vector2] = [Vector2(0.001, 1.0), Vector2(0.17, 0.78), Vector2(0.21, 0.0)]
				return Kit.lathe(prof, 6)), tone, Vector3(rng.randfn(0, 0.3), -0.05, rng.randfn(0, 0.3)), {"rough": 0.05, "glow": 0.25})
			c.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
			c.scale = Vector3(1, h, 1)
			_parts.append(c)
		_light = OmniLight3D.new()
		_light.light_color = tone
		_light.omni_range = 8.0
		_light.light_energy = 0.0
		_light.position.y = 1.0
		add_child(_light)

	func pulsed(_from: Vector3, _strength: float) -> void:
		_glow = Tuning.ECHO_GLOW
		Sfx.at("coin", global_position, [0.5, 0.63, 0.75, 1.0][absi(int(global_position.x + global_position.z)) % 4], -14.0)

	func _process(delta: float) -> void:
		if _glow <= 0.0 and _light.light_energy <= 0.0:
			return
		_glow = maxf(_glow - delta, 0.0)
		var k := smoothstep(0.0, 1.0, _glow / Tuning.ECHO_GLOW)
		_light.light_energy = k * 2.2
		for c in _parts:
			c.set_instance_shader_parameter("glow", 0.25 + k * 3.5)


## Verborgene Platte: trägt immer, sichtbar nur eine Weile nach dem Echo.
class Plate extends Walkable:
	var radius := 1.7
	var _glow := 0.0
	var _mesh: MeshInstance3D

	func _init(r := 1.7) -> void:
		radius = r
		safe = false

	func _ready() -> void:
		add_to_group("pulse")
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.9, 1.0, 0.5)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.2, 0.8, 1.0)
		m.emission_energy_multiplier = 1.5
		m.roughness = 0.05
		_mesh = Kit.part(self, Kit.pillow(radius, 0.4, 0.12), m, Vector3(0, -0.4, 0))
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mesh.transparency = 1.0

	func pulsed(_from: Vector3, _strength: float) -> void:
		_glow = Tuning.ECHO_GLOW + 1.0

	func touched(_pos: Vector3, _impact: float) -> void:
		_glow = maxf(_glow, 1.2)
		Sfx.play("coin", 0.6, -14.0)

	func edge_distance(pos: Vector3) -> float:
		return radius - flat_distance(pos)

	func _process(delta: float) -> void:
		_glow = maxf(_glow - delta, 0.0)
		_mesh.transparency = 1.0 - smoothstep(0.0, 1.5, _glow)
		_mesh.visible = _glow > 0.0


## Spur aus Knisterzucker: brennt vom gezündeten Ende her ab und löst am Schluss etwas aus.
class Fuse extends Node3D:
	signal burned
	var points := PackedVector3Array()
	var lit := false
	var at := 0.0 ## abgebrannte Meter
	var length := 0.0
	var _curve := Curve3D.new()
	var _bits: Array[MeshInstance3D] = []
	var _fire: CPUParticles3D
	var _light: OmniLight3D

	func _init(line: PackedVector3Array) -> void:
		points = line

	func _ready() -> void:
		add_to_group("fuse")
		for q in points:
			_curve.add_point(q)
		length = _curve.get_baked_length()
		var n := int(length / 0.35)
		for i in n:
			var c := Kit.candy(self, Kit.sphere(0.09), [Color(1, 0.45, 0.6), Color(1, 0.8, 0.3), Color(0.5, 0.9, 1)][i % 3], _curve.sample_baked(length * i / n) + Vector3.UP * 0.07, {"glow": 1.3})
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_bits.append(c)
		_fire = Kit.particles(Color(1.0, 0.85, 0.4), 40, 4.0, 0.06)
		_fire.emitting = false
		add_child(_fire)
		_light = OmniLight3D.new()
		_light.light_color = Color(1, 0.7, 0.3)
		_light.omni_range = 9.0
		_light.light_energy = 0.0
		_fire.add_child(_light)

	func touch_off(pos: Vector3, reach: float) -> void:
		if not lit and pos.distance_to(global_transform * points[0]) < reach:
			lit = true
			_fire.emitting = true
			Sfx.at("ignite", global_position, 1.0, -3.0)

	func _physics_process(delta: float) -> void:
		var going := lit and at < length
		Sfx.loop("fuse", going, delta, 1.2, -20.0)
		if not going:
			return
		at += Tuning.FUSE_SPEED * delta
		_fire.position = _curve.sample_baked(minf(at, length)) + Vector3.UP * 0.1
		_light.light_energy = 3.0 + randf()
		for i in _bits.size():
			if _bits[i].visible and i * length / _bits.size() < at:
				_bits[i].visible = false
		if at >= length:
			_fire.emitting = false
			_light.light_energy = 0.0
			Sfx.loop("fuse", false, 1.0)
			burned.emit()


## Fallgrube mit Klebesirup: wer hineingetrieben wird, ist erledigt. Klecks kostet sie ein Herz.
class Pit extends Node3D:
	var radius := 1.9

	func _ready() -> void:
		add_to_group("trap")
		Kit.candy(self, Kit.pillow(radius, 0.12, 0.05), Color(0.75, 0.2, 0.55), Vector3(0, 0.0, 0), {"rough": 0.05, "glow": 0.6})
		var rim := PackedVector3Array()
		for k in 30:
			rim.append(Vector3(cos(TAU * k / 30.0) * radius, 0.08, sin(TAU * k / 30.0) * radius))
		Kit.candy(self, Kit.tube(rim, 0.16, 8, true), Color(1, 0.45, 0.75), Vector3.ZERO, {"glow": 0.8})

	func _physics_process(_delta: float) -> void:
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			if e.global_position.distance_to(global_position) < radius and not (e as Enemy).held:
				Kit.burst(get_parent(), global_position, Color(1, 0.45, 0.75), 30, 8.0, 0.15)
				Sfx.at("splat", global_position, 0.6, -2.0)
				(e as Enemy).pop()
		var p := Player.current
		if p and p.grounded and not p.dead and Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() < radius * 0.85 and absf(p.global_position.y - global_position.y) < 0.8:
			p.hurt(global_position)


## Lore auf Schienen: hineinspringen, lehnen, über Balken hüpfen, mit Stampfen Echos schicken.
class Cart extends Node3D:
	signal arrived
	var track: Track
	var lean := 0.0
	var bars: Array[float] = [] ## Hindernisse, Meter entlang der Strecke
	var _s := 1.0
	var _v := 0.0
	var _hop := 0.0
	var _vy := 0.0
	var _rider: Player
	var _wait := 0.0

	func _init(rails: Track) -> void:
		track = rails

	func _ready() -> void:
		var tub := Kit.cached("cart", func() -> Mesh:
			var prof: Array[Vector2] = [Vector2(0.78, 0.85), Vector2(0.92, 0.95), Vector2(0.98, 0.85), Vector2(0.8, 0.1), Vector2(0.7, 0.0), Vector2(0.001, 0.0)]
			return Kit.lathe(prof, 32, Vector2(4, 0.05)))
		Kit.candy(self, tub, Color(0.95, 0.35, 0.5), Vector3(0, 0.25, 0), {"rough": 0.2, "glow": 0.25})
		for x: float in [-0.75, 0.75]:
			for z: float in [-0.5, 0.5]:
				var w := Kit.candy(self, Kit.pillow(0.27, 0.14, 0.05), Color(1, 0.8, 0.25), Vector3(x, 0.25, z), {"glow": 0.5})
				w.rotation.z = PI / 2
		for s in bars:
			var bar := Kit.candy(get_parent(), Kit.cyl(0.22, 0.22, 3.4), Color(1, 0.25, 0.35), track.point(s) + track.up_at(s) * 0.45, {"glow": 0.8})
			bar.basis = Basis(track.dir_at(s), track.side_at(s), track.up_at(s)).orthonormalized()
		_place()

	func ahead() -> Vector3:
		return track.dir_at(_s)

	func _place() -> void:
		var up := track.up_at(_s).rotated(track.dir_at(_s), lean * 0.35)
		global_transform = Transform3D(Basis.looking_at(track.dir_at(_s), up), track.point(_s) + up * (_hop + 0.05))

	func _physics_process(delta: float) -> void:
		_wait -= delta
		if _rider:
			return
		var p := Player.current
		var form := p.form as LampForm if p else null
		if form and form.cart == null and _wait <= 0.0 and not p.dead and p.global_position.distance_to(global_position) < 1.7 and p.velocity.y <= 0.0 and not p.grounded:
			_rider = p
			form.cart = self
			p.stomp = Player.Stomp.NONE
			p._leave_ground()
			_v = 4.0
			Sfx.play("clang", 0.8, -8.0)

	func drive(p: Player, delta: float) -> void:
		var push := p.wish.dot(track.side_at(_s))
		lean = lerpf(lean, clampf(push, -1, 1), 1.0 - exp(-6.0 * delta))
		_v += track.dir_at(_s).y * -14.0 * delta
		_v = move_toward(_v, Tuning.CART_SPEED * p.rush.speed(), 7.0 * delta)
		var before := _s
		_s += _v * delta
		if _hop > 0.0 or _vy > 0.0:
			_vy -= 26.0 * delta
			_hop = maxf(_hop + _vy * delta, 0.0)
			if _hop <= 0.0:
				_vy = 0.0
				Sfx.play("clang", 0.6, -12.0)
				Juice.add_shake(0.12)
				p.visual.landed(0.4)
		elif p._buffer > 0.0:
			p._buffer = 0.0
			_vy = 9.0
			_hop = 0.01
			Sfx.play("jump", 0.8)
			p.visual.jumped(false)
		if p._pressed("stomp") and p.form is LampForm:
			(p.form as LampForm).echo(p.global_position + Vector3.UP)
			p.visual.landed(1.0)
		for s in bars:
			if before < s and _s >= s and _hop < 0.55:
				Kit.burst(get_parent(), track.point(s) + Vector3.UP * 0.5, Color(1, 0.3, 0.4), 24, 7.0, 0.15)
				Sfx.play("crack", 0.8, -4.0)
				_v *= 0.45
				if p.invincible <= 0.0:
					p.invincible = Tuning.INVINCIBLE_TIME
					p.rush.hit()
					Juice.add_shake(0.3)
					p.visual.hurt()
					if not p.snack.absorbs():
						p._lose_heart()
				if p.dead:
					return
		_place()
		p.global_position = global_position + global_basis.y * 0.45
		p.visual.basis = Basis.looking_at(track.dir_at(_s), global_basis.y)
		p.form.facing = PI
		p.velocity = track.dir_at(_s) * _v
		p.grounded = _hop <= 0.0
		p.surface = null
		Sfx.loop("roll", _hop <= 0.0, delta, 0.9 + _v * 0.05, -20.0)
		if _s >= track.length - 0.6:
			var out := track.dir_at(_s)
			drop()
			p.velocity = out * 9.0 + Vector3.UP * 9.0
			p._leave_ground()
			arrived.emit()

	## Aussteigen; die Lore rollt an den Anfang zurück.
	func drop() -> void:
		if _rider and is_instance_valid(_rider) and _rider.form is LampForm:
			(_rider.form as LampForm).cart = null
			_rider.form.facing = INF
			_rider.visual.basis = Basis.IDENTITY
		Sfx.loop("roll", false, 1.0)
		_rider = null
		_wait = 1.5
		_s = 1.0
		_v = 0.0
		_hop = 0.0
		_vy = 0.0
		lean = 0.0
		_place.call_deferred()
