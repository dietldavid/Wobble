class_name Gummidrop
extends Enemy
## Hüpft auf Klecks zu. Jede Landung schickt eine kleine Welle los, die Klecks reiten kann.
## Ab Normal überspringt er flache Wellen und hüpft vor dem Schneebesen weg; eine hohe Welle
## oder zwei kurz hintereinander erwischen ihn. Der starke teilt sich in zwei kleine.

const HOP_EVERY := 2.4
const WAVE := 0.75
var wave := WAVE ## Höhe der Landewelle

var _timer := 1.2
var _air := false
var _hop_speed := 3.6
var _skip := 0.0 ## Pause, bis er wieder über eine Welle springen kann


func _init(on: Walkable = null, wait := 1.2) -> void:
	super(on)
	_timer = wait


func _build() -> void:
	skin = Konfekt.model(body, "bande_rowdy", Vector3.DOWN * 0.06, {"glow": 0.08})
	skin.add_child(BandeLeben.new(self, Vector3(0.19, 0.86, 0.4), Vector3(0.155, 0.174, 0.112)))
	burst_color = Color(0.45, 0.2, 1.0)
	if small:
		skin.scale = Vector3.ONE * 0.62
		touch_radius = 0.7
		tall = 0.8


func pose() -> int:
	if tossed:
		return BandeLeben.TOSSED
	if _air:
		return BandeLeben.FLY
	return BandeLeben.DUCK if _timer < 0.35 else BandeLeben.STAND


func _behave(delta: float, player: Player) -> void:
	_skip -= delta
	if _air:
		_vy -= 24.0 * delta
		global_position += (_dir * _hop_speed + Vector3.UP * _vy) * delta
		if _vy < 0.0 and island.edge_distance(global_position) > 0.0 and global_position.y <= island.height(global_position):
			_air = false
			Waves.add(global_position, wave * (0.6 if small else 1.0), false)
			Sfx.at("land", global_position, 0.7, -8.0)
			body.scale = Vector3(1.35, 0.6, 1.35)
		elif global_position.y < Tuning.SEA_Y:
			pop()
	else:
		global_position.y = island.height(global_position)
		if feels_wave():
			toss()
			return
		if _sees_wave():
			return
		if not player.frozen:
			_timer -= delta
		if _timer < 0.35: # Ankündigung: duckt sich vor dem Sprung
			body.scale = body.scale.lerp(Vector3(1.25, 0.7, 1.25), 1.0 - exp(-14.0 * delta))
		if _timer <= 0.0:
			if _to(player).length() < 15.0 and not Brawl.may(self, 0.9):
				_timer = 0.3
				return
			_timer = HOP_EVERY * float(Balance.of("pause"))
			_hop(player)
	if _air or _timer >= 0.35:
		body.scale = body.scale.lerp(Vector3.ONE, 1.0 - exp(-7.0 * delta))


## Flache Wellen von Klecks überspringt er auf der Stelle, dann muss er verschnaufen.
func _sees_wave() -> bool:
	var limit := float(Balance.of("hop_over"))
	if limit <= 0.0 or _skip > 0.0:
		return false
	for w in Waves.active:
		if not w.by_player or w.strength_at(w.age) > limit:
			continue
		var gap := Vector2(global_position.x - w.origin.x, global_position.z - w.origin.z).length() - w.radius_at(w.age)
		if gap > 0.3 and gap < w.speed * 0.26:
			_skip = 2.6
			_dir = Vector3.ZERO
			_vy = 8.5
			_air = true
			Sfx.at("jump", global_position, 1.3, -8.0)
			return true
	return false


func _hop(player: Player) -> void:
	var to := _to(player)
	_hop_speed = 3.6 * float(Balance.of("speed"))
	_dir = to.normalized() if to.length() < 15.0 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	_stay_inside()
	body.rotation.y = atan2(_dir.x, _dir.z)
	_vy = 7.0
	_air = true


func _stay_inside() -> void:
	if island.edge_distance(global_position + _dir * 4.0) < 1.5:
		_dir = (island.global_position - global_position)
		_dir.y = 0
		_dir = _dir.normalized()


func _can_dodge() -> bool:
	return not _air


## Satz zur Seite nach hinten, danach sofort der Gegensprung.
func _dodge(_player: Player, away: Vector3) -> void:
	_dir = away.rotated(Vector3.UP, 0.9 if randf() < 0.5 else -0.9)
	_stay_inside()
	_hop_speed = 9.0
	_vy = 6.0
	_air = true
	_timer = 0.36
	Sfx.at("squeak", global_position, 1.3, -8.0)


func pop() -> void:
	if strong and not is_queued_for_deletion():
		for i in 2:
			var bit := Gummidrop.new(island, 1.0 + i * 0.5)
			bit.small = true
			bit.position = position
			get_parent().add_child(bit)
			bit._dir = Vector3.RIGHT.rotated(Vector3.UP, body.rotation.y + PI * i)
			bit._stay_inside()
			bit._hop_speed = 5.0
			bit._vy = 8.0
			bit._air = true
			split.emit(bit)
	super()
