extends Node3D
## Baut das Prototyp-Level komplett im Code auf.

var player: Player
var camera: FollowCamera
var total := 0
var _coin_label: Label
var _heart_label: Label
var _message: Label


func _ready() -> void:
	_setup_input()
	_setup_world()
	_setup_level()
	_setup_hud()
	if "--autotest" in OS.get_cmdline_user_args():
		add_child((load("res://tests/autotest.gd") as GDScript).new())
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _setup_input() -> void:
	var keys := {
		"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN],
		"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE], "stomp": [KEY_SHIFT, KEY_E], "restart": [KEY_R],
		"look_left": [], "look_right": [], "look_up": [], "look_down": [],
	}
	var axes := {
		"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
		"forward": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0],
		"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
		"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
	}
	var buttons := {"jump": JOY_BUTTON_A, "stomp": JOY_BUTTON_X, "restart": JOY_BUTTON_BACK}
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for key: Key in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(action, e)
		if axes.has(action):
			var m := InputEventJoypadMotion.new()
			m.axis = axes[action][0]
			m.axis_value = axes[action][1]
			InputMap.action_add_event(action, m)
		if buttons.has(action):
			var b := InputEventJoypadButton.new()
			b.button_index = buttons[action]
			InputMap.action_add_event(action, b)


func _setup_world() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.55, 0.95)
	sky_mat.sky_horizon_color = Color(1.0, 0.82, 0.8)
	sky_mat.ground_horizon_color = Color(1.0, 0.82, 0.8)
	sky_mat.ground_bottom_color = Color(0.5, 0.3, 0.3)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.1
	env.ssao_enabled = true
	env.ssao_intensity = 1.5
	env.ssr_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.03
	env.fog_enabled = true
	env.fog_light_color = Color(1.0, 0.82, 0.8)
	env.fog_density = 0.004
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.25
	env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.5
	sun.light_angular_distance = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)

	var sea := PlaneMesh.new()
	sea.size = Vector2(600, 600)
	var choco := ShaderMaterial.new()
	choco.shader = preload("res://shaders/chocolate.gdshader")
	Kit.part(self, sea, choco, Vector3(0, -5, 0))


func _setup_level() -> void:
	var a := _island(Vector3.ZERO, 20.0, Color(1.0, 0.25, 0.45), Color(0.6, 0.02, 0.2))
	var b := _island(Vector3(0, 3, -43), 12.0, Color(0.25, 0.85, 0.5), Color(0.02, 0.4, 0.25))

	# Kekse: nur mit einem Wellensprung erreichbar
	_cookie(Vector3(0, 4.4, -13), 2.6)
	_cookie(Vector3(13, 4.6, 4), 2.4)
	_cookie(Vector3(-13, 4.8, 3), 2.4)
	# Weg zur Minzinsel
	_cookie(Vector3(0, 4.4, -21), 2.0)
	_cookie(Vector3(2, 4.0, -27), 1.8)

	for i in 12:
		var ang := TAU * i / 12.0
		_coin(Vector3(cos(ang) * 9, 0, sin(ang) * 9), a)
	for c: Vector3 in [Vector3(0, 5.5, -13), Vector3(13, 5.7, 4), Vector3(-13, 5.9, 3), Vector3(0, 5.5, -21), Vector3(2, 5.1, -27)]:
		for k: float in [-0.9, 0.0, 0.9]:
			_coin(c + Vector3(k, 0, 0))
	for i in 8:
		var ang := TAU * i / 8.0
		_coin(b.position + Vector3(cos(ang) * 6, 0, sin(ang) * 6), b)

	for p: Vector3 in [Vector3(-9, 0, -6), Vector3(9, 0, -7), Vector3(0, 0, 14)]:
		_enemy(p, a)
	_enemy(b.position + Vector3(0, 0, -5), b)

	_decorate()
	player = Player.new()
	player.position = Vector3(0, 2, 6)
	add_child(player)
	camera = FollowCamera.new()
	camera.target = player
	add_child(camera)
	camera.make_current()


func _island(pos: Vector3, r: float, top: Color, deep: Color) -> JellyIsland:
	var j := JellyIsland.new(r, top, deep)
	j.position = pos
	add_child(j)
	return j


func _cookie(pos: Vector3, r: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = 0.7
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)
	var dough := Kit.mat(Color(0.86, 0.56, 0.27), 0.75, 0.0)
	var chip := Kit.mat(Color(0.2, 0.08, 0.04), 0.25)
	Kit.part(body, Kit.cyl(r - 0.12, r, 0.7), dough)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(pos)
	for i in int(r * 7):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * (r - 0.35)
		Kit.part(body, Kit.sphere(rng.randf_range(0.12, 0.22)), chip, Vector3(cos(a) * d, 0.33, sin(a) * d), Vector3(1, 0.5, 1))


func _coin(pos: Vector3, on: JellyIsland = null) -> void:
	total += 1
	var c := Coin.new(on)
	c.position = pos
	add_child(c)


func _enemy(pos: Vector3, on: JellyIsland) -> void:
	var e := Enemy.new(on)
	e.position = pos
	total += 3
	e.popped.connect(func(at: Vector3) -> void:
		total -= 3
		for i in 3:
			var a := TAU * i / 3.0
			_coin(at + Vector3(cos(a), 0, sin(a)) * 1.2, on)
		_update_hud())
	add_child(e)


## Riesige Lollis und Sahnetupfen im Hintergrund
func _decorate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var stick := Kit.mat(Color(0.98, 0.95, 0.9), 0.4)
	var colors: Array[Color] = [Color(1, 0.35, 0.5), Color(0.3, 0.75, 1), Color(1, 0.75, 0.25), Color(0.6, 0.4, 1)]
	for i in 26:
		var a := TAU * i / 26.0
		var d := rng.randf_range(55, 110)
		var pos := Vector3(cos(a) * d, -5, sin(a) * d - 20)
		if i % 2 == 0:
			var h := rng.randf_range(12, 26)
			var r := rng.randf_range(3.5, 6.5)
			Kit.part(self, Kit.cyl(0.4, 0.4, h), stick, pos + Vector3.UP * h / 2)
			var candy := Kit.part(self, Kit.sphere(r), Kit.mat(colors[i / 2 % 4], 0.12, 1.0), pos + Vector3.UP * h, Vector3(1, 1, 0.5))
			candy.rotation.y = -a + PI / 2
			var ring := TorusMesh.new()
			ring.inner_radius = r * 0.5
			ring.outer_radius = r * 0.66
			ring.material = stick
			var swirl := MeshInstance3D.new()
			swirl.mesh = ring
			swirl.rotation.x = PI / 2
			swirl.scale = Vector3(1, 7.5, 1)
			candy.add_child(swirl)
		else:
			for k in 4:
				var s := 7.0 - k * 1.7
				Kit.part(self, Kit.sphere(s), stick, pos + Vector3.UP * k * 3.4, Vector3(1, 0.55, 1))


func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_coin_label = _label(layer, 40, Vector2(36, 24), Color(1, 0.85, 0.3))
	_heart_label = _label(layer, 40, Vector2(36, 78), Color(1, 0.35, 0.5))
	var help := _label(layer, 20, Vector2(36, 0), Color.WHITE)
	help.text = "Laufen: WASD / Stick   Springen + Schweben: Leertaste / A   Stampfen: Shift / X   Neustart: R\nStampfe, lauf mit deiner Welle mit und spring auf ihrem Kamm ab!"
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 30)
	_message = _label(layer, 64, Vector2.ZERO, Color(1, 0.9, 0.4))
	_message.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_message.offset_top = 130
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.modulate.a = 0.0
	player.coins_changed.connect(func(_v: int) -> void: _update_hud())
	player.hearts_changed.connect(func(_v: int) -> void: _update_hud())
	player.wave_jumped.connect(func() -> void: _announce("WELLENSPRUNG!", 0.7))
	_update_hud()


func _label(parent: Node, size: int, pos: Vector2, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.25, 0.05, 0.15))
	l.add_theme_constant_override("outline_size", maxi(size / 4, 6))
	parent.add_child(l)
	return l


func _update_hud() -> void:
	_coin_label.text = "Taler  %d / %d" % [player.coins, total]
	_heart_label.text = "Leben  %d" % player.hearts
	if player.coins >= total:
		_announce("ALLE TALER! LECKER!", 5.0)
		for i in 6:
			Kit.burst(self, player.global_position + Vector3(randf_range(-3, 3), 3, randf_range(-3, 3)), Color.from_hsv(randf(), 0.7, 1), 40, 12.0)


func _announce(text: String, seconds: float) -> void:
	_message.text = text
	_message.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(seconds)
	t.tween_property(_message, "modulate:a", 0.0, 0.4)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		get_tree().reload_current_scene()
