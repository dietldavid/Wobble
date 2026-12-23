extends Node
## Autoload "Music": spielt die Stücke aus audio/ (erzeugt von tools/bake_music.gd).
## Jedes Stück hat vier gleich lange Spuren, die je nach Situation dazukommen:
##   0 Bass und Begleitung (immer), 1 Melodie, 2 Schlagzeug (Gefahr, Tempo), 3 Glitzer (Surfen, Wellensprung)

const TRACKS := 4
const SILENT := -60.0

var song := ""
var levels := PackedFloat32Array([0, 0, 0, 0]) ## Ziel-Lautstärke je Spur, 0..1; lesen auch die Tests

var _player: AudioStreamPlayer
var _jingle: AudioStreamPlayer
var _now := PackedFloat32Array([0, 0, 0, 0])
var _excited := 0.0
var _hush := 0.0
var _muffled := false
var _under := false
var _filter := AudioEffectLowPassFilter.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	if song == id and _player.playing:
		return
	song = id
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


## Vom Level jeden Schritt gesetzt.
func mood(danger: bool, fast: bool, moving: bool) -> void:
	levels = PackedFloat32Array([1.0, 1.0 if moving or danger else 0.45, 1.0 if danger or fast else 0.0, 1.0 if fast or _excited > 0.0 else 0.0])


## Glitzerspur für kurze Zeit, z. B. nach einem Wellensprung.
func excite(seconds: float) -> void:
	_excited = maxf(_excited, seconds)


func muffle(on: bool) -> void:
	_muffled = on


## Unter Wasser klingt die Musik gedämpft.
func dive(on: bool) -> void:
	_under = on


func jingle(id: String) -> void:
	_hush = 4.0
	_jingle.stream = load("res://audio/%s.res" % id)
	_jingle.play()


func _process(delta: float) -> void:
	_filter.cutoff_hz = lerpf(_filter.cutoff_hz, 1100.0 if _under else 20000.0, 1.0 - exp(-4.0 * delta))
	_excited = maxf(_excited - delta, 0.0)
	_hush = maxf(_hush - delta, 0.0)
	if not _player.playing:
		return
	var sync := _player.stream as AudioStreamSynchronized
	for i in TRACKS:
		_now[i] = move_toward(_now[i], levels[i], delta * (3.0 if levels[i] > _now[i] else 0.8))
		sync.set_sync_stream_volume(i, linear_to_db(maxf(_now[i], 0.001)))
	var quiet := 0.12 if _hush > 0.0 else (0.35 if _muffled else 1.0)
	_player.volume_db = move_toward(_player.volume_db, linear_to_db(quiet) - 8.0, delta * 60.0)
