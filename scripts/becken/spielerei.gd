class_name Spielerei
## Dinge am Weg, die nur lustig reagieren: wackeln, klingen, umfallen, Taler verstreuen.


## Wackelt an einer Feder, sobald Klecks es berührt, der Schneebesen trifft oder eine Welle kommt.
## Das Aussehen hängt man an skin; was darüber hinaus passieren soll, an poked.
class Wackel extends Node3D:
	signal poked(strength: float)

	var skin := Node3D.new()
	var reach := 0.9 ## so nah gilt als berührt
	var tall := 1.6
	var sound := "squeak"
	var pitch := 1.0
	var volume := -8.0
	var stiff := 150.0
	var on: Walkable ## reitet auf dieser Fläche mit
	var _bend := Vector2.ZERO
	var _speed := Vector2.ZERO
	var _hop := Vector2.ZERO ## Höhe, Tempo
	var _quiet := 0.0
	var _near := false

	func _init() -> void:
		add_child(skin)

	func _ready() -> void:
		add_to_group("hittable")

	func whirled(from: Vector3) -> void:
		poke(from, 1.0)

	func stomped_at(pos: Vector3) -> void:
		if pos.distance_to(global_position) < 5.0:
			_hop.y = maxf(_hop.y, 5.0)

	func poke(from: Vector3, strength: float) -> void:
		var d := global_position - from
		_speed += Vector2(d.x, d.z).normalized() * 6.0 * strength
		if strength > 0.7:
			_hop.y = 4.0
		if _quiet <= 0.0:
			_quiet = 0.3
			if sound:
				Sfx.at(sound, global_position, pitch * randf_range(0.97, 1.03), volume)
			poked.emit(strength)

	func _physics_process(delta: float) -> void:
		var p := Player.current
		if p == null:
			return
		var d := p.global_position - global_position
		if d.length_squared() > 1600.0:
			return
		_quiet -= delta
		if on:
			var h := on.height(global_position)
			if _hop.x <= 0.0 and h - position.y > 0.03: # eine Welle hebt es an
				_hop.y = maxf(_hop.y, minf((h - position.y) / delta * 0.6, 7.0))
			position.y = h
		var close := Vector2(d.x, d.z).length() < reach and d.y > -0.6 and d.y < tall
		if close and not _near:
			poke(p.global_position, clampf(Vector2(p.velocity.x, p.velocity.z).length() / 9.0, 0.25, 0.7))
		_near = close
		_speed += (-_bend * stiff - _speed * 4.5) * delta
		_bend = (_bend + _speed * delta).limit_length(0.9)
		_hop.y -= 24.0 * delta
		_hop.x += _hop.y * delta
		if _hop.x < 0.0:
			_hop = Vector2(0.0, -_hop.y * 0.35 if _hop.y < -2.0 else 0.0)
		skin.position.y = _hop.x
		skin.rotation = Vector3(_bend.y, 0, -_bend.x)


## Trommel aus einer Keksdose: draufspringen klingt und wirft hoch.
class Trommel extends Walkable:
	var radius := 1.1
	var tall := 0.9
	var note := 0
	var tone := Color(0.9, 0.2, 0.35)
	var on: Walkable
	var _dent := Vector2.ZERO
	var _lid: MeshInstance3D

	func _init(key := 0, color := Color(0.9, 0.2, 0.35), floor_under: Walkable = null) -> void:
		note = key
		tone = color
		on = floor_under
		bounce = 10.5
		safe = false

	func _ready() -> void:
		add_to_group("hittable")
		Kit.candy(self, Kit.cyl(radius, radius, tall), tone, Vector3(0, tall / 2, 0), {"rough": 0.2, "coat": 1.0})
		for y: float in [0.08, tall - 0.06]:
			var hoop := PackedVector3Array()
			for k in 32:
				hoop.append(Vector3(cos(TAU * k / 32.0) * radius, y, sin(TAU * k / 32.0) * radius))
			Kit.candy(self, Kit.tube(hoop, 0.09, 8, true), Color(1, 0.78, 0.2), Vector3.ZERO, {"rough": 0.15})
		_lid = Kit.candy(self, Kit.pillow(radius * 0.96, 0.1, 0.05), Color(1, 0.95, 0.88), Vector3(0, tall - 0.04, 0), {"rough": 0.4})
		var shape := CylinderShape3D.new()
		shape.radius = radius * 0.98
		shape.height = tall - 0.35
		add_body(shape, Vector3(0, shape.height / 2, 0), LAYER_SOLID)

	func _physics_process(delta: float) -> void:
		if on:
			position.y = on.height(global_position)
		_dent.y += (-_dent.x * 500.0 - _dent.y * 9.0) * delta
		_dent.x += _dent.y * delta
		_lid.position.y = tall - 0.04 - _dent.x

	func edge_distance(pos: Vector3) -> float:
		return radius - flat_distance(pos)

	func height(_pos: Vector3) -> float:
		return global_position.y + tall

	func beat() -> void:
		_dent.y = 3.0
		Sfx.at("stomp", global_position, 1.5 * pow(2.0, note / 12.0), -7.0)
		Sfx.at("boing", global_position, 1.2 * pow(2.0, note / 12.0), -14.0)

	func touched(_pos: Vector3, _impact: float) -> void:
		beat()

	func whirled(_from: Vector3) -> void:
		beat()
