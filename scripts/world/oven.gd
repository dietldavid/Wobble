class_name Oven
extends Node3D
## Zauberofen: hineinspringen, er rumpelt und dampft, heraus kommt die Verwandlung.
## Mit form = null backt er Klecks wieder zurück.

const TIME := 1.1

var form: GDScript
var tone := Color(1.0, 0.45, 0.6)
var _busy := 0.0
var _wait := 0.0
var _body: Node3D
var _glow: OmniLight3D
var _guest: Player


func _init(what: GDScript, color := Color(1.0, 0.45, 0.6)) -> void:
	form = what
	tone = color


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	var prof: Array[Vector2] = [Vector2(1.0, 0.5), Vector2(1.05, 1.5), Vector2(1.3, 1.7), Vector2(1.55, 1.55), Vector2(1.7, 0.9), Vector2(1.55, 0.2), Vector2(1.2, 0.0), Vector2(0.001, 0.0)]
	Kit.candy(_body, Kit.lathe(prof, 48, Vector2(8, 0.02)), tone, Vector3.ZERO, {"rough": 0.2})
	Kit.candy(_body, Kit.cyl(1.02, 1.02, 0.1), Color(1.0, 0.55, 0.1), Vector3(0, 0.75, 0), {"glow": 3.0})
	var rim := PackedVector3Array()
	for k in 36:
		rim.append(Vector3(cos(TAU * k / 36.0) * 1.28, 1.68, sin(TAU * k / 36.0) * 1.28))
	Kit.candy(_body, Kit.tube(rim, 0.16, 10, true, func(_u: float, v: float) -> Color:
		return Color(1, 0.8, 0.2) if fmod(v * 12.0, 1.0) < 0.5 else Color(1, 1, 1)), Color.WHITE, Vector3.ZERO, {"glow": 0.4})
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4
		Kit.candy(_body, Kit.sphere(0.3), Color(1, 0.8, 0.2), Vector3(cos(a) * 1.3, 0.1, sin(a) * 1.3))
	for x: float in [-0.4, 0.4]: # der Ofen hat ein Gesicht
		Kit.candy(_body, Kit.sphere(0.15), Color(0.12, 0.03, 0.1), Vector3(x, 1.05, 1.6))
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1, 0.6, 0.2)
	_glow.omni_range = 7.0
	_glow.light_energy = 1.2
	_glow.position.y = 2.2
	add_child(_glow)
	var steam := Kit.particles(Color(1, 0.97, 0.92), 14, 1.6, 0.16)
	steam.position.y = 1.7
	steam.gravity = Vector3(0, 1.5, 0)
	add_child(steam)


func _physics_process(delta: float) -> void:
	_wait -= delta
	var p := Player.current
	if p == null:
		return
	if _busy > 0.0:
		_bake(delta)
		return
	var d := p.global_position - global_position
	if _wait <= 0.0 and not p.dead and not p.frozen and Vector2(d.x, d.z).length() < 1.45 and d.y > 0.2 and d.y < 2.4 and p.velocity.y <= 0.5:
		_guest = p
		_busy = TIME
		p.become(null)
		p.frozen = true
		p.visible = false
		Sfx.play("oven", 1.0, -3.0)
		Juice.rumble(0.6, 0.3, 0.9)


func _bake(delta: float) -> void:
	_busy -= delta
	if not is_instance_valid(_guest):
		_busy = 0.0
		return
	_guest.place(global_position + Vector3.UP * 0.8)
	var k := 1.0 - _busy / TIME
	_body.rotation.z = sin(k * 60.0) * 0.07
	_body.scale = Vector3(1 + sin(k * 45.0) * 0.07, 1 - sin(k * 45.0) * 0.07 + k * 0.1, 1 + sin(k * 45.0) * 0.07)
	_glow.light_energy = 1.2 + k * 5.0
	if _busy > 0.0:
		return
	_body.rotation.z = 0.0
	_body.scale = Vector3.ONE
	_glow.light_energy = 1.2
	_wait = 1.2
	var p := _guest
	_guest = null
	p.visible = true
	p.frozen = false
	p.become(form.new(p) if form else null)
	p.place(global_position + Vector3.UP * 2.0)
	p.velocity = Basis(Vector3.UP, p.camera_yaw) * Vector3(0, 12.0, -5.5)
	p.invincible = 1.0
	Kit.burst(get_parent(), global_position + Vector3.UP * 2.0, Color(1, 0.98, 0.95), 50, 9.0, 0.24)
	Kit.confetti(get_parent(), global_position + Vector3.UP * 2.2, 40)
	Sfx.play("ready", 1.2, -4.0)
	Sfx.play("puff", 0.8, -3.0)
	Juice.add_shake(0.3)
	if Hud.current:
		Hud.current.announce(p.form.title + "!" if p.form else "Klecks!", 1.4)
