class_name FollowCamera
extends Camera3D
## Kamera um Klecks: Maus oder rechter Stick. Schaut voraus, bleibt bei kleinen Sprüngen
## ruhig, weicht Hindernissen aus und dreht sich ohne Eingabe sanft in Laufrichtung.

var target: Player
var yaw := 0.0
var pitch := Tuning.CAM_PITCH
var reach := Tuning.CAM_DISTANCE
var lens := Tuning.CAM_FOV
var sensitivity := 1.0
var invert_y := false

var _focus := Vector3.ZERO
var _ahead := Vector3.ZERO
var _floor := 0.0
var _dist := Tuning.CAM_DISTANCE
var _idle := 9.0
var _kick := 0.0
var _climb := 0.0
var _probe := SphereShape3D.new()
var _party := false
var pitch_range := Vector2(-1.25, 0.15) ## Verwandlungen dürfen mehr
var _roll := 0.0
var slow := 1.0 ## Zielhilfe bremst den Blick
var guide := Callable() ## liefert den Gierwinkel des Wegs oder INF; gilt nur, solange niemand die Kamera anfasst
var _over := 0.0 ## so viel höher, um über Hügel zu sehen


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group("follow_camera")
	read_options()
	fov = lens
	near = 0.1
	_probe.radius = 0.35
	target.wave_jumped.connect(func(_h: float) -> void: _kick = 1.0)
	snap()


func snap() -> void:
	_focus = target.global_position + Vector3.UP * 1.3
	_floor = target.global_position.y
	_ahead = Vector3.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.screen_relative.x * Tuning.CAM_MOUSE * sensitivity * (0.65 if slow < 1.0 else 1.0)
		pitch -= event.screen_relative.y * Tuning.CAM_MOUSE * sensitivity * (0.65 if slow < 1.0 else 1.0) * (-1.0 if invert_y else 1.0)
		_idle = 0.0


var stage := Callable() ## Regie: liefert für Ritte und Szenen ein Transform3D, solange sie gilt
var stage_fov := 60.0
var _zone: ViewZone
var _staged := false
var _mix := 1.0
var _from := Transform3D.IDENTITY
var _from_fov := 0.0


## Weicher Übergang zwischen zwei Ansichten.
func _process(delta: float) -> void:
	var before := global_transform
	var before_fov := fov
	var zone := ViewZone.at(target.global_position)
	if zone != _zone or stage.is_valid() != _staged:
		if zone == null and not stage.is_valid(): # hinter Klecks weiter, in Schwimmrichtung
			var v := target.velocity
			if Vector2(v.x, v.z).length() > 1.5:
				yaw = atan2(-v.x, -v.z)
			pitch = Tuning.CAM_PITCH
			snap()
		if zone:
			zone.forget()
		_zone = zone
		_staged = stage.is_valid()
		_from = before
		_from_fov = before_fov
		_mix = 0.0
	_view(delta)
	if _mix < 1.0 and _from.origin.distance_squared_to(global_position) > 14400.0:
		_mix = 1.0 # anderer Ort (Rutsche, Strudel): harter Schnitt statt Flug durchs Nichts
	if _mix < 1.0:
		_mix = minf(_mix + minf(delta, 0.05) / Tuning.CAM_BLEND, 1.0)
		var k := smoothstep(0.0, 1.0, _mix)
		global_transform = _from.interpolate_with(global_transform, k)
		fov = lerpf(_from_fov, fov, k)


func _view(delta: float) -> void:
	delta = delta / Engine.time_scale if Engine.time_scale > 0.0 else delta
	delta = minf(delta, 0.05)
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	_idle = 0.0 if look != Vector2.ZERO else _idle + delta
	yaw -= look.x * absf(look.x) * Tuning.CAM_STICK * sensitivity * slow * delta
	pitch -= look.y * absf(look.y) * Tuning.CAM_STICK * 0.7 * sensitivity * slow * (-1.0 if invert_y else 1.0) * delta
	pitch = clampf(pitch, pitch_range.x, pitch_range.y)
	if _staged or _zone and not _party:
		if _staged:
			global_transform = stage.call(delta)
			fov = stage_fov
		else:
			yaw = _zone.yaw(target.global_position)
			global_transform = _zone.frame(target, delta)
			fov = _zone.wide
			target.camera_yaw = yaw
		_shake(delta)
		return
	if target.form and not _party and target.form.camera(self, delta):
		target.camera_yaw = yaw
		_shake(delta)
		return
	_roll = 0.0

	var at := target.get_global_transform_interpolated().origin
	var flat := Vector3(target.velocity.x, 0, target.velocity.z)
	if _party:
		pitch = lerpf(pitch, -0.25, 1.0 - exp(-3.0 * delta))
	elif target.sliding and _idle > 0.5: # auf der Rutsche immer nach vorne schauen
		yaw = lerp_angle(yaw, atan2(-flat.x, -flat.z), 1.0 - exp(-3.5 * delta))
		pitch = lerpf(pitch, -0.5, 1.0 - exp(-2.0 * delta))
	elif _idle > 0.9 and flat.length() > 2.0 and guided(flat, 1.5, delta):
		pitch = lerpf(pitch, Tuning.CAM_PITCH, 1.0 - exp(-0.8 * delta))
	elif _idle > 1.2 and flat.length() > 3.0:
		# Sanft hinter Klecks drehen; läuft er auf die Kamera zu, bleibt sie stehen.
		var side := flat.normalized().dot(Basis(Vector3.UP, yaw).x)
		yaw -= side * 0.75 * delta
		pitch = lerpf(pitch, Tuning.CAM_PITCH, 1.0 - exp(-0.8 * delta))
	target.camera_yaw = yaw

	# Kleine Sprünge und Wellen bewegen die Kamera kaum, große nimmt sie mit.
	if target.grounded:
		_floor = lerpf(_floor, at.y, 1.0 - exp(-6.0 * delta))
	else:
		_floor = clampf(_floor, at.y - 2.0, at.y + 0.4)
	_ahead = _ahead.lerp(flat * 0.22, 1.0 - exp(-2.5 * delta))
	var goal := Vector3(at.x, _floor + 1.3, at.z) + _ahead
	var follow := 1.0 - exp(-12.0 * delta)
	_focus.x = lerpf(_focus.x, goal.x, follow)
	_focus.z = lerpf(_focus.z, goal.z, follow)
	_focus.y = lerpf(_focus.y, goal.y, 1.0 - exp(-9.0 * delta))

	# Der Blickpunkt darf selbst nicht in ein Hindernis rutschen; in engen Ecken rückt er an Klecks heran.
	var chest := at + Vector3.UP * 1.0
	var shift := (_focus - chest) * clampf(_dist / 4.0, 0.25, 1.0)
	var focus := chest
	if shift.length() > 0.01:
		focus += shift * _cast(chest, shift)
	# Hoch in der Luft: weiter weg und etwas steiler, damit man die Landung sieht.
	var ground := target.ground_y if target.over_ground else Tuning.SEA_Y
	var high := smoothstep(2.5, 9.0, at.y - ground) if not target.grounded else 0.0
	var want := (6.0 if _party else reach) + high * 2.5 + (0.8 if target.surfing else 0.0) + (2.0 if target.sliding else 0.0)
	var tilt := clampf(pitch - high * 0.16, -1.3, 0.15)
	# Steht eine Wand direkt im Rücken, steigt die Kamera über Klecks auf.
	var back := Basis.from_euler(Vector3(tilt, yaw, 0)) * Vector3.BACK
	var blocked := want * _cast(focus, back * want) < 3.0
	_climb = lerpf(_climb, 1.0 if blocked else 0.0, 1.0 - exp((-9.0 if blocked else -2.5) * delta))
	var dir := Basis.from_euler(Vector3(lerpf(tilt, minf(tilt, -1.2), _climb), yaw, 0)) * Vector3.BACK
	var free := maxf(want * _cast(focus, dir * want), 0.6)
	if free < _dist:
		_dist = lerpf(_dist, free, 1.0 - exp(-30.0 * delta))
		_dist = minf(_dist, free + 0.1)
	else:
		_dist = lerpf(_dist, free, 1.0 - exp(-3.0 * delta))

	var pos := focus + dir * _dist
	pos.y = maxf(pos.y, Tuning.SEA_Y + 1.0)
	for w in Walkable.all:
		if w.soft and w.edge_distance(pos) > -0.5 and (pos.y > w.global_position.y - 2.0 or w is Hills):
			pos.y = maxf(pos.y, w.height(pos) + 0.6)
	pos.y += _look_over(focus, pos, delta)
	global_position = pos
	look_at(focus)

	_kick = move_toward(_kick, 0.0, delta * 1.3)
	var wide := ease(_kick, 0.6) * 11.0 + (5.0 if target.surfing or target.chasing else 0.0) + (9.0 if target.sliding else 0.0)
	fov = lerpf(fov, lens + wide, 1.0 - exp(-9.0 * delta))
	_shake(delta)


## Verdeckt eine eingefrorene Woge die Sicht, steigt die Kamera darüber.
func _look_over(focus: Vector3, pos: Vector3, delta: float) -> float:
	var need := 0.0
	var sea := Sea.near(focus)
	if sea and sea.solid and not sea.swells.is_empty():
		for i in range(2, 11):
			var k := i / 10.0
			var at := focus.lerp(pos, k)
			need = maxf(need, (sea.level(at) + 0.7 - at.y) / k)
	_over = lerpf(_over, clampf(need, 0.0, 9.0), 1.0 - exp((-9.0 if need > _over else -3.0) * delta))
	return _over


## Anteil (0..1) einer Bewegung, den die Kamerakugel ohne Berührung schafft.
func _cast(from: Vector3, motion: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _probe
	q.transform = Transform3D(Basis.IDENTITY, from)
	q.motion = motion
	q.collision_mask = Walkable.LAYER_CAMERA
	return get_world_3d().direct_space_state.cast_motion(q)[0]


func read_options() -> void:
	sensitivity = float(Game.data.options.sensitivity)
	invert_y = Game.data.options.invert_y


## Nah heran für den Freudentanz am Ziel.
func celebrate() -> void:
	_party = true


func _shake(_delta: float) -> void:
	var shake := Juice.shake * Juice.shake_scale * 0.35
	var t := Time.get_ticks_msec() * 0.001
	h_offset = sin(t * 71.0) * shake
	v_offset = sin(t * 83.0 + 1.3) * shake


## Baukasten für Verwandlungen: Umlaufkamera um einen Punkt, mit Wänden und Boden.
## opt: wide (Blickwinkel), quick (Nachziehen), side (Schulterversatz in Metern), roll (Neigung),
##   ground (Abstand über Böden halten)
func orbit(center: Vector3, want: float, delta: float, opt := {}) -> void:
	_focus = _focus.lerp(center, 1.0 - exp(-float(opt.get("quick", 12.0)) * delta))
	if _focus.distance_to(center) > 12.0:
		_focus = center
	_floor = target.global_position.y
	var turned := Basis.from_euler(Vector3(pitch, yaw, 0))
	var focus := _focus
	var side: float = opt.get("side", 0.0)
	if side != 0.0:
		var shift := turned.x * side
		focus += shift * _cast(_focus, shift)
	var back := turned * Vector3.BACK
	var free := maxf(want * _cast(focus, back * want), 0.5)
	_dist = lerpf(_dist, free, 1.0 - exp((-30.0 if free < _dist else -4.0) * delta))
	if free < _dist:
		_dist = minf(_dist, free + 0.1)
	var pos := focus + back * _dist
	if opt.get("near_ground", false): # beim Hochzielen heranrücken statt in den Boden zu tauchen
		for w in Walkable.all:
			for i in 6:
				if not w.soft or w.edge_distance(pos) < -0.5 or pos.y > w.height(pos) + 0.35 or focus.y < w.height(pos):
					break
				pos = pos.lerp(focus, 0.25)
	if opt.get("ground", true):
		for w in Walkable.all:
			if w.soft and w.edge_distance(pos) > -0.5:
				var h := w.height(pos)
				if pos.y < h + 0.6 and focus.y > h:
					pos.y = h + 0.6
	global_position = pos
	if pos.distance_squared_to(focus) > 0.001:
		look_at(focus)
	_roll = lerpf(_roll, float(opt.get("roll", 0.0)) * Juice.shake_scale, 1.0 - exp(-5.0 * delta))
	rotate_object_local(Vector3.BACK, _roll)
	fov = lerpf(fov, float(opt.get("wide", Tuning.CAM_FOV)), 1.0 - exp(-8.0 * delta))


## Dreht sanft auf den Weg ein. false = kein Weg, oder Klecks läuft bewusst zurück.
func guided(flat: Vector3, strength: float, delta: float) -> bool:
	if not guide.is_valid() or _idle < 0.9:
		return false
	var want: float = guide.call()
	if want == INF or flat.normalized().dot(Basis(Vector3.UP, want) * Vector3.FORWARD) < -0.35:
		return false
	yaw = lerp_angle(yaw, want, 1.0 - exp(-strength * delta))
	return true


## Dreht sich ohne Eingabe sanft hinter eine Bewegungsrichtung.
func follow_behind(dir: Vector3, strength: float, delta: float, tilt := INF) -> void:
	if _idle < 0.8:
		return
	if Vector2(dir.x, dir.z).length() > 0.1:
		yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), 1.0 - exp(-strength * delta))
	if tilt < INF:
		pitch = lerpf(pitch, tilt, 1.0 - exp(-strength * 0.8 * delta))
