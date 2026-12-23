class_name Thumper
extends Node3D
## Stampfkuchen: ein Törtchen, das im Takt auf die Insel knallt und goldene Wellen schickt.
## Klecks kann sie genauso reiten wie eigene.

var island: JellyIsland
var every := 3.0
var amp := 1.4
var phase := 0.0
var _body: Node3D
var _count := 0


func _init(on: JellyIsland, seconds := 3.0, strength := 1.4, offset := 0.0) -> void:
	island = on
	every = seconds
	amp = strength
	phase = offset


func _ready() -> void:
	_count = _beat()
	_body = Node3D.new()
	add_child(_body)
	Kit.model(_body, "cupcake", Color(1.0, 0.72, 0.1), Vector3.ZERO, {"rough": 0.3}).scale = Vector3.ONE * 1.5
	for x: float in [-1.0, 1.0]: # Führungsstangen
		Kit.candy(self, Kit.cane(7.5, 0.2, 1.9, Color(1, 0.6, 0.05), Color(1, 1, 1)), Color.WHITE, Vector3(x * 1.9, 0, 0)).rotation.y = 0.0 if x < 0 else PI


func _beat() -> int:
	return int(floor((Waves.time + phase) / every))


func _physics_process(_delta: float) -> void:
	var f := fposmod((Waves.time + phase) / every, 1.0)
	# hoch ziehen, kurz zittern, fallen
	var y := smoothstep(0.08, 0.7, f) * 3.4 * (1.0 - smoothstep(0.93, 1.0, f) * smoothstep(0.93, 1.0, f))
	if f > 0.78 and f < 0.93:
		y += sin(f * 400.0) * 0.05
	_body.position.y = y + island.height(global_position) - global_position.y
	var squash := exp(-f * 14.0) * cos(f * 40.0) * 0.3
	_body.scale = Vector3(1 + squash * 0.6, 1 - squash, 1 + squash * 0.6)
	var p := Player.current
	if p == null:
		return
	var d := p.global_position - global_position
	if _beat() != _count:
		_count = _beat()
		if d.length() < 90.0:
			Waves.add(Vector3(global_position.x, island.global_position.y, global_position.z), amp, true)
			Kit.burst(get_parent(), global_position + Vector3.UP * 0.3, Color(1, 0.85, 0.4), 18, 8.0)
			Sfx.at("stomp", global_position, 0.9, -5.0)
			if d.length() < 9.0:
				Juice.add_shake(0.12)
	# Nicht darunter stehen: schiebt Klecks sanft zur Seite
	if Vector2(d.x, d.z).length() < 1.6 and d.y < 3.0 and d.y > -1.0:
		var out := Vector3(d.x, 0, d.z).normalized()
		p.global_position += out * 0.05
		if f > 0.95 and p.invincible <= 0.0:
			p.hurt(global_position)
