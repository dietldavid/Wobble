class_name PlayThings
## Bausteine für Spielplatz und Arenen: Schilder, Knöpfe, Backtisch, rissige Zuckerwand.


static func sign_at(parent: Node3D, text: String, pos: Vector3, size := 80, color := Color.WHITE) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Ui.font()
	l.font_size = size
	l.outline_size = int(size / 7.0)
	l.outline_modulate = Color(Ui.DARK, 0.55)
	l.modulate = color
	l.pixel_size = 0.0075
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	parent.add_child(l)
	return l


## Großer Knopf zum Daraufspringen.
class Knopf extends Marshmallow:
	signal pressed
	var text := ""
	var label: Label3D
	var _wait := 0.0

	func _init(caption: String, tone: Color, r := 1.3) -> void:
		super(r, 0.55, tone)
		text = caption

	func _ready() -> void:
		super()
		label = PlayThings.sign_at(self, text, Vector3(0, 2.6, 0), 64, Color.WHITE)

	func _physics_process(delta: float) -> void:
		super(delta)
		_wait -= delta

	func touched(pos: Vector3, impact: float) -> void:
		super(pos, impact)
		if _wait > 0.0:
			return
		_wait = 0.6
		Sfx.play("ok", 1.0, -6.0)
		Kit.ring(get_parent(), global_position + Vector3.UP * 0.6, color.lightened(0.4), 2.0, 0.3)
		pressed.emit()

	func mark(on: bool) -> void:
		label.modulate = Ui.GOLD if on else Color.WHITE
		_mesh.set_instance_shader_parameter("glow", 1.6 if on else 0.25)


## Rissige Zuckerwand: gibt nur dem Zuckerrausch nach. Ursprung unten Mitte.
class SugarWall extends Node3D:
	signal broken
	var size := Vector3(6, 5, 1.2)

	func _init(area: Vector3) -> void:
		size = area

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
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var cols := int(size.x / 1.0)
		var rows := int(size.y / 1.0)
		for r in rows:
			for c in cols:
				var m := BoxMesh.new()
				m.size = Vector3(size.x / cols * 0.97, size.y / rows * 0.97, size.z * rng.randf_range(0.8, 1.1))
				var part := Kit.candy(self, Kit.uncolored(m), Color(1.0, 0.88, 0.6).lerp(Color(1, 0.75, 0.35), rng.randf()), Vector3((c + 0.5) * size.x / cols - size.x / 2, (r + 0.5) * size.y / rows, 0), {"rough": 0.1, "glow": 0.5, "sugar_amount": 0.8})
				part.rotation = Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.08, 0.08), rng.randf_range(-0.05, 0.05))

	func _physics_process(_delta: float) -> void:
		var p := Player.current
		if p == null or not p.rush.active():
			return
		var at := global_transform.affine_inverse() * p.global_position
		if absf(at.x) < size.x / 2 + 0.6 and absf(at.z) < size.z / 2 + 1.0 and at.y < size.y:
			for i in 4:
				Kit.burst(get_parent(), global_position + Vector3((i - 1.5) * size.x * 0.25, size.y * 0.5, 0), Color(1, 0.85, 0.5), 30, 11.0, 0.22)
			Sfx.play("glass", 0.6, 0.0)
			Sfx.play("boom", 1.1, -5.0)
			Juice.freeze(0.08)
			Juice.add_shake(0.5)
			broken.emit()
			queue_free()


## Backtisch: für jedes Rezept ein Knopf. Zeigt, was es kostet und was noch fehlt.
class Table extends Node3D:
	var _knobs := {}
	var _plate := {}
	var ground: Walkable

	func _init(on: Walkable) -> void:
		ground = on

	func _ready() -> void:
		Kit.candy(self, Kit.pillow(2.2, 1.0, 0.3), Color(0.8, 0.45, 0.2), Vector3(0, 0, -3.2), {"rough": 0.7, "sugar_amount": 0.4}).scale = Vector3(1.9, 1, 0.6)
		PlayThings.sign_at(self, "Backtisch", Vector3(0, 4.9, -3.2))
		var i := 0
		for id: String in Balance.REZEPTE:
			var r: Dictionary = Balance.REZEPTE[id]
			var x := (i - 1) * 3.6
			var k := Knopf.new(r.name, r.color, 1.2)
			k.position = Vector3(x, 0, 0)
			add_child(k)
			k.label.position.y = 3.0
			_plate[id] = PlayThings.sign_at(k, "", Vector3(0, 2.3, 0), 44, Color.WHITE)
			_knobs[id] = k
			var treat := Kit.candy(self, Kit.swirl(0.42, 0.6), r.color, Vector3(x * 0.75, 1.0, -3.2), {"rough": 0.3, "glow": 0.3})
			treat.rotation.y = i
			k.pressed.connect(_choose.bind(id))
			i += 1
		_show()

	func _choose(id: String) -> void:
		var p := Player.current
		var r: Dictionary = Balance.REZEPTE[id]
		if p.snack.id == id:
			Hud.current.say("%s: %s" % [r.name, r.text], 2.5)
			return
		if not Game.can_bake(id):
			Sfx.play("clang", 0.7, -8.0)
			Hud.current.say("Dafür fehlen noch Zutaten", 2.0)
			return
		Game.bake(id)
		p.snack.take(id)
		Sfx.play("oven", 1.4, -6.0)
		Kit.confetti(self, global_position + Vector3.UP * 1.5, 50)
		p.visual.cheer(1.0)
		Hud.current.say("%s: %s" % [r.name, r.text], 3.5)
		_show()

	func _process(_delta: float) -> void:
		if Engine.get_process_frames() % 30 == 0:
			_show()
		# Zutatenliste nur am nächsten Knopf, sonst liegen die Schilder übereinander
		var p := Player.current
		if p == null:
			return
		var best := ""
		var near := 6.0
		for id: String in _knobs:
			var d := (_knobs[id] as Node3D).global_position.distance_to(p.global_position)
			if d < near:
				near = d
				best = id
		for id: String in _knobs:
			(_plate[id] as Label3D).visible = id == best

	func _show() -> void:
		var p := Player.current
		for id: String in _knobs:
			var parts: Array[String] = []
			var cost: Dictionary = Balance.REZEPTE[id].cost
			for z: String in cost:
				parts.append("%s %d/%d" % [Balance.ZUTATEN[z].name, int(Game.data.pantry.get(z, 0)), int(cost[z])])
			(_plate[id] as Label3D).text = "\n".join(parts)
			(_plate[id] as Label3D).modulate = Color(0.75, 1, 0.7) if Game.can_bake(id) else Color(1, 0.75, 0.75)
			(_knobs[id] as Knopf).mark(p != null and p.snack.id == id)
