class_name CreditsScene
extends Level
## Abspann: die fertige Torte, alle feiern. Zum Schluss ein Schatten am Horizont.

const TEXT := """WOBBLE
Welt 1: Der Geleegarten

Die Festtagstorte ist wieder ganz.

Klecks
ein Konditor-Roboter mit Herz

Gummidrop, Keksknacker,
Sahnespritzer und Brummbonbon
als sie selbst

Baronesse Baiser
hatte einen schlechten Haartag

Figuren, Welt, Musik und Klang
komplett im Code gebacken

Gebaut mit Godot

Mini-Konditoren gerettet: %d von 15
Taler gesammelt: %d

Danke fürs Mitwackeln!"""

var _time := 0.0
var _text: Label
var _band: ColorRect
var _cam: Camera3D
var _baron: Node3D
var _left := false
var _length := 34.0


func _ready() -> void:
	look = WorldLook.new("backstube")
	add_child(look)
	look.add_backdrop(Vector3.ZERO, 50, 95, 24, 3)
	var j := island(Vector3.ZERO, 15.0, {"tone": 0, "clear": 8.0})
	decorate(j, ["lolly", "cane", "cream", "strawberry"], 10, 79)
	add_child(Cake.new())
	var chefs := 0
	var coins_now := 0
	for id_now in Game.LEVELS:
		var d := Game.level_data(id_now)
		chefs += (d.konditoren as Array).size()
		coins_now += int(d.coins)
	for i in maxi(chefs, 5):
		var chef := LittleChef.new(j, Pickups.Konditor.TONES[i % 5], 80 + i)
		var a := TAU * i / maxi(chefs, 5) + 0.3
		chef.position = Vector3(cos(a) * (6.0 + i % 3), 0, sin(a) * (6.0 + i % 3))
		chef.dancing = true
		add_child(chef)
	player = Player.new()
	player.position = Vector3(2.6, 0.3, 6.2)
	player.frozen = true
	add_child(player)
	player.visual.dance(60.0)
	_baron = Node3D.new() # nur ein Umriss: hoher Baiserhut, Umhang
	add_child(_baron)
	var dark := {"rough": 0.9, "coat": 0.0}
	Kit.candy(_baron, Kit.swirl(5.0, 9.0), Color(0.12, 0.04, 0.16), Vector3.ZERO, dark)
	Kit.candy(_baron, Kit.sphere(2.2), Color(0.12, 0.04, 0.16), Vector3(0, 9.5, 0), dark)
	Kit.candy(_baron, Kit.swirl(2.4, 6.0), Color(0.2, 0.06, 0.24), Vector3(0, 10.8, 0), dark)
	for x: float in [-0.8, 0.8]:
		Kit.candy(_baron, Kit.sphere(0.28), Color(1, 0.2, 0.3), Vector3(x, 9.8, 2.0), {"glow": 6.0})
	_baron.position = Vector3(-19, -24, -38)
	_cam = Camera3D.new()
	_cam.fov = 50
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam)
	_cam.make_current()
	look.apply_quality()
	var layer := CanvasLayer.new()
	add_child(layer)
	var band := ColorRect.new() # ruhiger Grund, sonst verschwindet der Text vor den Lollis
	band.color = Color(Ui.DARK, 0.62)
	band.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	band.offset_left = -760
	band.offset_right = 0
	layer.add_child(band)
	_band = band
	_text = Ui.label(layer, 36, Color.WHITE, TEXT % [chefs, coins_now])
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_text.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_text.offset_right = -90
	hud = Hud.new(player)
	add_child(hud)
	for h in hud._hearts:
		h.visible = false
	Music.play("wiese")


func _physics_process(delta: float) -> void:
	_time += delta
	Music.levels = PackedFloat32Array([1, 1, 1, 1])
	if fmod(_time, 1.6) < delta and _time < _length - 7.0:
		var a := randf() * TAU
		Kit.confetti(self, Vector3(cos(a) * 9.0, 6.0 + randf() * 3.0, sin(a) * 9.0), 40)
	if _time > 1.5:
		hud.hint("{jump} Zum Titelbild")
	var tall := get_viewport().get_visible_rect().size.y
	_text.position.y = tall - _time * (tall + _text.size.y) / (_length - 6.0)
	var a := 0.35 + sin(_time * 0.15) * 0.35
	_cam.position = Vector3(sin(a) * 17.0 + 3.0, 5.0, cos(a) * 17.0)
	_cam.look_at(Vector3(4.0, 3.0, 0))
	var rise := smoothstep(_length - 6.5, _length - 4.0, _time)
	_baron.position.y = lerpf(-24.0, 0.0, rise)
	_band.modulate.a = 1.0 - smoothstep(_length - 8.0, _length - 6.5, _time)
	if rise > 0.0 and rise - delta * 0.5 < 0.0:
		Sfx.play("laugh", 0.45, -5.0)
	if rise > 0.0:
		_cam.position = Vector3(3.0, 5.5, 19.0)
		_cam.look_at(Vector3(-5.0, 7.0, -20))
		hud.say("Baron Baiser: „Genieß dein Törtchen, Blechlöffel. Wir sehen uns.“", 1.0)
	if (_time > _length or (_time > 1.5 and Input.is_action_just_pressed("jump"))) and not _left:
		_left = true
		Game.goto("title")
