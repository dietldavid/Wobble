class_name LampForm
extends Form
## Knisterlampe: Licht nach vorne, sonst Dunkelheit. Der Schneebesen lässt sie aufblitzen und
## entzündet Knisterspuren. Stampfen ist das Echo: Kristalle, verborgene Wege und Gefahren
## leuchten auf, wo die Welle sie erreicht. Bewegung sonst wie gewohnt.

var flash := 0.0
var cart: CaveThings.Cart

var _spot: SpotLight3D
var _glow: OmniLight3D
var _jar: MeshInstance3D
var _sparks: CPUParticles3D
var _rod: Node3D
var _beam: Node3D


func enter() -> void:
	title = "Knisterlampe"
	_rod = Node3D.new()
	_rod.position = Vector3(0.42, 0.95, 0.42)
	p.visual.trunk.add_child(_rod)
	var stick := PackedVector3Array([Vector3(-0.1, -0.4, -0.35), Vector3(0, 0.0, -0.1), Vector3(0.03, 0.2, 0.1), Vector3(0.05, 0.16, 0.25)])
	Kit.candy(_rod, Kit.tube(stick, 0.035, 8), Color(0.5, 0.25, 0.12))
	_jar = Kit.candy(_rod, Kit.sphere(0.2), Color(1.0, 0.85, 0.4), Vector3(0.05, -0.08, 0.25), {"glow": 5.0})
	Kit.candy(_rod, Kit.pillow(0.13, 0.08, 0.03), Color(0.9, 0.5, 0.1), Vector3(0.05, 0.08, 0.25))
	_sparks = Kit.particles(Color(1.0, 0.9, 0.5), 10, 1.4, 0.035)
	_sparks.position = Vector3(0.05, 0.0, 0.25)
	_sparks.gravity = Vector3(0, -2, 0)
	_rod.add_child(_sparks)
	_spot = SpotLight3D.new()
	_spot.light_color = Color(1.0, 0.86, 0.6)
	_spot.spot_range = Tuning.LAMP_RANGE + 9.0
	_spot.spot_angle = Tuning.LAMP_ANGLE + 6.0
	_spot.spot_angle_attenuation = 0.7
	_spot.shadow_enabled = true
	_spot.rotation = Vector3(-0.18, PI, 0)
	_beam = Node3D.new()
	add_child(_beam)
	_spot.position = Vector3(0.4, 1.2, 0.5)
	_beam.add_child(_spot)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.75, 0.45)
	_glow.omni_range = 6.5
	_glow.position = Vector3(0.2, 1.7, 0.7)
	_beam.add_child(_glow)


func leave() -> void:
	_rod.queue_free()
	if cart:
		cart.drop()


func reset() -> void:
	if cart:
		cart.drop()
	flash = 0.0


func drive(delta: float) -> bool:
	flash = maxf(flash - delta, 0.0)
	_beam.rotation.y = p.visual._turn.rotation.y + p.visual.rotation.y
	var burn := 1.0 + 0.12 * sin(Waves.time * 23.0) * sin(Waves.time * 7.3)
	var k := flash / Tuning.LAMP_FLASH
	_spot.light_energy = (9.0 + k * 14.0) * burn
	_glow.light_energy = (1.8 + k * 9.0) * burn
	_glow.omni_range = 6.5 + k * 9.0
	if cart:
		cart.drive(p, delta)
		return true
	return false


## Steht ein Punkt im Licht?
func lights(pos: Vector3) -> bool:
	var d := pos - p.global_position
	d.y = 0
	if flash > 0.0 and d.length() < 8.5:
		return true
	if d.length() > Tuning.LAMP_RANGE:
		return false
	var ahead := Vector3(sin(p.visual._turn.global_rotation.y), 0, cos(p.visual._turn.global_rotation.y))
	return d.length() < 1.2 or d.normalized().dot(ahead) > cos(deg_to_rad(Tuning.LAMP_ANGLE))


func whirl() -> bool:
	if p._whirl_wait <= 0.0:
		flash = Tuning.LAMP_FLASH
		Sfx.play("ignite", 1.3, -9.0)
		for f: Node3D in get_tree().get_nodes_in_group("fuse"):
			f.touch_off(p.global_position + Vector3.UP * 0.5, 3.4)
	return false


func stomped(power: float) -> void:
	echo(p.global_position + Vector3.UP * 0.6, power)


func echo(at: Vector3, power := 1.2) -> void:
	var e := Pulse.send(p.get_parent(), at, Tuning.ECHO_SPEED, Tuning.ECHO_RANGE * clampf(power / 1.2, 1.0, 1.6), Color(0.35, 0.95, 1.0))
	e._shell.visible = false # das Echo sieht man nur auf den Wänden
	Sfx.play("echo", 0.75, -5.0)


func pose() -> Dictionary:
	return {"arm_l": Vector2(-1.25, 0.2)} if p.whirl_left <= 0.0 and p.stomp == Player.Stomp.NONE else {}


func camera(cam: FollowCamera, delta: float) -> bool:
	cam.pitch_range = Vector2(-1.0, 0.3)
	if cart == null:
		if Water.all.is_empty() and p.over_ground: # in Gängen näher und flacher
			var at := p.get_global_transform_interpolated().origin
			if p.velocity.length() > 3.0:
				cam.follow_behind(p.velocity, 0.7, delta, -0.38)
			cam.orbit(at + Vector3.UP * 1.3, 7.2, delta, {"wide": 66.0, "quick": 9.0})
			return true
		return false
	cam.follow_behind(cart.ahead(), 5.0, delta, -0.24)
	cam.orbit(p.get_global_transform_interpolated().origin + Vector3.UP * 1.6 + cart.ahead() * 1.5, 7.0, delta, {"wide": 80.0, "quick": 18.0, "roll": cart.lean * 0.12})
	return true
