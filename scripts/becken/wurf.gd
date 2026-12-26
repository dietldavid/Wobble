class_name Wurf
extends Fahrt
## Klecks wird geworfen (Walbuckel, Fontäne, Niesen, Korken): Der waagrechte Schwung bleibt bis zur
## Landung erhalten, statt wie sonst sofort zu bremsen. Lenken, Stampfen und Schweben gehen weiter.

const STEER := 16.0 ## m/s² durch Lenken
const DRIFT := 6.5 ## so weit darf das Lenken vom Schwung abweichen, m/s

var _flat := Vector3.ZERO
var _bent := Vector3.ZERO
var _time := 0.0


static func fling(p: Player, push: Vector3, star := true) -> Wurf:
	var w := Wurf.new()
	p.get_parent().add_child(w)
	p.bounce(push.y)
	w._flat = Vector3(push.x, 0, push.z)
	p.velocity.x = push.x
	p.velocity.z = push.z
	w.begin(p)
	if star:
		p.visual.jumped(true)
	return w


func drive(p: Player, delta: float) -> bool:
	_time += delta
	var wet := p.form is DiveForm and (p.form as DiveForm).swimming
	if p.dead or wet or p.stomp != Player.Stomp.NONE or _time > 6.0 or _time > 0.15 and p.grounded:
		p.ride = null
		ended.emit()
		queue_free()
		return false
	var input := Vector2.ZERO if p.frozen else Input.get_vector("left", "right", "forward", "back")
	var wish := Basis(Vector3.UP, p.camera_yaw) * Vector3(input.x, 0, input.y)
	_bent = (_bent + wish * STEER * delta).limit_length(DRIFT)
	if wish.length() < 0.1:
		_bent = _bent.lerp(Vector3.ZERO, 1.0 - exp(-1.5 * delta))
	p.velocity.x = _flat.x + _bent.x
	p.velocity.z = _flat.z + _bent.z
	return false
