class_name Frostel
extends Enemy
## Frostel: kauert hinter einem Eisschild, an dem Sahne abprallt. Nur wenn er zum Wurf aufsteht,
## leuchtet sein Bauch - dann sitzt der Treffer. Eine Welle zerbricht den Schild.

enum State { HIDE, RISE, THROW, STUN }

var state := State.HIDE
var armored := true
var _time := 1.2
var _shield: MeshInstance3D
var _belly: MeshInstance3D
var _up := 0.0
var _threw := false


func _build() -> void:
	kind = "eis"
	burst_color = Color(0.7, 0.92, 1.0)
	touch_radius = 1.0
	tall = 1.5
	skin = Kit.candy(body, Kit.pillow(0.6, 1.25, 0.5), Color(0.8, 0.93, 1.0), Vector3.ZERO, {"rough": 0.7, "sugar_amount": 1.0})
	Kit.candy(skin, Kit.swirl(0.5, 0.6), Color(0.95, 0.98, 1.0), Vector3(0, 1.1, 0), {"rough": 0.6})
	for x: float in [-0.2, 0.2]:
		Kit.candy(skin, Kit.sphere(0.1), Color(0.05, 0.08, 0.2), Vector3(x, 0.95, 0.52))
	_belly = Kit.candy(skin, Kit.sphere(0.3), Color(1, 0.35, 0.4), Vector3(0, 0.5, 0.42), {"glow": 0.4})
	_shield = Kit.candy(body, Kit.cached("fshield", func() -> Mesh:
		var prof: Array[Vector2] = [Vector2(0.001, 0.22), Vector2(0.7, 0.14), Vector2(0.95, 0.0), Vector2(0.001, -0.05)]
		return Kit.lathe(prof, 6)), Color(0.55, 0.88, 1.0), Vector3(0, 0.55, 0.85), {"rough": 0.04, "glow": 0.8})
	_shield.rotation.x = PI / 2


func _behave(delta: float, player: Player) -> void:
	_time -= delta
	var to := _to(player)
	_face(to, delta, 5.0)
	if armored and feels_wave(0.4):
		_crack()
	match state:
		State.HIDE:
			_up = lerpf(_up, 0.0, 1.0 - exp(-10.0 * delta))
			if _time <= 0.0 and to.length() < 26.0 and Brawl.may(self, 2.2):
				state = State.RISE
				_time = 0.75 * float(Balance.of("warn"))
				Sfx.at("squeak", global_position, 0.8, -4.0)
		State.RISE: # Ankündigung: steht auf, der Bauch leuchtet
			_up = lerpf(_up, 1.0, 1.0 - exp(-10.0 * delta))
			if _time <= 0.0:
				state = State.THROW
				_time = 0.7
				_threw = false
		State.THROW:
			if not _threw:
				_threw = true
				var b := CreamBlob.new()
				b.owner_enemy = self
				get_parent().add_child(b)
				var lead := Vector3(player.velocity.x, 0, player.velocity.z) * 0.45
				b.launch(global_position + Vector3.UP * 2.2, player.global_position + lead, 0.95)
				Sfx.at("squirt", global_position, 0.8, -4.0)
			if _time <= 0.0:
				state = State.HIDE
				_time = 2.0 * float(Balance.of("pause"))
		State.STUN:
			_up = lerpf(_up, 0.6, 1.0 - exp(-8.0 * delta))
			body.rotation.y += sin(_time * 14.0) * delta * 5.0
			if _time <= 0.0:
				state = State.HIDE
				_time = 0.8
	global_position.y = island.height(global_position)
	skin.position.y = _up * 0.75
	_shield.position.y = 0.55 - _up * 0.25
	_belly.set_instance_shader_parameter("glow", 0.4 + 5.0 * _up)


func _crack() -> void:
	armored = false
	_shield.visible = false
	state = State.STUN
	_time = 2.5
	Kit.burst(get_parent(), global_position + Vector3.UP * 0.7, Color(0.7, 0.95, 1.0), 26, 7.0, 0.15)
	Sfx.at("glass", global_position, 1.0, -3.0)


func creamed(from: Vector3) -> void:
	if armored and _up < 0.5:
		Sfx.at("clang", global_position, 1.5, -10.0)
		return
	if state in [State.RISE, State.THROW]: # Volltreffer auf den Bauch
		Juice.freeze(0.05)
		pop()
		return
	super(from)


func whirled(from: Vector3) -> void:
	if armored:
		Sfx.play("clang", 1.0, -8.0)
		return
	super(from)


func snared() -> bool:
	return not tossed and not armored


func yanked(_from: Vector3) -> void:
	_crack()
