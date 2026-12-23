extends Node
## Autoload "Sfx": erzeugt alle Sounds beim Start synthetisch, ganz ohne Audiodateien.

const RATE := 22050
const VOICES := 20

var _sounds := {}
var _voices: Array[AudioStreamPlayer] = []
var _loops := {}
var _next := 0
var _quitting := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	_sounds = {
		"jump": _tone(320, 760, 0.16, 0.0),
		"super": _arpeggio([392.0, 523.25, 659.25, 783.99, 1046.5], 0.055, 0.45),
		"stomp": _tone(170, 38, 0.5, 0.3),
		"windup": _tone(260, 620, 0.2, 0.15),
		"coin": _tone(1250, 1900, 0.13, 0.0),
		"pop": _tone(700, 160, 0.14, 0.3),
		"hurt": _tone(420, 110, 0.3, 0.1),
		"land": _tone(190, 80, 0.12, 0.08),
		"step": _tone(260, 150, 0.05, 0.1),
		"whirl": _tone(300, 900, 0.32, 0.75),
		"splash": _tone(240, 60, 0.45, 0.7),
		"catch": _arpeggio([659.25, 987.77], 0.05, 0.2),
	}
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	_loops["hover"] = _loop(_hum(140.0, 0.55))
	_loops["surf"] = _loop(_hum(220.0, 0.25))


func play(sound: String, pitch := 1.0, volume_db := -8.0) -> void:
	if _quitting:
		return
	var p := _voices[_next]
	_next = (_next + 1) % VOICES
	p.stream = _sounds[sound]
	p.pitch_scale = pitch * randf_range(0.97, 1.03)
	p.volume_db = volume_db
	p.play()


## Dauerton weich ein- und ausblenden; jeden Physikschritt aufrufen.
func loop(sound: String, on: bool, delta: float, pitch := 1.0, volume_db := -20.0) -> void:
	if _quitting:
		return
	var p: AudioStreamPlayer = _loops[sound]
	if on and not p.playing:
		p.volume_db = -50.0
		p.play()
	if p.playing:
		p.pitch_scale = pitch
		p.volume_db = move_toward(p.volume_db, volume_db if on else -60.0, 260.0 * delta)
		if not on and p.volume_db <= -55.0:
			p.stop()


func _loop(stream: AudioStreamWAV) -> AudioStreamPlayer:
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = stream.data.size() / 2
	var p := AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	return p


func _tone(from: float, to: float, length: float, noise: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var n := int(RATE * length)
	samples.resize(n)
	var phase := 0.0
	for i in n:
		var k := float(i) / n
		phase += TAU * lerpf(from, to, sqrt(k)) / RATE
		var v := sin(phase) * 0.8 + sin(phase * 2.0) * 0.2
		v = lerpf(v, randf_range(-1, 1), noise * (1.0 - k))
		samples[i] = v * minf(k * 40.0, 1.0) * pow(1.0 - k, 1.6)
	return _wav(samples)


func _arpeggio(notes: Array[float], step: float, tail: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * (step * notes.size() + tail)))
	for j in notes.size():
		var start := int(j * step * RATE)
		for i in samples.size() - start:
			var t := float(i) / RATE
			var env := minf(t * 300.0, 1.0) * exp(-t * 9.0)
			samples[start + i] += (sin(TAU * notes[j] * t) + 0.35 * sin(TAU * notes[j] * 2.0 * t)) * env * 0.38
	return _wav(samples)


## Nahtlos wiederholbarer Brummton mit etwas Rauschen.
func _hum(freq: float, noise: float) -> AudioStreamWAV:
	var n := int(RATE / freq) * 80
	var samples := PackedFloat32Array()
	samples.resize(n)
	var soft := 0.0
	for i in n:
		var a := TAU * 80.0 * i / n
		soft = lerpf(soft, randf_range(-1, 1), 0.3)
		var fade := minf(1.0, minf(i, n - i) / 200.0)
		samples[i] = (sin(a) * 0.5 + sin(a * 2.0) * 0.2) * (1.0 - noise) + soft * noise * fade
	return _wav(samples)


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1, 1) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w


func stop_all() -> void:
	for p in _voices:
		p.stop()
	for p: AudioStreamPlayer in _loops.values():
		p.stop()


## Spiel beenden, ohne dass noch laufende Töne als Speicherleck gemeldet werden.
func quit_game(code := 0) -> void:
	get_tree().paused = false
	_quitting = true
	stop_all()
	for i in 4:
		await get_tree().process_frame
	OS.delay_msec(250) # der Ton-Thread gibt die Stimmen verzögert frei
	get_tree().quit(code)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
