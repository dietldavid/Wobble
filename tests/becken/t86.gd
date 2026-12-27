extends BeckenProbe
## Bildregie: Varianten von Kamera, Licht und Farbe nebeneinander. b86-look-<Abschnitt>-<Blick> schreibt look_<Variante>.png.

const VARIANTS := {
	"alt": {},
	"kamera": {"cam": [8.0, 54.0, -0.24]},
	"licht": {"cam": [8.0, 54.0, -0.24], "ambient": 0.55, "energy": 1.35, "sat": 1.0, "ssao": 2.4},
	"agx": {"cam": [8.0, 54.0, -0.24], "ambient": 0.55, "energy": 1.5, "sat": 1.25, "ssao": 2.4, "map": Environment.TONE_MAPPER_AGX, "contrast": 1.12},
	"tief": {"cam": [8.0, 54.0, -0.24], "ambient": 0.55, "energy": 1.4, "sat": 1.0, "ssao": 2.4, "sun": Vector3(-30, -118, 0), "fog": [40.0, 700.0]},
	"agx_tief": {"cam": [8.0, 54.0, -0.24], "ambient": 0.5, "energy": 1.6, "sat": 1.2, "ssao": 2.4, "sun": Vector3(-30, -118, 0), "fog": [40.0, 700.0], "map": Environment.TONE_MAPPER_AGX, "contrast": 1.12},
}


func loads(_nr: int) -> Array:
	return [arg(0, 1)]


func look() -> void:
	var n := arg(0, 1)
	var probe := (load("res://tests/becken/t%02d.gd" % n) as GDScript).new() as BeckenProbe
	probe.t = t
	probe.b = b
	probe.p = p
	var s: Dictionary = probe.spots()[arg(1, 0)]
	var l := b.look as Lichtwelt
	await _set_up(s)
	await t._wait(3.0) # Titel ist weg
	var base := {"map": l.env.tonemap_mode, "sat": l.env.adjustment_saturation, "contrast": l.env.adjustment_contrast, "ssao": l.env.ssao_intensity}
	for key: String in VARIANTS:
		var v: Dictionary = VARIANTS[key]
		l._show()
		l.env.tonemap_mode = v.get("map", base.map)
		l.env.adjustment_saturation = v.get("sat", base.sat)
		l.env.adjustment_contrast = v.get("contrast", base.contrast)
		l.env.ssao_intensity = v.get("ssao", base.ssao)
		l.env.ambient_light_energy *= v.get("ambient", 1.0)
		l.sun.light_energy *= v.get("energy", 1.0)
		if v.has("sun"):
			l.sun.rotation_degrees = v.sun
		if v.has("fog"):
			l.env.fog_depth_begin = v.fog[0]
			l.env.fog_depth_end = v.fog[1]
		p.place(s.at)
		if v.has("cam") and s.has("at"):
			b.camera.reach = v.cam[0]
			b.camera.lens = v.cam[1]
			b.camera.pitch = v.cam[2]
		await t._wait(0.8)
		await t._shot("look_" + key)
