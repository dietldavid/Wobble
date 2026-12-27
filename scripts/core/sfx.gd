extends Node
## Autoload "Sfx": erzeugt die Grundtöne beim Start synthetisch, ganz ohne Audiodateien.
## Alles andere liegt fertig gerechnet in audio/klang/ (siehe tools/klang) und wird beim ersten Abspielen geladen;
## die Aufrufe sind dieselben. Mehrere Fassungen eines Tons wechseln sich zufällig ab.

const RATE := 22050
const VOICES := 20
const PLACES := 14 ## gleichzeitige Töne mit Richtung
const BAKED := "res://audio/klang/"
const TUNED := ["perle", "pfeife"] ## auf C5 gestimmt und nie zufällig verstimmt, siehe note()

var _sounds := {}
var _voices: Array[AudioStreamPlayer] = []
var _loops := {}
var _next := 0
var _quitting := false
var _baked := {} ## fertige Töne, null = fehlt
var _places: Array[AudioStreamPlayer3D] = []
var _next_place := 0
var _beds: Array[AudioStreamPlayer] = [] ## der letzte klingt, die davor blenden aus
var _bed := ""
var _bed_db := -20.0
var _wet := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	for bus: String in ["Musik", "Effekte", "Welt"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new()) # nichts übersteuert, egal wie viel gleichzeitig klingt
	_build_world_bus()
	_build_sounds()
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Effekte"
		add_child(p)
		_voices.append(p)
	for i in PLACES:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Welt"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED # die Entfernung rechnet faded()
		p.attenuation_filter_cutoff_hz = 20500.0
		p.panning_strength = 0.8
		add_child(p)
		_places.append(p)
	_loops["hover"] = _loop(_hum(140.0, 0.55))
	_loops["surf"] = _loop(_hum(220.0, 0.25))
	_loops["roll"] = _loop(_hum(70.0, 0.5))
	_loops["wind"] = _loop(_hum(300.0, 0.92))
	_loops["fuse"] = _loop(_hum(520.0, 0.8))
	_loops["aim"] = _loop(_hum(330.0, 0.15))
	_loops["k_kreisel"] = _loop(_hum(150.0, 0.7))
	_loops["surf_beach"] = _loop(_surge())


## Eigene Rückmeldung von Klecks und Anzeigen: klingt auch unter Wasser klar.
func play(sound: String, pitch := 1.0, volume_db := -8.0) -> void:
	_start(sound, pitch, volume_db, "Effekte")


func _start(sound: String, pitch: float, volume_db: float, bus: StringName) -> void:
	var stream := _find(sound)
	if _quitting or stream == null:
		return
	var p := _voices[_next]
	_next = (_next + 1) % VOICES
	p.stream = stream
	p.bus = bus
	p.pitch_scale = _loose(sound, pitch)
	p.volume_db = volume_db
	p.play()


## Ton an einem Ort: leiser, je weiter weg Klecks ist.
func at(sound: String, pos: Vector3, pitch := 1.0, volume_db := -8.0) -> void:
	if _distance(pos) < 45.0:
		_start(sound, pitch, faded(pos, volume_db), "Welt")


## Wie at(), dazu hört man, aus welcher Richtung der Ton kommt.
func from(sound: String, pos: Vector3, pitch := 1.0, volume_db := -8.0) -> void:
	var stream := _find(sound)
	if _quitting or stream == null or _distance(pos) >= 45.0:
		return
	var p := _places[_next_place]
	_next_place = (_next_place + 1) % PLACES
	p.stream = stream
	p.global_position = pos
	p.pitch_scale = _loose(sound, pitch)
	p.volume_db = faded(pos, volume_db)
	p.play()


## Gestimmter Ton als Note, z. B. Sfx.note("perle", Music.tone(i)).
func note(sound: String, midi: float, volume_db := -8.0) -> void:
	play(sound, 2.0 ** ((midi - 72.0) / 12.0), volume_db)


## Lautstärke eines Orts: 5 m weit voll, dann leiser. Auch für Dauertöne: Sfx.loop("fontaene", true, delta, 1.0, Sfx.faded(ort, -14.0))
func faded(pos: Vector3, volume_db: float) -> float:
	return volume_db - maxf(_distance(pos) - 5.0, 0.0) * 0.55


func _distance(pos: Vector3) -> float:
	var p := Player.current
	return p.global_position.distance_to(pos) if p else 0.0


func _loose(sound: String, pitch: float) -> float:
	return pitch if sound in TUNED else pitch * randf_range(0.97, 1.03)


## Grundton oder fertiger Ton; fehlt beides, wird es einmal gemeldet.
func _find(sound: String) -> AudioStream:
	if _sounds.has(sound):
		return _sounds[sound]
	if not _baked.has(sound):
		var path := BAKED + sound + ".res"
		_baked[sound] = load(path) if ResourceLoader.exists(path) else null
		if _baked[sound] == null:
			print("KLANG FEHLT: ", sound)
	return _baked[sound]


## Klangbett des Orts, blendet in gut einer Sekunde um; bed("") blendet aus.
func bed(sound: String, volume_db := -20.0) -> void:
	_bed_db = volume_db
	if sound == _bed or _quitting:
		return
	_bed = sound
	var stream := _find(sound) if sound else null
	if stream:
		var p := _sustained(stream)
		p.volume_db = -60.0
		p.play()
		_beds.append(p)


func _process(delta: float) -> void:
	if Music.is_under() != _wet:
		_wet = not _wet
		for i in 2:
			AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Welt"), i, _wet)
	for p: AudioStreamPlayer in _beds.duplicate():
		var on: bool = not _bed.is_empty() and p == _beds.back() and p.stream == _baked.get(_bed)
		p.volume_linear = move_toward(p.volume_linear, db_to_linear(_bed_db) if on else 0.0, delta * db_to_linear(_bed_db) * 0.8)
		if not on and p.volume_linear <= 0.0:
			_beds.erase(p)
			p.queue_free()


## Töne der Welt klingen unter Wasser dumpf und weit.
func _build_world_bus() -> void:
	var bus := AudioServer.get_bus_index("Welt")
	AudioServer.set_bus_send(bus, "Effekte")
	var low := AudioEffectLowPassFilter.new()
	low.cutoff_hz = 1500.0
	low.resonance = 0.4
	var room := AudioEffectReverb.new()
	room.room_size = 0.75
	room.damping = 0.7
	room.wet = 0.28
	room.dry = 0.85
	AudioServer.add_bus_effect(bus, low)
	AudioServer.add_bus_effect(bus, room)
	for i in 2:
		AudioServer.set_bus_effect_enabled(bus, i, false)


## Szenenwechsel: Dauertöne beenden.
func quiet() -> void:
	bed("")
	for p: AudioStreamPlayer in _loops.values():
		p.stop()


## Dauerton weich ein- und ausblenden; jeden Physikschritt aufrufen.
func loop(sound: String, on: bool, delta: float, pitch := 1.0, volume_db := -20.0) -> void:
	if _quitting:
		return
	if not _loops.has(sound):
		if not on or _find(sound) == null:
			return
		_loops[sound] = _sustained(_find(sound))
	var p: AudioStreamPlayer = _loops[sound]
	if on and not p.playing:
		p.volume_db = -50.0
		p.play()
	if p.playing:
		p.pitch_scale = pitch
		p.volume_db = move_toward(p.volume_db, volume_db if on else -60.0, 260.0 * delta)
		if not on and p.volume_db <= -55.0:
			p.stop()


func _sustained(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "Welt"
	add_child(p)
	return p


func _loop(stream: AudioStreamWAV) -> AudioStreamPlayer:
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = stream.data.size() / 2
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "Effekte"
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
	for p in _places:
		p.stop()
	for p in _beds:
		p.stop()
	for p: AudioStreamPlayer in _loops.values():
		p.stop()


## Spiel beenden, ohne dass noch laufende Töne als Speicherleck gemeldet werden.
func quit_game(code := 0) -> void:
	get_tree().paused = false
	_quitting = true
	stop_all()
	Music.stop()
	for i in 4:
		await get_tree().process_frame
	OS.delay_msec(250) # der Ton-Thread gibt die Stimmen verzögert frei
	get_tree().quit(code)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


func _build_sounds() -> void:
	_sounds = {
		"jump": _tone(320, 760, 0.16, 0.0),
		"super": _arpeggio([392.0, 523.25, 659.25, 783.99, 1046.5], 0.055, 0.45),
		"stomp": _tone(170, 38, 0.5, 0.3),
		"windup": _tone(260, 620, 0.2, 0.15),
		"coin": _bell(1318.5, 0.32),
		"pop": _tone(700, 160, 0.14, 0.3),
		"hurt": _tone(420, 110, 0.3, 0.1),
		"land": _tone(190, 80, 0.12, 0.08),
		"step": _tone(260, 150, 0.05, 0.1),
		"step_wet": _tone(180, 320, 0.07, 0.35),
		"whirl": _tone(300, 900, 0.32, 0.75),
		"splash": _tone(240, 60, 0.45, 0.7),
		"catch": _arpeggio([659.25, 987.77], 0.05, 0.2),
		"squeak": _wobbly(620, 0.16, 30.0, 0.25),
		"boing": _wobbly(170, 0.5, 11.0, 0.45),
		"crack": _crackle(0.16, 7),
		"crumble": _crackle(0.5, 26),
		"glass": _shards(),
		"growl": _wobbly(95, 0.4, 24.0, 0.3),
		"buzz": _wobbly(230, 0.45, 38.0, 0.18),
		"clang": _bell(740.0, 0.35),
		"squirt": _tone(520, 180, 0.2, 0.6),
		"splat": _tone(210, 70, 0.18, 0.8),
		"checkpoint": _arpeggio([523.25, 659.25, 783.99, 1046.5], 0.09, 0.5),
		"help": _arpeggio([1174.7, 1568.0, 1174.7], 0.07, 0.16),
		"rescue": _arpeggio([783.99, 987.77, 1174.7, 1568.0, 1975.5], 0.07, 0.5),
		"select": _bell(880.0, 0.12),
		"ok": _arpeggio([659.25, 880.0], 0.05, 0.2),
		"laugh": _laugh(),
		"gong": _bell(196.0, 1.3),
		"boom": _tone(120, 28, 0.8, 0.55),
		"charge": _tone(140, 700, 0.8, 0.1),
		"set": _tone(90, 420, 0.42, 0.25),
		"melt": _wobbly(150, 0.8, 5.0, 0.6),
		"storm": _tone(200, 90, 2.4, 0.95),
		"ready": _arpeggio([659.25, 830.6, 987.77, 1318.5], 0.06, 0.5),
		"rush": _arpeggio([392.0, 493.9, 587.3, 784.0, 987.8, 1174.7, 1568.0], 0.045, 0.6),
		"fizz": _tone(900, 2200, 0.28, 0.7),
		"oven": _wobbly(70, 0.9, 9.0, 0.4),
		"bonk": _bell(310.0, 0.3),
		"pulse": _wobbly(120, 0.7, 6.0, 0.5),
		"bubble": _wobbly(480, 0.18, 14.0, 0.5),
		"thread": _tone(1200, 380, 0.16, 0.35),
		"twang": _wobbly(260, 0.4, 16.0, 0.3),
		"puff": _tone(160, 330, 0.3, 0.55),
		"jet": _wobbly(300, 0.7, 21.0, 0.45),
		"ignite": _crackle(0.35, 22),
		"echo": _bell(523.25, 1.1),
		"cream": _tone(420, 240, 0.09, 0.45),
		"grow": _wobbly(240, 0.3, 7.0, 0.6),
		"target": _bell(1046.5, 0.4),
		"gull": _wobbly(1250, 0.42, 5.5, 0.22),
		"quack": _wobbly(430, 0.13, 26.0, 0.35),
		"cheer": _crowd(),
		"whale": _wobbly(105, 1.9, 1.7, 0.3),
		"rocket": _tone(500, 1900, 0.55, 0.3),
		"whistle": _wobbly(1850, 0.32, 36.0, 0.05),
		# Klecks: Roboterstimme (Silben: von, bis, Sekunden) und Rucksack
		"k_hallo": _voice([[520, 700, 0.09], [700, 610, 0.16]]),
		"k_juhu": _voice([[560, 640, 0.08], [780, 1040, 0.24]]),
		"k_oh": _voice([[430, 640, 0.13]]),
		"k_hm": _voice([[330, 300, 0.12], [340, 420, 0.16]]),
		"k_huh": _voice([[480, 900, 0.1], [900, 620, 0.1]]),
		"k_aua": _voice([[820, 520, 0.12], [600, 360, 0.18]]),
		"k_puh": _voice([[460, 250, 0.3]]),
		"k_uff": _voice([[300, 170, 0.16]]),
		"k_hepp": _voice([[430, 760, 0.12]]),
		"k_schlaf": _voice([[200, 150, 0.55]]),
		"k_duese": _tone(380, 1050, 0.36, 0.6),
		"b_he": _voice([[170, 250, 0.08], [250, 180, 0.15]]),
		"b_hui": _voice([[320, 880, 0.2], [880, 640, 0.22]]),
		"b_haha": _voice([[250, 200, 0.09], [265, 205, 0.09], [280, 210, 0.09], [240, 170, 0.16]]),
	}


## Brandung: Rauschen, das langsam an- und abschwillt.
func _surge() -> AudioStreamWAV:
	var n := RATE * 6
	var samples := PackedFloat32Array()
	samples.resize(n)
	var soft := 0.0
	for i in n:
		var k := float(i) / n
		soft = lerpf(soft, randf_range(-1, 1), 0.1 + 0.12 * sin(k * PI))
		samples[i] = soft * (0.25 + 0.75 * pow(sin(k * PI), 2.0)) * minf(1.0, minf(i, n - i) / 300.0)
	return _wav(samples)


## Viele kleine Stimmen rufen durcheinander.
func _crowd() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * 1.3))
	for voice in 9:
		var start := int(randf() * 0.3 * RATE)
		var f := randf_range(480.0, 950.0)
		var n := int(randf_range(0.5, 0.9) * RATE)
		var phase := 0.0
		for i in mini(n, samples.size() - start):
			var k := float(i) / n
			phase += TAU * f * (0.85 + 0.45 * sin(k * PI)) / RATE
			samples[start + i] += (sin(phase) + 0.4 * sin(phase * 2.0) + 0.2 * sin(phase * 3.0)) * sin(k * PI) * 0.13
	return _wav(samples)


func _bell(freq: float, length: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * length))
	for i in samples.size():
		var t := float(i) / RATE
		var fade := minf(1.0, (length - t) * 60.0)
		samples[i] = (sin(TAU * freq * t) * exp(-t * 9.0) + 0.4 * sin(TAU * freq * 2.76 * t) * exp(-t * 20.0)
				+ 0.25 * sin(TAU * freq * 2.0 * t) * exp(-t * 13.0)) * 0.55 * minf(t * 900.0, 1.0) * fade
	return _wav(samples)


## Klecks' Stimme: kurze Silben mit rundem Vokalklang und einem Hauch Blech.
func _voice(words: Array) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var phase := 0.0
	for w: Array in words:
		var n := int(RATE * float(w[2]))
		for i in n:
			var k := float(i) / n
			var f := lerpf(w[0], w[1], smoothstep(0.0, 1.0, k)) * (1.0 + 0.018 * sin(TAU * 31.0 * i / RATE))
			phase += TAU * f / RATE
			var open := 0.35 + 0.65 * sin(k * PI)
			var v := sin(phase) * 0.6 + sin(phase * 2.0) * 0.3 * open + sin(phase * 3.0) * 0.2 * open * open + sin(phase * 5.02) * 0.05
			samples.append(v * minf(k * 14.0, 1.0) * pow(1.0 - k, 0.55) * 0.75)
		for i in int(RATE * 0.018):
			samples.append(0.0)
	return _wav(samples)


## Ton mit schwingender Höhe: Quietschen, Federn, Brummen.
func _wobbly(freq: float, length: float, rate: float, depth: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * length))
	var phase := 0.0
	for i in samples.size():
		var t := float(i) / RATE
		var k := t / length
		phase += TAU * freq * (1.0 + depth * sin(TAU * rate * t) * (1.0 - k) + 0.5 * k) / RATE
		samples[i] = (sin(phase) * 0.7 + sin(phase * 2.0) * 0.22 + sin(phase * 3.0) * 0.1) * minf(k * 30.0, 1.0) * pow(1.0 - k, 1.4)
	return _wav(samples)


func _crackle(length: float, count: int) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * length))
	for c in count:
		var start := int(randf() * samples.size() * 0.8)
		var pitch := randf_range(0.15, 0.6)
		var soft := 0.0
		for i in mini(500, samples.size() - start):
			soft = lerpf(soft, randf_range(-1, 1), pitch)
			samples[start + i] += soft * exp(-i / 90.0) * 0.8
	return _wav(samples)


func _shards() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * 0.5))
	for c in 12:
		var start := int(pow(randf(), 2.0) * samples.size() * 0.6)
		var f := randf_range(2200, 5200)
		for i in mini(3000, samples.size() - start):
			samples[start + i] += sin(TAU * f * i / RATE) * exp(-i / 500.0) * 0.17
	for i in 1200:
		samples[i] += randf_range(-0.4, 0.4) * exp(-i / 250.0)
	return _wav(samples)


## Spitzes „Ho-ho-ho“ der Baronesse.
func _laugh() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(RATE * 0.95))
	for h in 5:
		var start := int(h * 0.16 * RATE)
		var phase := 0.0
		var n := int(0.13 * RATE)
		for i in n:
			var k := float(i) / n
			phase += TAU * (760.0 - h * 45.0) * (1.0 + 0.12 * sin(k * PI)) / RATE
			samples[start + i] += (sin(phase) * 0.5 + sin(phase * 2.0) * 0.3 + sin(phase * 3.0) * 0.15) * sin(k * PI) * 0.7
	return _wav(samples)
