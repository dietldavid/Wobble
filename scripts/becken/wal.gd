class_name Wal
extends Node3D
## Der Gummiwal, der rote Faden des Puddingbeckens. Nase = -Z, Ursprung = Körpermitte,
## bei size = 1 etwa 26 m lang und 8 m breit. Vorläufige Gestalt, die Schnittstelle bleibt.

signal flapped ## Moment, in dem die Schwanzflosse aufschlägt
signal arrived ## Ende der Schwimmstrecke

const LONG := 26.0

var gaze: Node3D ## dorthin schauen die Augen, null = Klecks
var size := 1.0
var stiff := false ## erstarrt: keine Bewegung, siehe harden()

var _way: Curve3D
var _speed := 6.0
var _s := 0.0
var _loop := false
var _tail: Node3D
var _body: MeshInstance3D
var _flap := 0.0
var _mouth := 0.0
var _mouth_goal := 0.0


func _init(scale_up := 1.0) -> void:
	size = scale_up


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	scale = Vector3.ONE * size
	_body = Kit.candy(self, Kit.pillow(1.0, 1.0, 0.5), Color(0.35, 0.45, 0.95), Vector3(0, -3.6, -1.0), {"rough": 0.2, "glow": 0.1})
	_body.scale = Vector3(4.2, 7.0, 11.5)
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0, 9.5)
	add_child(_tail)
	var fluke := Kit.candy(_tail, Kit.pillow(1.0, 1.0, 0.4), Color(0.3, 0.38, 0.9), Vector3(0, -0.4, 4.0), {"rough": 0.2})
	fluke.scale = Vector3(5.0, 0.7, 2.2)
	for side: float in [-1.0, 1.0]:
		Kit.candy(self, Kit.sphere(0.6), Color(0.08, 0.03, 0.15), Vector3(side * 3.7, 0.4, -8.0), {"rough": 0.05})


# --- Schwimmen ---

## Folgt einer Kurve in Weltkoordinaten, der Körper biegt sich mit. opt: loop, start (Meter)
func swim(along: Curve3D, speed := 6.0, opt := {}) -> void:
	_way = along
	_speed = speed
	_loop = opt.get("loop", false)
	_s = opt.get("start", 0.0)


## Hält an und schwebt auf der Stelle.
func rest() -> void:
	_way = null


## 0 … 1 auf der Schwimmstrecke.
func progress() -> float:
	return _s / maxf(_way.get_baked_length(), 0.1) if _way else 1.0


## Direkte Führung (Walritt, Sprung): Lage in der Welt ohne Vergrößerung.
func lead(to: Transform3D) -> void:
	_way = null
	global_transform = Transform3D(to.basis.orthonormalized().scaled(Vector3.ONE * size), to.origin)


# --- Ausdruck ---

## Kräftiger Schwanzschlag; flapped kommt nach etwa 0,7 s.
func flap() -> void:
	_flap = 1.4


## 0 = zu, 1 = weit offen.
func mouth(open: float) -> void:
	_mouth_goal = open


func wink() -> void:
	pass


## "froh", "neugierig", "staunt", "schlaeft", "kitzelt", "krank"
func mood(_name: String) -> void:
	pass


## 1 … 3, siehe Töne wal_1 bis wal_3
func sing(_which := 1) -> void:
	Sfx.at("whale", global_position)


## Fontäne aus dem Blasloch.
func spout(_strength := 1.0) -> void:
	Kit.burst(get_parent(), back(0.3), Color(0.9, 1, 1), 50, 14.0, 0.2)


# --- Körper ---

## Punkt auf dem Rücken in der Welt: f = 0 Nase … 1 Schwanzwurzel, side = -1 … 1 quer.
func back(f: float, side := 0.0) -> Vector3:
	var z := lerpf(-11.0, 9.0, f)
	var arch := sqrt(maxf(1.0 - pow((z + 1.0) / 11.5, 2.0), 0.0))
	return to_global(Vector3(side * 3.6 * arch, 3.4 * arch * sqrt(maxf(1.0 - side * side * 0.8, 0.0)), z))


## Erstarrt mit dem Meer (true) oder lebt weiter; erstarrt ist er überall begehbar.
func harden(on: bool) -> void:
	stiff = on


func _process(delta: float) -> void:
	if stiff:
		return
	if _way:
		var length := _way.get_baked_length()
		_s += _speed * delta
		if _s >= length:
			if _loop:
				_s = fmod(_s, length)
			else:
				_s = length
		var at := _way.sample_baked(_s, true)
		var to := _way.sample_baked(minf(_s + 3.0, length), true)
		if at.distance_to(to) > 0.5:
			global_transform = Transform3D(Basis.looking_at(to - at, Vector3.UP).scaled(Vector3.ONE * size), at)
		if _s >= length and not _loop:
			_way = null
			arrived.emit()
	var before := _flap
	_flap = maxf(_flap - delta, 0.0)
	if before > 0.7 and _flap <= 0.7:
		flapped.emit()
	_tail.rotation.x = sin(Waves.time * 1.6) * 0.18 + (sin((1.4 - _flap) / 1.4 * TAU) * 0.8 if _flap > 0.0 else 0.0)
	_mouth = lerpf(_mouth, _mouth_goal, 1.0 - exp(-3.0 * delta))
