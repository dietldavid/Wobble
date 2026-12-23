class_name Enemy
extends Node3D
## Gemeinsames Verhalten: auf der Insel stehen, hochgeworfen werden, zerplatzen, Klecks berühren.
## Unterklassen überschreiben _behave() und bei Bedarf wave_hit(), whirled(), stomped_at().

signal popped(pos: Vector3)

var island: JellyIsland
var tossed := false
var body: Node3D
var skin: MeshInstance3D
var burst_color := Color(0.5, 0.3, 1.0)
var touch_radius := 0.95
var tall := 1.2
var bounce_power := 12.0

var _vy := 0.0
var _dir := Vector3.ZERO
var _fling := 0.0
var _home := Vector3.ZERO


func _init(on: JellyIsland = null) -> void:
	island = on


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("hittable")
	_home = global_position
	body = Node3D.new()
	add_child(body)
	_build()


func _build() -> void:
	pass


func _behave(_delta: float, _player: Player) -> void:
	pass


func _physics_process(delta: float) -> void:
	var player := Player.current
	if player == null:
		return
	if tossed:
		_fly(delta)
		return
	# Weit weg schläft der Gegner
	if absf(player.global_position.x - global_position.x) + absf(player.global_position.z - global_position.z) > 60.0:
		return
	_behave(delta, player)
	if not tossed and not is_queued_for_deletion() and not player.dead:
		_contact(player)


func _fly(delta: float) -> void:
	_vy -= 24.0 * delta
	global_position += (_dir * _fling + Vector3.UP * _vy) * delta
	body.rotation.x += 11.0 * delta
	var landed := island.edge_distance(global_position) > 0.0 and _vy < 0.0 and global_position.y <= island.height(global_position)
	if landed or global_position.y < Tuning.SEA_Y:
		pop()


func feels_wave(limit := 0.45) -> bool:
	return Waves.lift(global_position.x, global_position.z, island.wave_base(), true) * island.gain > limit


func _contact(player: Player) -> void:
	var d := player.global_position - global_position
	if Vector2(d.x, d.z).length() > touch_radius or d.y > tall + 0.1 or d.y < -1.4:
		return
	if d.y > tall * 0.45 and player.velocity.y < 0.0:
		player.bounce(bounce_power)
		jumped_on(player)
	elif player.whirl_left <= 0.0:
		player.hurt(global_position)


func jumped_on(_player: Player) -> void:
	pop()


func toss(up := 12.5, dir := Vector3.ZERO, fling := 0.0) -> void:
	tossed = true
	_dir = dir
	_fling = fling
	_vy = up
	skin.set_instance_shader_parameter("flash", 0.0)
	Sfx.play("jump", 0.6)


func whirled(from: Vector3) -> void:
	if tossed:
		return
	toss(7.0, _away(from), 11.0)
	Juice.freeze(0.06)
	Juice.add_shake(0.2)


func stomped_at(pos: Vector3) -> void:
	if not tossed and pos.distance_to(global_position) < touch_radius + 0.9:
		pop()


func _away(from: Vector3) -> Vector3:
	var d := global_position - from
	d.y = 0
	return d.normalized()


func _face(dir: Vector3, delta: float, speed := 8.0) -> void:
	if dir.length() > 0.01:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-speed * delta))


func _to(player: Player) -> Vector3:
	var d := player.global_position - global_position
	d.y = 0
	return d


func pop() -> void:
	if is_queued_for_deletion():
		return
	Kit.burst(get_parent(), global_position + Vector3.UP * 0.6, burst_color, 34, 9.0, 0.16)
	Kit.ring(get_parent(), global_position + Vector3.UP * 0.4, burst_color.lightened(0.5), 2.2, 0.3)
	Sfx.play("pop", 1.0, -3.0)
	Juice.freeze(0.04)
	popped.emit(global_position)
	queue_free()
