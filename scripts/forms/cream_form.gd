class_name CreamForm
extends Form
## Spritzbeutel: zielen (rechte Maustaste, LT) und schießen (linke Maustaste, RT). Sahne trifft
## Ziele und Gegner und wächst auf markierten Stellen zu Stufen, Brücken und Sprungkissen.
## Ohne Zielen schießt Klecks nach vorne, der Schuss sucht sich das nächste Ziel.

var aiming := false
var lock: Node3D ## was die Zielhilfe gerade anpeilt

var _rate := 0.0
var _kick := 0.0
var _bag: Node3D
var _tip: Node3D
var _reticle: Reticle


class Reticle extends Control:
	var on := false
	var hot := false
	var _open := 1.0

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func kick() -> void:
		_open = 1.6

	func _process(delta: float) -> void:
		_open = lerpf(_open, 0.72 if hot else 1.0, 1.0 - exp(-14.0 * delta))
		modulate.a = move_toward(modulate.a, 1.0 if on else 0.0, delta * 9.0)
		queue_redraw()

	func _draw() -> void:
		var c := size / 2
		var tone := Color(1, 0.82, 0.2) if hot else Color.WHITE
		draw_arc(c, 17.0 * _open, 0, TAU, 40, Color(0.3, 0.03, 0.14, 0.8), 7.0, true)
		draw_arc(c, 17.0 * _open, 0, TAU, 40, tone, 3.5, true)
		draw_circle(c, 5.0, Color(0.3, 0.03, 0.14, 0.8))
		draw_circle(c, 3.0, tone)


func enter() -> void:
	title = "Spritzbeutel"
	hands_free = false
	p.visual.whisk.visible = false
	_bag = Node3D.new()
	_bag.position = Vector3(-0.06, -0.36, 0.1)
	p.visual.hand.add_child(_bag)
	var prof: Array[Vector2] = [Vector2(0.001, 0.34), Vector2(0.1, 0.32), Vector2(0.24, 0.2), Vector2(0.25, 0.08), Vector2(0.12, -0.28), Vector2(0.07, -0.36), Vector2(0.001, -0.36)]
	var cone := Kit.candy(_bag, Kit.lathe(prof, 28, Vector2(8, 0.03)), Color(1.0, 0.55, 0.7), Vector3.ZERO, {"rough": 0.5, "coat": 0.2})
	cone.rotation.x = -PI / 2
	var nose := Kit.candy(_bag, Kit.cyl(0.05, 0.1, 0.22), Color(0.85, 0.87, 0.92), Vector3(0, 0, 0.44), {"rough": 0.15})
	nose.rotation.x = PI / 2
	_tip = Node3D.new()
	_tip.position = Vector3(0, 0, 0.58)
	_bag.add_child(_tip)
	var layer := CanvasLayer.new()
	add_child(layer)
	_reticle = Reticle.new()
	layer.add_child(_reticle)


func leave() -> void:
	p.visual.whisk.visible = true
	_bag.queue_free()


func reset() -> void:
	aiming = false


func speed() -> float:
	return Tuning.AIM_SPEED if aiming else 1.0


## Linke Maustaste schießt hier; E und B bleiben der Schneebesen-Wirbel.
func whirl() -> bool:
	return Input.is_action_pressed("shoot")


func drive(delta: float) -> bool:
	_rate -= delta
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-12.0 * delta))
	aiming = Input.is_action_pressed("aim") and not p.frozen and p.stomp == Player.Stomp.NONE
	facing = p.camera_yaw + PI if aiming else INF
	lock = _find_lock()
	_reticle.on = aiming
	_reticle.hot = lock != null
	if Input.is_action_pressed("shoot") and not p.frozen and _rate <= 0.0 and p.stomp == Player.Stomp.NONE:
		_rate = Tuning.CREAM_RATE / (1.6 if p.rush.active() else 1.0)
		_fire()
	return false


func muzzle() -> Vector3:
	return p.global_position + Vector3.UP * 1.05 + Vector3(sin(p.visual._yaw), 0, cos(p.visual._yaw)) * 0.6


func _find_lock() -> Node3D:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var from := cam.global_position if aiming else muzzle()
	var dir := -cam.global_basis.z if aiming else Vector3(sin(p.visual._yaw), 0, cos(p.visual._yaw))
	var best: Node3D = null
	var best_angle := deg_to_rad(Tuning.AIM_HELP if aiming else 26.0)
	for n: Node3D in get_tree().get_nodes_in_group("creamable"):
		if not n.cream_ready():
			continue
		var d: Vector3 = n.cream_point() - from
		if d.length() > 42.0 or (not aiming and d.length() > 18.0):
			continue
		var flat := d
		if not aiming:
			flat.y *= 0.3
		var angle := dir.angle_to(flat)
		var size := atan(n.cream_radius() / maxf(d.length(), 0.5)) if aiming else 0.0
		if maxf(angle - size, 0.0) < best_angle:
			best_angle = maxf(angle - size, 0.0)
			best = n
	return best


func _fire() -> void:
	var from := muzzle()
	var goal := Vector3.ZERO
	if lock:
		goal = lock.cream_point()
		if lock.has_method("cream_drift"):
			goal += lock.cream_drift() * from.distance_to(goal) / Tuning.CREAM_SPEED
	elif aiming:
		var cam := get_viewport().get_camera_3d()
		var start := cam.global_position - cam.global_basis.z * 3.5
		var end := start - cam.global_basis.z * 60.0
		var hit := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start, end, Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA))
		goal = hit.position if hit else end
	else:
		goal = from + Vector3(sin(p.visual._yaw), 0.03, cos(p.visual._yaw)) * 20.0
	var time := from.distance_to(goal) / Tuning.CREAM_SPEED
	var shot := CreamThings.Shot.new()
	shot.velocity = (goal - from) / maxf(time, 0.02) + Vector3.UP * Tuning.CREAM_DROP * time * 0.5
	p.get_parent().add_child(shot)
	shot.global_position = from
	shot.reset_physics_interpolation()
	_kick = 1.0
	_reticle.kick()
	Sfx.play("cream", randf_range(0.95, 1.15), -11.0)
	Juice.rumble(0.18, 0.0, 0.06)
	if not p.grounded: # Rückstoß trägt in der Luft ein wenig
		p.velocity.y = maxf(p.velocity.y, minf(p.velocity.y + 1.6, 0.5))


func pose() -> Dictionary:
	if aiming or _rate > -0.35:
		var cam := get_viewport().get_camera_3d() as FollowCamera
		var lift := cam.pitch if cam and aiming else 0.0
		return {"arm_r": Vector2(-1.5 - lift + _kick * 0.25, 0.1), "arm_l": Vector2(-1.3 - lift, -0.35), "mood": PlayerVisual.Mood.FOCUS, "lean": 0.05}
	return {}


func camera(cam: FollowCamera, delta: float) -> bool:
	cam.pitch_range = Vector2(-1.0, 0.85) if aiming else Vector2(-1.25, 0.45)
	cam.slow = Tuning.AIM_SLOW if aiming and lock and Controls.gamepad else (0.65 if aiming else 1.0)
	if not aiming:
		return false
	var at := p.get_global_transform_interpolated().origin
	cam.orbit(at + Vector3.UP * 1.5, 3.7, delta, {"wide": Tuning.AIM_FOV + 6.0, "side": 0.95, "quick": 26.0, "ground": false, "near_ground": true})
	return true
