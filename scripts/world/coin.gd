class_name Coin
extends Node3D
## Goldtaler. Reitet auf Gelee mit (on gesetzt) oder schwebt frei; der Wirbel zieht ihn an.

const STREAK_TIME := 0.9
const SCALE := [0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17, 19, 21, 23, 24] # Dur-Tonleiter in Halbtönen

static var _streak := 0
static var _last := -10.0
static var _count := 0

var on: Walkable
var _pull := 0.0
var _turn := 0
var _model: MeshInstance3D


func _init(surface: Walkable = null) -> void:
	on = surface
	_count += 1
	_turn = _count % 4


func _ready() -> void:
	var disc := Kit.cached("coin", func() -> Mesh:
		# Geprägter Taler: Rand, Mulde, Stern in der Mitte
		return Kit.surface(40, 16, func(u: float, v: float) -> Vector3:
			var a := -u * TAU
			var s := v * PI
			var r := pow(sin(s), 0.55)
			var side := signf(cos(s))
			var face := 0.075 if r > 0.8 else (0.04 + 0.05 * smoothstep(0.06, -0.04, r - 0.34 - 0.13 * cos(a * 5.0 - PI / 2 * 5.0)))
			return Vector3(cos(a) * r * 0.4, sin(a) * r * 0.4, side * face * smoothstep(0.0, 0.35, absf(cos(s))))))
	_model = Kit.part(self, disc, _gold())
	rotation.y = (position.x + position.z) * 0.35


static func _gold() -> Material:
	if not Kit._models.has("gold"):
		var m := Kit.mat(Color(1.0, 0.62, 0.06), 0.24, 0.6, 0.55)
		m.emission_enabled = true
		m.emission = Color(0.5, 0.22, 0.0)
		Kit._models["gold"] = m
	return Kit._models["gold"]


func _physics_process(delta: float) -> void:
	var player := Player.current
	if player == null:
		return
	var target := player.global_position + Vector3.UP * 0.8
	var dist := global_position.distance_to(target)
	if dist > 22.0 and _pull <= 0.0: # weit weg reicht jeder vierte Schritt
		if (Engine.get_physics_frames() + _turn) % 4 != 0 or dist > 80.0:
			return
		delta *= 4.0
	rotation.y += 3.0 * delta
	if player.dead:
		return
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
