extends Node
## Autoload "Music": spielt die Musik aus audio/.
##
## Alte Stücke (tools/bake_music.gd) haben vier gleich lange Spuren:
##   0 Bass und Begleitung (immer), 1 Melodie, 2 Schlagzeug (Gefahr, Tempo), 3 Glitzer (Surfen, Wellensprung)
## Die Stücke des Puddingbeckens (tools/klang) haben beliebig viele Spuren, siehe PIECES. Sie laufen immer
## taktgleich, nur ihre Lautstärke ändert sich; Tauchen blendet so ohne Bruch zur Unterwasserfassung.
## Uhr: song_time(), beat() und bpm folgen dem hörbaren Ton, damit Fontänen und Taler im Takt sind.

const TRACKS := 4
const SILENT := -60.0
const FOLDER := "res://audio/becken/"
const FADE := 1.0 ## Überblenden zwischen zwei Stücken in s
const OLD_BPM := {"wiese": 122.0, "pudding": 104.0, "sirup": 138.0, "boss": 176.0, "hafen": 152.0, "hub": 96.0}

## Je Stück: Spur -> wann sie klingt (mehrere Bedingungen gelten zusammen).
##   immer; trocken/nass (über und unter Wasser); lauf (in Bewegung); gefahr (Gegner, Tempo); glanz (Surfen, excite)
##   ab2 = ab Stufe 2, nur1 = nur in Stufe 1, siehe stage(); gesang = Melodie, siehe sing()
## restart: bei diesen Stufen beginnt das Stück von vorn. snap: Stufen wechseln schlagartig.
const PIECES := {
	"becken": {"tracks": {"oben": "trocken", "unten": "nass", "lauf": "lauf trocken", "gefahr": "gefahr", "glanz": "glanz"}},
	"becken_strom": {"tracks": {"oben": "trocken", "unten": "nass", "jagd": "ab2"}},
	"becken_konditorei": {"tracks": {"grund": "immer", "glas": "lauf", "turm": "ab2"}},
	"becken_krawall": {"tracks": {"stufe1": "immer", "stufe2": "ab2", "stufe3": "ab3"}},
	"becken_bauch": {"tracks": {"grund": "immer", "perlen": "lauf", "gesang": "immer"}},
	"becken_walritt": {"tracks": {"melodie": "gesang", "begleitung": "immer", "glanz": "glanz"}},
	"becken_sprung": {"tracks": {"anlauf": "nur1", "gefroren": "ab2", "klettern": "ab3"}, "restart": [3], "snap": true},
	"becken_boss": {"tracks": {"stufe1": "immer", "stufe2": "ab2", "stufe3": "ab3"}},
	"becken_strudel": {"tracks": {"": "immer"}},
}

var song := ""
var levels := PackedFloat32Array([0, 0, 0, 0]) ## Ziel-Lautstärke je Spur, 0..1; lesen auch die Tests
var bpm := 120.0
var beats := 4 ## Schläge je Takt
var length := 0.0 ## Länge des Stücks in s (0 bei alten Stücken)

var _player: AudioStreamPlayer
var _jingle: AudioStreamPlayer
var _now := PackedFloat32Array([0, 0, 0, 0])
var _excited := 0.0
var _hush := 0.0
var _hush_to := 0.12
var _ducked := 0.0
var _muffled := false
var _under := false
var _filter := AudioEffectLowPassFilter.new()

var _deck: Deck ## das laufende neue Stück
var _leaving: Array[Deck] = [] ## blenden gerade aus
var _old_gain := 1.0 ## alte Stücke beim Wechsel zu einem neuen
var _stage := 1
var _danger := false
var _fast := false
var _moving := false
var _singing := -1.0 ## < 0: die Melodie klingt durchgehend
var _dim := 1.0
var _clock := 0.0
var _clock_step := 0.0 ## dieselbe Uhr für Physikschritte
var _data := {}
var _waiting := false ## Spuren werden noch geladen
var _streams := {}
var _ahead: Array[String] = [] ## wird nach und nach im Hintergrund geladen
var _deaf := false ## ohne Tonausgabe (Tests) zählt die Uhr die Spielzeit


## Ein laufendes Stück mit einem Spieler je Spur.
class Deck:
	var id := ""
	var players: Array[AudioStreamPlayer] = []
	var rules: Array[PackedStringArray] = []
	var now := PackedFloat32Array()
	var gain := 0.0
	var goal := 1.0
	var speed := 20.0 ## 1/s
	var last := 0.0
	var laps := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -90 # die Uhr geht vor allem, was nach ihr tanzt
	_deaf = AudioServer.get_driver_name() == "Dummy"
	_player = AudioStreamPlayer.new()
	_player.bus = "Musik"
	_filter.cutoff_hz = 20000.0
	_filter.resonance = 0.3
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Musik"), _filter)
	add_child(_player)
	_jingle = AudioStreamPlayer.new()
	_jingle.bus = "Musik"
	add_child(_jingle)


func play(id: String) -> void:
	if PIECES.has(id):
		_play_piece(id)
		return
	if song == id and _player.playing:
		return
	_leave_deck(FADE)
	_waiting = false
	_old_gain = 1.0
	song = id
	bpm = OLD_BPM.get(id, 120.0)
	beats = 3 if id in ["boss", "hafen"] else 4
	length = 0.0
	_reset_clock()
	_data = {}
	_under = false
	var sync := AudioStreamSynchronized.new()
	sync.stream_count = TRACKS
	for i in TRACKS:
		sync.set_sync_stream(i, load("res://audio/%s_%d.res" % [id, i]))
		sync.set_sync_stream_volume(i, SILENT)
	_player.stream = sync
	_now = PackedFloat32Array([0, 0, 0, 0])
	levels = PackedFloat32Array([1, 1, 0, 0])
	_player.play()


func stop() -> void:
	song = ""
	_player.stop()
	_jingle.stop()
	_waiting = false
	_leave_deck(0.0)
	_ahead.clear()


## Vom Level jeden Schritt gesetzt.
func mood(danger: bool, fast: bool, moving: bool) -> void:
	_danger = danger
	_fast = fast
	_moving = moving
	if _deck or _waiting:
		return
	levels = PackedFloat32Array([1.0, 1.0 if moving or danger else 0.45, 1.0 if danger or fast else 0.0, 1.0 if fast or _excited > 0.0 else 0.0])


## Glitzerspur für kurze Zeit, z. B. nach einem Wellensprung.
func excite(seconds: float) -> void:
	_excited = maxf(_excited, seconds)


func muffle(on: bool) -> void:
	_muffled = on


## Unter Wasser: Stücke mit eigener Unterwasserfassung blenden um, alle anderen klingen gedämpft.
func dive(on: bool) -> void:
	_under = on


func is_under() -> bool:
	return _under


func jingle(id: String) -> void:
	if id.begins_with("becken_"):
		_jingle.stream = load(FOLDER + id + ".res")
		_hush = _jingle.stream.get_length() - 0.9
		_hush_to = 0.3
	else:
		_hush = 4.0
		_hush_to = 0.12
		_jingle.stream = load("res://audio/%s.res" % id)
	_jingle.play()


# --- Stücke des Puddingbeckens ---

## Stufe eines Stücks (1, 2, 3): Kampfwellen, Bossphasen, Uhrturm, Kugeljagd, eingefrorener Sprung.
func stage(n: int) -> void:
	if n == _stage:
		return
	_stage = n
	if _deck and n in (PIECES[song] as Dictionary).get("restart", []):
		_leave_deck(0.25)
		_start_deck(song, 0.25)


## Das laufende Stück ab dieser Stelle in s neu beginnen, z. B. wenn der Walritt am Rückkehrpunkt weitergeht.
func restart(at := 0.0) -> void:
	if _deck:
		_leave_deck(0.25)
		_start_deck(song, 0.25, at)


## Musik für eine Szene leiser.
func duck(seconds: float) -> void:
	_ducked = maxf(_ducked, seconds)


## Walritt: Ab dem ersten Aufruf klingt die Melodie nur noch für diese Zeit auf. Je Taler mit der Länge
## seiner Note aufrufen, dann spielt die Melodie, wer alle nimmt. sing(0) am Anfang stellt darauf um.
func sing(seconds: float) -> void:
	_singing = maxf(_singing, seconds)


## Zeit im Stück in s, passend zu dem, was man gerade hört; läuft über Wiederholungen weiter und
## hält in der Pause an. In Physikschritten steigt sie gleichmäßig von Schritt zu Schritt.
func song_time() -> float:
	return _clock_step if Engine.is_in_physics_frame() else _clock


## Schläge seit Beginn, z. B. fposmod(Music.beat(), Music.beats) für den Platz im Takt.
func beat() -> float:
	return song_time() * bpm / 60.0


## Melodie eines Stücks: je Note [Zeit in s, Tonhöhe als MIDI, Länge in s]. Nur "becken_walritt" hat eine.
func notes(id: String) -> Array:
	return _read(id).get("notes", [])


## Passender Ton zum Akkord, der gerade klingt (MIDI ab C4): step 0, 1, 2 … steigt durch die Akkordtöne.
func tone(step: int) -> int:
	var tones: Array = [0, 4, 7]
	var chords: Array = _data.get("chords", [])
	var at := fposmod(song_time(), length) if length > 0.0 else 0.0
	for c: Array in chords:
		if float(c[0]) > at + 0.05:
			break
		tones = c[2]
	var sorted := tones.map(func(v: Variant) -> int: return int(v))
	sorted.sort()
	return 60 + int(sorted[posmod(step, sorted.size())]) + 12 * floori(float(step) / sorted.size())


## Spuren schon im Hintergrund laden, damit der Wechsel später nicht stockt.
func prepare(id: String) -> void:
	if not id in _ahead:
		_ahead.append(id)


func _files(id: String) -> PackedStringArray:
	var list := PackedStringArray()
	for track: String in PIECES[id].tracks:
		list.append(FOLDER + (id + "_" + track if track else id) + ".res")
	return list


func _read(id: String) -> Dictionary:
	var json := load(FOLDER + id + ".json") as JSON
	return json.data if json else {}


func _play_piece(id: String) -> void:
	if song == id and (_waiting or _deck and _deck.players[0].playing):
		return
	song = id
	_stage = 1
	_singing = -1.0
	_data = _read(id)
	bpm = _data.bpm
	beats = int(_data.beats)
	length = _data.length
	_reset_clock()
	var ready := true
	for path in _files(id):
		if not _streams.has(path):
			if _deaf:
				_streams[path] = load(path)
			else:
				ready = false
				ResourceLoader.load_threaded_request(path)
	_waiting = not ready
	if ready:
		_begin_piece()
	for other: String in PIECES: # die nächsten Stücke des Levels schon holen
		if not _deaf:
			prepare(other)


func _begin_piece() -> void:
	_waiting = false
	var change := _deck != null or _player.playing
	_leave_deck(FADE)
	_start_deck(song, FADE if change else 0.05)


func _start_deck(id: String, fade: float, at := 0.0) -> void:
	var d := Deck.new()
	d.id = id
	d.speed = 1.0 / maxf(fade, 0.01)
	var tracks: Dictionary = PIECES[id].tracks
	for path in _files(id):
		var p := AudioStreamPlayer.new()
		p.stream = _streams[path]
		p.bus = "Musik"
		p.volume_db = -80.0
		add_child(p)
		d.players.append(p)
	for rule: String in tracks.values():
		d.rules.append(rule.split(" "))
	_deck = d
	_reset_clock()
	_clock = at
	_clock_step = at
	d.last = at
	levels = PackedFloat32Array()
	for rule in d.rules:
		levels.append(_want(rule))
	d.now = levels.duplicate()
	AudioServer.lock() # alle Spuren im selben Mischschritt beginnen
	for p in d.players:
		p.play(at)
	AudioServer.unlock()


func _leave_deck(fade: float) -> void:
	if _deck == null:
		return
	_deck.goal = 0.0
	_deck.speed = 1.0 / maxf(fade, 0.01)
	if fade <= 0.0:
		_free_deck(_deck)
	else:
		_leaving.append(_deck)
	_deck = null


func _free_deck(d: Deck) -> void:
	for p in d.players:
		p.stop()
		p.queue_free()
	d.players.clear()


func _reset_clock() -> void:
	_clock = 0.0
	_clock_step = 0.0


func _want(rule: PackedStringArray) -> float:
	var v := 1.0
	for word in rule:
		match word:
			"trocken": v *= 0.0 if _under else 1.0
			"nass": v *= 1.0 if _under else 0.0
			"lauf": v *= 1.0 if _moving or _danger or _fast else 0.25
			"gefahr": v *= 1.0 if _danger or _fast else 0.0
			"glanz": v *= 1.0 if _fast or _excited > 0.0 else 0.0
			"gesang": v *= 1.0 if _singing != 0.0 else 0.0
			_:
				if word.begins_with("ab"):
					v *= 1.0 if _stage >= int(word.substr(2)) else 0.0
				elif word.begins_with("nur"):
					v *= 1.0 if _stage == int(word.substr(3)) else 0.0
	return v


## Wo der Ton hörbar ist: Stelle im Stück, seit dem letzten Mischen vergangene Zeit, Weg bis zum Lautsprecher.
func _heard() -> float:
	var at := _deck.players[0].get_playback_position()
	if at < _deck.last - length * 0.5:
		_deck.laps += 1.0
	_deck.last = at
	return _deck.laps * length + at + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


## Uhr weiterdrehen: gleichmäßig mit der echten Zeit, dabei sanft zum gehörten Ton gezogen.
func _tick(t: float, delta: float) -> float:
	var real := delta / maxf(Engine.time_scale, 0.01)
	t += real
	if _deaf or _deck == null or not _deck.players[0].playing:
		return t
	var off := _heard() - t
	return maxf(t + off, 0.0) if absf(off) > 0.08 else t + off * minf(real * 5.0, 1.0)


func _physics_process(delta: float) -> void:
	if not (get_tree().paused or _waiting or song.is_empty()):
		_clock_step = _tick(_clock_step, delta)


func _process(delta: float) -> void:
	var gentle: bool = _deck != null and (PIECES[song].tracks as Dictionary).values().any(func(r: String) -> bool: return "nass" in r)
	_filter.cutoff_hz = lerpf(_filter.cutoff_hz, 1100.0 if _under and not gentle else 20000.0, 1.0 - exp(-4.0 * delta))
	_excited = maxf(_excited - delta, 0.0)
	_hush = maxf(_hush - delta, 0.0)
	_ducked = maxf(_ducked - delta, 0.0)
	if _singing > 0.0:
		_singing = maxf(_singing - delta, 0.0)
	_load_ahead()
	_run_decks(delta)
	if not _player.playing:
		return
	if song in PIECES and not _waiting:
		_old_gain = move_toward(_old_gain, 0.0, delta / FADE)
		if _old_gain <= 0.0:
			_player.stop()
			return
	var sync := _player.stream as AudioStreamSynchronized
	if _deck == null and not _waiting:
		for i in TRACKS:
			_now[i] = move_toward(_now[i], levels[i], delta * (3.0 if levels[i] > _now[i] else 0.8))
			sync.set_sync_stream_volume(i, linear_to_db(maxf(_now[i], 0.001)))
	var quiet := _hush_to if _hush > 0.0 else (0.35 if _muffled or _ducked > 0.0 else 1.0)
	_player.volume_db = move_toward(_player.volume_db, linear_to_db(quiet * maxf(_old_gain, 0.001)) - 8.0, delta * 60.0)


func _run_decks(delta: float) -> void:
	var paused := get_tree().paused
	if not (paused or _waiting or song.is_empty()):
		_clock = _tick(_clock, delta)
	if _deck and _deck.players[0].stream_paused != paused:
		AudioServer.lock()
		for p in _deck.players:
			p.stream_paused = paused
		AudioServer.unlock()
	if _deck and not paused:
		var snap: bool = PIECES[song].get("snap", false)
		for i in levels.size():
			levels[i] = _want(_deck.rules[i])
			var speed := 8.0 if snap or _singing >= 0.0 and "gesang" in _deck.rules[i] else (3.0 if levels[i] > _deck.now[i] else 1.4)
			_deck.now[i] = move_toward(_deck.now[i], levels[i], delta * speed)
	var quiet := _hush_to if _hush > 0.0 else (0.35 if _muffled or _ducked > 0.0 else 1.0)
	_dim = move_toward(_dim, quiet, delta * 3.0)
	for d: Deck in _leaving + ([_deck] if _deck else []):
		d.gain = move_toward(d.gain, d.goal, delta * d.speed)
		for i in d.players.size():
			# Sinuskurve: beim Überblenden zweier Fassungen bleibt die Lautstärke gleich
			d.players[i].volume_db = linear_to_db(maxf(sin(d.now[i] * PI / 2.0) * sin(d.gain * PI / 2.0) * _dim, 0.0001))
	for d in _leaving.duplicate():
		if d.gain <= 0.0:
			_free_deck(d)
			_leaving.erase(d)


## Im Hintergrund laden, ein Stück nach dem anderen; das erwartete Stück beginnt, sobald alles da ist.
func _load_ahead() -> void:
	if _deaf:
		return
	if _waiting:
		if _fetch(song):
			_begin_piece()
	elif not _ahead.is_empty() and _fetch(_ahead[0]):
		_ahead.pop_front()


func _fetch(id: String) -> bool:
	var done := true
	for path in _files(id):
		if _streams.has(path):
			continue
		match ResourceLoader.load_threaded_get_status(path):
			ResourceLoader.THREAD_LOAD_LOADED: _streams[path] = ResourceLoader.load_threaded_get(path)
			ResourceLoader.THREAD_LOAD_IN_PROGRESS: done = false
			_:
				ResourceLoader.load_threaded_request(path)
				done = false
	return done
