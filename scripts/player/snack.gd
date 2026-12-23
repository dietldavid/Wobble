class_name Snack
extends RefCounted
## Die mitgenommene Leckerei und ihre Wirkung. Zahlen in balance.gd.

var id := ""
var guarded := false ## Zuckerguss ist hart
var _p: Player
var _air_jump := false
var _refill := 0.0


func _init(player: Player) -> void:
	_p = player


func take(recipe: String) -> void:
	id = recipe
	guarded = id == "guss"
	_air_jump = id == "brause"


func tick(delta: float) -> void:
	if _p.grounded:
		_air_jump = id == "brause"
	if id == "guss" and not guarded:
		_refill -= delta
		if _refill <= 0.0:
			guarded = true
			Sfx.play("ok", 1.4, -12.0)


func stomped(pos: Vector3, amp: float) -> void:
	if id != "sahne":
		return
	await _p.get_tree().create_timer(Balance.SAHNE_DELAY, false).timeout
	if is_instance_valid(_p):
		Waves.add(pos, amp * Balance.SAHNE_AMP, true)
		Kit.ring(_p.get_parent(), pos, Color(1, 0.96, 0.9), 2.5)
		Sfx.play("stomp", 1.5, -10.0)


func try_air_jump() -> bool:
	if not _air_jump:
		return false
	_air_jump = false
	return true


func absorbs() -> bool:
	if not guarded:
		return false
	guarded = false
	_refill = Balance.GUSS_REFILL
	Sfx.play("glass", 1.2, -6.0)
	Kit.burst(_p.get_parent(), _p.global_position + Vector3.UP * 0.8, Color(1, 0.6, 0.8), 26, 7.0, 0.12)
	return true
