class_name Gummidrop
extends Node3D
## Hüpft auf Klecks zu. Jede Landung schickt eine kleine Welle los, die Klecks reiten kann.
## Klecks' eigene Wellen werfen ihn hoch, Schneebesen und Stampfer erwischen ihn direkt.

signal popped(pos: Vector3)

const HOP_EVERY := 2.4
const WAVE := 0.75

var island: JellyIsland
var tossed := false
var _vy := 0.0
var _air := false
var _timer := 1.2
var _dir := Vector3.ZERO
var _fling := 3.6
var _body: Node3D


func _init(on: JellyIsland = null, wait := 1.2) -> void:
	island = on
	_timer = wait


func _ready() -> void:
	add_to_group("enemy")
	_body = Node3D.new()
	add_child(_body)
	var skin := Kit.mat(Color(0.3, 0.1, 0.85), 0.15, 1.0)
	skin.backlight_enabled = true
	skin.backlight = Color(0.3, 0.1, 0.7)
	var white := Kit.mat(Color.WHITE, 0.2)
	var dark := Kit.mat(Color(0.05, 0.03, 0.1), 0.1)
	Kit.part(_body, Kit.sphere(0.6), skin, Vector3(0, 0.5, 0), Vector3(1.1, 1, 1.1))
	Kit.part(_body, Kit.sphere(0.36), skin, Vector3(0, 1.02, 0), Vector3(1, 0.9, 1))
	for x: float in [-1.0, 1.0]:
		Kit.part(_body, Kit.sphere(0.16), white, Vector3(x * 0.2, 0.75, 0.5))
		Kit.part(_body, Kit.sphere(0.08), dark, Vector3(x * 0.18, 0.75, 0.63))
		var brow := Kit.part(_body, Kit.capsule(0.045, 0.3), dark, Vector3(x * 0.2, 0.97, 0.52))
		brow.rotation.z = PI / 2 + x * 0.45


func _physics_process(delta: float) -> void:
	var player := Player.current
	if player == null:
		return
	if _air:
		_vy -= 24.0 * delta
		global_position += (_dir * _fling + Vector3.UP * _vy) * delta
		if tossed:
			_body.rotation.x += 11.0 * delta
		var inside := island.edge_distance(global_position) > 0.0
		if global_position.y < Tuning.SEA_Y or (inside and _vy < 0.0 and global_position.y <= island.height(global_position)):
			_air = false
			if tossed:
				_pop()
				return
			Waves.add(global_position, WAVE, false)
			Sfx.play("land", 0.7, -16.0)
			_body.scale = Vector3(1.35, 0.6, 1.35)
	else:
		global_position.y = island.height(global_position)
		if Waves.lift(global_position.x, global_position.z, island.global_position.y, true) > 0.45:
			toss()
			return
		_timer -= delta
		if _timer < 0.35: # Ankündigung: duckt sich vor dem Sprung
			_body.scale = _body.scale.lerp(Vector3(1.25, 0.7, 1.25), 1.0 - exp(-14.0 * delta))
		if _timer <= 0.0:
			_timer = HOP_EVERY
			_hop(player)
	if _air or _timer >= 0.35:
		_body.scale = _body.scale.lerp(Vector3.ONE, 1.0 - exp(-7.0 * delta))

	var d := player.global_position - global_position
	if not tossed and not player.dead and Vector2(d.x, d.z).length() < 1.05 and absf(d.y) < 1.3:
		if d.y > 0.6 and player.velocity.y < 0.0:
			player.bounce(12.0)
			_pop()
		elif player.whirl_left <= 0.0:
			player.hurt(global_position)


func _hop(player: Player) -> void:
	var to := player.global_position - global_position
	to.y = 0
	_dir = to.normalized() if to.length() < 15.0 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	if island.edge_distance(global_position + _dir * 4.0) < 1.5:
		_dir = (island.global_position - global_position).normalized()
	_dir.y = 0
	_fling = 3.6
	_body.rotation.y = atan2(_dir.x, _dir.z)
	_vy = 7.0
	_air = true


func toss(up := 12.5, dir := Vector3.ZERO, fling := 0.0) -> void:
	tossed = true
	_air = true
	_dir = dir
	_fling = fling
	_vy = up
	Sfx.play("jump", 0.6)


func whirled(from: Vector3) -> void:
	if tossed:
		return
	var away := global_position - from
	away.y = 0
	toss(7.0, away.normalized(), 11.0)
	Juice.freeze(0.06)
	Juice.add_shake(0.2)


func stomped_at(pos: Vector3) -> void:
	if not tossed and pos.distance_to(global_position) < 1.8:
		_pop()


func _pop() -> void:
	if is_queued_for_deletion():
		return
	Kit.burst(get_parent(), global_position + Vector3.UP * 0.6, Color(0.5, 0.3, 1.0), 34, 9.0, 0.16)
	Sfx.play("pop", 1.0, -3.0)
	Juice.freeze(0.04)
	popped.emit(global_position)
	queue_free()
