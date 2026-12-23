class_name Coin
extends Node3D
## Goldtaler. Klebt auf Gelee (island gesetzt) oder schwebt frei; fliegt nahe am Spieler zu ihm.

signal collected

var island: JellyIsland
var _pull := 0.0
var _model: MeshInstance3D
static var _streak := 0
static var _last := 0


func _init(on: JellyIsland = null) -> void:
	island = on


func _ready() -> void:
	_model = Kit.part(self, Kit.cyl(0.34, 0.34, 0.1), Kit.mat(Color(1.0, 0.72, 0.15), 0.2, 0.5, 0.85))
	_model.rotation.x = PI / 2
	var core := Kit.part(_model, Kit.cyl(0.22, 0.22, 0.14), Kit.mat(Color(1.0, 0.85, 0.4), 0.15, 0.5, 0.6))
	(core.material_override as StandardMaterial3D).emission_enabled = true
	(core.material_override as StandardMaterial3D).emission = Color(0.6, 0.35, 0.05)


func _physics_process(delta: float) -> void:
	rotation.y += 3.0 * delta
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	var target := player.global_position + Vector3.UP * 0.8
	var dist := global_position.distance_to(target)
	if dist < 2.6 or _pull > 0.0:
		_pull += 45.0 * delta
		global_position = global_position.move_toward(target, _pull * delta)
	elif island:
		global_position.y = island.height(global_position) + 0.8
	if dist < 0.8:
		# Schnell hintereinander gesammelt: Ton steigt.
		var t := Time.get_ticks_msec()
		_streak = mini(_streak + 1, 12) if t - _last < 900 else 0
		_last = t
		Sfx.play("coin", pow(2.0, _streak / 12.0), -12.0)
		Kit.burst(get_parent(), global_position, Color(1, 0.85, 0.35), 8, 4.0, 0.07)
		player.collect()
		collected.emit()
		queue_free()
