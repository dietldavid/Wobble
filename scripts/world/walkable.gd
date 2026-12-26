class_name Walkable
extends Node3D
## Begehbare Fläche mit berechneter Höhe. Klecks fragt height() ab, statt gegen einen
## Physikkörper zu stoßen. Von unten kann man hindurchspringen, sofern ein Baustein
## keine eigenen Wände (Ebene 1) mitbringt.

const LAYER_SOLID := 1 ## Wände, an denen Klecks anstößt
const LAYER_CAMERA := 2 ## nur für die Kamera

static var all: Array[Walkable] = []

var carries_waves := false ## Wellen sind hier sichtbar und tragen
var speed_factor := 1.0
var jump_factor := 1.0
var bounce := 0.0 ## Absprungtempo beim Berühren, 0 = keins
var safe := true ## taugt als Rückkehrpunkt nach einem Sturz
var step_sound := "step"
var gain := 1.0 ## wie stark der Boden Wellen mitmacht
var grip := 1.0 ## 1 = normaler Halt, klein = Eis
var soft := false ## gibt unter den Füßen nach (nur Optik)

var _moved := Vector3.ZERO


func _enter_tree() -> void:
	all.append(self)
	process_physics_priority = -20


func _exit_tree() -> void:
	all.erase(self)


## Schlafende Abschnitte tragen nicht.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED:
		all.erase(self)
	elif what == NOTIFICATION_ENABLED and is_inside_tree() and not self in all:
		all.append(self)


## Abstand zum Rand, positiv innerhalb.
func edge_distance(_pos: Vector3) -> float:
	return -1.0


## Oberflächenhöhe in Weltkoordinaten.
func height(_pos: Vector3) -> float:
	return global_position.y


## Bezugshöhe für das Wellenfeld.
func wave_base() -> float:
	return global_position.y


## Ursprung einer Welle, die jemand hier auslöst.
func wave_origin(pos: Vector3) -> Vector3:
	return pos


## Delle unter den Füßen (nur Optik).
func set_dent(_pos: Vector3, _amount: float) -> void:
	pass


## Klecks ist gelandet; impact 0..1 (1 = Stampfer).
func touched(_pos: Vector3, _impact: float) -> void:
	pass


## Wie weit die Fläche Klecks seit dem letzten Schritt mitgenommen hat (nur waagrecht).
func carry() -> Vector3:
	return Vector3(_moved.x, 0, _moved.z)


## Bewegliche Bausteine rufen das statt global_position = ... auf.
func move_to(pos: Vector3) -> void:
	_moved = pos - global_position
	global_position = pos


func normal(pos: Vector3) -> Vector3:
	var e := 0.15
	var h := height(pos)
	return Vector3(h - height(pos + Vector3(e, 0, 0)), e, h - height(pos + Vector3(0, 0, e))).normalized()


## Höchste begehbare Fläche unter einem Punkt, oder null.
static func below(pos: Vector3, tolerance := 0.3) -> Walkable:
	var best: Walkable = null
	var best_h := -INF
	for w in all:
		if w.edge_distance(pos) < 0.0:
			continue
		var h := w.height(pos)
		if h <= pos.y + tolerance and h > best_h:
			best = w
			best_h = h
	return best


func flat_distance(pos: Vector3) -> float:
	return Vector2(pos.x - global_position.x, pos.z - global_position.z).length()


func add_body(shape: Shape3D, pos: Vector3, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	body.position = pos
	add_child(body)
	return body
