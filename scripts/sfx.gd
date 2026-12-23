extends Node
## Autoload "Sfx": erzeugt alle Sounds beim Start synthetisch, ganz ohne Audiodateien.

const RATE := 22050
var _sounds := {}


func _ready() -> void:
	_sounds = {
		"jump": _tone(320, 760, 0.16, 0.0),
		"super": _tone(300, 1500, 0.4, 0.0),
		"stomp": _tone(190, 45, 0.45, 0.25),
		"coin": _tone(1250, 1900, 0.13, 0.0),
		"pop": _tone(700, 160, 0.14, 0.3),
		"hurt": _tone(420, 110, 0.3, 0.1),
		"land": _tone(170, 90, 0.1, 0.1),
	}


func play(sound: String, pitch := 1.0, volume_db := -8.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = _sounds[sound]
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.volume_db = volume_db
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _tone(from: float, to: float, length: float, noise: float) -> AudioStreamWAV:
	var n := int(RATE * length)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var k := float(i) / n
		phase += TAU * lerpf(from, to, sqrt(k)) / RATE
		var v := sin(phase) * 0.8 + sin(phase * 2.0) * 0.2
		v = lerpf(v, randf_range(-1, 1), noise * (1.0 - k))
		var env := minf(k * 40.0, 1.0) * pow(1.0 - k, 1.6)
		data.encode_s16(i * 2, int(clampf(v * env, -1, 1) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
