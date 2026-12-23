extends Node3D
## Testinsel: hier wird das Spielgefühl eingestellt. Reihenfolge beim Spielen:
## Hauptinsel (Stampfen, Wellensprung auf die Kekse), hoher Keks (nur mit starker Welle),
## Minzinsel mit Gummidrops (Gegnerwellen, Schneebesen).

var player: Player
var camera: FollowCamera
var hud: Hud
var main_island: JellyIsland
var mint_island: JellyIsland


func _ready() -> void:
	Waves.clear()
	_setup_world()
	_setup_level()
	hud = Hud.new(player)
	hud.total = _coins
	add_child(hud)
	add_child(PauseMenu.new(player))
	player.wave_jumped.connect(func(h: float) -> void:
		hud.announce(("WELLENSPRUNG!  %.1f m" % h).replace(".", ",") if h > 4.0 else "Wellenhüpfer", 0.8))
	player.coins_changed.connect(func(v: int) -> void:
		if v >= hud.total:
			hud.announce("ALLE TALER! LECKER!", 4.0))
	if "--test" in OS.get_cmdline_user_args():
		Controls.allow_capture = false
		add_child((load("res://tests/autotest.gd") as GDScript).new())
	Controls.capture_mouse(true)


var _coins := 0


func _setup_level() -> void:
	main_island = _island(Vector3.ZERO, 24.0, Color(1.0, 0.13, 0.36), Color(0.5, 0.0, 0.16))
	mint_island = _island(Vector3(0, 2, -56), 14.0, Color(0.1, 0.8, 0.45), Color(0.0, 0.3, 0.2))

	# Kekse in 3,8 m Höhe: ein normaler Sprung reicht nicht, jeder Wellensprung schon.
	for pos: Vector3 in [Vector3(0, 3.8, -13), Vector3(14, 3.8, 3), Vector3(-14, 3.8, 3)]:
		_cookie(pos, 2.6)
		for k in 3:
			_coin(pos + Vector3((k - 1) * 1.0, 1.0, 0))
	# Hoher Keks: vom unteren Keks abspringen, stampfen und die stärkere Welle nehmen.
	_cookie(Vector3(8, 8.2, -14), 2.4)
	for k in 5:
		_coin(Vector3(8 + cos(TAU * k / 5.0), 9.2, -14 + sin(TAU * k / 5.0)))
	# Weg zur Minzinsel
	_cookie(Vector3(0, 4.0, -24), 2.0)
	_cookie(Vector3(1.5, 4.0, -33), 2.0)
	for z: float in [-17.0, -19.0, -21.0, -27.0, -29.0, -38.0, -40.0]:
		_coin(Vector3(0.5, 5.4, z))

	# Weiche Blöcke: Springen, Kante, Kameratest
	_marshmallow(Vector3(-8, 0, 13), 1.5, 1.3, Color(1, 0.93, 0.95))
	_marshmallow(Vector3(-11.5, 0, 12), 1.5, 2.6, Color(1, 0.85, 0.55))
	_marshmallow(Vector3(-14.5, 0, 9.5), 1.5, 3.9, Color(0.75, 0.9, 1))
	_coin(Vector3(-8, 2.2, 13))
	_coin(Vector3(-11.5, 3.5, 12))
	_coin(Vector3(-14.5, 4.8, 9.5))

	for i in 16:
		var ang := TAU * i / 16.0
		_coin(Vector3(cos(ang) * 9, 0, sin(ang) * 9), main_island)
	for i in 8:
		var ang := TAU * i / 8.0
		_coin(mint_island.position + Vector3(cos(ang) * 7, 0, sin(ang) * 7), mint_island)
	_enemy(mint_island.position + Vector3(-4, 0, -4), mint_island, 1.2)
	_enemy(mint_island.position + Vector3(5, 0, -3), mint_island, 2.4)

	_decorate()
	player = Player.new()
	player.position = Vector3(0, 1.5, 6)
	add_child(player)
	camera = FollowCamera.new()
	camera.target = player
	add_child(camera)
	camera.make_current()


# --- Bausteine ---

func _island(pos: Vector3, r: float, top: Color, deep: Color) -> JellyIsland:
	var j := JellyIsland.new(r, top, deep)
	j.position = pos
	add_child(j)
	return j


func _cookie(pos: Vector3, r: float) -> void:
	var c := Cookie.new(r)
	c.position = pos
	add_child(c)


func _marshmallow(pos: Vector3, r: float, h: float, color: Color) -> void:
	var m := Marshmallow.new(r, h, color, main_island)
	m.position = pos
	add_child(m)


func _coin(pos: Vector3, on: Walkable = null) -> void:
	_coins += 1
	var c := Coin.new(on)
	c.position = pos
	add_child(c)


func _enemy(pos: Vector3, on: JellyIsland, wait: float) -> void:
	var e := Gummidrop.new(on, wait)
	e.position = pos
	_coins += 3
	e.popped.connect(func(at: Vector3) -> void:
		_coins -= 3
		for i in 3:
			var a := TAU * i / 3.0
			_coin(at + Vector3(cos(a), 0.4, sin(a)) * 1.2, on))
	add_child(e)


func _setup_world() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.45, 0.95)
	sky_mat.sky_horizon_color = Color(0.75, 0.9, 1.0)
	sky_mat.ground_horizon_color = Color(0.75, 0.9, 1.0)
	sky_mat.ground_bottom_color = Color(0.45, 0.3, 0.3)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 3.0
	env.ssao_enabled = true
	env.ssao_intensity = 1.5
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.9, 1.0)
	env.fog_density = 0.0015
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.25
	sun.light_angular_distance = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)

	var sea := PlaneMesh.new()
	sea.size = Vector2(600, 600)
	var choco := ShaderMaterial.new()
	choco.shader = preload("res://shaders/chocolate.gdshader")
	Kit.part(self, sea, choco, Vector3(0, Tuning.SEA_Y, 0))


## Riesige Lollis und Sahnetupfen im Hintergrund
func _decorate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var cream := Kit.mat(Color(0.98, 0.95, 0.9), 0.4)
	var colors: Array[Color] = [Color(1, 0.25, 0.4), Color(0.15, 0.6, 1), Color(1, 0.65, 0.1), Color(0.5, 0.25, 1)]
	for i in 26:
		var a := TAU * i / 26.0
		var d := rng.randf_range(75, 130)
		var pos := Vector3(cos(a) * d, Tuning.SEA_Y, sin(a) * d - 25)
		if i % 2 == 0:
			var h := rng.randf_range(12, 26)
			var r := rng.randf_range(3.5, 6.5)
			Kit.part(self, Kit.cyl(0.4, 0.4, h), cream, pos + Vector3.UP * h / 2)
			var candy := Kit.part(self, Kit.sphere(r), Kit.mat(colors[int(i / 2.0) % 4], 0.12, 1.0), pos + Vector3.UP * h, Vector3(1, 1, 0.5))
			candy.rotation.y = -a + PI / 2
		else:
			for k in 4:
				Kit.part(self, Kit.sphere(7.0 - k * 1.7), cream, pos + Vector3.UP * k * 3.4, Vector3(1, 0.55, 1))
