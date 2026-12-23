class_name Coin
extends Node3D
## Goldtaler. Reitet auf Gelee mit (on gesetzt) oder schwebt frei; der Wirbel zieht ihn an.

const STREAK_TIME := 0.9
const SCALE := [0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17, 19, 21, 23, 24] # Dur-Tonleiter in Halbtönen

static var _streak := 0
static var _last := -10.0

var on: Walkable
var _pull := 0.0
var _model: MeshInstance3D


func _init(surface: Walkable = null) -> void:
	on = surface


func _ready() -> void:
	_model = Kit.part(self, Kit.cyl(0.36, 0.36, 0.11), Kit.mat(Color(1.0, 0.6, 0.05), 0.22, 0.5, 0.7))
	_model.rotation.x = PI / 2
	var shine := Kit.mat(Color(1.0, 0.82, 0.25), 0.2, 0.5, 0.4)
	shine.emission_enabled = true
	shine.emission = Color(0.75, 0.42, 0.02)
	Kit.part(_model, Kit.cyl(0.24, 0.24, 0.15), shine)
	rotation.y = (global_position.x + global_position.z) * 0.35


func _physics_process(delta: float) -> void:
	rotation.y += 3.0 * delta
	var player := Player.current
	if player == null or player.dead:
		return
	var target := player.global_position + Vector3.UP * 0.8
	var dist := global_position.distance_to(target)
	var range_now := Tuning.WHIRL_MAGNET if player.whirl_left > 0.0 else 2.2
	if dist < range_now or _pull > 0.0:
		_pull += 48.0 * delta
		global_position = global_position.move_toward(target, _pull * delta)
	elif on:
		global_position.y = on.height(global_position) + 0.85
	if dist < 0.8:
		_streak = mini(_streak + 1, SCALE.size() - 1) if Waves.time - _last < STREAK_TIME else 0
		_last = Waves.time
		Sfx.play("coin", 0.75 * pow(2.0, SCALE[_streak] / 12.0), -12.0)
		Kit.burst(get_parent(), global_position, Color(1, 0.85, 0.35), 8, 4.0, 0.07)
		player.collect()
		queue_free()
