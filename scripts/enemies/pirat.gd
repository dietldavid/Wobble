class_name Pirat
extends Gummidrop
## Gummipirat auf dem kippbaren Meer. Ist es fest, hüpft und kämpft er. Wird es flüssig, strampelt
## er hilflos; erstarrt es wieder, steckt er bis zum Hals fest und lässt sich wegkicken.

const STUCK_TIME := 5.0

var sea: Sea
var sunk := false
var _stuck := 0.0


func _init(on: Sea, wait := 1.2) -> void:
	super(on.skin, wait)
	sea = on
	wave = 0.4 # der ganze Hafen ist eine Fläche: große Ringe liefen bis in die Wiesen


func _build() -> void:
	super()
	add_to_group("tippy")
	# Kopftuch und Augenklappe
	var cloth := Kit.candy(skin, Kit.sphere(0.45), Color(0.9, 0.08, 0.2), Vector3(0, 0.98, -0.03), {"rough": 0.6, "coat": 0.1})
	cloth.scale = Vector3(1.0, 0.62, 1.0)
	Kit.candy(skin, Kit.sphere(0.14), Color(0.9, 0.08, 0.2), Vector3(0.38, 0.95, -0.3), {"rough": 0.6})
	Kit.candy(skin, Kit.sphere(0.15), Color(0.05, 0.03, 0.08), Vector3(0.19, 0.76, 0.5), {"rough": 0.4}).scale.z = 0.5


func cork_to(_pos: Vector3) -> float:
	return -INF


func tip(solid: bool) -> void:
	if solid and sunk:
		_stuck = STUCK_TIME
		body.scale = Vector3.ONE
		Sfx.at("squeak", global_position, 0.6, -6.0)
	elif not solid and not tossed and not _air:
		_sink()


func _sink() -> void:
	sunk = true
	_air = false
	Kit.burst(get_parent(), global_position, sea.tone, 16, 6.0, 0.12)
	Sfx.at("splash", global_position, 1.6, -8.0)


func _behave(delta: float, player: Player) -> void:
	if not sea.solid:
		if _air: # war gerade in der Luft: plumpst hinein
			_vy -= 24.0 * delta
			global_position += (_dir * _hop_speed + Vector3.UP * _vy) * delta
			if global_position.y < sea.level(global_position) - 0.3:
				_sink()
			return
		sunk = true
		var away := _to(player)
		if away.length() < 6.0:
			global_position -= away.normalized() * 1.1 * delta
		global_position.y = lerpf(global_position.y, sea.level(global_position) - 0.72 + sin(Waves.time * 7.0 + _home.x) * 0.09, 1.0 - exp(-8.0 * delta))
		body.rotation.z = sin(Waves.time * 9.0 + _home.z) * 0.22
		return
	if sunk:
		_stuck -= delta
		global_position.y = sea.level(global_position) - 0.62
		body.rotation.z = sin(Waves.time * 26.0) * 0.07 * smoothstep(2.0, 0.0, _stuck)
		if _stuck <= 0.0: # arbeitet sich heraus
			sunk = false
			_dir = Vector3.ZERO
			_vy = 8.0
			_air = true
			Kit.burst(get_parent(), global_position + Vector3.UP * 0.5, TipThings.VANILLA, 14, 6.0, 0.13)
			Sfx.at("pop", global_position, 0.7, -6.0)
		return
	body.rotation.z = 0.0
	super(delta, player)


## Eingesunken kann er nicht wehtun, und jeder Rempler kickt ihn weg.
func _contact(player: Player) -> void:
	if not sunk:
		super(player)
		return
	var d := player.global_position - global_position
	if Vector2(d.x, d.z).length() > touch_radius + 0.35 or absf(d.y) > 2.2:
		return
	if sea.solid or player.whirl_left > 0.0 or player.surfing:
		toss(9.0, _away(player.global_position), 15.0)
		Sfx.play("bonk", 1.2, -5.0)
		Juice.freeze(0.06)
		Juice.add_shake(0.25)


func _fly(delta: float) -> void:
	if not sea.solid and _vy < 0.0 and global_position.y < sea.level(global_position):
		Kit.burst(get_parent(), global_position, sea.tone, 30, 8.0, 0.15)
		pop()
		return
	super(delta)
