class_name ViewZone
extends Node3D
## Bereich mit eigener Kameraansicht. Die Steuerung richtet sich danach, und wo es die Lesbarkeit
## verlangt, bleibt Klecks auf einer Ebene.
##   SIDE   Puppenhaus: Kamera steht auf +Z der Zone, rechts im Bild ist +X der Zone
##   TOP    von oben auf eine waagerechte Ebene
##   WATCH  hinter Klecks, immer mit Blick auf subject (Bosse)

enum Kind { SIDE, TOP, WATCH }

static var all: Array[ViewZone] = []

var kind := Kind.SIDE
var size := Vector3(20, 20, 8)
var distance := 20.0
var subject: Node3D
var on := true
var wide := 50.0

var _focus := Vector3.INF


func _init(what: Kind, area: Vector3, how_far: float) -> void:
	kind = what
	size = area
	distance = how_far


func _enter_tree() -> void:
	all.append(self)


func _exit_tree() -> void:
	all.erase(self)


static func at(pos: Vector3) -> ViewZone:
	for z in all:
		if z.on and z.holds(pos):
			return z
	return null


func holds(pos: Vector3) -> bool:
	var d := (to_local(pos)).abs()
	return d.x < size.x / 2 and d.y < size.y / 2 and d.z < size.z / 2


## Blickrichtung der Kamera als Gierwinkel, wie bei FollowCamera.yaw.
func yaw(player_at: Vector3) -> float:
	if kind == Kind.WATCH and is_instance_valid(subject):
		var d := subject.global_position - player_at
		if Vector2(d.x, d.z).length() > 1.0:
			return atan2(-d.x, -d.z)
	return global_rotation.y


## Eingabe (links/rechts, vor/zurück) in eine Schwimmrichtung übersetzen.
func steer(input: Vector2, player_at: Vector3) -> Vector3:
	match kind:
		Kind.SIDE: return global_basis.x * input.x + Vector3.UP * -input.y
		Kind.TOP: return global_basis.x * input.x + global_basis.z * input.y
	return Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw(player_at))


## Richtung auf die Ebene der Zone legen.
func flatten(v: Vector3) -> Vector3:
	var n := global_basis.z if kind == Kind.SIDE else Vector3.UP
	return v - n * v.dot(n)


## Punkt auf die Ebene der Zone legen.
func hold(pos: Vector3) -> Vector3:
	return global_position + flatten(pos - global_position)


## Kamera für dieses Bild.
func frame(player: Player, delta: float) -> Transform3D:
	var at := player.get_global_transform_interpolated().origin + Vector3.UP * 0.9
	var want := at + flatten(player.velocity) * 0.25
	if _focus == Vector3.INF or _focus.distance_to(want) > 14.0:
		_focus = want
	_focus = _focus.lerp(want, 1.0 - exp(-5.0 * delta))
	var from := Vector3.ZERO
	match kind:
		Kind.SIDE:
			from = _focus + global_basis.z * distance + Vector3.UP * distance * 0.06
		Kind.TOP: # Mitte der Zone und Klecks teilen sich das Bild
			var mid := _focus.lerp(global_position, 0.65)
			from = mid + Vector3.UP * distance + global_basis.z * distance * 0.3
			return Transform3D(Basis.IDENTITY, from).looking_at(mid, -global_basis.z)
		Kind.WATCH:
			var goal := subject.global_position if is_instance_valid(subject) else global_position
			var turn := Basis(Vector3.UP, yaw(at))
			from = _focus + turn * Vector3(0, distance * 0.85, distance)
			return Transform3D(Basis.IDENTITY, from).looking_at(_focus.lerp(goal, 0.45), Vector3.UP)
	return Transform3D(Basis.IDENTITY, from).looking_at(_focus, Vector3.UP)


func forget() -> void:
	_focus = Vector3.INF
