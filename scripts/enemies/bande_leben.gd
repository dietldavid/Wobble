class_name BandeLeben
extends Node3D
## Macht die Gummibande lebendig: Die Pupillen folgen Klecks, die Fäuste rudern je nach Haltung. Wer Klecks
## entdeckt, ruft; wer einen Treffer landet oder mit ansieht, lacht.

enum { STAND, DUCK, FLY, STUCK, SWIM, TOSSED, LOAD }

const FAR := 45.0 ## weiter weg ruht alles
const SEES := 17.0

var foe: Enemy
var _eyes: Array[MeshInstance3D] = []
var _fists: Array[MeshInstance3D] = []
var _time := randf() * 9.0
var _look := Vector2.ZERO
var _seen := false
var _hearts := 0
var _laugh := 0.0
var _last := STAND


## eye = Mitte des rechten Augapfels, ball = seine Halbmesser. Beides steht in tools/baecker/modelle/bande.cs.
func _init(of: Enemy, eye: Vector3, ball: Vector3, tone := Color("#5e36ea")) -> void:
	foe = of
	for side: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = eye * Vector3(side, 1, 1)
		pivot.rotation_degrees = Vector3(-6, 12 * side, 0)
		add_child(pivot)
		var pupil := Konfekt.model(pivot, "bande_pupille", Vector3.ZERO, {"shadow": false, "far": 60.0})
		pupil.set_meta("ball", ball)
		_eyes.append(pupil)
		_fists.append(Konfekt.model(self, "bande_faust", _place(STAND, side), {"glow": 0.08, "tint": tone}))


func _process(delta: float) -> void:
	var p := Player.current
	if p == null or foe.global_position.distance_to(p.global_position) > FAR:
		return
	_time += delta
	_laugh -= delta
	var pose := foe.pose()
	var near := foe.global_position.distance_to(p.global_position) < SEES
	if near and not _seen and pose == STAND:
		_seen = true
		Sfx.at("b_he", foe.global_position, randf_range(0.9, 1.15), -6.0)
	elif not near:
		_seen = false
	if pose == TOSSED and _last != TOSSED:
		Sfx.at("b_hui", foe.global_position, randf_range(0.9, 1.15), -6.0)
	_last = pose
	if p.hearts < _hearts and near and pose in [STAND, FLY, DUCK]:
		_laugh = 1.0
		Sfx.at("b_haha", foe.global_position, randf_range(0.9, 1.1), -6.0)
	_hearts = p.hearts
	_gaze(p, delta, pose)
	for i in _fists.size():
		var side := -1.0 if i == 0 else 1.0
		var goal := _place(pose, side)
		if _laugh > 0.0:
			goal = Vector3(side * 0.72, 1.0 + 0.14 * absf(sin(_time * 14.0)), 0.2)
		_fists[i].position = _fists[i].position.lerp(goal, 1.0 - exp(-14.0 * delta))
		_fists[i].rotation = Vector3(-0.9 if pose in [FLY, STUCK, TOSSED] or _laugh > 0.0 else 0.0, side * 0.25, 0)


## Pupillen gleiten auf dem Augapfel dorthin, wo Klecks ist. In der Luft kullern sie.
func _gaze(p: Player, delta: float, pose: int) -> void:
	var goal := Vector2(sin(_time * 0.7), 0.35 * sin(_time * 0.43)) * 0.7
	if pose == TOSSED:
		goal = Vector2(cos(_time * 17.0), sin(_time * 17.0)) * 0.8
	elif _seen:
		var to := (to_local(p.global_position + Vector3.UP * 0.9) - Vector3(0, 0.85, 0.3)).normalized()
		goal = Vector2(to.x, to.y)
	_look = _look.lerp(goal, 1.0 - exp(-12.0 * delta))
	for pupil in _eyes:
		var ball: Vector3 = pupil.get_meta("ball")
		var u := _look.x * 0.42
		var v := _look.y * 0.4 - 0.08
		pupil.position = Vector3(u * ball.x, v * ball.y, ball.z * sqrt(1.0 - u * u - v * v) - 0.008)
		pupil.rotation = Vector3(-v * 0.7, u * 0.8, 0)


func _place(pose: int, side: float) -> Vector3:
	var beat := sin(_time * 5.0 + (0.0 if side > 0.0 else PI))
	match pose:
		DUCK: return Vector3(side * 0.74, 0.3, -0.12)
		FLY: return Vector3(side * 0.68, 1.02, 0.12)
		STUCK: return Vector3(side * 0.72, 0.95 + 0.22 * sin(_time * 24.0 + side), 0.18)
		SWIM: return Vector3(side * 0.86, 0.78 + 0.1 * beat, 0.3 * cos(_time * 5.0 + side))
		TOSSED: return Vector3(side * 0.95, 0.9 + 0.25 * sin(_time * 20.0 + side), 0.1)
		LOAD: return Vector3(side * 0.6, 1.12, 0.12)
	return Vector3(side * 0.7, 0.46 + 0.05 * beat, 0.26 + 0.1 * beat) # Boxhaltung
