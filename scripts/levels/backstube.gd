class_name Backstube
extends Level
## Oberwelt: Terrasse der Backstube. Vier Türen führen in die Level, in der Mitte wächst
## die Festtagstorte, und gerettete Mini-Konditoren laufen herum.

const NAMES := {"level1": "Wackelwiese", "level2": "Puddingbecken", "level3": "Sirupfälle", "boss": "Baronesse Baiser"}
const DOOR_TONES: Array[Color] = [Color(1, 0.22, 0.42), Color(0.2, 0.42, 1), Color(1, 0.55, 0.06), Color(0.72, 0.3, 0.95)]

var terrace: JellyIsland
var cake: Cake
var doors: Array[Door] = []
var chefs: Array[LittleChef] = []


class Door extends Node3D:
	var target := ""
	var open := false
	var _portal: MeshInstance3D
	var _tone := Color.WHITE
	var _used := false
	var _name := "" ## eigener Name statt eines Levels
	var patience := 0.0 ## so lange muss man im Tor stehen bleiben; 0 = gleich hindurch
	var _stood := 0.0

	func _init(id: String, tone: Color, caption := "") -> void:
		target = id
		_tone = tone
		_name = caption
		open = caption != "" or Game.is_open(id)

	func _ready() -> void:
		var tone := _tone if open else Color(0.45, 0.4, 0.45)
		var arch := PackedVector3Array([Vector3(-1.5, -1.0, 0), Vector3(-1.5, 0.6, 0)])
		for i in 17:
			var a := PI - PI * i / 16.0
			arch.append(Vector3(cos(a) * 1.5, 1.9 + sin(a) * 1.5, 0))
		arch.append(Vector3(1.5, 0.6, 0))
		arch.append(Vector3(1.5, -1.0, 0))
		Kit.candy(self, Kit.tube(arch, 0.34, 14, false, func(_u: float, v: float) -> Color:
			return tone if fmod(v * 11.0, 1.0) < 0.5 else Color(1, 0.96, 0.93)), Color.WHITE)
		for x: float in [-1.5, 1.5]:
			Kit.candy(self, Kit.swirl(0.6, 0.8), Color(1, 0.96, 0.92), Vector3(x, 0, 0.1), {"rough": 0.5})
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/portal.gdshader")
		m.set_shader_parameter("tone", tone)
		m.set_shader_parameter("open", 1.0 if open else 0.0)
		var quad := QuadMesh.new()
		quad.size = Vector2(3.0, 3.4)
		_portal = Kit.part(self, quad, m, Vector3(0, 1.7, 0))
		_portal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sign_text := Label3D.new()
		sign_text.text = _name if _name else NAMES[target]
		var extra := ""
		if not open:
			extra = "noch verschlossen"
		elif not _name and target != "boss" and Game.is_done(target):
			var d: Dictionary = Game.level_data(target)
			extra = "Taler %d/%d  ·  Konditoren %d/5" % [d.coins, d.total, (d.konditoren as Array).size()]
		_write(sign_text, 92, 4.85, Color.WHITE if open else Color(1, 1, 1, 0.6))
		if extra:
			var small := Label3D.new()
			small.text = extra
			_write(small, 66, 4.05, Color.WHITE)

	func _write(l: Label3D, size: int, y: float, color: Color) -> void:
		l.font = Ui.font()
		l.font_size = size
		l.outline_size = int(size / 7.0)
		l.outline_modulate = Color(Ui.DARK, 0.55)
		l.modulate = color
		l.pixel_size = 0.0075
		l.position = Vector3(0, y, 0)
		l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS # sonst verwischt die Tiefenschärfe die Schrift
		add_child(l)

	func _physics_process(delta: float) -> void:
		var p := Player.current
		if p == null or p.dead or p.frozen or _used:
			return
		var at := global_transform.affine_inverse() * p.global_position
		if open and absf(at.x) < 1.2 and absf(at.z) < 0.55 and at.y > -0.8 and at.y < 3.0:
			_stood += delta
			if _stood < patience:
				return
			_used = true
			p.frozen = true
			Sfx.play("rescue", 0.7, -6.0)
			Game.goto(target)
		else:
			_stood = 0.0


func _init() -> void:
	look_name = "backstube"
	song = "hub"
	spawn = Vector3(0, 0.6, 11)


func build() -> void:
	look.add_backdrop(Vector3.ZERO, 60, 110, 26, 21)
	terrace = island(Vector3.ZERO, 19.0, {"tone": 0, "bumps": 0.03, "clear": 13.5})
	cake = Cake.new()
	cake.position = Vector3(0, 0, -4)
	add_child(cake)
	var shape := CylinderShape3D.new()
	shape.radius = 3.5
	shape.height = 8.0
	var wall := StaticBody3D.new()
	wall.collision_layer = Walkable.LAYER_SOLID
	wall.collision_mask = 0
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 3.0
	wall.add_child(col)
	wall.position = cake.position
	add_child(wall)
	var parts := Game.parts()
	cake.show_parts(parts)
	for i in 4:
		var a: float = -PI / 2 + [-1.12, -0.6, 0.6, 1.12][i]
		var d := Door.new(Game.LEVELS[i], DOOR_TONES[i])
		d.position = Vector3(cos(a) * 14.5, 0, sin(a) * 14.5)
		d.rotation.y = -a - PI / 2 + PI
		add_child(d)
		doors.append(d)
	_bakery()
	for x: float in [-1.0, 1.0]:
		prop("cupcake", terrace, Vector3(x * 13, 0, 5), Color(0.15, 0.65, 0.85) if x > 0 else Color(1, 0.4, 0.6), 1.2)
		prop("lolly", terrace, Vector3(x * 15.5, 0, 1), Color(1, 0.55, 0.1), 1.2)
		prop("strawberry", terrace, Vector3(x * 9, 0, 14), Color.WHITE, 1.1)
		prop("cane", terrace, Vector3(x * 5.5, 0, 16.6), Color(1, 0.2, 0.4), 1.1)
	pudding(terrace, Vector3(-10.5, 0, 8.5), 15.0)
	for id_now in Game.LEVELS:
		if id_now == "boss":
			continue
		for index: int in Game.konditoren(id_now):
			var chef := LittleChef.new(terrace, Pickups.Konditor.TONES[index % 5], hash(id_now) + index)
			var a := chefs.size() * 1.3 + 0.4
			chef.position = Vector3(cos(a) * 8.5, 0, sin(a) * 8.5)
			add_child(chef)
			chefs.append(chef)


## Die Backstube selbst: Ofenhaus mit Sahnedach hinter den Türen.
func _bakery() -> void:
	var at := Vector3(0, -6.0, -29)
	var wall := Kit.candy(self, Kit.pillow(10.0, 15.0, 1.2), Color(1.0, 0.8, 0.62), at, {"rough": 0.7, "coat": 0.1, "sugar_amount": 0.4})
	wall.scale.z = 0.55
	var roof := Kit.candy(self, Kit.swirl(11.5, 9.0), Color(1, 0.5, 0.62), at + Vector3.UP * 14.6, {"rough": 0.35})
	roof.scale.z = 0.62
	Kit.candy(self, Kit.sphere(1.6), Color(0.9, 0.05, 0.15), at + Vector3.UP * 24.0)
	for x: float in [-5.0, 5.0]:
		var pane := Kit.candy(self, Kit.sphere(1.5), Color(1, 0.8, 0.35), at + Vector3(x, 10.5, 4.6), {"glow": 2.0})
		pane.scale.z = 0.3
	Kit.candy(self, Kit.cyl(0.9, 1.0, 7.0), Color(0.8, 0.35, 0.25), at + Vector3(7.5, 19.0, -1.0), {"rough": 0.7})
	var smoke := Kit.particles(Color(1, 0.97, 0.95), 14, 2.2, 0.8)
	smoke.gravity = Vector3(0.4, 0.8, 0)
	smoke.spread = 12.0
	smoke.lifetime = 5.0
	smoke.position = at + Vector3(7.5, 23.0, -1.0)
	add_child(smoke)


func started() -> void:
	for i in 4:
		if Game.LEVELS[i] == Game.last_level:
			var out := doors[i].position.normalized()
			player.place(doors[i].position - out * 2.6 + Vector3.UP * 0.6)
			player.checkpoint = player.global_position
			camera.yaw = atan2(out.x, out.z) + PI
			camera.snap()
	if Game.fresh_part >= 0:
		_ceremony()
	elif Game.parts() == 0:
		hud.show_title("Backstube", "Durch das erdbeerrote Tor geht es los")
		hint(spawn, "{move} Laufen     {look} Umsehen     {pause} Pause", 6.0)
	else:
		hud.show_title("Backstube", "%d von 4 Tortenteilen" % Game.parts())


## Das neue Tortenteil schwebt auf die Torte.
func _ceremony() -> void:
	var i := Game.fresh_part
	Game.fresh_part = -1
	player.frozen = true
	var node := cake.part_node(i)
	var rest := node.position
	node.position = rest + Vector3.UP * 7.0
	camera.set_process(false)
	camera.global_position = cake.position + Vector3(3.0, 6.5, 14.0)
	camera.look_at(cake.position + Vector3.UP * 3.6)
	camera.fov = 58.0
	await get_tree().create_timer(0.9).timeout
	var t := create_tween()
	t.tween_property(node, "position", rest, 1.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(node, "rotation:y", TAU * 2.0, 1.5)
	await t.finished
	Kit.confetti(self, node.global_position + Vector3.UP * 1.0, 140)
	Waves.add(cake.position, 0.8, true)
	Sfx.play("stomp", 1.3, -6.0)
	Sfx.play("super", 1.0, -5.0)
	for c in chefs:
		c.dancing = true
	player.visual.dance(2.5)
	hud.announce("%s sitzt!" % Cake.NAMES[i], 2.2)
	await get_tree().create_timer(2.6).timeout
	if i == 3:
		Game.data.ending = true
		Game.save()
		Game.goto("credits")
		return
	for c in chefs:
		c.dancing = false
	camera.snap()
	camera.set_process(true)
	player.frozen = false
	hud.say("Das Tor zu „%s“ ist offen!" % NAMES[Game.LEVELS[i + 1]], 3.0)
