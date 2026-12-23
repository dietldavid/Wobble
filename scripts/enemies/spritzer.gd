class_name Spritzer
extends Enemy
## Sahnespritzer: steht fest und schießt Sahnekleckse im Bogen. Ein Ring zeigt, wo sie landen.
## Mit dem Schneebesen lassen sie sich zurückschlagen. Ab Normal schießt er Salven und wehrt
## sich gegen Nahkampf mit einem Sahnering: er bläht sich auf, dann hilft nur Abstand oder ein Sprung.

const EVERY := 2.7
const RANGE := 19.0
const RING := 3.7

var _time := 1.0
var _squeeze := 0.0
var _left := 0 ## Schüsse, die in der Salve noch kommen
var _puff := 0.0 ## Restzeit der Ankündigung des Sahnerings
var _rest := 0.0


func _build() -> void:
	skin = Kit.model(body, "spritzer", Color.WHITE, Vector3.ZERO, {"rough": 0.4, "coat": 0.4})
	Kit.swirl(0.42, 0.6) # Netz der Kleckse schon beim Laden berechnen
	burst_color = Color(1, 0.95, 0.9)
	kind = "sahne"
	touch_radius = 1.05
	tall = 1.6


func _behave(delta: float, player: Player) -> void:
	global_position.y = island.height(global_position)
	var to := _to(player)
	_face(to, delta, 5.0)
	_squeeze = lerpf(_squeeze, 0.0, 1.0 - exp(-9.0 * delta))
	_rest -= delta
	if _puff > 0.0:
		_ring(delta, player, to)
		return
	if Balance.level > 0 and _rest <= 0.0 and to.length() < 5.2 and absf(player.global_position.y - global_position.y) < 2.5:
		_puff = 0.6 * float(Balance.of("warn"))
		Sfx.at("windup", global_position, 0.7, -4.0)
		return
	if to.length() < RANGE and absf(player.global_position.y - global_position.y) < 9.0:
		_time -= delta
	if _time < 0.5: # Ankündigung: zieht sich zusammen
		_squeeze = lerpf(_squeeze, 0.28, 1.0 - exp(-10.0 * delta))
	if _time <= 0.0:
		if _left == 0:
			if not Brawl.may(self, 1.2):
				_time = 0.3
				return
			_left = int(Balance.of("volley")) + (2 if strong else 0)
		_left -= 1
		_time = 0.28 if _left > 0 else EVERY * float(Balance.of("pause"))
		_squeeze = -0.3
		_shoot(player)
	body.scale = Vector3(1 + _squeeze * 0.6, 1 - _squeeze, 1 + _squeeze * 0.6)


## Bläht sich auf, dann spritzt Sahne flach nach allen Seiten.
func _ring(delta: float, player: Player, to: Vector3) -> void:
	_puff -= delta
	body.scale = body.scale.lerp(Vector3(1.45, 1.1, 1.45), 1.0 - exp(-7.0 * delta))
	body.position.x = sin(_puff * 80.0) * 0.04
	if _puff > 0.0:
		return
	body.position.x = 0.0
	_rest = 2.6 * float(Balance.of("pause"))
	_time = maxf(_time, 0.8)
	_squeeze = 0.35
	Kit.ring(get_parent(), global_position + Vector3.UP * 0.4, Color(1, 0.97, 0.93), RING, 0.3)
	for i in 8:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		Kit.burst(get_parent(), global_position + way * 2.0 + Vector3.UP * 0.4, Color(1, 0.97, 0.93), 6, 5.0, 0.16)
	Sfx.at("splat", global_position, 0.7, -2.0)
	if to.length() < RING and player.global_position.y < global_position.y + 1.1:
		player.hurt(global_position)


func _shoot(player: Player) -> void:
	var blob := CreamBlob.new()
	blob.owner_enemy = self
	get_parent().add_child(blob)
	var from := global_position + Vector3.UP * 0.9 + body.global_basis.z * 0.8
	var lead := Vector3(player.velocity.x, 0, player.velocity.z) * (0.55 + _left * 0.45)
	if _left % 2 == 1: # jeder zweite Klecks der Salve geht daneben und versperrt den Ausweg
		lead += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 2.2
	var goal := player.global_position + lead
	var under := Walkable.below(goal + Vector3.UP, 1.0)
	goal.y = under.height(goal) if under else player.global_position.y
	blob.launch(from, goal, 1.15)
	Sfx.at("squirt", global_position, 1.0, -4.0)


## In der Ankündigung des Sahnerings prallt der Schneebesen ab.
func whirled(from: Vector3) -> void:
	if _puff > 0.0:
		return
	super(from)
