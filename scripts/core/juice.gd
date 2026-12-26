extends Node
## Autoload "Juice": Trefferpausen, Kamerawackeln und Vibration.

const FREEZE_SCALE := 0.05

var shake := 0.0
var shake_scale := 1.0 ## Option „reduziertes Kamerawackeln“
var _freeze := 0.0
var _pace := 1.0 ## Zeitlupe, zu der nach einer Trefferpause zurückgekehrt wird


func _process(delta: float) -> void:
	var real := delta / Engine.time_scale
	shake = move_toward(shake, 0.0, real * 1.4)
	if _freeze > 0.0:
		_freeze -= real
		if _freeze <= 0.0:
			Engine.time_scale = _pace


func freeze(seconds: float) -> void:
	_freeze = maxf(_freeze, seconds)
	Engine.time_scale = FREEZE_SCALE


## Zeitlupe; 1 = normal. Verträgt sich mit Trefferpausen.
func pace(scale: float) -> void:
	_pace = scale
	if _freeze <= 0.0:
		Engine.time_scale = scale


func add_shake(amount: float) -> void:
	shake = maxf(shake, amount)


func rumble(weak: float, strong: float, seconds: float) -> void:
	if Controls.gamepad:
		for pad in Input.get_connected_joypads():
			Input.start_joy_vibration(pad, weak, strong, seconds)
