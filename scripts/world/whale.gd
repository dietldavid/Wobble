class_name Whale
extends Node3D
## Der freundliche Gummiwal. Schaut mit dem Maul nach +Z. Ruht, springt oder trägt Klecks.

signal landed

var path: Curve3D
var speed := 9.0
var _s := 0.0
var _body: Node3D
var _tail: Node3D
var _jaw: Node3D
var _last := Vector3.ZERO


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	var skin := Color(0.25, 0.5, 1.0)
	Kit.candy(_body, Kit.sphere(1.0), skin, Vector3.ZERO, {"rough": 0.08, "glow": 0.25}).scale = Vector3(5.6, 4.6, 9.5)
	Kit.candy(_body, Kit.sphere(1.0), Color(1, 0.85, 0.75), Vector3(0, -0.9, 0.4), {"rough": 0.2}).scale = Vector3(5.0, 4.1, 8.8)
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, -0.6, 8.9)
	_body.add_child(_jaw)
	var lip := PackedVector3Array()
	for k in 36:
		lip.append(Vector3(cos(TAU * k / 36.0) * 3.3, sin(TAU * k / 36.0) * 2.5, 0))
	Kit.candy(_jaw, Kit.tube(lip, 0.5, 10, true), Color(1, 0.55, 0.7), Vector3(0, 0, 0.9), {"rough": 0.1})
	Kit.candy(_jaw, Kit.sphere(1.0), Color(0.35, 0.03, 0.15), Vector3(0, 0, 0.7), {"rough": 0.8}).scale = Vector3(3.2, 2.4, 0.5)
	for x: float in [-1.0, 1.0]:
		Kit.candy(_body, Kit.sphere(0.65), Color(0.08, 0.03, 0.12), Vector3(x * 4.4, 1.2, 5.0), {"rough": 0.05})
		Kit.candy(_body, Kit.sphere(0.2), Color.WHITE, Vector3(x * 4.85, 1.5, 5.4), {"glow": 1.0})
		var fin := Kit.candy(_body, Kit.sphere(1.0), skin, Vector3(x * 6.0, -1.8, 1.5), {"rough": 0.1})
		fin.scale = Vector3(3.0, 0.5, 1.5)
		fin.rotation.z = -x * 0.5
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.3, -8.0)
	_body.add_child(_tail)
	Kit.candy(_tail, Kit.sphere(1.0), skin, Vector3(0, 0, -2.2), {"rough": 0.1}).scale = Vector3(1.8, 1.5, 3.6)
	for x: float in [-1.0, 1.0]:
		var fluke := Kit.candy(_tail, Kit.sphere(1.0), skin, Vector3(x * 2.4, 0.2, -5.6), {"rough": 0.1})
		fluke.scale = Vector3(2.8, 0.45, 1.4)
		fluke.rotation.y = x * 0.5


func mouth() -> Vector3:
	return _jaw.global_position


## Punkt auf dem Rücken; side = seitlicher Versatz.
func back(side: float) -> Vector3:
	return _body.to_global(Vector3(side, 4.7 - side * side * 0.05, 0.5))


func swim(points: Array[Vector3], how_fast: float) -> void:
	path = Curve3D.new()
	for i in points.size():
		var arm := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		path.add_point(points[i], -arm, arm)
	speed = how_fast
	_s = 0.0
	_last = points[0]
	visible = true


func giggle() -> void:
	var t := create_tween()
	for i in 4:
		t.tween_property(_body, "scale", Vector3(1.06, 0.95, 1.0), 0.08)
		t.tween_property(_body, "scale", Vector3.ONE, 0.08)


func progress() -> float:
	return _s / path.get_baked_length() if path else 1.0


func _physics_process(delta: float) -> void:
	_tail.rotation.x = sin(Waves.time * (3.2 if path else 1.4)) * 0.3
	if path == null:
		_body.position.y = sin(Waves.time * 0.8) * 0.5
		return
	_s += speed * delta
	var here := path.sample_baked(_s, true)
	var go := here - _last
	global_position = here
	if go.length() > 0.001:
		var want := Basis.looking_at(-go.normalized(), Vector3.UP)
		global_basis = global_basis.orthonormalized().slerp(want, 1.0 - exp(-4.0 * delta))
	var top := Water.here(here)
	var was := Water.here(_last)
	if (top == null) != (was == null): # Durchbruch der Oberfläche
		Kit.burst(get_parent(), here, Color(1, 0.95, 0.6), 90, 16.0, 0.3)
		Sfx.at("splash", here, 0.7, 2.0)
		Waves.add(here, 1.6, false)
		Juice.add_shake(0.4)
	_last = here
	if _s >= path.get_baked_length():
		path = null
		landed.emit()
