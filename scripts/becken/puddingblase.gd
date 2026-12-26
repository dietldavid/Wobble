class_name Puddingblase
extends Walkable
## Blase in der Puddinghaut: wölbt sich, zittert, platzt beim Draufspringen und wirft Klecks hoch
## (Stampfer höher). Wer von Blase zu Blase hüpft, spielt eine Tonleiter hinauf.

const GROW := 0.9
const BACK := 2.4 ## Sekunden bis zur nächsten Blase
const NOTES := [0, 2, 4, 5, 7, 9, 11, 12]

static var _chain := 0
static var _last := -9.0

var radius := 2.2
var sea: Meer
var _up := 0.0 ## 0 = flach, 1 = voll
var _wait := 0.0
var _wobble := Vector2.ZERO
var _dome: MeshInstance3D


func _init(on: Meer, r := 2.2, power := 15.0) -> void:
	sea = on
	radius = r
	bounce = power
	safe = false


func _ready() -> void:
	_dome = Kit.candy(self, Kit.sphere(1.0), Color(1.0, 0.8, 0.36), Vector3.ZERO, {"glow": 0.35, "rough": 0.08, "coat": 1.0})
	_wait = randf() * 0.4


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and sea.solid:
		_up = move_toward(_up, 1.0, delta / GROW)
	elif not sea.solid:
		_up = 0.0
	_wobble.y += (-_wobble.x * 240.0 - _wobble.y * 7.0) * delta
	_wobble.x += _wobble.y * delta
	position.y = sea.skin.height(global_position)
	var p := Player.current
	if p and _up > 0.55 and not p.dead and p.velocity.y <= 0.1 and p.stomp == Player.Stomp.NONE: # hineingelaufen oder sie wächst unter den Füßen
		if flat_distance(p.global_position) < radius * 0.8 and p.global_position.y < height(p.global_position) - 0.05 and p.global_position.y > position.y - 0.6:
			touched(p.global_position, 0.3)
			p.bounce(bounce)
			p.visual.jumped(false)
	var k := ease(_up, -1.8)
	var shake := sin(Waves.time * 21.0 + position.x) * 0.012 * k
	_dome.visible = k > 0.02
	_dome.scale = Vector3(radius * (1.0 + _wobble.x * 0.5 + shake), radius * 0.68 * k * (1.0 - _wobble.x + shake) + 0.01, radius * (1.0 + _wobble.x * 0.5 - shake))


func edge_distance(pos: Vector3) -> float:
	return radius * 0.86 - flat_distance(pos) if _up > 0.55 else -1.0


func height(pos: Vector3) -> float:
	var d := flat_distance(pos) / radius
	return global_position.y + radius * 0.68 * _up * sqrt(maxf(1.0 - d * d, 0.0))


func touched(_pos: Vector3, impact: float) -> void:
	_chain = _chain + 1 if Waves.time - _last < 2.6 else 0
	_last = Waves.time
	var note: int = NOTES[mini(_chain, NOTES.size() - 1)]
	Sfx.play("pop", pow(2.0, note / 12.0), -2.0)
	Sfx.play("boing", pow(2.0, note / 12.0) * 0.9, -10.0)
	Kit.burst(get_parent(), global_position + Vector3.UP * radius * 0.5, Color(1.0, 0.86, 0.45), 26, 8.0, 0.16)
	Kit.ring(get_parent(), global_position + Vector3.UP * 0.2, Color(1, 0.95, 0.75), radius * 1.6)
	Waves.add(sea.skin.wave_origin(global_position), 0.5 + impact * 0.5, false)
	Juice.rumble(0.3, 0.2, 0.12)
	_up = 0.0
	_wait = BACK
	_wobble.y = 10.0
