class_name Schaerfe
extends Node
## Sicherheitsnetz für die Bildrate: Braucht die Grafikkarte länger als ein Bild bei 60 FPS erlaubt,
## fallen zuerst Dinge weg, die man im Spiel kaum bemerkt (Unschärfe in der Ferne, weiche Eckenschatten, teure
## Kantenglättung). Erst danach sinkt die innere Auflösung, das Ergebnis wird scharf hochgerechnet. Laptops drosseln
## ihre Grafikkarte zeitweise auf die Hälfte. Hat sie wieder Luft, geht es zurück auf voll. Anzeige und Schrift behalten immer die volle Auflösung.

const STEPS := [ ## innere Auflösung, Ausstattung (3 voll, 2 ohne Unschärfe, 1 auch ohne Eckenschatten, 0 auch SMAA statt MSAA), gemessene Kosten (tests: b06-sparen-1)
	[1.0, 3, 1.0], [1.0, 2, 0.95], [1.0, 1, 0.81], [1.0, 0, 0.65], [0.85, 0, 0.58], [0.75, 0, 0.5], [0.66, 0, 0.45], [0.58, 0, 0.4], [0.5, 0, 0.34]]
const SLOW := 14.6 ## ms je Bild: darüber eine Stufe hinunter
const EASY := 12.6 ## ms, die nach dem Zurückgehen höchstens zu erwarten sind
const REACT := 0.4 ## s über SLOW, bis reagiert wird
const PATIENCE := 4.0 ## s mit Luft, bis es zurückgeht

static var on := true ## Testläufe schalten es ab, damit Bilder vergleichbar bleiben
static var last := 0 ## Stufe beim Verlassen der letzten Szene: Damit geht es weiter, statt wieder zu ruckeln

var step := 0
var _ms := 8.0
var _bad := 0.0
var _good := 0.0
var _hold := 1.5 ## nach dem Laden und nach jedem Wechsel kurz abwarten
var _quality := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _process(delta: float) -> void:
	delta = minf(delta / maxf(Engine.time_scale, 0.01), 0.1)
	if not on:
		return
	if WorldLook.quality < 1: # „Niedrig“ hat schon alles Teure abgeschaltet
		if step > 0:
			step = 0
			get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		_quality = 0
		return
	if WorldLook.quality != _quality: # Start oder in den Optionen umgestellt
		_set_step(last if _quality < 0 else 0)
		_quality = WorldLook.quality
	var now := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if now <= 0.0:
		return
	_ms = lerpf(_ms, now, 1.0 - exp(-8.0 * delta))
	_hold -= delta
	if _hold > 0.0:
		return
	_bad = _bad + delta if _ms > SLOW else 0.0
	_good = _good + delta if step > 0 and _expect(step - 1) < EASY else 0.0
	if _bad > REACT and step < STEPS.size() - 1:
		var to := step + 1
		while to < STEPS.size() - 1 and _expect(to) > SLOW - 0.8:
			to += 1
		_set_step(to)
	elif _good > PATIENCE:
		_set_step(step - 1)


## ms je Bild, die auf dieser Stufe zu erwarten sind
func _expect(to: int) -> float:
	return _ms * float(STEPS[to][2]) / float(STEPS[step][2])


func _set_step(to: int) -> void:
	var gear: int = STEPS[to][1]
	if gear != int(STEPS[step][1]):
		for look: WorldLook in get_tree().get_nodes_in_group("world_look"):
			look.save_power(gear)
	step = to
	_bad = 0.0
	_good = 0.0
	_hold = 0.8
	var view := get_viewport()
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if step > 0 else Viewport.SCALING_3D_MODE_BILINEAR
	view.fsr_sharpness = 0.3
	view.scaling_3d_scale = STEPS[step][0]


func _exit_tree() -> void:
	last = step
	if step > 0:
		_set_step(0)
