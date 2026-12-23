class_name DiveThings
## Bausteine unter Wasser: Tragblasen, Strömungen, Muscheln, Fischschwärme, Stacheln.


## Große Luftblase: hineinschlüpfen, hochgetragen werden, mit Sprung oder Schub herausplatzen.
class Bubble extends Node3D:
	var _home := Vector3.ZERO
	var _drift := Vector3.ZERO
	var _with: DiveForm
	var _gone := 0.0
	var _skin: MeshInstance3D

	func _ready() -> void:
		add_to_group("pulse")
		_home = global_position
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/bubble.gdshader")
		m.set_shader_parameter("tone", Color(1, 1, 1))
		_skin = Kit.part(self, Kit.sphere(1.0), m)
		_skin.scale = Vector3.ONE * 1.7
		_skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func pulsed(from: Vector3, strength: float) -> void:
		if _with == null:
			_drift += (global_position - from).normalized() * 11.0 * strength

	func _physics_process(delta: float) -> void:
		if _gone > 0.0:
			_gone -= delta
			visible = _gone <= 0.0
			if visible:
				global_position = _home
				_drift = Vector3.ZERO
				reset_physics_interpolation()
			return
		_skin.scale = Vector3(1.7 + sin(Waves.time * 5.0) * 0.06, 1.7 + cos(Waves.time * 5.0) * 0.06, 1.7)
		var p := Player.current
		var form := p.form as DiveForm if p else null
		if _with:
			if not is_instance_valid(_with) or _with.bubble != self:
				_pop()
				return
			global_position = p.global_position + Vector3.UP * 0.9
			var pool := Water.here(global_position)
			if pool == null or pool.depth(global_position) < 1.2:
				_with.bubble = null
				_pop()
			return
		_drift = _drift.lerp(Vector3.ZERO, 1.0 - exp(-1.2 * delta))
		global_position += (_drift + Vector3.UP * sin(Waves.time * 1.3 + _home.x) * 0.25) * delta
		if form and form.swimming and form.bubble == null and form._dash <= 0.0 and form._ride <= 0.0 and p.global_position.distance_to(global_position + Vector3.DOWN * 0.9) < 1.9:
			_with = form
			form.bubble = self
			Sfx.play("bubble", 0.8, -5.0)

	## Tempo von Klecks in der Blase.
	func carry(p: Player, wish: Vector3, delta: float) -> Vector3:
		if p._pressed("jump"):
			_with.bubble = null
			return (Vector3.UP * 1.0 + wish * 0.6).normalized() * Tuning.BUBBLE_POP * 1.6
		return p.velocity.lerp(Vector3(wish.x * 4.0, Tuning.BUBBLE_RISE, wish.z * 4.0) + _drift, 1.0 - exp(-4.0 * delta))

	func _pop() -> void:
		_with = null
		_gone = 5.0
		visible = false
		Kit.burst(get_parent(), global_position, Color.WHITE, 30, 6.0, 0.1)
		Sfx.at("bubble", global_position, 1.6, -4.0)


## Strömung in einem Quader; dir in Weltkoordinaten.
class Current extends Node3D:
	var area := Vector3(6, 6, 20)
	var force := Vector3(0, 0, -26)

	func _init(size: Vector3, push_by: Vector3) -> void:
		area = size
		force = push_by

	func _ready() -> void:
		add_to_group("current")
		var fizz := Kit.particles(Color(1, 1, 1), 90, force.length() * 0.45, 0.09)
		fizz.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fizz.emission_box_extents = area / 2
		fizz.direction = force.normalized()
		fizz.spread = 4.0
		fizz.gravity = Vector3.ZERO
		fizz.lifetime = 1.1
		fizz.preprocess = 1.0
		add_child(fizz)

	var most := 24.0 ## schneller treibt sie niemanden an

	func push(pos: Vector3, v := Vector3.ZERO) -> Vector3:
		var d := (pos - global_position).abs()
		if d.x > area.x / 2 or d.y > area.y / 2 or d.z > area.z / 2 or v.dot(force.normalized()) > most:
			return Vector3.ZERO
		return force


## Muschel: öffnet sich nur durch eine Druckwelle, innen liegen Taler.
class Clam extends Node3D:
	signal opened
	var open := false
	var _lid: Node3D

	func _ready() -> void:
		add_to_group("pulse")
		var half := Kit.cached("clam", func() -> Mesh:
			return Kit.surface(40, 14, func(u: float, v: float) -> Vector3:
				var a := (u - 0.5) * PI * 0.94
				var rib := 1.0 + 0.05 * cos(a * 18.0)
				var r := sin(v * PI * 0.5) * 1.5 * rib
				return Vector3(sin(a) * r, cos(v * PI * 0.5) * 0.62, cos(a) * r - 0.2)))
		Kit.candy(self, half, Color(1, 0.6, 0.75), Vector3(0, 0.62, 0), {"rough": 0.2}).scale.y = -1.0
		_lid = Node3D.new()
		_lid.position = Vector3(0, 0.62, -0.2)
		add_child(_lid)
		Kit.candy(_lid, half, Color(1, 0.5, 0.7), Vector3(0, 0, 0.2), {"rough": 0.2})

	func pulsed(_from: Vector3, _strength: float) -> void:
		if open:
			return
		open = true
		Sfx.at("grow", global_position, 1.0, -4.0)
		Kit.burst(get_parent(), global_position + Vector3.UP, Color(1, 0.9, 0.6), 24, 5.0, 0.1)
		create_tween().tween_property(_lid, "rotation:x", -1.1, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		opened.emit()


## Schwarm aus Weingummifischen: kreist, weicht Klecks aus, stiebt bei Druckwellen auseinander.
class Fish extends Node3D:
	const N := 46
	var _mm := MultiMesh.new()
	var _at := PackedVector3Array()
	var _v := PackedVector3Array()
	var _scare := 0.0
	var _from := Vector3.ZERO
	var shell := 0.0 ## > 0: dichte Kugelschale um die Mitte

	func _ready() -> void:
		add_to_group("pulse")
		_mm.transform_format = MultiMesh.TRANSFORM_3D
		_mm.use_colors = true
		_mm.mesh = Kit.surface(12, 10, func(u: float, v: float) -> Vector3:
			var a := -u * TAU
			var body := sin(minf(v * 1.25, 1.0) * PI) * 0.16 + (smoothstep(0.78, 1.0, v) * 0.2)
			return Vector3(cos(a) * body * 0.45, sin(a) * body, (v - 0.5) * 0.8))
		var m := Kit.mat(Color.WHITE, 0.12, 0.8)
		m.vertex_color_use_as_albedo = true
		_mm.instance_count = N
		for i in N:
			_at.append(Vector3(randfn(0, 1.5), randfn(0, 0.8), randfn(0, 1.5)))
			_v.append(Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU))
			_mm.set_instance_color(i, [Color(1, 0.25, 0.3), Color(1, 0.7, 0.1), Color(0.3, 0.8, 0.3)][i % 3])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _mm
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		mi.material_override = m
		mi.custom_aabb = AABB(Vector3.ONE * -14, Vector3.ONE * 28)
		add_child(mi)

	func pulsed(from: Vector3, _strength: float) -> void:
		_scare = 2.4
		_from = from - global_position
		Sfx.at("bubble", global_position, 2.0, -8.0)

	func _process(delta: float) -> void:
		var p := Player.current
		if p == null or p.global_position.distance_to(global_position) > 45.0:
			return
		_scare -= delta
		var me := p.global_position + Vector3.UP - global_position
		var t := Waves.time * 0.5
		var hub := Vector3(sin(t) * 3.0, sin(t * 0.7), cos(t) * 3.0)
		for i in N:
			var pull := (hub - _at[i]) * 0.9
			if shell > 0.0:
				pull = (_at[i].normalized() * shell - _at[i]) * 4.0
			var swirl := Vector3.UP.cross(_at[i] - (Vector3.ZERO if shell > 0.0 else hub)).normalized() * 2.4
			var away := Vector3.ZERO
			if _scare > 1.4:
				away = (_at[i] - _from).normalized() * 30.0
				pull = Vector3.ZERO
			elif _at[i].distance_to(me) < 2.6:
				away = (_at[i] - me).normalized() * 16.0
			_v[i] = _v[i].lerp((pull + swirl + away).limit_length(9.0 if _scare > 1.4 else 3.6), minf(3.5 * delta, 1.0))
			_at[i] += _v[i] * delta
			if _v[i].length() > 0.1:
				_mm.set_instance_transform(i, Transform3D(Basis.looking_at(_v[i].normalized(), Vector3(0.01, 1, 0)), _at[i]))


## Stacheliger Kandis: tut allen weh, die hineingeschoben werden.
class Spikes extends Node3D:
	var radius := 1.7

	func _ready() -> void:
		add_to_group("spikes")
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(position)
		Kit.candy(self, Kit.sphere(0.9), Color(0.75, 0.05, 0.2), Vector3.ZERO, {"rough": 0.3})
		for i in 26:
			var y := 1.0 - 2.0 * (i + 0.5) / 26.0
			var a := i * 2.399
			var dir := Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y))
			var thorn := Kit.candy(self, Kit.cyl(0.0, 0.2, 1.1), Color(1, 0.35, 0.4), dir * 1.2, {"glow": 0.6})
			thorn.basis = Basis(Quaternion(Vector3.UP, dir))

	func _physics_process(_delta: float) -> void:
		var p := Player.current
		if p and not p.dead and (p.global_position + Vector3.UP * 0.8).distance_to(global_position) < radius + 0.6:
			p.hurt(global_position)
