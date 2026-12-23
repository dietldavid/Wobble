class_name Enemy
extends Node3D
## Gummidrop: hüpft auf den Spieler zu, seine Landung schickt eine kleine Welle los.
## Eine Welle des Spielers wirft ihn hoch, bei der Landung zerplatzt er.

signal popped(pos: Vector3)

const HOP_EVERY := 2.4

var island: JellyIsland
var tossed := false
var _vy := 0.0
var _air := false
var _timer := randf_range(0.5, HOP_EVERY)
var _dir := Vector3.ZERO
var _body: Node3D


func _init(on: JellyIsland = null) -> void:
	island = on


func _ready() -> void:
	add_to_group("enemy")
	_body = Node3D.new()
	add_child(_body)
	var skin := Kit.mat(Color(0.45, 0.25, 0.95), 0.15, 1.0)
	skin.backlight_enabled = true
	skin.backlight = Color(0.4, 0.2, 0.8)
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
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	var ground := island.height(global_position)
	if _air:
		_vy -= 24.0 * delta
		global_position += (_dir * 3.6 + Vector3.UP * _vy) * delta
		if tossed:
			_body.rotation.x += 11.0 * delta
		if global_position.y <= island.height(global_position) and _vy < 0.0:
			_air = false
			if tossed:
				_pop()
				return
			island.add_wave(global_position, 0.75, false)
			Sfx.play("land", 0.7, -16.0)
			_body.scale = Vector3(1.35, 0.6, 1.35)
	else:
		global_position.y = ground
		if island.lift(global_position, true) > 0.45:
			toss()
			return
		_timer -= delta
		if _timer <= 0.0:
			_timer = HOP_EVERY
			_hop(player)
	_body.scale = _body.scale.lerp(Vector3.ONE, 1.0 - exp(-7.0 * delta))

	var d := player.global_position - global_position
	if not tossed and Vector2(d.x, d.z).length() < 1.05 and absf(d.y) < 1.3:
		if d.y > 0.6 and player.velocity.y < 0.0:
			player.bounce(12.0)
			_pop()
		else:
			player.hurt(global_position)


func _hop(player: Player) -> void:
	var to := player.global_position - global_position
	to.y = 0
	_dir = to.normalized() if to.length() < 15.0 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	# Nicht von der Insel hüpfen
	if (global_position + _dir * 4.0 - island.global_position).length() > island.radius - 1.5:
		_dir = (island.global_position - global_position).normalized()
	_dir.y = 0
	_body.rotation.y = atan2(_dir.x, _dir.z)
	_vy = 7.0
	_air = true


func toss() -> void:
	tossed = true
	_air = true
	_dir = Vector3.ZERO
	_vy = 12.5
	Sfx.play("jump", 0.6)


func stomped_at(pos: Vector3) -> void:
	if not tossed and pos.distance_to(global_position) < 1.7:
		_pop()


func _pop() -> void:
	if is_queued_for_deletion():
		return
	Kit.burst(get_parent(), global_position + Vector3.UP * 0.6, Color(0.5, 0.3, 1.0), 34, 9.0, 0.16)
	Sfx.play("pop", 1.0, -3.0)
	popped.emit(global_position)
	queue_free()
