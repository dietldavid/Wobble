class_name Pickups
## Alles, was Klecks einsammelt oder auslöst.


## Kerze auf einem Törtchen: merkt sich den Rückkehrpunkt.
class Checkpoint extends Node3D:
	signal reached

	var on: JellyIsland
	var lit := false
	var _flame: MeshInstance3D
	var _light: OmniLight3D
	var _node: Node3D

	func _init(island: JellyIsland = null) -> void:
		on = island

	func _ready() -> void:
		add_to_group("checkpoint")
		_node = Node3D.new()
		add_child(_node)
		Kit.candy(_node, Kit.pillow(0.75, 0.45, 0.18), Color(1.0, 0.8, 0.86), Vector3.ZERO, {"rough": 0.5, "sugar_amount": 0.8})
		Kit.candy(_node, Kit.swirl(0.6, 0.5), Color(1, 0.96, 0.92), Vector3(0, 0.4, 0), {"rough": 0.5})
		Kit.candy(_node, Kit.cane(2.1, 0.16, 0.02, Color(0.1, 0.7, 0.8), Color(1, 1, 1)), Color.WHITE, Vector3(0, 0.55, 0))
		_flame = Kit.candy(_node, Kit.sphere(0.2), Color(0.35, 0.3, 0.3), Vector3(0, 2.85, 0))
		_flame.scale = Vector3(0.5, 0.7, 0.5)
		_light = OmniLight3D.new()
		_light.position = Vector3(0, 3.0, 0)
		_light.light_color = Color(1, 0.75, 0.35)
		_light.omni_range = 7.0
		_light.light_energy = 0.0
		_node.add_child(_light)

	func _physics_process(_delta: float) -> void:
		if on:
			_node.position.y = on.height(global_position) - global_position.y
		if lit:
			_flame.scale = Vector3(0.9, 1.5 + sin(Waves.time * 13.0) * 0.18, 0.9)
			return
		var p := Player.current
		if p and not p.dead and (p.global_position.distance_to(global_position) < 3.2 or (on and p.surface == on)):
			light(true)
			p.checkpoint = global_position + Vector3(0, 0.6, 1.8)
			p.heal()
			reached.emit()

	func light(show: bool) -> void:
		lit = true
		_flame.set_instance_shader_parameter("tint", Color(1, 0.7, 0.15))
		_flame.set_instance_shader_parameter("glow", 5.0)
		_light.light_energy = 1.6
		if show:
			Kit.confetti(get_parent(), global_position + Vector3.UP * 2.8, 40)
			Sfx.play("checkpoint", 1.0, -6.0)
			Juice.rumble(0.3, 0.2, 0.2)


## Versteckter Mini-Konditor in einer Zuckerblase.
class Konditor extends Node3D:
	signal rescued(index: int)

	const TONES: Array[Color] = [Color(1, 0.2, 0.4), Color(0.15, 0.6, 1), Color(1, 0.65, 0.05), Color(0.2, 0.75, 0.35), Color(0.6, 0.3, 1)]

	var index := 0
	var saved := false ## in einem früheren Durchlauf schon gerettet
	var _figure: MeshInstance3D
	var _bubble: MeshInstance3D
	var _call := 1.0
	var _done := false

	func _init(i: int, already: bool) -> void:
		index = i
		saved = already

	func _ready() -> void:
		add_to_group("konditor")
		_figure = Kit.model(self, "konditor", TONES[index % 5], Vector3(0, 0.25, 0))
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/bubble.gdshader")
		m.set_shader_parameter("tone", TONES[index % 5].lightened(0.3))
		_bubble = Kit.part(self, Kit.sphere(0.85), m, Vector3(0, 0.7, 0))
		_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if saved:
			_bubble.transparency = 0.6
			_figure.transparency = 0.5

	func _physics_process(delta: float) -> void:
		var p := Player.current
		if _done or p == null:
			return
		var d := p.global_position.distance_to(global_position + Vector3.UP * 0.2)
		_figure.position.y = 0.25 + sin(Waves.time * 3.0 + index) * 0.1
		_figure.rotation.y = sin(Waves.time * 1.7 + index) * 0.6
		_bubble.scale = Vector3.ONE * (1.0 + sin(Waves.time * 4.0) * 0.03)
		_call -= delta
		if d < 18.0 and _call <= 0.0 and not saved:
			_call = 2.2
			Sfx.at("help", global_position, 1.0 + index * 0.06, -4.0) # leises Piepsen verrät das Versteck
		if d < 1.7 and not p.dead:
			_free(p)

	func _free(p: Player) -> void:
		_done = true
		_bubble.queue_free()
		_figure.transparency = 0.0
		p.visual.cheer(1.5)
		Kit.confetti(get_parent(), global_position + Vector3.UP * 0.7, 60)
		Sfx.play("rescue", 1.0, -4.0)
		Juice.rumble(0.4, 0.3, 0.25)
		rescued.emit(index)
		var t := create_tween()
		t.tween_property(_figure, "position:y", 1.9, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(_figure, "rotation:y", TAU * 2.0, 0.9)
		t.tween_property(_figure, "scale", Vector3.ZERO, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		t.tween_callback(queue_free)


## Tortenteil am Ende eines Levels.
class CakePart extends Node3D:
	signal taken

	var part := 0
	var _model: Node3D
	var _done := false

	func _init(which: int) -> void:
		part = which

	## Netze vorab berechnen, wenn das Ziel erst mitten im Spiel erscheint.
	static func warm(which: int) -> void:
		Kit.pillow(1.7, 0.5, 0.2)
		Kit.pillow(1.25, 0.35, 0.15)
		Cake.part_model(which).free()

	func _ready() -> void:
		add_to_group("goal")
		Kit.candy(self, Kit.pillow(1.7, 0.5, 0.2), Color(1, 0.96, 0.92), Vector3.ZERO, {"rough": 0.3})
		Kit.candy(self, Kit.pillow(1.25, 0.35, 0.15), Color(1, 0.75, 0.15), Vector3(0, 0.5, 0), {"rough": 0.2})
		_model = Cake.part_model(part)
		add_child(_model)
		_model.position.y = 1.7
		_model.scale = Vector3.ONE * 0.42
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/beam.gdshader")
		var beam := Kit.part(self, Kit.cyl(1.5, 1.1, 26.0), m, Vector3(0, 13.5, 0))
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func _physics_process(delta: float) -> void:
		_model.rotation.y += delta * 1.2
		_model.position.y = 1.7 + sin(Waves.time * 2.0) * 0.15
		var p := Player.current
		if not _done and p and not p.dead and p.global_position.distance_to(global_position + Vector3.UP) < 2.6:
			_done = true
			taken.emit()


## Bonbonglas: zerspringt durch Schneebesen, Stampfer oder Landung und verstreut Taler.
class Jar extends Walkable:
	signal broken(pos: Vector3, heart: bool)

	var heart := false
	var _on: JellyIsland
	var _rest_y := 0.0

	func _init(with_heart := false, island: JellyIsland = null) -> void:
		heart = with_heart
		_on = island

	func _ready() -> void:
		_rest_y = position.y
		add_to_group("hittable")
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/bubble.gdshader")
		m.set_shader_parameter("tone", Color(0.75, 0.95, 1.0))
		Kit.part(self, Kit.pillow(0.62, 1.05, 0.25), m)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(position)
		for i in 16:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * 0.4
			var c := WorldLook.STREUSEL[i % 5] if not heart else Color(1, 0.15, 0.35)
			Kit.candy(self, Kit.sphere(0.13), c, Vector3(cos(a) * r, 0.15 + i * 0.04, sin(a) * r))
		Kit.candy(self, Kit.pillow(0.66, 0.24, 0.1), Color(1, 0.3, 0.45) if heart else Color(0.1, 0.65, 0.75), Vector3(0, 1.0, 0))
		var shape := CylinderShape3D.new()
		shape.radius = 0.62
		shape.height = 1.4
		add_body(shape, Vector3(0, 0.35, 0), LAYER_SOLID)

	func _physics_process(_delta: float) -> void:
		if _on:
			position.y = _rest_y + _on.height(global_position) - _on.wave_base()

	func edge_distance(pos: Vector3) -> float:
		return 0.6 - flat_distance(pos)

	func height(_pos: Vector3) -> float:
		return global_position.y + 1.24

	func touched(_pos: Vector3, impact: float) -> void:
		if impact > 0.9:
			_smash()

	func whirled(_from: Vector3) -> void:
		_smash()

	func stomped_at(pos: Vector3) -> void:
		if pos.distance_to(global_position) < 2.2:
			_smash()

	func _smash() -> void:
		if is_queued_for_deletion():
			return
		Kit.burst(get_parent(), global_position + Vector3.UP * 0.6, Color(0.8, 0.95, 1.0), 18, 7.0, 0.1)
		Kit.confetti(get_parent(), global_position + Vector3.UP * 0.6, 24)
		Sfx.play("glass", 1.0, -8.0)
		Juice.freeze(0.03)
		broken.emit(global_position, heart)
		queue_free()


## Zuckerherz: füllt ein Herz auf.
class Heart extends Node3D:
	func _ready() -> void:
		var s := Kit.candy(self, Kit.sphere(0.24), Color(1, 0.1, 0.3), Vector3(-0.15, 0.12, 0), {"glow": 0.8})
		s = Kit.candy(self, Kit.sphere(0.24), Color(1, 0.1, 0.3), Vector3(0.15, 0.12, 0), {"glow": 0.8})
		s = Kit.candy(self, Kit.cyl(0.36, 0.02, 0.45), Color(1, 0.1, 0.3), Vector3(0, -0.17, 0), {"glow": 0.8})
		s.scale.z = 0.62

	func _physics_process(delta: float) -> void:
		rotation.y += delta * 2.5
		var p := Player.current
		if p == null or p.dead:
			return
		var goal := p.global_position + Vector3.UP * 0.8
		var d := global_position.distance_to(goal)
		if d < 4.0:
			global_position = global_position.move_toward(goal, 7.0 * delta)
		if d < 0.8:
			p.heal()
			Sfx.play("rescue", 1.3, -8.0)
			queue_free()


## Kurzer Hinweis mit Taste, solange Klecks in der Nähe ist. {jump} usw. werden ersetzt.
class Hint extends Node3D:
	var text := ""
	var radius := 7.0
	var _shown := 0.0

	func _init(message: String, r := 7.0) -> void:
		text = message
		radius = r

	func _physics_process(delta: float) -> void:
		var p := Player.current
		if p == null or Hud.current == null:
			return
		if _shown < 14.0 and p.global_position.distance_to(global_position) < radius:
			_shown += delta
			Hud.current.hint(text)
