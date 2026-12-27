class_name Strampler
extends Gummidrop
## Gummi im Schwimmreifen mitten auf der Fahrbahn. Wer obenauf angerauscht kommt, kegelt ihn davon: Das kostet
## nichts und bringt Taler. Ein paar Sekunden später strampelt er wieder da, Taler gibt es nur einmal.

const WORTH := 2
const BACK := 14.0 ## s bis zur Rückkehr

var hitter: Callable ## liefert Vector4(Ort, Reichweite) dessen, der ihn umkegelt; Reichweite 0 = gerade nicht
var solid: Callable ## ist die Bahn gerade fest?
var team: Array = [] ## die anderen aus der Gruppe: alle auf einmal ist ein Volltreffer
var gone := 0.0
var _paid := false
var _place := Vector3.ZERO
var _spin := Vector3.ZERO
var _ring: MeshInstance3D


func _build() -> void:
	super()
	remove_from_group("lasso")
	remove_from_group("creamable")
	remove_from_group("hittable")
	remove_from_group("enemy")
	_place = position
	var hoop := PackedVector3Array()
	for k in 24:
		hoop.append(Vector3(cos(TAU * k / 24.0), 0, sin(TAU * k / 24.0)) * 0.95)
	_ring = Teig.part(body, Kit.tube(hoop, 0.24, 10, true), Color(1.0, 0.45, 0.5), Teig.GUSS, Vector3(0, 0.5, 0))


func pose() -> int:
	return BandeLeben.TOSSED if gone > 0.0 else BandeLeben.STUCK if solid.call() else BandeLeben.SWIM


func _physics_process(delta: float) -> void:
	var p := Player.current
	if p == null or p.global_position.distance_to(global_position) > 160.0:
		return
	if gone > 0.0:
		gone -= delta
		_vy -= 24.0 * delta
		position += (_dir * _fling + Vector3.UP * _vy) * delta
		body.rotation += _spin * delta
		visible = gone > BACK - 1.6
		if gone <= 0.0:
			position = _place
			body.rotation = Vector3.ZERO
			visible = true
			reset_physics_interpolation()
		return
	position.y = _place.y - 0.5 * scale.y + (0.0 if solid.call() else 0.14 * sin(Waves.time * 3.0 + _place.x))
	body.rotation.z = sin(Waves.time * (16.0 if solid.call() else 4.0) + _place.z) * 0.1
	_face(p.global_position - global_position, delta, 4.0)
	var by: Vector4 = hitter.call()
	var at := Vector3(by.x, by.y, by.z)
	if by.w > 0.0 and at.distance_to(global_position) < by.w:
		_bowl(p, at)


func _bowl(p: Player, from: Vector3) -> void:
	gone = BACK
	_dir = (_away(from) + p.velocity.normalized() * 0.8).normalized()
	_fling = 17.0
	_vy = 13.0 * minf(scale.y, 1.6)
	_spin = Vector3(9.0, 4.0, 7.0)
	Sfx.at("bonk", from, randf_range(1.1, 1.4), -2.0)
	Sfx.at("boing", from, 1.3, -5.0)
	Kit.burst(get_parent(), global_position + Vector3.UP, burst_color.lightened(0.3), 18, 8.0, 0.14)
	Juice.add_shake(0.18)
	p.visual.won()
	if not _paid:
		_paid = true
		for i in WORTH:
			p.collect()
	for other: Strampler in team:
		if other.gone <= 0.0:
			return
	Sfx.play("cheer", 1.1, -7.0)
	Kit.confetti(get_parent(), global_position + Vector3.UP * 2.0, 26)
