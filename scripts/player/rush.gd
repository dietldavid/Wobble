class_name Rush
extends Node3D
## Zuckerrausch: besiegte Gegner füllen die Leiste, ausgelöst wird er von Hand.
## Zahlen in balance.gd.

signal changed

var fill := 0.0
var left := 0.0 ## Restzeit, > 0 = aktiv
var _p: Player
var _last_kind := ""
var _chain := 0
var _chain_left := 0.0
var _light: OmniLight3D
var _sparks: CPUParticles3D


func _init(player: Player) -> void:
	_p = player


func _ready() -> void:
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.75, 0.3)
	_light.omni_range = 9.0
	_light.light_energy = 0.0
	_light.visible = false
	_light.position.y = 1.2
	add_child(_light)
	_sparks = Kit.particles(Color(1.0, 0.8, 0.25), 40, 4.0, 0.08)
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparks.emission_sphere_radius = 0.7
	_sparks.position.y = 0.8
	_sparks.gravity = Vector3(0, 3, 0)
	_sparks.emitting = false
	add_child(_sparks)


func active() -> bool:
	return left > 0.0


func speed() -> float:
	return Balance.RUSH_SPEED if left > 0.0 else 1.0


## Ein Gegner ist besiegt: Abwechslung und Tempo füllen stärker.
func beaten(kind: String) -> void:
	_chain = _chain + 1 if _chain_left > 0.0 else 0
	_chain_left = Balance.RUSH_CHAIN_TIME
	if left > 0.0:
		return
	var gain := Balance.RUSH_PER_FOE * float(Balance.of("rush")) * (1.0 + _chain * Balance.RUSH_CHAIN)
	if kind != _last_kind:
		gain *= Balance.RUSH_NEW_KIND
	_last_kind = kind
	add(gain)


func add(amount: float) -> void:
	var was := fill
	fill = clampf(fill + amount, 0.0, 1.0)
	if fill >= 1.0 and was < 1.0:
		Sfx.play("ready", 1.0, -6.0)
	changed.emit()


func hit() -> void:
	if left <= 0.0:
		add(-Balance.RUSH_HIT)


func start() -> bool:
	if fill < 1.0 or left > 0.0:
		return false
	left = Balance.RUSH_TIME
	Sfx.play("rush", 1.0, -3.0)
	Juice.freeze(0.09)
	Juice.add_shake(0.35)
	Juice.rumble(0.8, 0.8, 0.4)
	Kit.ring(_p.get_parent(), _p.global_position, Color(1, 0.85, 0.3), 6.0, 0.5)
	Kit.confetti(_p.get_parent(), _p.global_position + Vector3.UP, 60)
	_p.visual.cheer(1.0)
	return true


func stop() -> void:
	left = 0.0
	fill = 0.0
	changed.emit()


func _physics_process(delta: float) -> void:
	_chain_left -= delta
	if left > 0.0:
		left -= delta
		fill = maxf(left / Balance.RUSH_TIME, 0.0)
		Music.excite(0.3)
		if left <= 0.0:
			stop()
			Sfx.play("windup", 0.6, -10.0)
	_sparks.emitting = left > 0.0
	_light.light_energy = lerpf(_light.light_energy, 2.6 + sin(Waves.time * 18.0) * 0.5 if left > 0.0 else 0.0, 1.0 - exp(-8.0 * delta))
	_light.visible = _light.light_energy > 0.02
