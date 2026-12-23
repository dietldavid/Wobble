class_name LassoThings
## Ziele für das Karamell-Lasso: Haken, klebrige Wände, Hebel.


class Hook extends Node3D:
	var _swing := Vector2.ZERO
	var _node: Node3D

	func _ready() -> void:
		add_to_group("lasso")
		_node = Node3D.new()
		add_child(_node)
		Kit.candy(_node, Kit.lolly(0.75, Color(1, 0.45, 0.05), Color(1, 0.93, 0.75)), Color.WHITE)
		var ring := PackedVector3Array()
		for k in 20:
			ring.append(Vector3(cos(TAU * k / 20.0) * 0.32, sin(TAU * k / 20.0) * 0.32 - 1.0, 0))
		Kit.candy(_node, Kit.tube(ring, 0.09, 8, true), Color(1, 0.75, 0.2), Vector3.ZERO, {"rough": 0.15, "glow": 0.5})

	func lasso_kind() -> String:
		return "hook"

	func lasso_point(_from: Vector3) -> Vector3:
		return global_position + Vector3.DOWN * 1.0

	func grabbed() -> void:
		_swing.y += 5.0

	func _physics_process(delta: float) -> void:
		_swing.y += (-_swing.x * 90.0 - _swing.y * 4.0) * delta
		_swing.x += _swing.y * delta
		_node.rotation.z = _swing.x


## Klebrige Karamellwand; Ursprung = Mitte der Vorderseite, +Z zeigt nach vorne.
class Wall extends Node3D:
	var size := Vector2(6, 14)

	func _init(area: Vector2) -> void:
		size = area

	func _ready() -> void:
		add_to_group("lasso")
		var box := BoxShape3D.new()
		box.size = Vector3(size.x, size.y, 1.6)
		var body := StaticBody3D.new()
		body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
		body.collision_mask = 0
		var col := CollisionShape3D.new()
		col.shape = box
		body.add_child(col)
		body.position.z = -0.8
		add_child(body)
		var w := size.x
		var h := size.y
		var face := Kit.cached("lwall%.1f_%.1f" % [w, h], func() -> Mesh:
			return Kit.surface(int(w * 3), int(h * 3), func(u: float, v: float) -> Vector3:
				var x := (u - 0.5) * w
				var y := (0.5 - v) * h
				var rim := smoothstep(0.0, 0.06, u) * smoothstep(1.0, 0.94, u) * smoothstep(0.0, 0.03, v) * smoothstep(1.0, 0.97, v)
				return Vector3(x, y, -1.5 * (1.0 - rim) + rim * (0.1 * sin(x * 2.1 + sin(y * 0.7)) + 0.08 * sin(y * 1.3)))))
		Kit.candy(self, face, Color(0.95, 0.42, 0.03), Vector3.ZERO, {"rough": 0.12, "coat": 1.0, "glow": 0.35})
		var back := BoxMesh.new()
		back.size = Vector3(w * 0.98, h * 0.99, 1.2)
		Kit.candy(self, Kit.uncolored(back), Color(0.45, 0.17, 0.05), Vector3(0, 0, -0.95), {"rough": 0.8, "coat": 0.1})

	func lasso_kind() -> String:
		return "wall"

	func normal() -> Vector3:
		return global_basis.z

	func top() -> float:
		return global_position.y + size.y / 2

	func across(pos: Vector3) -> float:
		return (pos - global_position).dot(global_basis.x)

	func lasso_point(from: Vector3) -> Vector3:
		if (from - global_position).dot(normal()) < 0.5:
			return Vector3.ONE * 9999.0 # von hinten geht es nicht
		var x := clampf(across(from), -size.x / 2 + 0.8, size.x / 2 - 0.8)
		var y := clampf(from.y + 2.5 - global_position.y, -size.y / 2 + 1.5, size.y / 2 - 1.0)
		return global_position + global_basis.x * x + Vector3.UP * y


class Lever extends Node3D:
	signal switched
	var on := false
	var _arm: Node3D

	func _ready() -> void:
		add_to_group("lasso")
		Kit.candy(self, Kit.pillow(0.7, 0.5, 0.2), Color(0.55, 0.25, 0.9))
		_arm = Node3D.new()
		_arm.position.y = 0.4
		_arm.rotation.x = -0.6
		add_child(_arm)
		Kit.candy(_arm, Kit.cane(1.7, 0.12, 0.02, Color(1, 0.3, 0.5), Color.WHITE), Color.WHITE)
		Kit.candy(_arm, Kit.sphere(0.28), Color(1, 0.8, 0.2), Vector3(0, 1.8, 0), {"glow": 0.8})

	func lasso_kind() -> String:
		return "" if on else "lever"

	func lasso_point(_from: Vector3) -> Vector3:
		return _arm.global_transform * Vector3(0, 1.8, 0)

	func pulled() -> void:
		on = true
		create_tween().tween_property(_arm, "rotation:x", 0.7, 0.25).set_trans(Tween.TRANS_BACK)
		Sfx.at("clang", global_position, 1.3, -4.0)
		switched.emit()
