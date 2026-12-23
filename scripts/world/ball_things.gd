class_name BallThings
## Bausteine für die Bonbonkugel: Streuselhaufen und Keksmauern.


## Klebt an der Kugel fest und macht sie größer. Wächst nach.
class Crumbs extends Node3D:
	var _gone := 0.0

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(position)
		for i in 16:
			var a := rng.randf() * TAU
			var r := rng.randf() * 0.7
			var bit := Kit.candy(self, Kit.cached("crumb", func() -> Mesh:
				var m := CapsuleMesh.new()
				m.radius = 0.09
				m.height = 0.5
				m.radial_segments = 8
				m.rings = 2
				return Kit.uncolored(m)), WorldLook.STREUSEL[i % 5], Vector3(cos(a) * r, 0.12 + (0.7 - r) * 0.5 * rng.randf(), sin(a) * r))
			bit.rotation = Vector3(rng.randf() * PI, rng.randf() * PI, rng.randf() * PI)

	func _physics_process(delta: float) -> void:
		_gone -= delta
		visible = _gone <= 0.0
		var p := Player.current
		if not visible or p == null or not p.form is BallForm:
			return
		if p.global_position.distance_to(global_position) < 1.6:
			(p.form as BallForm).collect_crumbs()
			_gone = 12.0
			Sfx.play("coin", 0.8 + (p.form as BallForm).crumbs * 0.05, -10.0)
			Kit.confetti(get_parent(), global_position, 16)


## Keksmauer: braucht Wucht (Tempo mal Gewicht). Ziegelzahl zeigt die Härte.
class Wall extends Node3D:
	signal broken

	var need := 10.0
	var wide := 6.0
	var tall := 4.0
	var _back := 0.0
	var _body: StaticBody3D
	var _bricks: Array[MeshInstance3D] = []

	func _init(power: float, w := 6.0, h := 4.0) -> void:
		need = power
		wide = w
		tall = h

	func _ready() -> void:
		add_to_group("smashable")
		var rows := int(tall / 1.0)
		var cols := int(wide / 1.5)
		var tone := Color(0.86, 0.56, 0.26).lerp(Color(0.35, 0.16, 0.07), clampf((need - 8.0) / 25.0, 0.0, 1.0))
		var thick := 0.5 + need * 0.035
		for r in rows:
			for c in cols:
				var x := (c - (cols - 1) / 2.0) * 1.5 + (0.35 if r % 2 else -0.35)
				var b := Kit.candy(self, Kit.cached("brick", func() -> Mesh:
					var m := BoxMesh.new()
					m.size = Vector3(1.42, 0.92, 1.0)
					return Kit.uncolored(m)), tone.lightened(0.06 * ((r + c) % 3)), Vector3(x, r + 0.5, 0), {"rough": 0.75, "coat": 0.1, "sugar_amount": 0.5})
				b.scale.z = thick
				_bricks.append(b)
		_body = StaticBody3D.new()
		_body.collision_layer = Walkable.LAYER_SOLID
		_body.collision_mask = 0
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(wide + 0.6, tall, thick)
		col.shape = box
		col.position.y = tall / 2
		_body.add_child(col)
		add_child(_body)

	func _physics_process(delta: float) -> void:
		if _back <= 0.0:
			return
		_back -= delta
		var p := Player.current
		if _back <= 0.0 and p and p.global_position.distance_to(global_position) < 7.0:
			_back = 0.5
		elif _back <= 0.0:
			visible = true
			_body.collision_layer = Walkable.LAYER_SOLID

	func smash(power: float, dir: Vector3) -> bool:
		if _back > 0.0:
			return true
		if power < need:
			for b in _bricks: # wackelt: fast geschafft
				var t := b.create_tween()
				t.tween_property(b, "rotation:x", clampf(power / need, 0.0, 1.0) * 0.12, 0.05)
				t.tween_property(b, "rotation:x", 0.0, 0.25).set_trans(Tween.TRANS_ELASTIC)
			Sfx.play("crack", 0.8, -8.0)
			return false
		_back = 14.0
		visible = false
		_body.collision_layer = 0
		for i in 3:
			Kit.burst(get_parent(), global_position + Vector3((i - 1) * wide * 0.3, tall * 0.5, 0), Color(0.86, 0.56, 0.26), 26, 8.0 + dir.length() * 0.3, 0.24)
		Sfx.play("crumble", 0.7, -1.0)
		Sfx.play("boom", 1.3, -8.0)
		Juice.freeze(0.07)
		Juice.add_shake(0.4)
		Juice.rumble(0.6, 0.9, 0.25)
		broken.emit()
		return true

	func shaken(pos: Vector3, power: float) -> void:
		if pos.distance_to(global_position) < 4.0:
			smash(power, Vector3.ZERO)

	## Ein angelockter Keksknacker rennt sie ein.
	func rammed() -> void:
		smash(need + 1.0, Vector3.ONE * 9.0)
