class_name Lichtwelt
extends WorldLook
## Himmel, Licht und Nebel des Puddingbeckens. Jeder Abschnitt hat eine Stimmung (Farbdrehbuch im
## Plan), dazwischen wird weich geblendet; unter Wasser gilt deren eigener Nebel. Setzt auch die Werte,
## die alle Shader des Levels gemeinsam nutzen (shaders/becken/wasser.gdshaderinc).

const Tauchen := preload("res://scripts/becken/licht_tauchen.gd")

## top, mid, low = Himmel von oben zum Dunst · sun, sun_angle, energy = Sonne · shade = Wolkenschatten ·
## glow = Hof · evening = Wolken im Abendlicht · fill, ambient = Schattenlicht · tone, deep = Wasser nah und
## tief · fog_near, fog_far = Sicht unter Wasser (m) · day = Helligkeit im Wasser · rays = Lichtstrahlen · net = Kaustik
const MOODS := {
	"1": {"top": Color(0.02, 0.27, 0.86), "mid": Color(0.2, 0.58, 0.99), "low": Color(0.8, 0.92, 1.0), "sun": Color(1.0, 0.94, 0.8), "sun_angle": Vector3(-47, -142, 0),
		"energy": 1.38, "shade": Color(0.68, 0.72, 0.97), "glow": 0.55, "evening": 0.0, "stars": 0.0, "moon": 0.0, "fill": Color(0.86, 0.8, 1.0), "ambient": 0.62,
		"tone": Color(0.18, 0.86, 0.78), "deep": Color(0.02, 0.36, 0.62), "fog_near": 6.0, "fog_far": 130.0, "day": 1.0, "rays": 0.8, "net": 1.0},
	"2": {"top": Color(0.02, 0.27, 0.86), "mid": Color(0.2, 0.6, 0.98), "low": Color(0.8, 0.93, 1.0), "sun": Color(1.0, 0.95, 0.78), "sun_angle": Vector3(-56, -150, 0),
		"energy": 1.45, "shade": Color(0.66, 0.72, 0.97), "glow": 0.55, "evening": 0.0, "stars": 0.0, "moon": 0.0, "fill": Color(0.8, 0.86, 1.0), "ambient": 0.68,
		"tone": Color(0.18, 0.82, 0.77), "deep": Color(0.03, 0.3, 0.55), "fog_near": 5.0, "fog_far": 115.0, "day": 1.0, "rays": 1.15, "net": 1.15},
	"3": {"top": Color(0.02, 0.32, 0.88), "mid": Color(0.2, 0.68, 0.98), "low": Color(0.86, 0.96, 0.98), "sun": Color(1.0, 0.95, 0.76), "sun_angle": Vector3(-60, -128, 0),
		"energy": 1.5, "shade": Color(0.7, 0.76, 0.97), "glow": 0.6, "evening": 0.0, "stars": 0.0, "moon": 0.0, "fill": Color(0.82, 0.9, 1.0), "ambient": 0.72,
		"tone": Color(0.25, 0.93, 0.82), "deep": Color(0.04, 0.44, 0.66), "fog_near": 6.0, "fog_far": 135.0, "day": 1.1, "rays": 0.9, "net": 1.2},
	"4": {"top": Color(0.03, 0.26, 0.76), "mid": Color(0.24, 0.6, 0.93), "low": Color(0.88, 0.95, 0.97), "sun": Color(1.0, 0.91, 0.72), "sun_angle": Vector3(-46, -205, 0),
		"energy": 1.45, "shade": Color(0.68, 0.7, 0.93), "glow": 0.6, "evening": 0.1, "stars": 0.0, "moon": 0.0, "fill": Color(0.82, 0.84, 1.0), "ambient": 0.66,
		"tone": Color(0.08, 0.66, 0.66), "deep": Color(0.01, 0.25, 0.4), "fog_near": 5.0, "fog_far": 110.0, "day": 0.95, "rays": 0.8, "net": 0.9},
	"5": {"top": Color(0.05, 0.13, 0.5), "mid": Color(0.36, 0.36, 0.78), "low": Color(1.0, 0.74, 0.66), "sun": Color(1.0, 0.8, 0.58), "sun_angle": Vector3(-34, -215, 0),
		"energy": 1.45, "shade": Color(0.56, 0.45, 0.8), "glow": 0.6, "evening": 0.35, "stars": 0.0, "moon": 0.0, "fill": Color(0.72, 0.7, 1.0), "ambient": 0.78,
		"tone": Color(0.27, 0.47, 0.86), "deep": Color(0.12, 0.17, 0.44), "fog_near": 8.0, "fog_far": 125.0, "day": 0.86, "rays": 1.0, "net": 0.7},
	"6": {"top": Color(0.1, 0.1, 0.46), "mid": Color(0.52, 0.32, 0.72), "low": Color(1.0, 0.66, 0.58), "sun": Color(1.0, 0.82, 0.6), "sun_angle": Vector3(-38, -215, 0),
		"energy": 1.4, "shade": Color(0.6, 0.38, 0.72), "glow": 0.65, "evening": 0.5, "stars": 0.0, "moon": 0.0, "fill": Color(0.86, 0.68, 0.94), "ambient": 0.62,
		"tone": Color(0.62, 0.3, 0.6), "deep": Color(0.26, 0.05, 0.24), "fog_near": 4.0, "fog_far": 90.0, "day": 0.8, "rays": 0.8, "net": 0.7},
	"7": {"top": Color(0.2, 0.03, 0.3), "mid": Color(0.42, 0.07, 0.4), "low": Color(0.72, 0.17, 0.44), "sun": Color(1.0, 0.62, 0.78), "sun_angle": Vector3(-68, -160, 0),
		"energy": 0.0, "shade": Color(0.5, 0.2, 0.6), "glow": 0.3, "evening": 0.5, "stars": 0.0, "moon": 0.0, "fill": Color(0.86, 0.62, 0.95), "ambient": 0.72,
		"tone": Color(0.32, 0.76, 0.82), "deep": Color(0.42, 0.08, 0.45), "fog_near": 4.0, "fog_far": 100.0, "day": 0.75, "rays": 0.6, "net": 0.7},
	"8": {"top": Color(0.18, 0.17, 0.56), "mid": Color(0.84, 0.4, 0.56), "low": Color(1.0, 0.6, 0.28), "sun": Color(1.0, 0.63, 0.32), "sun_angle": Vector3(-12, -185, 0),
		"energy": 1.65, "shade": Color(0.5, 0.26, 0.6), "glow": 1.0, "evening": 1.0, "stars": 0.0, "moon": 0.0, "fill": Color(0.8, 0.6, 1.0), "ambient": 0.66,
		"tone": Color(0.98, 0.5, 0.42), "deep": Color(0.3, 0.12, 0.42), "fog_near": 6.0, "fog_far": 120.0, "day": 0.85, "rays": 0.9, "net": 0.7},
	"9": {"top": Color(0.13, 0.15, 0.52), "mid": Color(0.7, 0.36, 0.6), "low": Color(1.0, 0.54, 0.25), "sun": Color(1.0, 0.62, 0.32), "sun_angle": Vector3(-9, -187, 0),
		"energy": 1.65, "shade": Color(0.38, 0.27, 0.64), "glow": 1.0, "evening": 1.0, "stars": 0.12, "moon": 0.0, "fill": Color(0.66, 0.62, 1.0), "ambient": 0.68,
		"tone": Color(0.86, 0.44, 0.5), "deep": Color(0.22, 0.1, 0.42), "fog_near": 6.0, "fog_far": 120.0, "day": 0.8, "rays": 0.8, "net": 0.6},
	"10": {"top": Color(0.02, 0.02, 0.15), "mid": Color(0.13, 0.09, 0.4), "low": Color(0.52, 0.27, 0.6), "sun": Color(0.76, 0.8, 1.0), "sun_angle": Vector3(-36, -150, 0),
		"energy": 1.05, "shade": Color(0.17, 0.12, 0.42), "glow": 0.25, "evening": 0.4, "stars": 1.0, "moon": 1.0, "fill": Color(0.6, 0.52, 1.0), "ambient": 0.72,
		"tone": Color(0.14, 0.76, 0.76), "deep": Color(0.09, 0.07, 0.36), "fog_near": 6.0, "fog_far": 120.0, "day": 0.72, "rays": 0.6, "net": 0.8},
}
const AIR := Vector2(260.0, 4600.0) ## Dunst über Wasser: Beginn und Ende
const CLOUDS := preload("res://models/becken/welt_wolken.res")

static var painted: Array[WeakRef] = [] ## Materialien, die Himmel und Wasserfarben bekommen, siehe paint()

var now := {} ## gerade gezeigte Mischung
var under := 0.0 ## 1 = Kamera unter Wasser
var dive: Tauchen
var _from := {}
var _to := {}
var _k := 1.0
var _seconds := 1.0
var _known := -1
var _sea_level := -9999.0


func _init() -> void:
	super("pudding")
	now = MOODS["1"].duplicate()
	_to = now


func _ready() -> void:
	super()
	_sky.shader = preload("res://shaders/becken/himmel.gdshader")
	paint(_sky)
	env.sky.process_mode = Sky.PROCESS_MODE_AUTOMATIC
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 5.0
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.16
	env.glow_intensity = 0.42
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	env.ssao_radius = 1.1
	env.ssao_intensity = 1.6
	env.fog_sun_scatter = 0.0
	dive = Tauchen.new()
	add_child(dive)
	add_child(preload("res://scripts/world/schaerfe.gd").new())
	_show()


func add_far_sea() -> void:
	pass


func apply_quality() -> void:
	super()
	_attributes.dof_blur_far_enabled = false # weite Welt bleibt scharf, spart Zeit fürs Meer
	get_viewport().anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X][quality]
	RenderingServer.global_shader_parameter_set("wasser_hoehe", _sea_level)
	if dive:
		dive.apply_quality(quality)


## Meldet ein Material an, das Himmel, Dunst und Wasserfarben der Stimmung braucht.
static func paint(m: ShaderMaterial) -> void:
	m.set_shader_parameter("h_clouds", CLOUDS)
	painted.append(weakref(m))


## Stimmung wechseln; seconds = 0 sofort.
func mood(key: String, seconds := 4.0) -> void:
	_from = now.duplicate()
	_to = MOODS[key]
	_seconds = seconds
	_k = 0.0
	if seconds <= 0.0 or env == null:
		_k = 1.0
		now = _to.duplicate()
		_show()


func _process(delta: float) -> void:
	if _k < 1.0:
		_k = minf(_k + delta / _seconds, 1.0)
		for key: String in _to:
			now[key] = lerp(_from[key], _to[key], smoothstep(0.0, 1.0, _k))
		_show()
	elif painted.size() != _known: # neues Zimmer, neues Band
		_show()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var sea := Sea.near(eye)
	var gone := sea.depth(eye) if sea else -99.0 # so tief ist die Kamera
	dive.follow(cam, sea, gone, delta)
	var wet := sea != null and not sea.solid and gone > (Tauchen.EDGE if under < 0.5 else 0.0)
	if (gone > 0.0 and sea != null and not sea.solid) != Music._under:
		Music.dive(not Music._under)
	var full := 1.0 if wet and gone > Tauchen.EDGE else 0.0 # in der Wasserlinie rechnet licht_tauchen den Nebel je Bildpunkt
	if full != under:
		under = full
		_show()
	_globals(eye, sea)


## Werte für alle Shader des Levels.
func _globals(eye: Vector3, sea: Sea) -> void:
	var at := eye
	var player := Player.current
	if player and player.global_position.distance_to(eye) < 60.0:
		at = player.global_position
		var his := Sea.near(at)
		if his:
			sea = his
	_sea_level = -9999.0
	if sea:
		_sea_level = sea.global_position.y if sea is Meer else sea.level(at)
	var liquid := sea != null and not sea.solid
	RenderingServer.global_shader_parameter_set("wasser_hoehe", _sea_level)
	RenderingServer.global_shader_parameter_set("wasser_klar", 1.0 if liquid else 0.0)
	RenderingServer.global_shader_parameter_set("wasser_zeit", Waves.time)
	RenderingServer.global_shader_parameter_set("sonne_richtung", sun.global_basis.z)
	if player:
		RenderingServer.global_shader_parameter_set("klecks_ort", player.global_position + Vector3.UP * 0.8)
	var best: Pulse = null
	for p in Pulse.active:
		if best == null or p.strength() > best.strength():
			best = p
	var where := best.global_position if best else Vector3.ZERO
	RenderingServer.global_shader_parameter_set("puls_ort", Vector4(where.x, where.y, where.z, best.radius() if best else 0.0))
	RenderingServer.global_shader_parameter_set("puls_kraft", Vector4(best.strength() if best else 0.0, 2.5, 0.0, now.net))
	var bounce: Color = (now.tone as Color) * 0.3 if liquid else Color(1.0, 0.76, 0.42) * 0.42
	RenderingServer.global_shader_parameter_set("abglanz", bounce * clampf(now.energy * 0.65, 0.3, 1.0))


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("wasser_hoehe", -9999.0)
	RenderingServer.global_shader_parameter_set("wasser_klar", 0.0)
	RenderingServer.global_shader_parameter_set("puls_kraft", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("abglanz", Color.BLACK)


func _show() -> void:
	env.ambient_light_color = now.fill
	env.ambient_light_energy = now.ambient
	env.fog_light_color = (now.low as Color).lerp(deep_fog(), under)
	env.fog_depth_begin = lerpf(AIR.x, now.fog_near, under)
	env.fog_depth_end = lerpf(AIR.y, now.fog_far, under)
	env.fog_depth_curve = lerpf(0.9, 0.8, under)
	env.fog_density = lerpf(0.8, 1.0, under)
	env.fog_sky_affect = under
	sun.light_color = now.sun
	sun.light_energy = now.energy
	sun.rotation_degrees = now.sun_angle
	var fog := deep_fog().srgb_to_linear()
	var values := {"h_top": now.top, "h_mid": now.mid, "h_low": now.low, "h_sun": now.sun, "h_shade": now.shade, "h_dir": sun.global_basis.z,
		"h_glow": now.glow, "h_evening": now.evening, "h_stars": now.stars, "moon": now.moon, "moon_dir": Vector3(0.34, 0.42, -0.84).normalized(),
		"tone": now.tone, "deep": now.deep, "light": now.day, "rays": now.rays, "h_energy": now.energy,
		"fog_deep": Vector4(fog.r, fog.g, fog.b, 0.0), "fog_range": Vector2(now.fog_near, now.fog_far)}
	for i in range(painted.size() - 1, -1, -1):
		var m := painted[i].get_ref() as ShaderMaterial
		if m == null:
			painted.remove_at(i)
			continue
		for key: String in values:
			m.set_shader_parameter(key, values[key])
	_known = painted.size()


## Grundfarbe des tiefen Wassers; das Helle nach oben kommt aus tauchen.gdshader dazu.
func deep_fog() -> Color:
	return (now.deep as Color).lerp(now.tone, 0.12) * Color(0.8, 0.86, 0.92)
