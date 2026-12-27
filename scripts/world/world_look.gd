class_name WorldLook
extends Node3D
## Himmel, Licht, Nebel und Meer eines Levels. Die Farben stehen als Palette in PALETTES.

## Tageslicht wie im Puddingbecken: gemalter Himmel, tiefe Seitensonne, kühler Schatten. Gilt für die Paletten, die hier stehen.
## top, mid, low = Himmel von oben zum Dunst · shade = Wolkenschatten · evening = Wolken im Abendlicht · fill, ambient = Schattenlicht
const REGIE := {
	"wiese": {"top": Color(0.03, 0.3, 0.88), "mid": Color(0.26, 0.62, 0.99), "low": Color(0.86, 0.93, 1.0), "shade": Color(0.7, 0.7, 0.96), "evening": 0.0,
		"sun": Color(1.0, 0.91, 0.74), "sun_angle": Vector3(-34, -62, 0), "energy": 1.9, "fill": Color(0.8, 0.76, 1.0), "ambient": 0.46},
	"pudding": {"top": Color(0.05, 0.24, 0.8), "mid": Color(0.34, 0.56, 0.95), "low": Color(0.98, 0.88, 0.8), "shade": Color(0.7, 0.62, 0.9), "evening": 0.15,
		"sun": Color(1.0, 0.86, 0.64), "sun_angle": Vector3(-32, 58, 0), "energy": 1.9, "fill": Color(0.78, 0.76, 1.0), "ambient": 0.46},
	"sirup": {"top": Color(0.1, 0.12, 0.5), "mid": Color(0.56, 0.36, 0.7), "low": Color(1.0, 0.7, 0.54), "shade": Color(0.6, 0.38, 0.68), "evening": 0.55,
		"sun": Color(1.0, 0.76, 0.5), "sun_angle": Vector3(-27, -58, 0), "energy": 1.95, "fill": Color(0.74, 0.72, 1.0), "ambient": 0.46},
	"backstube": {"top": Color(0.04, 0.3, 0.86), "mid": Color(0.3, 0.62, 0.97), "low": Color(0.95, 0.92, 0.92), "shade": Color(0.72, 0.68, 0.94), "evening": 0.05,
		"sun": Color(1.0, 0.89, 0.7), "sun_angle": Vector3(-34, 52, 0), "energy": 1.9, "fill": Color(0.82, 0.76, 1.0), "ambient": 0.46},
	"boss": {"top": Color(0.05, 0.06, 0.36), "mid": Color(0.36, 0.24, 0.66), "low": Color(0.95, 0.58, 0.62), "shade": Color(0.46, 0.3, 0.66), "evening": 0.75,
		"sun": Color(1.0, 0.76, 0.58), "sun_angle": Vector3(-28, 52, 0), "energy": 1.85, "fill": Color(0.72, 0.72, 1.0), "ambient": 0.48},
	"himmel": {"top": Color(0.03, 0.26, 0.84), "mid": Color(0.24, 0.58, 0.98), "low": Color(0.84, 0.93, 1.0), "shade": Color(0.7, 0.72, 0.97), "evening": 0.0,
		"sun": Color(1.0, 0.93, 0.8), "sun_angle": Vector3(-36, -55, 0), "energy": 1.8, "fill": Color(0.78, 0.78, 1.0), "ambient": 0.48},
}

const PALETTES := {
	"wiese": {
		"top": Color(0.12, 0.45, 0.98), "horizon": Color(1.0, 0.83, 0.8), "cloud": Color(1, 0.96, 0.97), "shade": Color(1.0, 0.68, 0.8),
		"sun": Color(1.0, 0.93, 0.8), "sun_angle": Vector3(-50, -35, 0), "energy": 1.35, "ambient": 0.75,
		"sea": [Color(0.16, 0.05, 0.02), Color(0.42, 0.18, 0.08), Color(0.95, 0.75, 0.52)],
		"jelly": [[Color(1.0, 0.16, 0.36), Color(0.48, 0.0, 0.14)], [Color(0.35, 0.85, 0.12), Color(0.03, 0.34, 0.06)], [Color(1.0, 0.52, 0.05), Color(0.6, 0.12, 0.0)]],
		"grass": [Color(0.45, 0.9, 0.25), Color(0.75, 0.95, 0.3), Color(0.2, 0.75, 0.35)],
	},
	"pudding": {
		"top": Color(0.3, 0.28, 0.9), "horizon": Color(1.0, 0.8, 0.62), "cloud": Color(1, 0.95, 0.88), "shade": Color(0.95, 0.6, 0.72),
		"sun": Color(1.0, 0.88, 0.7), "sun_angle": Vector3(-42, 40, 0), "energy": 1.35, "ambient": 0.8,
		"sea": [Color(0.86, 0.58, 0.16), Color(0.98, 0.8, 0.36), Color(1.0, 0.95, 0.78)],
		"jelly": [[Color(0.2, 0.42, 1.0), Color(0.04, 0.05, 0.48)], [Color(0.86, 0.15, 0.62), Color(0.35, 0.0, 0.3)], [Color(0.1, 0.8, 0.72), Color(0.0, 0.28, 0.34)]],
		"grass": [Color(1.0, 0.55, 0.75), Color(1.0, 0.8, 0.45), Color(0.6, 0.9, 0.95)],
	},
	"sirup": {
		"top": Color(0.2, 0.16, 0.62), "horizon": Color(1.0, 0.62, 0.42), "cloud": Color(1.0, 0.86, 0.72), "shade": Color(0.86, 0.36, 0.55),
		"sun": Color(1.0, 0.78, 0.55), "sun_angle": Vector3(-34, -50, 0), "energy": 1.5, "ambient": 0.85,
		"sea": [Color(0.24, 0.02, 0.13), Color(0.42, 0.05, 0.17), Color(0.85, 0.36, 0.3)],
		"jelly": [[Color(1.0, 0.48, 0.03), Color(0.6, 0.1, 0.0)], [Color(0.55, 0.2, 0.98), Color(0.16, 0.0, 0.42)], [Color(0.98, 0.8, 0.08), Color(0.65, 0.28, 0.0)]],
		"grass": [Color(1.0, 0.82, 0.3), Color(1.0, 0.5, 0.35), Color(0.95, 0.95, 0.6)],
	},
	"hafen": { # goldener Nachmittag, wird mit dusk() zu "hafen_nacht"
		"top": Color(0.2, 0.46, 0.92), "horizon": Color(1.0, 0.66, 0.42), "cloud": Color(1, 0.93, 0.84), "shade": Color(1.0, 0.6, 0.58),
		"sun": Color(1.0, 0.76, 0.48), "sun_angle": Vector3(-30, -48, 0), "energy": 1.3, "ambient": 0.7,
		"sea": [Color(0.5, 0.2, 0.3), Color(0.8, 0.42, 0.45), Color(1.0, 0.85, 0.75)],
		"jelly": [[Color(1.0, 0.45, 0.6), Color(0.55, 0.05, 0.25)], [Color(0.3, 0.75, 0.95), Color(0.05, 0.2, 0.5)], [Color(1.0, 0.7, 0.25), Color(0.6, 0.25, 0.0)]],
		"grass": [Color(0.5, 0.85, 0.4), Color(0.8, 0.92, 0.4), Color(1.0, 0.7, 0.8)],
	},
	"hafen_nacht": {
		"top": Color(0.025, 0.03, 0.17), "horizon": Color(0.5, 0.22, 0.46), "cloud": Color(0.4, 0.25, 0.5), "shade": Color(0.14, 0.08, 0.3),
		"sun": Color(0.6, 0.66, 1.0), "sun_angle": Vector3(-42, -72, 0), "energy": 0.5, "ambient": 0.75,
	},
	"backstube": {
		"top": Color(0.2, 0.5, 0.95), "horizon": Color(1.0, 0.85, 0.72), "cloud": Color(1, 0.97, 0.94), "shade": Color(1.0, 0.75, 0.72),
		"sun": Color(1.0, 0.9, 0.74), "sun_angle": Vector3(-46, 30, 0), "energy": 1.35, "ambient": 0.8,
		"sea": [Color(0.75, 0.45, 0.4), Color(0.95, 0.7, 0.62), Color(1.0, 0.95, 0.9)],
		"jelly": [[Color(1.0, 0.62, 0.3), Color(0.62, 0.2, 0.05)]],
		"grass": [Color(0.55, 0.9, 0.4), Color(0.95, 0.95, 0.45), Color(1.0, 0.6, 0.75)],
	},
	"himmel": {
		"top": Color(0.12, 0.4, 0.95), "horizon": Color(0.62, 0.8, 1.0), "cloud": Color(1, 0.97, 1.0), "shade": Color(0.95, 0.72, 0.9),
		"sun": Color(1.0, 0.95, 0.88), "sun_angle": Vector3(-48, -25, 0), "energy": 1.1, "ambient": 0.6,
		"sea": [Color(0.4, 0.5, 0.9), Color(0.7, 0.75, 0.98), Color(1, 1, 1)],
		"jelly": [[Color(0.98, 0.55, 0.8), Color(0.5, 0.1, 0.4)]],
		"grass": [Color(1.0, 0.8, 0.9), Color(0.85, 0.85, 1.0), Color(1, 1, 1)],
	},
	"mine": {
		"top": Color(0.015, 0.01, 0.03), "horizon": Color(0.05, 0.03, 0.08), "cloud": Color(0.03, 0.02, 0.05), "shade": Color(0.02, 0.01, 0.03),
		"sun": Color(0.6, 0.6, 1.0), "sun_angle": Vector3(-60, 20, 0), "energy": 0.06, "ambient": 0.55, "fill": Color(0.62, 0.5, 0.95),
		"sea": [Color(0.02, 0.01, 0.03), Color(0.08, 0.03, 0.12), Color(0.25, 0.1, 0.35)],
		"jelly": [[Color(0.3, 0.12, 0.45), Color(0.06, 0.01, 0.12)]],
		"grass": [Color(0.4, 0.25, 0.6), Color(0.3, 0.2, 0.5), Color(0.5, 0.3, 0.7)],
	},
	"eis": {
		"top": Color(0.1, 0.4, 0.85), "horizon": Color(0.55, 0.78, 0.98), "cloud": Color(1, 1, 1), "shade": Color(0.7, 0.82, 0.98),
		"sun": Color(1.0, 0.95, 0.9), "sun_angle": Vector3(-38, -40, 0), "energy": 1.3, "ambient": 0.8,
		"sea": [Color(0.3, 0.6, 0.85), Color(0.55, 0.82, 0.96), Color(1, 1, 1)],
		"jelly": [[Color(0.45, 0.8, 0.98), Color(0.08, 0.3, 0.65)], [Color(0.95, 0.6, 0.78), Color(0.45, 0.08, 0.3)]],
		"grass": [Color(0.85, 0.95, 1.0), Color(0.7, 0.9, 1.0), Color(1, 1, 1)],
	},
	"boss": {
		"top": Color(0.1, 0.05, 0.36), "horizon": Color(0.52, 0.2, 0.6), "cloud": Color(0.95, 0.6, 0.85), "shade": Color(0.4, 0.15, 0.55),
		"sun": Color(1.0, 0.82, 0.85), "sun_angle": Vector3(-48, 25, 0), "energy": 1.35, "ambient": 0.9,
		"sea": [Color(0.16, 0.02, 0.18), Color(0.3, 0.06, 0.32), Color(0.8, 0.45, 0.75)],
		"jelly": [[Color(0.1, 0.72, 0.78), Color(0.0, 0.2, 0.36)]],
		"grass": [Color(1.0, 0.75, 0.88), Color(0.8, 0.6, 1.0)],
	},
}
const STREUSEL: Array[Color] = [Color(1, 0.25, 0.45), Color(1, 0.8, 0.15), Color(0.2, 0.75, 1), Color(1, 1, 1), Color(0.55, 0.9, 0.3)]

static var quality := 2 ## 0 niedrig, 1 mittel, 2 hoch

var palette: Dictionary
var env: Environment
var far_blur := true ## Unschärfe in der Ferne, wo es die Grafikstufe erlaubt
var sun: DirectionalLight3D
var _attributes := CameraAttributesPractical.new()
var _sky: ShaderMaterial
var _far: ShaderMaterial ## das Meer hinter allem


func _init(palette_name: String) -> void:
	palette = PALETTES[palette_name].duplicate()
	if REGIE.has(palette_name):
		palette.merge(REGIE[palette_name], true)
		palette.horizon = palette.low


func _ready() -> void:
	add_to_group("world_look")
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/sky.gdshader")
	_sky = sky_mat
	sky_mat.set_shader_parameter("top", palette.top)
	sky_mat.set_shader_parameter("horizon", palette.horizon)
	sky_mat.set_shader_parameter("cloud", palette.cloud)
	sky_mat.set_shader_parameter("cloud_shade", palette.shade)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = palette.ambient
	if palette.has("fill"): # unter Tage gibt der Himmel kein Licht
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = palette.fill
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.92
	env.tonemap_white = 5.0
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.0
	env.ssao_light_affect = 0.15
	env.glow_intensity = 0.5
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.15
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = palette.horizon
	env.fog_depth_begin = 45.0
	env.fog_depth_end = 330.0
	env.fog_depth_curve = 0.9
	env.fog_density = 0.85
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	we.camera_attributes = _attributes
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = palette.sun_angle
	sun.light_color = palette.sun
	sun.light_energy = palette.energy
	sun.light_angular_distance = 0.0 # sonst rastert Godot weiche Schatten mit großem Vorlauf zu einem Punktmuster
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_max_distance = 75.0
	sun.directional_shadow_split_1 = 0.12
	sun.directional_shadow_fade_start = 0.6
	# So weit vor jeder Stufe zählen Schattenwerfer noch richtig. Bei 0 schneidet Godot sie ab, und der Schatten hoher Wände
	# endet neun Meter vor der Kamera an einer geraden Kante; bei 20 (Vorgabe) verrutscht er bei großen Dreiecken.
	sun.directional_shadow_pancake_size = 60.0
	add_child(sun)
	if palette.has("mid"):
		_daylight()
	add_far_sea()
	apply_quality()
	add_child(preload("res://scripts/world/schaerfe.gd").new()) # Sicherheitsnetz für die Bildrate


## Himmel, Tonwerte und Dunst wie im Puddingbecken.
func _daylight() -> void:
	_sky.shader = preload("res://shaders/becken/himmel.gdshader")
	var values := {"h_clouds": preload("res://models/becken/welt_wolken.res"), "h_top": palette.top, "h_mid": palette.mid, "h_low": palette.low, "h_sun": palette.sun,
		"h_shade": palette.shade, "h_dir": sun.basis.z, "h_glow": 0.55, "h_evening": palette.evening}
	for key: String in values:
		_sky.set_shader_parameter(key, values[key])
	env.sky.process_mode = Sky.PROCESS_MODE_AUTOMATIC
	env.ambient_light_sky_contribution = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.03
	env.glow_intensity = 0.42
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	env.ssao_radius = 1.1
	env.ssao_intensity = 2.4
	env.fog_depth_end = 520.0
	env.fog_density = 0.8


## Das Meer hinter allem.
func add_far_sea() -> void:
	var sea := PlaneMesh.new()
	sea.size = Vector2(1400, 1400)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/chocolate.gdshader")
	_far = m
	m.set_shader_parameter("deep", palette.sea[0])
	m.set_shader_parameter("light", palette.sea[1])
	m.set_shader_parameter("cream", palette.sea[2])
	m.set_shader_parameter("horizon", palette.horizon)
	var mi := Kit.part(self, sea, m, Vector3(0, Tuning.SEA_Y, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Waves.bind(mi, m)


## Blendet die Stimmung in Richtung einer zweiten Palette, k = 0..1.
func dusk(other: String, k: float) -> void:
	var b: Dictionary = PALETTES[other]
	for pair: Array in [["top", "top"], ["horizon", "horizon"], ["cloud", "cloud"], ["cloud_shade", "shade"]]:
		_sky.set_shader_parameter(pair[0], (palette[pair[1]] as Color).lerp(b[pair[1]], k))
	_far.set_shader_parameter("horizon", (palette.horizon as Color).lerp(b.horizon, k))
	for pair: Array in [["deep", 0], ["light", 1], ["cream", 2]]:
		_far.set_shader_parameter(pair[0], (palette.sea[pair[1]] as Color).lerp((palette.sea[pair[1]] as Color) * Color(0.16, 0.12, 0.3), k))
	_sky.set_shader_parameter("stars", smoothstep(0.55, 1.0, k))
	env.ambient_light_energy = lerpf(palette.ambient, b.ambient, k)
	var haze := (palette.horizon as Color).lerp(b.horizon, k)
	if Water._under: # unter Wasser gilt dessen Nebel; der hier kommt beim Auftauchen zurück
		Water._saved["fog_light_color"] = haze
	else:
		env.fog_light_color = haze
	sun.light_color = (palette.sun as Color).lerp(b.sun, k)
	sun.light_energy = lerpf(palette.energy, b.energy, k)
	sun.rotation_degrees = (palette.sun_angle as Vector3).lerp(b.sun_angle, k)


## Stellt Schatten, Umgebungsverdeckung, Kantenglättung und Tiefenschärfe nach Grafikstufe ein.
func apply_quality() -> void:
	env.glow_enabled = quality >= 1
	save_power(3)
	_attributes.dof_blur_far_distance = 70.0
	_attributes.dof_blur_far_transition = 90.0
	_attributes.dof_blur_amount = 0.05
	var view := get_viewport()
	view.scaling_3d_scale = [0.75, 1.0, 1.0][quality]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][quality], true)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality < 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	for g: MultiMeshInstance3D in get_tree().get_nodes_in_group("grass"):
		g.multimesh.visible_instance_count = int(g.multimesh.instance_count * [0.35, 0.7, 1.0][quality])


## Sparstufen des Sicherheitsnetzes (schaerfe.gd): 3 alles, 2 ohne Unschärfe in der Ferne, 1 auch ohne weiche Eckenschatten,
## 0 dazu SMAA statt MSAA. Mehr als die Grafikstufe erlaubt, gibt es nie.
func save_power(gear: int) -> void:
	_attributes.dof_blur_far_enabled = far_blur and quality >= 2 and gear >= 3
	env.ssao_enabled = quality >= 1 and gear >= 2
	var view := get_viewport()
	view.msaa_3d = Viewport.MSAA_DISABLED if gear == 0 else [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if gear == 0 else Viewport.SCREEN_SPACE_AA_DISABLED


## Kulisse: Sahneberge, Riesenlutscher und Zuckerstangen im Kreis um eine Strecke.
func add_backdrop(center: Vector3, inner: float, outer: float, count: int, seed_value := 7, along := Vector3.ONE) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tones: Array[Color] = [Color(1, 0.2, 0.38), Color(0.12, 0.55, 1), Color(1, 0.6, 0.08), Color(0.5, 0.22, 1), Color(0.1, 0.75, 0.5)]
	for i in count:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / count
		var d := rng.randf_range(inner, outer)
		var pos := center + Vector3(cos(a) * d, 0, sin(a) * d) * along
		pos.y = Tuning.SEA_Y - 0.5
		var tone := tones[i % tones.size()]
		var node: MeshInstance3D
		match i % 3:
			0:
				var r := rng.randf_range(4.5, 8.0)
				var h := rng.randf_range(14, 26)
				Kit.candy(self, Kit.cyl(0.45, 0.45, h), Color(0.98, 0.95, 0.9), pos + Vector3.UP * h / 2)
				node = Kit.candy(self, Kit.lolly(1.0, tone, Color(1, 0.96, 0.92)), Color.WHITE, pos + Vector3.UP * (h + r * 0.6))
				node.scale = Vector3.ONE * r
				node.look_at_from_position(node.position, Vector3(center.x, node.position.y, center.z) + Vector3(rng.randf_range(-20, 20), 0, 0))
			1:
				node = Kit.candy(self, Kit.swirl(9.0, 15.0), Color(1, 0.95, 0.93).lerp(palette.shade, rng.randf() * 0.35), pos)
				node.scale = Vector3.ONE * rng.randf_range(0.9, 2.1)
			2:
				node = Kit.candy(self, Kit.cane(16.0, 1.1, 3.4, tone, Color(1, 1, 1)), Color.WHITE, pos)
				node.scale = Vector3.ONE * rng.randf_range(0.9, 1.7)
				node.rotation.y = rng.randf() * TAU
				node.rotation.z = rng.randf_range(-0.12, 0.12)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
