class_name Schaerfe
extends Node
## Sicherheitsnetz für die Bildrate: Braucht die Grafikkarte länger als ein Bild bei 60 FPS erlaubt,
## sinkt die innere Auflösung in kleinen Stufen, das Ergebnis wird scharf hochgerechnet. Hat sie wieder
## Luft, geht es zurück auf voll. Anzeige und Schrift behalten immer die volle Auflösung.

const STEPS: Array[float] = [1.0, 0.92, 0.85, 0.78, 0.7]
const SLOW := 14.6 ## ms je Bild: darüber eine Stufe hinunter
const EASY := 12.6 ## ms, die nach dem Zurückgehen höchstens zu erwarten sind
const REACT := 0.4 ## s über SLOW, bis reagiert wird
const PATIENCE := 4.0 ## s mit Luft, bis es zurückgeht

static var on := true ## Testläufe schalten es ab, damit Bilder vergleichbar bleiben

var step := 0
var _ms := 8.0
var _bad := 0.0
var _good := 0.0
var _hold := 1.5 ## nach dem Laden und nach jedem Wechsel kurz abwarten


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _process(delta: float) -> void:
	delta = minf(delta / maxf(Engine.time_scale, 0.01), 0.1)
	if not on or WorldLook.quality < 1:
		return
	var now := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if now <= 0.0:
		return
	_ms = lerpf(_ms, now, 1.0 - exp(-8.0 * delta))
	_hold -= delta
	if _hold > 0.0:
		return
	_bad = _bad + delta if _ms > SLOW else 0.0
	var more := STEPS[step - 1] / STEPS[step] if step > 0 else 1.0
	_good = _good + delta if step > 0 and _ms * more * more < EASY else 0.0
	if _bad > REACT and step < STEPS.size() - 1:
		_set_step(step + (2 if _ms > SLOW * 1.35 and step < STEPS.size() - 2 else 1))
	elif _good > PATIENCE:
		_set_step(step - 1)


func _set_step(to: int) -> void:
	step = to
	_bad = 0.0
	_good = 0.0
	_hold = 0.8
	var view := get_viewport()
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if step > 0 else Viewport.SCALING_3D_MODE_BILINEAR
	view.fsr_sharpness = 0.3
	view.scaling_3d_scale = STEPS[step]


func _exit_tree() -> void:
	if step > 0:
		_set_step(0)
