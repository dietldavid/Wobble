class_name IntroScene
extends Level
## Kurze Vorgeschichte: Fest, Zuckersturm, die Torte fliegt in vier Teilen davon.

const LINES := [
	[0.4, 3.0, "Heute ist Festtag im Geleegarten!"],
	[3.6, 3.2, "Doch ein Zuckersturm zieht auf ..."],
	[7.0, 3.4, "Die Torte! Und die Mini-Konditoren!"],
	[10.8, 3.4, "Klecks schnappt sich den Schneebesen. Die holen wir zurück!"],
]
const END := 14.6

var _time := 0.0
var _next := 0
var _cam: Camera3D
var _cake: Cake
var _chefs: Array[LittleChef] = []
var _storm: Node3D
var _speed: Array[Vector3] = []
var _left := false


func _ready() -> void:
	look = WorldLook.new("backstube")
	add_child(look)
	look.add_backdrop(Vector3.ZERO, 50, 95, 24, 3)
	var j := island(Vector3.ZERO, 15.0, {"tone": 0, "clear": 8.0})
	decorate(j, ["lolly", "cane", "cream"], 8, 78)
	_cake = Cake.new()
	add_child(_cake)
	for i in 5:
		var chef := LittleChef.new(j, Pickups.Konditor.TONES[i], 60 + i)
		var a := i * 0.62 + 0.35
		chef.position = Vector3(cos(a) * 5.6, 0, sin(a) * 5.6)
		chef.dancing = true
		add_child(chef)
		_chefs.append(chef)
	player = Player.new()
	player.position = Vector3(3.4, 0.3, 7.6)
	player.frozen = true
	add_child(player)
	player.visual.face(0.2)
	player.visual.dance(3.4)
	hud = Hud.new(player)
	add_child(hud)
	for h in hud._hearts:
		h.visible = false
	_storm = Node3D.new()
	add_child(_storm)
	for i in 5: # Trichter aus Zuckerwatte
		var puff := Kit.candy(_storm, Kit.swirl(1.6 + i * 1.1, 2.6), Color(0.85, 0.5, 0.85).lerp(Color(1, 0.9, 1), i / 5.0), Vector3(0, 1.5 + i * 2.1, 0), {"rough": 0.8, "coat": 0.0, "sugar_amount": 1.0})
		puff.rotation.x = PI
	var dust := Kit.particles(Color(1, 0.9, 1), 90, 14.0, 0.14)
	dust.gravity = Vector3(0, 3, 0)
	dust.spread = 180.0
	_storm.add_child(dust)
	_storm.position = Vector3(-50, 0, -20)
	_cam = Camera3D.new()
	_cam.fov = 52
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam)
	_cam.make_current()
	look.apply_quality()
	Music.play("hub")


func _physics_process(delta: float) -> void:
	_time += delta
	Music.mood(_time > 3.6 and _time < 10.0, false, true)
	hud.hint("{jump} Überspringen")
	if _next < LINES.size() and _time > float(LINES[_next][0]):
		hud.say(LINES[_next][2], LINES[_next][1])
		_next += 1
		if _next == 2:
			Sfx.play("storm", 1.0, -8.0)
		elif _next == 3:
			_blow_up()
		elif _next == 4:
			player.visual.cheer(3.0)
	_storm.rotation.y += delta * 9.0
	var way := smoothstep(3.6, 7.0, _time)
	_storm.position = Vector3(-50, 0, -20).lerp(Vector3(-0.5, 0, 0), way) if _time < 8.2 else _storm.position + Vector3(22, 16, -30) * delta
	for i in _speed.size(): # Tortenteile und Konditoren wirbeln davon
		var node: Node3D = _cake.part_node(i) if i < 4 else _chefs[i - 4]
		node.position += _speed[i] * delta
		node.rotation += Vector3(3, 4, 2) * delta
	var pan := smoothstep(0.0, 10.0, _time)
	_cam.position = Vector3(lerpf(9.0, 3.0, pan), 4.4 - pan * 0.8, lerpf(19.0, 17.5, pan))
	_cam.look_at(Vector3(0.6, 3.2, 0))
	if _time > 10.6:
		_cam.position = _cam.position.lerp(Vector3(4.2, 1.9, 12.6), smoothstep(10.6, 11.6, _time))
		_cam.look_at(Vector3(0.6, 3.2, 0).lerp(Vector3(3.4, 1.1, 7.6), smoothstep(10.6, 11.6, _time)))
	if _time > 7.0 and _time < 8.0:
		_cam.h_offset = sin(_time * 80.0) * 0.12 * Juice.shake_scale
	if (_time > END or (_time > 0.6 and Input.is_action_just_pressed("jump"))) and not _left:
		_left = true
		Game.data.intro = true
		Game.save()
		Game.goto("hub")


func _blow_up() -> void:
	Sfx.play("boom", 1.0, -3.0)
	Sfx.play("help", 1.0, -6.0)
	Kit.confetti(self, Vector3(0, 4, 0), 120)
	Waves.add(Vector3.ZERO, 0.9, true)
	for i in 9:
		var a := i * 2.4
		_speed.append(Vector3(cos(a) * 9.0, 13.0 + (i % 3) * 3.0, sin(a) * 9.0 - 8.0))
	for c in _chefs:
		c.set_physics_process(false)
