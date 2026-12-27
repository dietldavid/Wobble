class_name KlecksLeben
extends RefCounted
## Klecks' Eigenleben: wohin er schaut, was er beim Warten treibt und wann er etwas sagt. Rechnet nur
## Haltung und Laune für PlayerVisual, greift nie in die Bewegung ein.

enum Act { NONE, LOOK, STIR, TAP, WAVE, JUGGLE, STRETCH, POLISH, NAP }

const LENGTH := {Act.LOOK: 2.6, Act.STIR: 2.8, Act.TAP: 3.2, Act.WAVE: 2.4, Act.JUGGLE: 4.0, Act.STRETCH: 2.0, Act.POLISH: 2.2, Act.NAP: 1e6}
const SEE := 11.0 ## so weit bemerkt er etwas (m)
const SLEEPY := 24.0 ## so lange muss er stehen, bis er einnickt (s)

var act := Act.NONE
var gaze := Vector2.ZERO ## Kopfdrehung zu etwas Spannendem: seitlich, hoch (rad)
var wary := false ## ein Gegner ist nah
var talk := 0.0 ## > 0: der Mund bewegt sich
var sit := 0.0 ## 1 = sitzt
var turn := INF ## dreht sich beim Winken zur Kamera

var _p: Player
var _time := 0.0
var _next := 2.6
var _bag: Array[int] = []
var _target: Node3D
var _seek := 0.0
var _quiet := 0.0
var _won := 0.0
var _wake := 0.0
var _seen := {} ## Gegner, die er schon kommentiert hat
var _balls: Array[MeshInstance3D] = []
var _zzz := 0.0


func _init(player: Player) -> void:
	_p = player


## Kleiner Robotersatz. Zwischen zwei Sätzen ist Ruhe, damit es nie nervt.
func say(word: String, rest := 2.5) -> void:
	if _quiet > 0.0 or _p.dead:
		return
	_quiet = rest
	talk = 0.45
	Sfx.play("k_" + word, randf_range(0.95, 1.07), -13.0)


## Ein Gegner in der Nähe ist erledigt.
func won() -> void:
	_won = 0.7
	_quiet = minf(_quiet, 0.0)
	say("juhu", 4.0)


func tick(delta: float, idle: float) -> void:
	_quiet -= delta
	_won = maxf(_won - delta, 0.0)
	_wake = maxf(_wake - delta, 0.0)
	talk = maxf(talk - delta, 0.0)
	_look_around(delta)
	if idle <= 0.0 or wary:
		if act == Act.NAP:
			_wake = 0.55
			_quiet = 0.0
			say("huh")
		_stop()
		_next = 2.6
		_time = 0.0
		return
	_time += delta
	if act != Act.NONE:
		if _time >= LENGTH[act]:
			_stop()
			_time = 0.0
			_next = randf_range(1.6, 3.4)
	elif idle > SLEEPY:
		_begin(Act.NAP)
	elif _time > _next:
		if _bag.is_empty(): # jede Eigenheit einmal, dann neu gemischt
			_bag = [Act.LOOK, Act.STIR, Act.TAP, Act.WAVE, Act.JUGGLE, Act.STRETCH, Act.POLISH]
			_bag.shuffle()
		_begin(_bag.pop_back())
	sit = move_toward(sit, 1.0 if act == Act.NAP else 0.0, delta * 2.2)
	if act == Act.NAP and _time > 1.2:
		_zzz -= delta
		if _zzz <= 0.0:
			_zzz = 1.5
			_letter()


func _begin(what: int) -> void:
	act = what as Act
	_time = 0.0
	turn = INF
	match act:
		Act.WAVE:
			turn = _p.camera_yaw
			say("hallo")
		Act.STRETCH: say("puh")
		Act.LOOK: say("hm")
		Act.JUGGLE:
			for i in 3:
				var tone: Color = [Color(1.0, 0.25, 0.4), Color(1.0, 0.8, 0.15), Color(0.25, 0.8, 0.95)][i]
				_balls.append(Kit.part(_p.visual.trunk, Kit.sphere(0.075), Kit.mat(tone, 0.15, 1.0)))


func _stop() -> void:
	act = Act.NONE
	turn = INF
	sit = move_toward(sit, 0.0, 0.08)
	for b in _balls:
		b.queue_free()
	_balls.clear()


## Haltung überschreiben: arm_l, arm_r, head, lean, mood, foot, look. Nur was gesetzt ist, zählt.
func pose() -> Dictionary:
	var t := _time
	var now := Waves.time
	if _wake > 0.0:
		return {"arm_l": Vector2(-0.4, 1.9), "arm_r": Vector2(-0.4, 1.9), "mood": PlayerVisual.Mood.SHOCK}
	if _won > 0.0 and _p.grounded: # Faust hoch
		return {"arm_r": Vector2(-2.7 + sin(now * 24.0) * 0.25, 0.25), "arm_l": Vector2(-0.5, 0.5), "head": Vector3(-0.25, 0, 0.1), "mood": PlayerVisual.Mood.HAPPY}
	match act:
		Act.LOOK:
			var side := sin(t / 2.6 * TAU) * 0.8
			return {"head": Vector3(-0.08, side, 0), "look": Vector2(side, 0)}
		Act.STIR:
			return {"arm_r": Vector2(-1.35 + sin(now * 11.0) * 0.22, 0.15 + cos(now * 11.0) * 0.22), "arm_l": Vector2(-1.1, -0.15),
				"head": Vector3(0.2, 0, sin(now * 5.5) * 0.12), "mood": PlayerVisual.Mood.HAPPY}
		Act.TAP: # wippt zur Musik
			var swing := sin(Music.beat() * PI)
			var beat := absf(swing)
			return {"arm_l": Vector2(0.1, 0.5 + beat * 0.25), "arm_r": Vector2(0.1, 0.5 + beat * 0.25), "head": Vector3(0.18 * beat, 0, 0.16 * swing),
				"hop": beat * 0.05, "mood": PlayerVisual.Mood.HAPPY}
		Act.WAVE:
			return {"arm_l": Vector2(-0.3, 1.95 + sin(now * 13.0) * 0.35), "reach": smoothstep(0.0, 0.25, t) * smoothstep(2.4, 2.1, t), "head": Vector3(-0.1, 0, -0.14), "mood": PlayerVisual.Mood.HAPPY}
		Act.STRETCH:
			var up := sin(clampf(t / 2.0, 0.0, 1.0) * PI)
			return {"arm_l": Vector2(-0.2, 0.3 + 2.5 * up), "arm_r": Vector2(-0.2, 0.3 + 2.5 * up), "head": Vector3(-0.35 * up, 0, 0), "lean": -0.14 * up, "mood": PlayerVisual.Mood.SLEEP}
		Act.POLISH: # wischt über sein Visier
			return {"arm_l": Vector2(-2.05, -0.35 + sin(now * 12.0) * 0.28), "head": Vector3(0.12, 0.12 * sin(now * 12.0), 0), "mood": PlayerVisual.Mood.CALM}
		Act.JUGGLE:
			_juggle(t)
			var s := sin(t * 9.0) * 0.22
			return {"arm_l": Vector2(-1.15 + s, 0.05), "arm_r": Vector2(-1.15 - s, 0.05), "head": Vector3(-0.22, 0, 0), "look": Vector2(sin(t * 4.5) * 0.4, 0.7), "mood": PlayerVisual.Mood.FOCUS}
		Act.NAP:
			var k := smoothstep(0.0, 1.0, sit)
			return {"arm_l": Vector2(-0.15, 0.25), "arm_r": Vector2(-0.15, 0.25), "head": Vector3((0.42 + 0.05 * sin(now * 1.6)) * k, 0, 0.12 * k), "foot_out": k, "mood": PlayerVisual.Mood.SLEEP if k > 0.4 else PlayerVisual.Mood.CALM}
	return {}


func _juggle(t: float) -> void:
	for i in _balls.size():
		var k := fmod(t * 1.1 + i / 3.0, 1.0)
		var x := lerpf(0.26, -0.26, k)
		_balls[i].position = Vector3(x, 0.72 + sin(k * PI) * 0.75, 0.42)


## Sucht alle Viertelsekunde das Spannendste vor sich: erst Gegner, dann Gäste und Zutaten.
func _look_around(delta: float) -> void:
	_seek -= delta
	if _seek <= 0.0:
		_seek = 0.25
		_target = null
		wary = false
		var best := SEE
		for group: String in ["enemy", "konditor", "bewohner"]:
			for n: Node3D in _p.get_tree().get_nodes_in_group(group):
				if not n.is_visible_in_tree():
					continue
				var d := n.global_position.distance_to(_p.global_position)
				if d < best:
					best = d
					_target = n
			if _target:
				break
		if _target and _target.is_in_group("enemy"):
			wary = best < 7.0
			if not _seen.has(_target.get_instance_id()) and _p.grounded:
				_seen[_target.get_instance_id()] = true
				say("oh", 6.0)
	var want := Vector2.ZERO
	if is_instance_valid(_target) and act != Act.NAP:
		var d := _target.global_position + Vector3.UP * 0.5 - (_p.global_position + Vector3.UP * 1.1)
		var side := angle_difference(_p.visual.yaw(), atan2(d.x, d.z))
		if absf(side) < 2.0:
			want = Vector2(clampf(side, -1.0, 1.0), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.7))
	gaze = gaze.lerp(want, 1.0 - exp(-7.0 * delta))


## Ein „z“ steigt auf.
func _letter() -> void:
	var z := Label3D.new()
	z.text = "z"
	z.font = Ui.font()
	z.font_size = 96
	z.pixel_size = 0.0035
	z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	z.modulate = Color(0.85, 0.95, 1.0)
	z.outline_modulate = Color(0.25, 0.1, 0.3)
	z.outline_size = 18
	_p.get_parent().add_child(z)
	z.global_position = _p.global_position + Vector3(0.35, 1.35, 0)
	var move := z.create_tween().set_parallel()
	move.tween_property(z, "position", z.position + Vector3(0.35, 1.1, 0), 1.9)
	move.tween_property(z, "scale", Vector3.ONE * 1.7, 1.9)
	move.tween_property(z, "modulate:a", 0.0, 0.7).set_delay(1.2)
	move.tween_property(z, "outline_modulate:a", 0.0, 0.7).set_delay(1.2)
	move.chain().tween_callback(z.queue_free)
	Sfx.play("k_schlaf", 1.0, -24.0)
