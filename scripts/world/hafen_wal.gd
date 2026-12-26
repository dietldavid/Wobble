class_name HafenWal
extends Walkable
## Der Wal der Bucht. Erst schläft er, sein Rücken ist eine Insel. Fürs Finale springt er im
## Bogen am Leuchtturm vorbei; wird das Meer dabei fest, bleibt er in der Luft stehen.

const R := Vector3(5.5, 4.55, 9.4)
const LEAP := 4.4 ## Sekunden in der Luft
const DIVE := 4.6 ## Sekunden unter Wasser bis zum nächsten Sprung
const LANE := Vector3(0, 0, -22) ## Mitte des Bogens
const HALF := 20.0

var sea: Sea
var awake := false
var asleep_at := Vector3(14, 0, -21)
var clock := 0.0
var party := false
var _model: MeshInstance3D
var _tail: MeshInstance3D
var _wiggle := 0.0
var _snore := 2.0
var _zzz: Label3D
var _was_out := false


func _init(of: Sea) -> void:
	sea = of
	safe = false
	step_sound = "squeak"


func _ready() -> void:
	add_to_group("tippy")
	_model = Kit.model(self, "wal", Color.WHITE, Vector3.ZERO, {"rough": 0.12, "glow": 0.25, "coat": 1.0})
	_tail = Kit.model(_model, "walschwanz", Color.WHITE, Vector3(0, 0.15, -11.2), {"rough": 0.12, "glow": 0.25, "coat": 1.0})
	_zzz = PlayThings.sign_at(self, "Z z z", Vector3(0, 7.2, 4), 150, Color(0.85, 0.95, 1.0))
	global_position = sea.global_position + asleep_at + Vector3.DOWN * 3.0
	rotation.y = PI / 2.0


## 0..1 während des Sprungs, sonst -1.
func leap() -> float:
	return (clock - DIVE) / LEAP if awake and clock > DIVE else -1.0


## Höhe der Spritzkrone, 0..1.
func crown() -> float:
	var k := leap()
	return smoothstep(0.02, 0.26, k) * (1.0 - smoothstep(0.8, 1.0, k)) if k > 0.0 else 0.0


func spot(k: float) -> Vector3:
	return sea.global_position + LANE + Vector3(lerpf(-HALF, HALF, k), -7.0 + 17.6 * sin(PI * k), 0)


func wake() -> void:
	awake = true
	clock = 0.0
	_zzz.visible = false
	Sfx.play("whale", 1.2, 2.0)


func tip(solid: bool) -> void:
	_tail.set_instance_shader_parameter("rough", 0.12)
	if solid and leap() > 0.0:
		_wiggle = 1.0
		Sfx.play("whale", 1.7, 0.0)


func cork_to(pos: Vector3) -> float:
	return height(pos) if edge_distance(pos) > 0.3 else -INF


## Schnitt einer senkrechten Linie mit dem gedrehten Ellipsoid: x = Diskriminante, y = Höhe.
func _cut(pos: Vector3) -> Vector2:
	var inv := global_basis.orthonormalized().inverse()
	var o := inv * (Vector3(pos.x, 0, pos.z) - global_position) / R
	var d := inv * Vector3.UP / R
	var a := d.dot(d)
	var b := o.dot(d)
	var disc := b * b - a * (o.dot(o) - 1.0)
	return Vector2(disc, (-b + sqrt(maxf(disc, 0.0))) / a)


func edge_distance(pos: Vector3) -> float:
	if flat_distance(pos) > 12.0:
		return -1.0
	var c := _cut(pos)
	return sqrt(c.x) * 10.0 if c.x > 0.0 else -1.0


func height(pos: Vector3) -> float:
	return _cut(pos).y - 0.05


## Stampfen kitzelt: Er prustet, und die Fontäne trägt Klecks hoch.
func touched(_pos: Vector3, impact: float) -> void:
	_wiggle = maxf(_wiggle, impact)
	if impact < 1.0:
		Sfx.play("squeak", 0.5, -16.0)
		return
	Sfx.play("whale", 1.5, -2.0)
	spout()
	var p := Player.current
	if p:
		p.bounce(19.0)
		p.visual.jumped(true)


func spout() -> void:
	var at := _model.to_global(Vector3(0, 5.0, 3.2))
	for i in 3:
		Kit.burst(get_parent(), at + Vector3.UP * i * 1.2, Color(0.85, 1, 1), 34, 13.0, 0.17)
	Sfx.at("splash", at, 1.2, -4.0)


func _physics_process(delta: float) -> void:
	_wiggle = move_toward(_wiggle, 0.0, delta * 1.1)
	var w := sin(Waves.time * 24.0) * _wiggle * 0.05
	_model.scale = Vector3(1.0 + w, 1.0 - w, 1.0)
	var beat := 0.0 if sea.solid else sin(Waves.time * (4.5 if awake else 1.3))
	_tail.rotation.x = beat * 0.28
	if not awake:
		_moved = Vector3.ZERO
		if not sea.solid:
			var bob := sin(Waves.time * 0.9) * 0.35
			global_position.y = sea.global_position.y - 3.0 + bob
		_snore -= delta
		_zzz.visible = fmod(Waves.time, 3.0) < 2.0
		if _snore <= 0.0:
			_snore = 6.5
			Sfx.at("whale", global_position, 0.7, -8.0)
			if not sea.solid:
				spout()
		return
	if sea.solid:
		_moved = Vector3.ZERO
		if party:
			_wiggle = maxf(_wiggle, 0.35)
		return
	clock = fmod(clock + delta, DIVE + LEAP)
	var k := leap()
	var before := global_position
	var here := spot(k)
	if k < 0.0: # unten im Bogen zurück
		var u := smoothstep(0.0, 1.0, clock / DIVE)
		here = sea.global_position + LANE + Vector3(lerpf(HALF, -HALF, u), -7.0 - 1.5 * sin(PI * u), 13.0 * sin(PI * u))
	move_to(here)
	var go := here - before
	if go.length() > 0.004 and go.length() < 4.0:
		global_basis = global_basis.orthonormalized().slerp(Basis.looking_at(-go.normalized(), Vector3.UP), 1.0 - exp((-7.0 if k > 0.0 else -3.0) * delta))
	var out := here.y > sea.global_position.y - 1.0
	if out != _was_out:
		_was_out = out
		for i in 4:
			Kit.burst(get_parent(), Vector3(here.x + (i - 1.5) * 3.0, sea.global_position.y, here.z), Color(0.85, 1, 1), 40, 14.0, 0.24)
		sea.swell(Vector3(here.x, sea.global_position.y, here.z), 1.6)
		Sfx.at("splash", here, 0.6, 4.0)
		if out:
			Sfx.at("whale", here, 1.1, 2.0)
		if Player.current and Player.current.global_position.distance_to(here) < 40.0:
			Juice.add_shake(0.3)


## Eine Stufe der Spritzkrone.
class Zacke extends TipThings.Geyser:
	var whale: HafenWal

	func _init(of: HafenWal, tall_as: float) -> void:
		super(of.sea)
		whale = of
		high = tall_as

	func _ready() -> void:
		super()
		for c in get_children():
			if c is DiveThings.Current:
				c.queue_free()

	func at_time(_t: float) -> float:
		return lerpf(-1.6, high, whale.crown()) if whale else -1.6

	func edge_distance(pos: Vector3) -> float:
		return super(pos) if tall > 0.2 else -1.0

	func cork_to(pos: Vector3) -> float:
		return super(pos) if tall > 0.2 else -INF

	func tip(now_solid: bool) -> void:
		super(now_solid)
		if tall <= 0.2:
			_core.set_deferred("disabled", true)
			_spray.emitting = false

	func _physics_process(delta: float) -> void:
		visible = tall > -1.5 or whale.crown() > 0.0
		super(delta)
		if not sea.solid:
			_spray.emitting = tall > 0.2
