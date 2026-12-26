extends SceneTree
## Komponiert und synthetisiert die Musik nach audio/. Aufruf:
##   godot --headless --path . --script tools/bake_music.gd [-- wiese pudding ...]
##
## Melodien: Takte aus "Stufe.Länge" - Stufe 0 = Grundton (negativ = darunter, 7 = Oktave),
## Länge in Achteln, r = Pause. Akkorde: Stufe des Grundtons je Takt.

const RATE := 32000
const MAJOR := [0, 2, 4, 5, 7, 9, 11]
const MIXO := [0, 2, 4, 5, 7, 9, 10]
const MINOR := [0, 2, 3, 5, 7, 8, 11]

const SONGS := {
	"wiese": {"bpm": 122, "root": 55, "scale": MAJOR, "beats": 4, "swing": 0.12, "lead": "whistle", "comp": "uke",
		"chords": [0, 4, 5, 3, 0, 4, 3, 4, 5, 2, 3, 0, 1, 4, 0, 0],
		"melody": ["4.1 4.1 5.1 4.1 2.2 4.2", "4.1 5.1 6.1 4.1 1.3 r.1", "5.1 5.1 6.1 5.1 2.2 5.2", "3.1 4.1 5.1 3.1 0.3 r.1",
			"4.1 4.1 5.1 4.1 7.2 6.1 5.1", "6.1 5.1 4.1 1.1 4.3 r.1", "3.1 5.1 7.1 5.1 3.1 4.1 5.2", "4.1 3.1 2.1 1.1 1.2 r.2",
			"9.3 8.1 7.2 5.2", "9.1 8.1 7.1 6.1 4.3 r.1", "7.3 6.1 5.2 3.2", "4.1 5.1 4.1 2.1 4.3 r.1",
			"3.1 3.1 5.1 5.1 8.2 7.1 5.1", "6.1 6.1 4.1 4.1 8.2 6.2", "7.1 4.1 2.1 4.1 7.1 8.1 9.2", "7.2 4.1 2.1 0.2 r.2"]},
	"pudding": {"bpm": 104, "root": 53, "scale": MAJOR, "beats": 4, "swing": 0.24, "lead": "marimba", "comp": "organ",
		"chords": [0, 5, 1, 4, 0, 5, 3, 4, 3, 0, 3, 0, 1, 4, 0, 0],
		"melody": ["0.1 2.1 4.2 r.1 4.1 5.1 4.1", "2.3 0.1 r.2 0.1 1.1", "3.1 r.1 3.1 4.1 5.2 3.2", "4.3 1.1 r.4",
			"0.1 2.1 4.2 r.1 4.1 7.1 6.1", "5.3 4.1 r.2 2.1 4.1", "5.1 r.1 5.1 7.1 5.1 4.1 3.2", "4.1 5.1 4.1 3.1 1.2 r.2",
			"7.2 5.1 3.1 5.2 7.2", "6.1 7.1 6.1 4.1 2.3 r.1", "7.2 5.1 3.1 5.1 7.1 9.2", "8.1 7.1 6.1 4.1 7.3 r.1",
			"8.1 r.1 5.1 r.1 3.1 5.1 8.2", "8.1 r.1 6.1 r.1 4.1 6.1 8.2", "7.1 4.1 2.1 4.1 0.2 2.1 4.1", "7.2 7.1 7.1 7.2 r.2"]},
	"sirup": {"bpm": 138, "root": 50, "scale": MIXO, "beats": 4, "swing": 0.0, "lead": "brass", "comp": "uke",
		"chords": [0, 0, 6, 3, 0, 0, 6, 3, 5, 6, 0, 0, 3, 6, 0, 0],
		"melody": ["4.3 4.1 7.3 8.1", "9.2 8.1 7.1 4.4", "6.3 6.1 8.3 7.1", "5.2 4.1 3.1 5.4",
			"4.3 4.1 7.3 8.1", "9.2 10.1 9.1 11.4", "10.2 8.1 6.1 8.2 10.2", "9.2 8.1 7.1 7.4",
			"7.1 7.1 9.1 7.1 12.3 11.1", "10.1 10.1 8.1 6.1 10.4", "9.1 8.1 7.1 4.1 7.2 9.2", "11.6 r.2",
			"10.1 9.1 7.1 5.1 10.2 9.1 7.1", "8.1 6.1 8.1 10.1 13.4", "11.2 9.1 7.1 9.2 8.2", "7.6 r.2"]},
	"boss": {"bpm": 176, "root": 57, "scale": MINOR, "beats": 3, "swing": 0.0, "lead": "brass", "comp": "organ",
		"chords": [0, 0, 4, 4, 0, 0, 4, 0, 3, 3, 0, 0, 5, 4, 0, 4],
		"melody": ["4.2 7.1 6.1 7.2", "4.4 2.2", "1.2 3.1 2.1 3.2", "1.4 -1.2", "0.2 2.1 1.1 2.2", "4.2 7.2 9.2", "8.2 6.2 4.2", "7.4 r.2",
			"10.2 9.1 8.1 7.2", "5.4 3.2", "9.2 8.1 7.1 6.2", "7.4 4.2", "5.1 7.1 9.2 7.2", "6.1 8.1 10.2 8.2", "9.2 7.2 4.2", "4.1 3.1 2.1 1.1 -1.2"]},
	"hafen": {"bpm": 152, "root": 55, "scale": MAJOR, "beats": 3, "swing": 0.0, "lead": "accordion", "comp": "uke",
		"chords": [0, 0, 3, 0, 0, 5, 1, 4, 0, 0, 3, 0, 3, 4, 0, 0, 5, 5, 2, 2, 3, 0, 1, 4, 3, 3, 0, 5, 1, 4, 0, 0],
		"melody": ["4.2 2.2 4.2", "7.4 6.2", "5.2 3.2 5.2", "4.6", "4.2 2.2 4.2", "7.3 8.1 7.2", "5.2 3.2 1.2", "4.4 r.2",
			"4.2 2.2 4.2", "7.4 9.2", "8.2 7.2 5.2", "7.4 4.2", "5.2 7.2 5.2", "6.2 4.2 1.2", "0.6", "r.2 4.2 6.2",
			"7.4 9.2", "9.2 8.2 7.2", "6.4 8.2", "6.2 4.2 2.2", "5.3 6.1 7.2", "4.4 2.2", "3.2 5.2 3.2", "4.4 6.2",
			"8.4 7.2", "5.2 7.2 8.2", "9.3 8.1 7.2", "7.4 5.2", "8.2 5.2 3.2", "4.2 6.2 8.2", "7.6", "7.4 r.2"]},
	"hub": {"bpm": 96, "root": 60, "scale": MAJOR, "beats": 4, "swing": 0.18, "lead": "musicbox", "comp": "organ",
		"chords": [0, 3, 0, 4, 5, 3, 4, 0],
		"melody": ["2.2 4.1 2.1 0.2 r.2", "3.2 5.1 3.1 0.2 r.2", "2.1 4.1 7.2 6.1 4.1 2.2", "1.2 4.2 1.2 r.2",
			"5.2 7.1 5.1 2.2 5.2", "3.1 5.1 7.1 8.1 7.2 5.2", "6.1 5.1 4.1 1.1 3.2 1.2", "0.4 r.4"]},
}

var _notes := {}


func _initialize() -> void:
	var want := OS.get_cmdline_user_args()
	seed(3)
	for id: String in SONGS:
		if want.is_empty() or id in want:
			_song(id, SONGS[id])
	if want.is_empty() or "win" in want:
		_win()
	quit()


func _hz(s: Dictionary, step: int) -> float:
	var scale: Array = s.scale
	var octave := floori(step / 7.0)
	return 440.0 * pow(2.0, (int(s.root) + 12 * octave + int(scale[posmod(step, 7)]) - 69) / 12.0)


func _song(id: String, s: Dictionary) -> void:
	var eighth := 60.0 / float(s.bpm) / 2.0
	var bar := int(s.beats) * 2
	var chords: Array = s.chords
	var total := int(chords.size() * bar * eighth * RATE)
	var tracks: Array[PackedFloat32Array] = []
	for i in 4:
		var t := PackedFloat32Array()
		t.resize(total)
		tracks.append(t)
	var when := func(bar_no: int, e: float) -> float:
		var odd := fposmod(e, 2.0)
		var lag: float = float(s.swing) * (odd if odd <= 1.0 else 2.0 - odd)
		return (bar_no * bar + e + lag) * eighth
	for b in chords.size():
		var c: int = chords[b]
		# Bass: Grundton und Quinte im Wechsel
		for beat in int(s.beats):
			if int(s.beats) == 3 and beat > 0:
				continue
			var step := c - 14 if beat % 2 == 0 else c - 10
			_mix(tracks[0], when.call(b, beat * 2), _note("bass", _hz(s, step), eighth * 1.8), 0.5 if beat % 2 == 0 else 0.4)
		# Begleitung auf den leichten Schlägen
		for beat in int(s.beats):
			if beat == 0 and int(s.beats) == 3:
				continue
			for tone: int in [0, 2, 4]:
				var at: float = when.call(b, beat * 2 + (0 if int(s.beats) == 3 else 1))
				var step := c + tone
				_mix(tracks[0], at + tone * 0.006, _note(s.comp, _hz(s, step - (7 if step > 6 else 0)), eighth * 1.1), 0.13)
		# Melodie
		var e := 0.0
		for token: String in String((s.melody as Array)[b]).split(" "):
			var parts := token.split(".")
			var length := parts[1].to_float()
			if parts[0] != "r":
				_mix(tracks[1], when.call(b, e), _note(s.lead, _hz(s, parts[0].to_int() + 7), eighth * length * 0.95), 0.34)
			e += length
		# Schlagzeug
		for i in bar:
			var at: float = when.call(b, i)
			var waltz := int(s.beats) == 3
			if i == 0 or (not waltz and i == 4) or (not waltz and i == 3 and b % 2 == 1):
				_mix(tracks[2], at, _drum("kick"), 0.75)
			if (not waltz and i % 4 == 2) or (waltz and i in [2, 4]):
				_mix(tracks[2], at, _drum("snare"), 0.3 if waltz else 0.45)
			_mix(tracks[2], at, _drum("hat"), 0.16 if i % 2 == 0 else 0.24)
		if b % 8 == 7:
			for i in 4:
				_mix(tracks[2], when.call(b, bar - 2 + i * 0.5), _drum("snare"), 0.2 + i * 0.07)
		# Glitzer: schnelle Dreiklänge hoch oben
		for i in bar * 2:
			var tone: int = [0, 2, 4, 7, 9, 7, 4, 2][i % 8]
			_mix(tracks[3], (b * bar + i * 0.5) * eighth, _note("musicbox", _hz(s, c + tone + 14), eighth), 0.13)
	for i in 4:
		_save("%s_%d" % [id, i], tracks[i], true)


func _win() -> void:
	var s := {"root": 60, "scale": MAJOR}
	var t := PackedFloat32Array()
	t.resize(int(3.6 * RATE))
	var at := 0.0
	for n: Array in [[0, 0.14], [2, 0.14], [4, 0.14], [7, 0.28], [4, 0.14], [7, 0.9]]:
		for tone: int in [0, 2]:
			_mix(t, at, _note("brass", _hz(s, int(n[0]) + tone + 7), float(n[1]) * 1.1), 0.26)
		_mix(t, at, _note("bass", _hz(s, int(n[0]) - 7), float(n[1])), 0.4)
		at += float(n[1])
	for i in 10:
		_mix(t, 0.84 + i * 0.07, _note("musicbox", _hz(s, [0, 2, 4, 7, 9, 11, 14, 11, 9, 14][i] + 14), 0.4), 0.16)
	_save("win", t, false)


func _mix(track: PackedFloat32Array, at: float, note: PackedFloat32Array, gain: float) -> void:
	var start := int(at * RATE)
	var n := track.size()
	for i in note.size():
		track[(start + i) % n] += note[i] * gain # Ausklang läuft nahtlos in den Anfang


func _note(kind: String, f: float, length: float) -> PackedFloat32Array:
	var key := "%s%.1f_%.2f" % [kind, f, length]
	if _notes.has(key):
		return _notes[key]
	var tail: float = {"bass": 0.1, "uke": 0.35, "organ": 0.12, "whistle": 0.12, "marimba": 0.35, "brass": 0.1, "musicbox": 0.9, "accordion": 0.14}[kind]
	var out := PackedFloat32Array()
	out.resize(int((length + tail) * RATE))
	var w := TAU * f / RATE
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var hold := minf(t * 160.0, 1.0) * clampf((length + tail - t) / tail, 0.0, 1.0)
		var v := 0.0
		match kind:
			"bass":
				v = (sin(w * i) + 0.35 * sin(2.0 * w * i) + 0.12 * sin(3.0 * w * i)) * exp(-t * 3.2) * hold
			"uke":
				v = (sin(w * i) + 0.5 * sin(2.0 * w * i) * exp(-t * 7.0) + 0.3 * sin(3.0 * w * i) * exp(-t * 12.0) + 0.15 * sin(5.0 * w * i) * exp(-t * 20.0)) * exp(-t * 6.0) * hold
			"organ":
				v = (sin(w * i) + 0.4 * sin(2.0 * w * i) + 0.15 * sin(4.0 * w * i)) * 0.7 * exp(-t * 2.0) * hold
			"whistle":
				phase += w * (1.0 + 0.007 * sin(TAU * 5.5 * t) * minf(t * 5.0, 1.0))
				v = (sin(phase) + 0.12 * sin(2.0 * phase) + 0.05 * sin(3.0 * phase)) * minf(t * 40.0, 1.0) * hold * 0.85
			"marimba":
				v = (sin(w * i) + 0.35 * sin(3.98 * w * i) * exp(-t * 25.0) + 0.12 * sin(9.2 * w * i) * exp(-t * 50.0)) * exp(-t * 7.0) * hold * 1.2
			"brass":
				phase += w * (1.0 + 0.005 * sin(TAU * 5.0 * t) * minf(t * 3.0, 1.0))
				var bright := minf(t * 14.0, 1.0) * 0.5 + 0.25
				v = (sin(phase) + bright * sin(2.0 * phase) + bright * 0.7 * sin(3.0 * phase) + bright * 0.35 * sin(4.0 * phase)) * 0.55 * minf(t * 60.0, 1.0) * hold
			"accordion": # zwei leicht verstimmte Zungen
				phase += w
				for side: float in [0.9965, 1.0035]:
					var q := phase * side
					v += sin(q) + 0.5 * sin(2.0 * q) + 0.38 * sin(3.0 * q) + 0.2 * sin(4.0 * q) + 0.14 * sin(5.0 * q)
				v *= 0.24 * minf(t * 22.0, 1.0) * hold * (1.0 + 0.1 * sin(TAU * 4.6 * t))
			"musicbox":
				v = (sin(w * i) + 0.3 * sin(3.0 * w * i) * exp(-t * 9.0) + 0.15 * sin(5.4 * w * i) * exp(-t * 22.0)) * exp(-t * 5.0) * hold
		out[i] = v
	_notes[key] = out
	return out


func _drum(kind: String) -> PackedFloat32Array:
	if _notes.has(kind):
		return _notes[kind]
	var out := PackedFloat32Array()
	out.resize(int({"kick": 0.28, "snare": 0.2, "hat": 0.07}[kind] * RATE))
	var phase := 0.0
	var last := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var noise := randf_range(-1, 1)
		match kind:
			"kick":
				phase += TAU * (48.0 + 110.0 * exp(-t * 32.0)) / RATE
				out[i] = sin(phase) * exp(-t * 14.0)
			"snare":
				out[i] = (noise * 0.6 + sin(TAU * 190.0 * t) * 0.4 * exp(-t * 20.0)) * exp(-t * 22.0)
			"hat":
				out[i] = (noise - last) * 0.6 * exp(-t * 70.0)
		last = noise
	_notes[kind] = out
	return out


func _save(file: String, samples: PackedFloat32Array, looped: bool) -> void:
	var top := 0.0
	for v in samples:
		top = maxf(top, absf(v))
	var gain := minf(0.95 / maxf(top, 0.01), 1.0)
	var pcm := PackedByteArray()
	pcm.resize(samples.size() * 2)
	for i in samples.size():
		pcm.encode_s16(i * 2, int(samples[i] * gain * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = pcm
	var tmp := OS.get_user_data_dir().path_join("bake_%s.wav" % file)
	w.save_to_wav(tmp)
	var packed := AudioStreamWAV.load_from_file(tmp, {"compress/mode": 2})
	packed.loop_mode = AudioStreamWAV.LOOP_FORWARD if looped else AudioStreamWAV.LOOP_DISABLED
	packed.loop_begin = 0
	packed.loop_end = samples.size()
	DirAccess.remove_absolute(tmp)
	var err := ResourceSaver.save(packed, "res://audio/%s.res" % file, ResourceSaver.FLAG_COMPRESS)
	print("%s: %.1f s, Spitze %.2f, Schleife %d, Fehler %d" % [file, packed.get_length(), top, packed.loop_mode, err])
