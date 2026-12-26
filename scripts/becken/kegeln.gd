class_name Kegeln
extends Node3D
## Kirschkegeln: Der Schneebesen (oder ein kräftiger Schubs) schießt die Kirsche los, sechs
## Waffelröllchen fallen. Ursprung = Kirsche, die Kegel stehen in Richtung -Z.

signal strike ## alle sechs umgeworfen

const LANE := 13.0
const R := 0.85

var on: Walkable
var prize := 8 ## Taler beim ersten Mal
var _ball: Node3D
var _skin: Node3D
var _v := Vector3.ZERO
var _lift := Vector2.ZERO
var _pins: Array[Node3D] = []
var _down: Array[bool] = []
var _reset := 0.0
var _won := false
var _idle := 0.0


func _init(floor_under: Walkable) -> void:
	on = floor_under


func _ready() -> void:
	add_to_group("hittable")
	_ball = Node3D.new()
	add_child(_ball)
	_skin = Node3D.new()
	_ball.add_child(_skin)
	Kit.candy(_skin, Kit.sphere(R), Color(0.86, 0.03, 0.14), Vector3.ZERO, {"rough": 0.05, "coat": 1.0, "glow": 0.25})
	var stem := PackedVector3Array()
	for k in 9:
		stem.append(Vector3(sin(k * 0.18) * 0.35, R * 0.9 + k * 0.13, 0))
	Kit.candy(_skin, Kit.tube(stem, 0.06, 8), Color(0.3, 0.55, 0.12))
	for row in 3:
		for i in row + 1:
			var pin := Node3D.new()
			pin.position = Vector3((i - row * 0.5) * 1.5, 0, -LANE - row * 1.35)
			add_child(pin)
			Kit.candy(pin, Kit.cane(1.9, 0.3, 0.0, Color(0.93, 0.66, 0.32), Color(0.75, 0.43, 0.16)), Color.WHITE, Vector3.ZERO, {"rough": 0.7})
			Kit.candy(pin, Kit.swirl(0.36, 0.4), Color(1, 0.96, 0.9), Vector3(0, 1.85, 0), {"rough": 0.5})
			_pins.append(pin)
			_down.append(false)


func whirled(_from: Vector3) -> void:
	pass # die Kirsche prüft selbst, sie rollt ja herum


func stomped_at(_pos: Vector3) -> void:
	pass


func _physics_process(delta: float) -> void:
	var p := Player.current
	if p == null or p.global_position.distance_squared_to(global_position) > 3600.0:
		return
	_roll(delta, p)
	for i in _pins.size():
		var pin := _pins[i]
		pin.position.y = on.height(pin.global_position) - global_position.y
		if _down[i]:
			continue
		var hit := pin.global_position - _ball.global_position
		var me := pin.global_position - p.global_position
		if Vector2(hit.x, hit.z).length() < R + 0.5 and _v.length() > 1.5:
			_fall(i, _v)
			_v *= 0.93
		elif Vector2(me.x, me.z).length() < 0.7 and absf(me.y) < 1.5 and p.velocity.length() > 3.0:
			_fall(i, p.velocity)
	if not false in _down and _reset <= 0.0:
		_reset = 4.5
		_win()
	if _reset > 0.0:
		_reset -= delta
		if _reset <= 0.0:
			_stand_up()


func _roll(delta: float, p: Player) -> void:
	var at := _ball.global_position
	var d := at - p.global_position
	var flat := Vector3(d.x, 0, d.z)
	if p.whirl_left > 0.0 and flat.length() < Tuning.WHIRL_RADIUS + 0.9 and absf(d.y) < 2.4 and _v.length() < 9.0:
		var aim := flat.normalized()
		var lane := (to_global(Vector3(0, 0, -LANE)) - at).normalized()
		if aim.dot(lane) > 0.55: # ungefähr gezielt reicht
			aim = aim.lerp(lane, 0.75).normalized()
		_v = Vector3(aim.x, 0, aim.z) * 17.0
		_lift.y = 3.0
		Sfx.at("bonk", at, 0.8, -3.0)
		Juice.freeze(0.04)
	elif flat.length() < R + 0.4 and absf(d.y) < 1.5:
		var push := maxf(Vector3(p.velocity.x, 0, p.velocity.z).dot(flat.normalized()), 0.0)
		_v = _v.move_toward(flat.normalized() * maxf(push * 1.15, 2.0), 60.0 * delta)
	var here := to_local(at)
	if here.z < -1.0 and here.z > -LANE and _v.length() > 6.0: # die Bahn ist leicht gewölbt: gute Würfe laufen in die Mitte
		_v += global_basis.x * (-here.x * 9.0 - (global_basis.inverse() * _v).x * 3.0) * delta
	var h := on.height(at)
	var n := on.normal(at)
	_v += Vector3(n.x, 0, n.z) * 16.0 * delta # Wellen schieben sie an
	_v *= exp(-0.45 * delta)
	_lift.y -= 24.0 * delta
	_lift.x += _lift.y * delta
	if _lift.x < 0.0:
		_lift = Vector2(0, -_lift.y * 0.4 if _lift.y < -2.0 else 0.0)
	at += _v * delta
	at.y = h + R + _lift.x
	_ball.global_position = at
	if _v.length() > 0.1:
		_skin.global_rotate(Vector3.UP.cross(_v).normalized(), _v.length() * delta / R)
	var far := at - global_position
	_idle = _idle + delta if _v.length() < 0.8 and Vector2(far.x, far.z).length() > 3.0 else 0.0
	if Vector2(far.x, far.z).length() > 24.0 or on.edge_distance(at) < 0.5 or _idle > 2.0:
		_home()


func _home() -> void:
	Kit.burst(get_parent(), _ball.global_position, Color(0.9, 0.1, 0.2), 14, 5.0, 0.12)
	_ball.position = Vector3(0, 6.0, 0)
	_lift = Vector2(5.0, 0.0)
	_v = Vector3.ZERO
	_idle = 0.0
	Sfx.at("pop", global_position, 0.7, -8.0)


func _fall(i: int, push: Vector3) -> void:
	_down[i] = true
	var pin := _pins[i]
	var way := Vector3(push.x, 0, push.z).normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5))
	var axis := (global_basis.inverse() * Vector3.UP.cross(way)).normalized()
	var lying := Quaternion(axis, 1.5)
	var t := pin.create_tween().set_parallel()
	t.tween_property(pin, "quaternion", lying, 0.32).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(pin, "position:x", pin.position.x + (global_basis.inverse() * way).x * 1.1, 0.35)
	Sfx.at("crack", pin.global_position, 1.3 + i * 0.09, -7.0)
	for k in _pins.size(): # der Nachbar dahinter fällt mit
		var d := _pins[k].global_position - pin.global_position
		if k != i and not _down[k] and d.length() < 2.3 and d.normalized().dot(push.normalized()) > 0.2:
			get_tree().create_timer(0.1, true, true).timeout.connect(func() -> void:
				if not _down[k]:
					_fall(k, push))


func _win() -> void:
	var at := to_global(Vector3(0, 2.0, -LANE - 1.5))
	Kit.confetti(get_parent(), at, 90)
	Sfx.at("ready", at, 1.0, -3.0)
	Sfx.at("cheer", at, 1.0, -8.0)
	Juice.rumble(0.5, 0.3, 0.3)
	if not _won:
		_won = true
		strike.emit()


func _stand_up() -> void:
	for i in _pins.size():
		var row := 0 if i == 0 else (1 if i < 3 else 2)
		var n := i - [0, 1, 3][row] as int
		_down[i] = false
		var t := _pins[i].create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(_pins[i], "quaternion", Quaternion.IDENTITY, 0.5).set_delay(i * 0.07)
		t.tween_property(_pins[i], "position:x", (n - row * 0.5) * 1.5, 0.4).set_delay(i * 0.07)
	_home()
