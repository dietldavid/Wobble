class_name Symbol
extends ColorRect
## Ein Zuckersymbol der Anzeige, siehe shaders/ui/symbol.gdshader.

enum { HERZ, TALER, HAUBE, GLAS }

const SHADER := preload("res://shaders/ui/symbol.gdshader")

var full := 1.0 ## Ziel; die Anzeige gleitet dorthin
var spin := 0.0 ## Taler: restlicher Schwung (rad/s)
var beat := false ## klopft wie ein Herz (letztes Leben)
var _full := 1.0
var _angle := 0.0
var _mat := ShaderMaterial.new()
var _tween: Tween


func _init(art: int, side: float, tone := Color(1.0, 0.16, 0.38), filled := 1.0) -> void:
	_mat.shader = SHADER
	_mat.set_shader_parameter("art", art)
	_mat.set_shader_parameter("ton", tone)
	material = _mat
	custom_minimum_size = Vector2.ONE * side
	size = custom_minimum_size
	pivot_offset = size / 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	full = filled
	_full = filled
	_mat.set_shader_parameter("voll", filled)


func _process(delta: float) -> void:
	if not is_equal_approx(_full, full):
		_full = move_toward(_full, full, delta * maxf(absf(full - _full) * 9.0, 0.4))
		_mat.set_shader_parameter("voll", _full)
	if spin > 0.0:
		_angle += spin * delta
		spin = maxf(spin - delta * 16.0, 0.0)
		if spin == 0.0:
			_angle = 0.0
		_mat.set_shader_parameter("dreh", _angle)
	if beat and (_tween == null or not _tween.is_running()):
		var t := fmod(Time.get_ticks_msec() / 1000.0, 0.95)
		scale = Vector2.ONE * (1.0 + 0.2 * exp(-pow((t - 0.12) * 14.0, 2.0)) + 0.13 * exp(-pow((t - 0.36) * 14.0, 2.0)))


func tone(c: Color) -> void:
	_mat.set_shader_parameter("ton", c)


func glow(k: float) -> void:
	_mat.set_shader_parameter("blitz", k)


## Hüpft auf und leuchtet kurz.
func pop(much := 1.35, flash := 0.8) -> void:
	if _tween:
		_tween.kill()
	scale = Vector2.ONE * much
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(glow, flash, 0.0, 0.3)


## Zittert, wenn etwas wehtut.
func shiver() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	for i in 6:
		_tween.tween_property(self, "rotation", 0.32 * (1 - i % 2 * 2) * (1.0 - i / 6.0), 0.05)
	_tween.tween_property(self, "rotation", 0.0, 0.05)
