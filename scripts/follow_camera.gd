class_name FollowCamera
extends Camera3D
## Orbit-Kamera: Maus oder rechter Stick, folgt weich und zieht sanft hinter die Laufrichtung.

var target: Player
var yaw := 0.0
var pitch := -0.38
var distance := 9.5
var _focus := Vector3.ZERO
var _shake := 0.0
var _idle := 0.0


func _ready() -> void:
	add_to_group("camera")
	fov = 62.0
	_focus = target.global_position


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0035
		pitch -= event.relative.y * 0.003
		_idle = 0.0
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	_idle = 0.0 if look != Vector2.ZERO else _idle + delta
	yaw -= look.x * 3.0 * delta
	pitch -= look.y * 2.0 * delta
	pitch = clampf(pitch, -1.2, 0.05)
	var flat := Vector2(target.velocity.x, target.velocity.z)
	if _idle > 1.5 and flat.length() > 3.0:
		yaw -= flat.normalized().rotated(yaw).x * 0.7 * delta
	target.camera_yaw = yaw

	var goal := target.global_position + Vector3.UP * 1.3
	_focus.x = lerpf(_focus.x, goal.x, 1.0 - exp(-10.0 * delta))
	_focus.z = lerpf(_focus.z, goal.z, 1.0 - exp(-10.0 * delta))
	_focus.y = lerpf(_focus.y, goal.y, 1.0 - exp(-5.0 * delta))
	var dir := Basis.from_euler(Vector3(pitch, yaw, 0))
	global_position = _focus + dir * Vector3(0, 0, distance)
	global_position.y = maxf(global_position.y, -3.0)
	_shake = move_toward(_shake, 0.0, delta * 1.2)
	look_at(_focus)
	h_offset = randf_range(-1, 1) * _shake * 0.4
	v_offset = randf_range(-1, 1) * _shake * 0.4
