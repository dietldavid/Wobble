class_name Cookie
extends Walkable
## Schwebender Keks. Federt beim Landen nach und lässt sich von unten durchspringen.

const THICK := 0.7

var radius := 2.4
var _rest_y := 0.0
var _dip := Vector2.ZERO # x = Auslenkung, y = Geschwindigkeit


func _init(r := 2.4) -> void:
	radius = r


func _ready() -> void:
	_rest_y = position.y
	var dough := Kit.mat(Color(0.86, 0.5, 0.2), 0.75, 0.0)
	var chip := Kit.mat(Color(0.2, 0.08, 0.04), 0.25)
	Kit.part(self, Kit.cyl(radius - 0.12, radius, THICK), dough, Vector3(0, -THICK / 2, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(position)
	for i in int(radius * 7):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * (radius - 0.35)
		Kit.part(self, Kit.sphere(rng.randf_range(0.12, 0.22)), chip, Vector3(cos(a) * d, -0.02, sin(a) * d), Vector3(1, 0.4, 1))
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = THICK
	add_body(shape, Vector3(0, -THICK / 2, 0), LAYER_CAMERA)


func _physics_process(delta: float) -> void:
	_dip.y += (-_dip.x * 130.0 - _dip.y * 9.0) * delta
	_dip.x += _dip.y * delta
	position.y = _rest_y + _dip.x


func edge_distance(pos: Vector3) -> float:
	return radius + 0.1 - Vector2(pos.x - global_position.x, pos.z - global_position.z).length()


func touched(_pos: Vector3, impact: float) -> void:
	_dip.y -= 1.2 + impact * 3.5
