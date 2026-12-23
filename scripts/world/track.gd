class_name Track
extends Node3D
## Bahn im Raum für Bonbonkugel und Lore: Loopings, Steilkurven, Halfpipes. Gebaut wie mit
## einer Schildkröte: start(), dann Abschnitte aneinanderhängen. Wer darauf fährt, hat nur eine
## Lage (s = Meter entlang, x = Bogenmaß quer) und Tempo; ride() rechnet Fliehkraft und Gefälle.

const STEP := 0.5

var half := 2.6 ## halbe Breite
var cup := 0.12 ## Wölbung: Randhöhe = cup * x²
var tones: Array[Color] = [Color(1, 0.35, 0.55), Color(1, 0.95, 0.92)]
var length := 0.0
var rails := false ## Schienen statt Rinne (Lore)

var _pos := PackedVector3Array()
var _dir := PackedVector3Array()
var _up := PackedVector3Array()
var _at := Transform3D.IDENTITY
var _box := AABB()


func start(pos: Vector3, yaw: float) -> Track:
	_at = Transform3D(Basis(Vector3.UP, yaw), pos)
	_push()
	return self


## Ein Stück anhängen: yaw und tilt sind die gesamte Drehung (rad), bank die Neigung in der
## Mitte des Stücks, shift ein seitlicher Versatz (für Loopings).
func bend(meters: float, yaw := 0.0, tilt := 0.0, bank := 0.0, shift := 0.0) -> Track:
	var n := maxi(int(meters / STEP), 1)
	var ds := meters / n
	var loops := absf(tilt) > PI
	for i in n:
		var b := _at.basis
		b = Basis(b.x, tilt / n) * b
		b = Basis(b.y if loops else Vector3.UP, yaw / n) * b
		_at = Transform3D(b.orthonormalized(), _at.origin - b.z * ds + b.x * shift / n)
		var lean := sin((i + 1.0) / n * PI) * bank
		_push(lean)
	return self


## Neigt die Bahn weich auf einen Winkel (rad, negativ = bergab).
func aim(meters: float, angle: float) -> Track:
	var now := asin(clampf(-_at.basis.z.y, -1.0, 1.0))
	return bend(meters, 0.0, angle - now)


func tip() -> Vector3:
	return _at.origin


func heading() -> float:
	return atan2(_at.basis.z.x, _at.basis.z.z)


func _push(lean := 0.0) -> void:
	var b := Basis(_at.basis.z, lean) * _at.basis
	_pos.append(_at.origin)
	_dir.append(-b.z)
	_up.append(b.y)


func _ready() -> void:
	add_to_group("track")
	length = (_pos.size() - 1) * STEP
	_box = AABB(_pos[0], Vector3.ZERO)
	for p in _pos:
		_box = _box.expand(p)
	_box = _box.grow(4.0)
	var n := _pos.size() - 1
	var stripes := func(_u: float, v: float) -> Color:
		return tones[0] if fmod(v * n * STEP / 4.0, 1.0) < 0.5 else tones[1]
	if rails:
		for side: float in [-0.8, 0.8]:
			var line := PackedVector3Array()
			for i in n + 1:
				line.append(point(i * STEP, side))
			Kit.candy(self, Kit.tube(line, 0.12, 8, false, stripes), Color.WHITE)
		for i in range(0, n, 3):
			var tie := Kit.candy(self, Kit.pillow(0.5, 0.16, 0.06), Color(0.45, 0.22, 0.1), _pos[i] - _up[i] * 0.3, {"rough": 0.8, "coat": 0.1})
			tie.basis = Basis(_dir[i].cross(_up[i]), _up[i], -_dir[i]).orthonormalized().scaled_local(Vector3(2.4, 1, 0.7))
	else:
		Kit.candy(self, Kit.surface(14, n, func(u: float, v: float) -> Vector3: return _skin(u, v, 0.0), stripes), Color.WHITE, Vector3.ZERO, {"rough": 0.2})
		Kit.candy(self, Kit.surface(14, n, func(u: float, v: float) -> Vector3: return _skin(1.0 - u, v, 0.35), stripes), Color.WHITE, Vector3.ZERO, {"rough": 0.4})
		for side: float in [-1.0, 1.0]:
			var line := PackedVector3Array()
			for i in range(0, n + 1, 2):
				line.append(point(i * STEP, side * half))
			Kit.candy(self, Kit.tube(line, 0.24, 8), Color(1, 0.8, 0.25), Vector3.ZERO, {"glow": 0.4})


func _skin(u: float, v: float, down: float) -> Vector3:
	var s := clampf(v, 0.0, 1.0) * length
	return point(s, (u - 0.5) * 2.0 * half) - up_at(s) * down


func _lerp(list: PackedVector3Array, s: float) -> Vector3:
	var x := clampf(s / STEP, 0.0, list.size() - 1.001)
	var i := int(x)
	return list[i].lerp(list[i + 1], x - i)


func dir_at(s: float) -> Vector3:
	return _lerp(_dir, s).normalized()


func up_at(s: float) -> Vector3:
	return _lerp(_up, s).normalized()


func side_at(s: float) -> Vector3:
	return dir_at(s).cross(up_at(s)).normalized()


func point(s: float, x := 0.0) -> Vector3:
	return _lerp(_pos, s) + side_at(s) * x + up_at(s) * cup * x * x


## Flächennormale quer zur Rinne.
func normal(s: float, x: float) -> Vector3:
	return (up_at(s) - side_at(s) * 2.0 * cup * x).normalized()


## Krümmung (1/m) als Vektor.
func curve_at(s: float) -> Vector3:
	return (dir_at(s + STEP) - dir_at(s - STEP)) / (2.0 * STEP)


## Trifft eine Kugel an pos mit Tempo vel die Bahn? Liefert (s, x) oder Vector2(-1, 0).
func catch_at(pos: Vector3, vel: Vector3) -> Vector2:
	if not _box.has_point(pos):
		return Vector2(-1, 0)
	var best := -1
	var best_d := INF
	for i in range(0, _pos.size(), 2):
		var d := _pos[i].distance_squared_to(pos)
		# an Kreuzungen zählt das Stück, in dessen Richtung man fährt
		if vel.length_squared() > 4.0 and _dir[i].dot(vel.normalized()) < 0.15:
			d += 9.0
		if d < best_d:
			best_d = d
			best = i
	if best_d > (half + 1.5) * (half + 1.5):
		return Vector2(-1, 0)
	var s := best * STEP
	for k in 2:
		s += (pos - _lerp(_pos, s)).dot(dir_at(s))
	if s < 0.0 or s > length - 0.2:
		return Vector2(-1, 0)
	var rel := pos - _lerp(_pos, s)
	var x := rel.dot(side_at(s))
	var over := rel.dot(up_at(s)) - cup * x * x
	if absf(x) > half + 0.3 or over > 0.35 or over < -1.2 or vel.dot(normal(s, x)) > 2.0:
		return Vector2(-1, 0)
	return Vector2(s, clampf(x, -half, half))


## Ein Schritt auf der Bahn. state = (s, x, Tempo längs, Tempo quer); steer = Beschleunigung
## längs und quer. Liefert den neuen Zustand; w der Rückgabe von press() < 0 heißt abheben.
func ride(state: Vector4, steer: Vector2, gravity: float, delta: float) -> Vector4:
	var s := state.x
	var g := Vector3.DOWN * gravity
	var bend_now := curve_at(s)
	var press := maxf(-g.dot(up_at(s)) + state.z * state.z * bend_now.dot(up_at(s)), 0.0)
	state.z += (g.dot(dir_at(s)) + steer.x) * delta
	var across := g.dot(side_at(s)) - state.z * state.z * bend_now.dot(side_at(s)) - 2.0 * cup * state.y * press + steer.y
	state.w += (across - state.w * 2.2) * delta
	state.x += state.z * delta
	state.y += state.w * delta
	if absf(state.y) > half - 0.3:
		state.y = clampf(state.y, -half + 0.3, half - 0.3)
		if state.w * state.y > 0.0:
			state.w *= -0.3
	return state


## Anpressdruck: negativ = die Kugel hebt ab.
func press(s: float, v: float, gravity: float) -> float:
	return gravity * up_at(s).y + v * v * curve_at(s).dot(up_at(s))
