class_name WindThings
## Luft und Wolken: Aufwinde, Böen, Zuckerwattewolken, Windmühlen.

static var _lifts: Array[Node3D] = []


## Stärkster Aufwind an einer Stelle (m/s), 0 = keiner.
static func lift_at(pos: Vector3) -> float:
	var best := 0.0
	for n in _lifts:
		best = maxf(best, n.lift(pos))
	return best


static func _air_mesh(color: Color, strength: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/draft.gdshader")
	m.set_shader_parameter("tone", color)
	m.set_shader_parameter("power", strength)
	return m


## Stehender Aufwind.
class Draft extends Node3D:
	var radius := 3.0
	var tall := 16.0
	var on := true
	var _show: MeshInstance3D

	func _init(r: float, h: float, active := true) -> void:
		radius = r
		tall = h
		on = active

	func _enter_tree() -> void:
		WindThings._lifts.append(self)

	func _exit_tree() -> void:
		WindThings._lifts.erase(self)

	func _ready() -> void:
		var tube := CylinderMesh.new()
		tube.top_radius = 1.25
		tube.bottom_radius = 0.9
		tube.height = 1.0
		tube.cap_top = false
		tube.cap_bottom = false
		_show = Kit.part(self, tube, WindThings._air_mesh(Color(0.75, 0.95, 1.0), 0.5), Vector3(0, tall / 2, 0), Vector3(radius, tall, radius))
		_show.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_show.visible = on

	func turn_on() -> void:
		on = true
		_show.visible = true
		_show.scale = Vector3(radius, 0.1, radius)
		create_tween().tween_property(_show, "scale:y", tall, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	func lift(pos: Vector3) -> float:
		var d := pos - global_position
		if not on or d.y < -1.0 or d.y > tall or Vector2(d.x, d.z).length() > radius * 1.1:
			return 0.0
		return Tuning.DRAFT_RISE * clampf((tall - d.y) / 3.0, 0.0, 1.0)


## Ringförmige Bö: der Aufwind läuft auf dem Kamm der Welle nach außen.
class Gust extends Node3D:
	var power := 1.2
	var _age := 0.0
	var _ring: MeshInstance3D
	var _mat: ShaderMaterial
	var _hit := {}

	func _enter_tree() -> void:
		WindThings._lifts.append(self)

	func _exit_tree() -> void:
		WindThings._lifts.erase(self)

	func _ready() -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var tube := CylinderMesh.new()
		tube.top_radius = 1.0
		tube.bottom_radius = 1.0
		tube.height = 1.0
		tube.radial_segments = 72
		tube.cap_top = false
		tube.cap_bottom = false
		_mat = WindThings._air_mesh(Color(1.0, 0.9, 0.6), 1.0)
		_ring = Kit.part(self, tube, _mat)
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Sfx.play("puff", 0.6, -5.0)

	func radius() -> float:
		return _age * Tuning.GUST_SPEED

	func strength() -> float:
		return clampf(1.0 - radius() / Tuning.GUST_RANGE, 0.0, 1.0)

	func lift(pos: Vector3) -> float:
		var d := pos - global_position
		var off := absf(Vector2(d.x, d.z).length() - radius())
		if off > 2.2 or d.y < -2.0 or d.y > 9.0:
			return 0.0
		return Tuning.GUST_LIFT * sqrt(strength()) * clampf((9.0 - d.y) / 3.0, 0.0, 1.0) * (0.7 + power * 0.25)

	func _physics_process(delta: float) -> void:
		_age += delta
		if strength() <= 0.0:
			queue_free()
			return
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			var foe := e as Enemy
			if foe and not _hit.has(foe) and not foe.tossed and not foe.held and lift(foe.global_position) > 5.0:
				_hit[foe] = true
				var out := foe.global_position - global_position
				out.y = 0
				foe.blown(out.normalized(), 9.0)
		for n: Node3D in get_tree().get_nodes_in_group("windy"):
			if not _hit.has(n):
				if n.wind(global_position, radius() + 1.0, 0.8):
					_hit[n] = true

	func _process(_delta: float) -> void:
		var tall := 7.0
		_ring.scale = Vector3(maxf(radius(), 0.2), tall, maxf(radius(), 0.2))
		_ring.position.y = tall / 2
		_mat.set_shader_parameter("power", strength())


## Zuckerwattewolke: weich, quillt nach einem Stampfer auf und hebt Klecks an.
class Cloud extends Walkable:
	var radius := 6.0
	var _grow := Vector2.ZERO
	var _want := 0.0
	var _puffs: Array[MeshInstance3D] = []
	var _rest: Array[Vector3] = []

	func _init(r: float) -> void:
		radius = r
		step_sound = "step_wet"

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(position)
		var n := int(9 + radius * 3.0)
		var tones: Array[Color] = [Color(1, 0.6, 0.78), Color(1, 0.8, 0.86), Color(0.7, 0.75, 1.0)]
		for i in n:
			var a := i * 2.399
			var d := radius * sqrt((i + 0.5) / n) * 0.94
			var s := radius * lerpf(0.42, 0.26, d / radius) * rng.randf_range(0.9, 1.2)
			var pos := Vector3(cos(a) * d, -s * 0.86, sin(a) * d)
			var puff := Kit.candy(self, Kit.sphere(1.0), tones[i % 3], pos, {"rough": 1.0, "coat": 0.0, "glow": 0.12, "sugar_amount": 0.35})
			puff.scale = Vector3(s, s * 0.86, s)
			_puffs.append(puff)
			_rest.append(pos)
		var shape := CylinderShape3D.new()
		shape.radius = radius * 0.9
		shape.height = 1.2
		add_body(shape, Vector3(0, -1.4, 0), LAYER_CAMERA)

	func edge_distance(pos: Vector3) -> float:
		return radius - flat_distance(pos)

	func height(pos: Vector3) -> float:
		var k := clampf(flat_distance(pos) / radius, 0.0, 1.0)
		return global_position.y - k * k * 0.7 + _grow.x * (1.0 - k * k * 0.6)

	func touched(_pos: Vector3, impact: float) -> void:
		_grow.y -= 1.0 + impact * 2.0
		if impact >= 1.0:
			_want = 3.4
			Sfx.play("grow", 0.7, -5.0)

	func _physics_process(delta: float) -> void:
		_want = move_toward(_want, 0.0, delta * 0.7)
		var goal := minf(_want, 2.6)
		_grow.y += ((goal - _grow.x) * 60.0 - _grow.y * 8.0) * delta
		_grow.x += _grow.y * delta
		for i in _puffs.size():
			var k := clampf(Vector2(_rest[i].x, _rest[i].z).length() / radius, 0.0, 1.0)
			_puffs[i].position.y = _rest[i].y + _grow.x * (1.0 - k * k * 0.6) - k * k * 0.7 + sin(Waves.time * 0.8 + i) * 0.04


## Windmühle: dreht sich bei genug Wind an und schaltet dann ihre Aufgabe frei.
class Mill extends Node3D:
	signal running
	var spin := 0.0
	var done := false
	var _wheel: Node3D

	func _ready() -> void:
		add_to_group("windy")
		Kit.candy(self, Kit.cyl(0.5, 0.9, 5.0), Color(1, 0.93, 0.85), Vector3(0, 2.5, 0), {"rough": 0.6, "sugar_amount": 0.6})
		Kit.candy(self, Kit.swirl(1.0, 1.1), Color(1, 0.4, 0.6), Vector3(0, 4.8, 0))
		_wheel = Node3D.new()
		_wheel.position = Vector3(0, 4.4, 0.95)
		add_child(_wheel)
		Kit.candy(_wheel, Kit.sphere(0.35), Color(1, 0.8, 0.2))
		for i in 4:
			var blade := Kit.candy(_wheel, Kit.pillow(0.55, 0.12, 0.05), [Color(1, 0.3, 0.45), Color(1, 0.95, 0.9)][i % 2], Vector3.ZERO)
			var a := TAU * i / 4.0
			blade.basis = Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, PI / 2 - 0.4) * Basis.from_scale(Vector3(0.9, 1, 3.0))
			blade.position = Vector3(-sin(a), cos(a), 0) * 1.7
			blade.basis = Basis(Vector3.BACK, a) * Basis(Vector3.UP, 0.45) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.85, 1, 2.7))

	func wind(from: Vector3, reach: float, amount: float) -> bool:
		var d := global_position - from
		if Vector2(d.x, d.z).length() > reach + 1.0 or absf(d.y) > 9.0:
			return false
		spin = minf(spin + amount, 3.0)
		return true

	func _physics_process(delta: float) -> void:
		spin = maxf(spin - delta * (0.12 if not done else 0.0), 1.2 if done else 0.0)
		_wheel.rotation.z += spin * 3.0 * delta
		if spin > 1.2 and not done:
			done = true
			spin = 3.0
			Kit.confetti(get_parent(), global_position + Vector3.UP * 5.0, 70)
			Sfx.play("checkpoint", 1.1, -5.0)
			running.emit()
