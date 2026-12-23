class_name CreamThings
## Bausteine für den Spritzbeutel: Schuss, markierte Baustellen, Zielscheiben, Eis.
## Alles Beschießbare ist in der Gruppe "creamable" und hat cream_ready(), cream_point(),
## cream_radius() und creamed(Herkunft).


class Shot extends Node3D:
	var velocity := Vector3.ZERO
	var _left := 1.8

	func _ready() -> void:
		var m := Kit.candy(self, Kit.swirl(0.2, 0.3), Color(1, 0.97, 0.93), Vector3(0, -0.1, 0), {"rough": 0.45})
		m.rotation = Vector3(randf() * TAU, randf() * TAU, 0)

	func _physics_process(delta: float) -> void:
		_left -= delta
		velocity.y -= Tuning.CREAM_DROP * delta
		var from := global_position
		var to := from + velocity * delta
		for n: Node3D in get_tree().get_nodes_in_group("creamable"):
			if n.cream_ready():
				var c: Vector3 = n.cream_point()
				if Geometry3D.get_closest_point_to_segment(c, from, to).distance_to(c) < n.cream_radius() + 0.2:
					global_position = c
					n.creamed(from)
					_splat(false)
					return
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Walkable.LAYER_SOLID))
		if hit:
			global_position = hit.position
			_splat(true)
			return
		global_position = to
		var under := Walkable.below(to, 0.6)
		if under and to.y < under.height(to):
			_splat(true)
		elif _left <= 0.0:
			queue_free()

	func _splat(stay: bool) -> void:
		Kit.burst(get_parent(), global_position, Color(1, 0.97, 0.93), 8, 4.0, 0.07)
		Sfx.at("splat", global_position, 1.5, -16.0)
		if stay:
			var blob := Kit.candy(get_parent(), Kit.swirl(0.24, 0.2), Color(1, 0.97, 0.93), Vector3.ZERO, {"rough": 0.5})
			blob.global_position = global_position
			blob.reset_physics_interpolation()
			var t := blob.create_tween()
			t.tween_interval(3.5)
			t.tween_property(blob, "scale", Vector3.ZERO, 0.6)
			t.tween_callback(blob.queue_free)
		queue_free()


## Gewachsenes Sahnestück: Stufe, Brückenteil oder Sprungkissen. Schmilzt nach einer Weile.
class Pad extends Marshmallow:
	var _left := Tuning.CREAM_BUILD_TIME

	func _init(r: float, h: float, jump := 0.0) -> void:
		super(r, h, Color(1, 0.8, 0.88) if jump > 0.0 else Color(1, 0.97, 0.93))
		bounce = jump
		safe = false

	func _ready() -> void:
		super()
		scale = Vector3.ONE * 0.1
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func again() -> void:
		_left = Tuning.CREAM_BUILD_TIME

	func _physics_process(delta: float) -> void:
		super(delta)
		_left -= delta
		if _left < 2.0:
			_mesh.position.x = sin(_left * 60.0) * 0.04 * (2.0 - _left)
		if _left <= 0.0:
			Kit.burst(get_parent(), global_position, Color(1, 0.97, 0.93), 16, 4.0, 0.12)
			queue_free()


## Markierte Stelle. kind: "step" (an Wänden), "bridge" (frei schwebend), "cushion" (federt).
class Spot extends Node3D:
	var kind := "step"
	var _hits := 0
	var _pad: Pad
	var _ring: MeshInstance3D

	func _init(what := "step") -> void:
		kind = what

	func _ready() -> void:
		add_to_group("creamable")
		var line := PackedVector3Array()
		for k in 32:
			line.append(Vector3(cos(TAU * k / 32.0), sin(TAU * k / 32.0), 0) * 0.75)
		_ring = Kit.candy(self, Kit.tube(line, 0.09, 8, true, func(_u: float, v: float) -> Color:
			return Color(1, 0.3, 0.5) if fmod(v * 8.0, 1.0) < 0.55 else Color(1, 1, 1)), Color.WHITE, Vector3.ZERO, {"glow": 0.8})
		if kind == "cushion":
			_ring.rotation.x = PI / 2
			_ring.position.y = 0.15

	func cream_ready() -> bool:
		return not is_instance_valid(_pad)

	func cream_point() -> Vector3:
		return global_position

	func cream_radius() -> float:
		return 0.8

	func creamed(_from: Vector3) -> void:
		_hits += 1
		_ring.scale = Vector3.ONE * 1.35
		if _hits < 2:
			return
		_hits = 0
		match kind:
			"cushion": _pad = Pad.new(1.5, 0.9, 18.0)
			"bridge": _pad = Pad.new(1.6, 0.8)
			_: _pad = Pad.new(1.35, 0.8)
		get_parent().add_child(_pad)
		_pad.global_position = global_position + global_basis.z * (0.9 if kind == "step" else 0.0) + Vector3.DOWN * (0.6 if kind != "cushion" else 0.1)
		_pad.reset_physics_interpolation()
		Sfx.at("grow", global_position, 1.0, -4.0)

	func _process(delta: float) -> void:
		_ring.visible = cream_ready()
		_ring.scale = _ring.scale.lerp(Vector3.ONE * (1.0 + sin(Waves.time * 5.0) * 0.06), 1.0 - exp(-8.0 * delta))
		_ring.rotate_object_local(Vector3.BACK, delta * 0.8)


## Zielscheibe, wahlweise auf einer Pendelbahn.
class Bullseye extends Node3D:
	signal hit
	var sweep := Vector3.ZERO
	var down := 0.0
	var _home := Vector3.ZERO
	var _t := 0.0
	var _disc: MeshInstance3D

	func _ready() -> void:
		add_to_group("creamable")
		_home = position
		_t = position.x
		_disc = Kit.candy(self, Kit.cached("bullseye", func() -> Mesh:
			var prof: Array[Vector2] = []
			var tones: Array[Color] = []
			for i in 13:
				prof.append(Vector2(maxf(i / 12.0 * 0.85, 0.001), 0.16 - (0.1 if i == 12 else 0.0)))
				tones.append(Color(1, 0.2, 0.35) if int(i / 3.0) % 2 == 0 else Color(1, 1, 1))
			prof.append(Vector2(0.001, 0.0))
			tones.append(Color(0.8, 0.5, 0.2))
			return Kit.lathe(prof, 40, Vector2.ZERO, tones)), Color.WHITE)
		_disc.rotation.x = PI / 2

	func cream_ready() -> bool:
		return down <= 0.0

	func cream_point() -> Vector3:
		return global_position

	func cream_radius() -> float:
		return 0.85

	func cream_drift() -> Vector3:
		return sweep * cos(_t * 1.6) * 1.6

	func creamed(_from: Vector3) -> void:
		down = 4.0
		Sfx.at("target", global_position, 1.0 + randf() * 0.2, -4.0)
		Kit.confetti(get_parent(), global_position, 24)
		hit.emit()

	func _physics_process(delta: float) -> void:
		_t += delta
		down -= delta
		position = _home + sweep * sin(_t * 1.6)
		_disc.rotation.x = lerp_angle(_disc.rotation.x, PI if down > 0.0 else PI / 2, 1.0 - exp(-10.0 * delta))


## Eiswand: eine Welle, die an ihr ankommt, sprengt sie auf.
class IceWall extends Node3D:
	signal broken
	var size := Vector3(5, 4, 1)
	var _on: Walkable

	func _init(area: Vector3, ground: Walkable) -> void:
		size = area
		_on = ground

	func _ready() -> void:
		var box := BoxShape3D.new()
		box.size = size
		var body := StaticBody3D.new()
		body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
		var col := CollisionShape3D.new()
		col.shape = box
		body.add_child(col)
		body.position.y = size.y / 2
		add_child(body)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.7, 0.93, 1.0, 0.62)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.04
		m.rim_enabled = true
		m.emission_enabled = true
		m.emission = Color(0.15, 0.35, 0.45)
		var n := int(size.x / 1.2)
		for i in n:
			var slab := BoxMesh.new()
			slab.size = Vector3(size.x / n * 1.05, size.y * (0.85 + 0.25 * fmod(i * 0.618, 1.0)), size.z)
			var mi := Kit.part(self, slab, m, Vector3((i - (n - 1) / 2.0) * size.x / n, slab.size.y / 2, 0))
			mi.rotation = Vector3(0, fmod(i * 0.37, 1.0) * 0.4 - 0.2, fmod(i * 0.71, 1.0) * 0.1 - 0.05)

	func _physics_process(_delta: float) -> void:
		for x: float in [-0.4, 0.0, 0.4]:
			for z: float in [-1.0, 1.0]:
				var at := global_transform * Vector3(x * size.x, 0, z)
				if Waves.lift(at.x, at.z, _on.wave_base(), true) > 0.5:
					_break()
					return

	func _break() -> void:
		for i in 3:
			Kit.burst(get_parent(), global_position + Vector3((i - 1) * size.x * 0.3, size.y * 0.5, 0), Color(0.75, 0.95, 1.0), 26, 9.0, 0.2)
		Sfx.at("glass", global_position, 0.7, -1.0)
		Juice.add_shake(0.25)
		broken.emit()
		queue_free()


## Eisbrocken: die Welle schleudert ihn hoch, in der Luft getroffen platzt er zu Talern.
class Chunk extends Node3D:
	signal shot_down
	var _on: Walkable
	var _vy := 0.0
	var _up := 0.0
	var _gone := 0.0

	func _init(ground: Walkable) -> void:
		_on = ground

	func _ready() -> void:
		add_to_group("creamable")
		var c := Kit.candy(self, Kit.cached("chunk", func() -> Mesh:
			var prof: Array[Vector2] = [Vector2(0.001, 0.75), Vector2(0.45, 0.6), Vector2(0.6, 0.2), Vector2(0.4, -0.25), Vector2(0.001, -0.35)]
			return Kit.lathe(prof, 6)), Color(0.6, 0.9, 1.0), Vector3(0, 0.35, 0), {"rough": 0.05, "glow": 0.7})
		c.rotation.y = position.x

	func cream_ready() -> bool:
		return _gone <= 0.0 and _up > 1.2

	func cream_point() -> Vector3:
		return global_position + Vector3.UP * 0.4

	func cream_radius() -> float:
		return 1.0

	func cream_drift() -> Vector3:
		return Vector3.UP * _vy

	func creamed(_from: Vector3) -> void:
		_gone = 6.0
		visible = false
		Kit.burst(get_parent(), global_position, Color(0.75, 0.95, 1.0), 40, 9.0, 0.14)
		Sfx.at("glass", global_position, 1.2, -3.0)
		shot_down.emit()

	func _physics_process(delta: float) -> void:
		if _gone > 0.0:
			_gone -= delta
			visible = _gone <= 0.0
			_up = 0.0
			_vy = 0.0
			return
		if _up <= 0.0 and Waves.lift(global_position.x, global_position.z, _on.wave_base(), true) > 0.45:
			_vy = 13.0
			_up = 0.01
			Sfx.at("jump", global_position, 0.7, -6.0)
		if _up > 0.0:
			_vy -= 13.0 * delta
			_up = maxf(_up + _vy * delta, 0.0)
			rotation.y += delta * 5.0
		global_position.y = _on.height(global_position) + _up
