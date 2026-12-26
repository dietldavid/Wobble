class_name Room
extends Level
## Rahmen der Testräume im Spielplatz: Ofen, Rücktor, kurze Bedienhilfe, Ziel.
## Stürzt Klecks ab, behält er seine Verwandlung.

var key := "" ## Name der Szene, z. B. raum_kugel
var form_kind: GDScript
var help := ""
var oven: Oven
var goal_at := Vector3.INF
var goal_on: Walkable
var _done := false
var _shown := 0.0
var _still := 0.0


func _init() -> void:
	room = true
	home = "spielplatz"


func started() -> void:
	if not Game.data.snack.is_empty():
		player.snack.take(Game.data.snack)


func put_oven(on: Walkable, at: Vector3) -> void:
	oven = Oven.new(form_kind)
	oven.position = on.position + at
	add_child(oven)


func gate_home(pos: Vector3, turn := PI, patience := 0.0) -> void:
	var d := Backstube.Door.new("spielplatz", Color(0.3, 0.75, 1.0), "Zurück")
	d.patience = patience
	d.position = pos
	d.rotation.y = turn
	add_child(d)


## Ziel: große Torte, Berühren feiert. Danach darf man weiterspielen.
func finish_at(pos: Vector3, on: Walkable) -> void:
	goal_at = pos
	goal_on = on
	var cake := Node3D.new()
	cake.position = pos
	add_child(cake)
	for i in 3:
		Kit.candy(cake, Kit.pillow(1.3 - i * 0.35, 0.7, 0.2), [Color(1, 0.5, 0.65), Color(1, 0.95, 0.9), Color(1, 0.8, 0.25)][i], Vector3(0, i * 0.68, 0), {"rough": 0.4, "glow": 0.3})
	PlayThings.sign_at(cake, "Ziel", Vector3(0, 3.6, 0))


## Fester bunter Quader.
func box(pos: Vector3, size: Vector3, color: Color, look_opt := {}) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	col.shape = s
	body.add_child(col)
	var m := BoxMesh.new()
	m.size = size
	var opt := {"rough": 0.6, "coat": 0.2, "sugar_amount": 0.5}
	opt.merge(look_opt, true)
	Kit.candy(body, Kit.uncolored(m), color, Vector3.ZERO, opt)
	body.position = pos
	add_child(body)
	return body


func hills(pos: Vector3, area: Vector2, f: Callable, top: Color, deep: Color) -> Hills:
	var h := Hills.new(area, f, top, deep)
	h.position = pos
	add_child(h)
	return h


func reached() -> bool:
	return _done


func _physics_process(delta: float) -> void:
	super(delta)
	if player == null:
		return
	_still = _still + delta if player.wish.length() < 0.1 and player.velocity.length() < 1.0 else 0.0
	if player.form and help and (_shown < 16.0 or _still > 5.0): # am Anfang, später nur beim Herumstehen
		_shown += delta
		hud.hint(help)
	if not _done and player.global_position.distance_to(goal_at) < 2.6:
		_done = true
		Music.jingle("win")
		Kit.confetti(self, goal_at + Vector3.UP * 3.0, 140)
		hud.announce("Geschafft!", 2.5)
		player.visual.cheer(2.0)
