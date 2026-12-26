class_name Lichtwelt
extends WorldLook
## Himmel, Licht und Nebel des Puddingbeckens. Jeder Abschnitt hat eine Stimmung, dazwischen wird
## weich geblendet; unter Wasser gilt deren eigener Nebel. Setzt auch die Werte, die alle Shader
## des Levels gemeinsam nutzen (shaders/becken/wasser.gdshaderinc).

## Je Stimmung Himmel und Sonne wie in WorldLook.PALETTES, dazu das Wasser:
## tone (Farbe des klaren Wassers), deep (Tiefe), fog_near, fog_far (Sichtweite unter Wasser in m)
const MOODS := {
	"1": {"top": Color(0.08, 0.38, 0.95), "horizon": Color(0.75, 0.88, 1.0), "cloud": Color(1, 0.98, 0.96), "shade": Color(0.86, 0.74, 0.95),
		"sun": Color(1.0, 0.95, 0.84), "sun_angle": Vector3(-48, -32, 0), "energy": 1.4, "ambient": 0.75, "stars": 0.0,
		"tone": Color(0.2, 0.86, 0.8), "deep": Color(0.03, 0.34, 0.6), "fog_near": 12.0, "fog_far": 120.0},
	"4": {"top": Color(0.1, 0.36, 0.9), "horizon": Color(0.85, 0.9, 0.98), "cloud": Color(1, 0.97, 0.94), "shade": Color(0.86, 0.72, 0.9),
		"sun": Color(1.0, 0.92, 0.78), "sun_angle": Vector3(-56, 25, 0), "energy": 1.45, "ambient": 0.75, "stars": 0.0,
		"tone": Color(0.1, 0.62, 0.66), "deep": Color(0.02, 0.24, 0.4), "fog_near": 10.0, "fog_far": 110.0},
	"5": {"top": Color(0.12, 0.3, 0.8), "horizon": Color(1.0, 0.82, 0.7), "cloud": Color(1, 0.94, 0.88), "shade": Color(0.86, 0.6, 0.8),
		"sun": Color(1.0, 0.86, 0.66), "sun_angle": Vector3(-40, 40, 0), "energy": 1.3, "ambient": 0.7, "stars": 0.0,
		"tone": Color(0.12, 0.35, 0.75), "deep": Color(0.09, 0.07, 0.32), "fog_near": 9.0, "fog_far": 90.0},
	"8": {"top": Color(0.24, 0.16, 0.6), "horizon": Color(1.0, 0.58, 0.36), "cloud": Color(1.0, 0.8, 0.66), "shade": Color(0.9, 0.38, 0.5),
		"sun": Color(1.0, 0.68, 0.4), "sun_angle": Vector3(-14, 178, 0), "energy": 1.5, "ambient": 0.75, "stars": 0.0,
		"tone": Color(0.95, 0.5, 0.45), "deep": Color(0.3, 0.12, 0.42), "fog_near": 12.0, "fog_far": 120.0},
	"10": {"top": Color(0.05, 0.04, 0.24), "horizon": Color(0.62, 0.3, 0.6), "cloud": Color(0.55, 0.35, 0.65), "shade": Color(0.2, 0.1, 0.4),
		"sun": Color(0.7, 0.72, 1.0), "sun_angle": Vector3(-38, 150, 0), "energy": 0.8, "ambient": 0.8, "stars": 0.7,
		"tone": Color(0.15, 0.75, 0.75), "deep": Color(0.08, 0.05, 0.3), "fog_near": 12.0, "fog_far": 120.0},
}
const SAME_AS := {"2": "1", "3": "1", "6": "5", "7": "5", "9": "8"}

var now := {} ## gerade gezeigte Mischung
var under := 0.0 ## 1 = Kamera unter Wasser
var _from := {}
var _to := {}
var _k := 1.0
var _seconds := 1.0


func _init() -> void:
	super("pudding")
	now = MOODS["1"].duplicate()
	_to = now


func _ready() -> void:
	super()
	_show()


func add_far_sea() -> void:
	pass


## Stimmung wechseln; seconds = 0 sofort.
func mood(key: String, seconds := 4.0) -> void:
	key = SAME_AS.get(key, key)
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
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var sea := Sea.near(cam.global_position)
	var wet := sea != null and not sea.solid and sea.depth(cam.global_position) > 0.0
	if wet != (under > 0.5):
		under = 1.0 if wet else 0.0
		Music.dive(wet)
		_show()
	RenderingServer.global_shader_parameter_set("wasser_hoehe", sea.global_position.y if sea else -9999.0)
	RenderingServer.global_shader_parameter_set("wasser_klar", 0.0 if sea == null or sea.solid else 1.0)
	RenderingServer.global_shader_parameter_set("wasser_zeit", Waves.time)
	RenderingServer.global_shader_parameter_set("sonne_richtung", sun.global_basis.z)
	if Player.current:
		RenderingServer.global_shader_parameter_set("klecks_ort", Player.current.global_position + Vector3.UP * 0.8)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("wasser_hoehe", -9999.0)
	RenderingServer.global_shader_parameter_set("wasser_klar", 0.0)


func _show() -> void:
	for pair: Array in [["top", "top"], ["horizon", "horizon"], ["cloud", "cloud"], ["cloud_shade", "shade"], ["stars", "stars"]]:
		_sky.set_shader_parameter(pair[0], now[pair[1]])
	env.ambient_light_energy = now.ambient
	env.fog_light_color = (now.horizon as Color).lerp((now.tone as Color).lerp(now.deep, 0.5), under)
	env.fog_depth_begin = lerpf(60.0, now.fog_near, under)
	env.fog_depth_end = lerpf(900.0, now.fog_far, under)
	env.fog_sky_affect = under
	sun.light_color = now.sun
	sun.light_energy = now.energy
	sun.rotation_degrees = now.sun_angle
	for w in Water.all:
		if w is Meer:
			for m in (w as Meer)._mats:
				m.set_shader_parameter("tone", now.tone)
				m.set_shader_parameter("deep", now.deep)
