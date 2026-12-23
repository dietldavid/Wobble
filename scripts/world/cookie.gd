class_name Cookie
extends Walkable
## Schwebender Keks. Federt beim Landen nach und lässt sich von unten durchspringen.
## crumbles: zerbricht kurz nach dem Betreten und wächst nach. path: fährt zwischen Punkten.

const THICK := 0.6

var radius := 2.4
var crumbles := false
var path: Array[Vector3] = [] ## Haltepunkte in Weltkoordinaten; leer = steht still
var travel_time := 3.0
var wait_time := 1.0
var _rest := Vector3.ZERO
var _dip := Vector2.ZERO # x = Auslenkung, y = Geschwindigkeit
var _crack := -1.0
var _gone := 0.0
var _mesh: MeshInstance3D
var _chips: Array[MeshInstance3D] = []


func _init(r := 2.4) -> void:
	radius = r


func _ready() -> void:
	_rest = global_position
	var tone := Color(0.93, 0.68, 0.36) if crumbles else Color(0.78, 0.42, 0.14)
	if not path.is_empty():
		tone = Color(0.95, 0.45, 0.6)
	safe = not crumbles and path.is_empty()
	_mesh = Kit.candy(self, _shape(radius), tone, Vector3(0, -THICK, 0), {"rough": 0.75, "coat": 0.0, "sugar_amount": 0.5})
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position)
	for i in int(radius * (3 if crumbles else 6)):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * (radius - 0.4)
		var chip := Kit.candy(self, Kit.sphere(0.17), Color(0.2, 0.07, 0.03) if not crumbles else Color(1, 0.95, 0.85), Vector3(cos(a) * d, -0.02, sin(a) * d))
		chip.scale = Vector3(1, 0.45, 1) * rng.randf_range(0.7, 1.3)
		_chips.append(chip)
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = THICK
	if not crumbles:
		add_body(shape, Vector3(0, -THICK / 2, 0), LAYER_CAMERA)


## Gebackener Taler mit welligem Rand.
static func _shape(r: float) -> Mesh:
	return Kit.cached("cookie%.2f" % r, func() -> Mesh:
		var prof: Array[Vector2] = [Vector2(0.001, THICK), Vector2(r * 0.7, THICK)]
		for i in 7:
			var a := PI * 0.5 * i / 6.0
			prof.append(Vector2(r - 0.25 + sin(a) * 0.25, THICK - 0.25 + cos(a) * 0.25))
		for i in 7:
			var a := PI * 0.5 * i / 6.0
			prof.append(Vector2(r - 0.25 + cos(a) * 0.25, 0.25 - sin(a) * 0.25))
		prof.append(Vector2(0.001, 0))
		return Kit.lathe(prof, 72, Vector2(roundf(r * 7.0), 0.018)))


func _physics_process(delta: float) -> void:
	_dip.y += (-_dip.x * 130.0 - _dip.y * 9.0) * delta
	_dip.x += _dip.y * delta
	var pos := _rest
	if not path.is_empty():
		pos = _path_position(Waves.time)
	if _crack >= 0.0:
		_crack += delta
		_mesh.position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.05 + Vector3.DOWN * THICK
		if _crack > Tuning.CRUMBLE_TIME:
			_break()
	elif _gone > 0.0:
		_gone -= delta
		if _gone <= 0.0:
			visible = true
			scale = Vector3.ONE * 0.05
			create_tween().tween_property(self, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	move_to(pos + Vector3.UP * _dip.x)


func _path_position(t: float) -> Vector3:
	var n := path.size()
	var leg := travel_time + wait_time
	var x := fposmod(t, leg * n) / leg
	var i := int(x)
	var f := clampf((x - i) * leg / travel_time, 0.0, 1.0)
	return path[i].lerp(path[(i + 1) % n], smoothstep(0.0, 1.0, f))


func edge_distance(pos: Vector3) -> float:
	return -1.0 if _gone > 0.0 else radius + 0.1 - flat_distance(pos)


func touched(_pos: Vector3, impact: float) -> void:
	_dip.y -= 1.2 + impact * 3.5
	if crumbles and _crack < 0.0:
		_crack = Tuning.CRUMBLE_TIME if impact >= 1.0 else 0.0
		Sfx.play("crack", 1.0, -12.0)


func _break() -> void:
	_crack = -1.0
	_gone = Tuning.CRUMBLE_BACK
	visible = false
	_mesh.position = Vector3.DOWN * THICK
	Kit.burst(get_parent(), global_position, Color(0.93, 0.68, 0.36), 26, 5.0, 0.17)
	Sfx.play("crumble", 1.0, -8.0)
