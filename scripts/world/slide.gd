class_name Slide
extends Walkable
## Siruprutsche entlang einer Kurve. Klecks rutscht von selbst, lenkt quer und kann springen.

const STEP := 1.0
const BANK := 1.1 ## so hoch sind die Ränder

var width := 7.0
var _points: Array[Vector3] = []
var _curve := Curve3D.new()
var _p := PackedVector3Array() # Stützpunkte in Weltkoordinaten
var _t := PackedVector3Array() # Richtung
var _box := AABB()


func _init(points: Array[Vector3], w := 7.0) -> void:
	_points = points
	width = w
	safe = false
	step_sound = ""


func _ready() -> void:
	for i in _points.size():
		var a := _points[maxi(i - 1, 0)]
		var b := _points[mini(i + 1, _points.size() - 1)]
		var reach := (b - a) / 6.0
		_curve.add_point(_points[i], -reach, reach)
	var length := _curve.get_baked_length()
	var n := int(length / STEP)
	for i in n + 1:
		_p.append(_curve.sample_baked(length * i / n, true))
	for i in n + 1:
		_t.append((_p[mini(i + 1, n)] - _p[maxi(i - 1, 0)]).normalized())
	_box = AABB(_p[0], Vector3.ZERO)
	for p in _p:
		_box = _box.expand(p)
	_box = _box.grow(width)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/syrup.gdshader")
	var mesh := Kit.surface(16, n, func(u: float, v: float) -> Vector3: return _shape(u, v, 0.0))
	Kit.part(self, mesh, mat)
	var under := Kit.surface(16, n, func(u: float, v: float) -> Vector3: return _shape(1.0 - u, v, 0.55))
	Kit.candy(self, under, Color(0.7, 0.3, 0.08), Vector3.ZERO, {"rough": 0.6, "coat": 0.1})
	for side: float in [-1.0, 1.0]: # Zuckerstangen-Geländer
		var line := PackedVector3Array()
		for i in range(0, n + 1, 2):
			line.append(_across(i, side * width * 0.5) + Vector3.UP * (BANK + 0.05))
		Kit.candy(self, Kit.tube(line, 0.2, 10, false, func(_u: float, v: float) -> Color:
			return Color(1, 0.12, 0.25) if fmod(v * n / 3.0, 1.0) < 0.5 else Color(1, 1, 1)), Color.WHITE)


func _across(i: int, lateral: float) -> Vector3:
	var t := _t[i]
	return _p[i] + Vector3(-t.z, 0, t.x).normalized() * lateral


func _shape(u: float, v: float, down: float) -> Vector3:
	var x := v * (_p.size() - 1)
	var i := mini(int(x), _p.size() - 2)
	var k := (u - 0.5) * 2.0
	var lat := k * width * 0.5
	return _across(i, lat).lerp(_across(i + 1, lat), x - i) + Vector3.UP * (k * k * k * k * BANK - down * (1.0 - 0.7 * k * k))


## Nächster Punkt: x = Index (mit Nachkomma), y = seitlicher Abstand.
func locate(pos: Vector3) -> Vector2:
	var best := 0
	var best_d := INF
	for i in range(0, _p.size(), 5):
		var d := _p[i].distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best = i
	for i in range(maxi(best - 5, 0), mini(best + 6, _p.size())):
		var d := _p[i].distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best = i
	var t := Vector3(_t[best].x, 0, _t[best].z)
	var rel := pos - _p[best]
	rel.y = 0
	var along := rel.dot(t.normalized()) / STEP
	return Vector2(best + along, rel.dot(Vector3(-t.z, 0, t.x).normalized()))


func edge_distance(pos: Vector3) -> float:
	if not _box.has_point(pos):
		return -1.0
	var at := locate(pos)
	if at.x < -0.4 or at.x > _p.size() - 0.6:
		return -1.0
	return width * 0.5 - absf(at.y)


func height(pos: Vector3) -> float:
	var at := locate(pos)
	var x := clampf(at.x, 0.0, _p.size() - 1.001)
	var i := int(x)
	var k := clampf(at.y / (width * 0.5), -1.0, 1.0)
	return lerpf(_p[i].y, _p[i + 1].y, x - i) + k * k * k * k * BANK


func direction(pos: Vector3) -> Vector3:
	var t := _t[clampi(int(locate(pos).x), 0, _t.size() - 1)]
	return Vector3(t.x, 0, t.z).normalized()


## Punkt auf der Bahn für Taler und Tests; f = 0..1.
func point(f: float, lateral := 0.0) -> Vector3:
	return _shape(0.5 + lateral / width, clampf(f, 0.0, 1.0), 0.0)


func steer(pos: Vector3, flat: Vector3, wish: Vector3, delta: float) -> Vector3:
	var dir := direction(pos)
	var side := Vector3(-dir.z, 0, dir.x)
	var lateral := locate(pos).y
	var want_side := wish.dot(side) * Tuning.SLIDE_STEER
	var limit := width * 0.5 - 0.7
	if absf(lateral) > limit: # die Ränder lenken zurück
		want_side = -signf(lateral) * 4.0
	var speed := Tuning.SLIDE_SPEED * (1.0 + 0.18 * wish.dot(dir))
	var along := move_toward(flat.dot(dir), speed, 26.0 * delta)
	var across := move_toward(flat.dot(side), want_side, 60.0 * delta)
	return dir * along + side * across
