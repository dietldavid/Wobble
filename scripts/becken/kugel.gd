class_name Kugel
extends Node3D
## Riesige Kaugummikugel, die Klecks auf der Bahn verfolgt. Sie grollt, holt auf und walzt über ihn
## hinweg: Wer abtaucht, ist sicher. Vor ihm zerschlägt sie eine Schokosperre, dann kommt die nächste.

signal smashed(n: int)

enum { AWAY, CHASE, WARN, LUNGE, DONE }

const R := 4.0
const WARN_TIME := 1.0

var fluss: Fluss
var from := 0.0 ## Jagdstrecke auf der Bahn
var to := 0.0
var count := 0
var state := AWAY
var _s := 0.0
var _x := 0.0
var _time := 0.0
var _roll := 0.0
var _ball: Node3D
var _wall: Node3D
var _wall_s := 0.0


func _init(ride: Fluss, start: float, end: float) -> void:
	fluss = ride
	from = start
	to = end


func _ready() -> void:
	_ball = Node3D.new()
	add_child(_ball)
	Teig.part(_ball, Kit.sphere(R), Color(1.0, 0.35, 0.62), Teig.GUMMI, Vector3.ZERO, {"thick": 0.9})
	for i in 7: # aufgemalte Streifen
		var ring := PackedVector3Array()
		var a := PI * i / 7.0
		for k in 40:
			ring.append(Vector3(cos(TAU * k / 40.0) * cos(a), sin(TAU * k / 40.0), cos(TAU * k / 40.0) * sin(a)) * R)
		Teig.part(_ball, Kit.tube(ring, 0.17, 6, true), Color(1, 0.95, 0.9), Teig.GUSS)
	_wall = Node3D.new()
	add_child(_wall)
	var m := Teig.Masse.new()
	for i in 6:
		for k in 3:
			m.add(Teig.block(Vector3(1.95, 1.4, 1.1)), Transform3D(Basis(Vector3.UP, 0.05 * (k - 1)), Vector3((i - 2.5) * 2.02 + 0.5 * (k % 2), 0.75 + k * 1.45, 0)), Teig.COCOA if (i + k) % 2 else Teig.DARK, Teig.SCHOKO)
	Teig.show(_wall, m.mesh())
	reset()


func reset() -> void:
	state = AWAY
	count = 0
	_ball.visible = false
	_wall.visible = false
	if Music.song == "becken_strom":
		Music.stage(1)
	Sfx.loop("kaugummi_roll", false, 1.0)


func _physics_process(delta: float) -> void:
	var p := Player.current
	if p == null or not fluss.on or fluss._fly != Vector3.ZERO:
		if _ball.visible and not fluss.on:
			reset()
		return
	var me := fluss.s
	if state == AWAY:
		if me > from and me < to - 20.0:
			_come(34.0)
		return
	if state == DONE:
		return
	_time += delta
	var was := _s
	match state:
		CHASE:
			_s = maxf(_s + fluss.speed * delta, 0.0)
			_s = move_toward(_s, me - 13.0, 11.0 * delta)
			_x = lerpf(_x, fluss.x * 0.5, 1.0 - exp(-2.0 * delta))
			if _time > 1.5 and me - _s < 15.0:
				if me > to:
					_burst()
					state = DONE
					Music.stage(1)
					return
				_next(WARN)
				Sfx.play("growl", 0.7, -1.0)
				Sfx.play("windup", 0.6, -4.0)
				_wall_s = minf(me + fluss.pace * (WARN_TIME + 1.0) + 12.0, fluss.track.length - 5.0)
				_wall.visible = true
				_wall.global_transform = Transform3D(fluss.track.frame(_wall_s), fluss.track.at(_wall_s))
		WARN: # zittert und kommt näher
			_s = lerpf(_s, me - 9.5, 1.0 - exp(-5.0 * delta))
			Juice.add_shake(0.6 * delta)
			if _time > WARN_TIME:
				_next(LUNGE)
				Sfx.play("storm", 1.2, -6.0)
		LUNGE:
			_s += (fluss.speed + 19.0) * delta
			if absf(_s - me) < 3.4 and fluss.h > -1.2 and not p.dead and p.invincible <= 0.0:
				fluss.crash(p)
				fluss.speed *= 0.6
			if _s > _wall_s - R:
				_burst()
				_come(46.0)
				return
	Sfx.loop("kaugummi_roll", state in [CHASE, WARN, LUNGE], delta, 1.0 if state != LUNGE else 1.25, -8.0 if state != LUNGE else -4.0)
	if state != AWAY:
		var shake := sin(_time * 60.0) * 0.12 if state == WARN else 0.0
		var f := fluss.track.frame(_s)
		_ball.global_position = fluss.track.at(_s, _x + shake, R + 0.1 + absf(sin(_s * 0.13)) * 0.5)
		_roll -= (_s - was) / R
		_ball.basis = f * Basis(Vector3.RIGHT, _roll)


func _come(gap: float) -> void:
	Music.stage(2)
	_next(CHASE)
	_s = fluss.s - gap
	_ball.visible = true
	_ball.global_position = fluss.track.at(maxf(_s, 0.0), _x, R)
	_ball.reset_physics_interpolation()


func _next(what: int) -> void:
	state = what
	_time = 0.0


func _burst() -> void:
	count += 1
	var at := _ball.global_position
	Kit.burst(get_parent(), at, Color(1, 0.4, 0.65), 60, 14.0, 0.4)
	if _wall.visible:
		Kit.burst(get_parent(), _wall.global_position + Vector3.UP * 2.0, Color(0.4, 0.2, 0.1), 70, 15.0, 0.5)
	_wall.visible = false
	_ball.visible = false
	Sfx.at("kaugummi_platz", at, 1.0, -1.0)
	Sfx.at("crumble", at, 0.9, -3.0)
	Juice.add_shake(0.5)
	smashed.emit(count)
