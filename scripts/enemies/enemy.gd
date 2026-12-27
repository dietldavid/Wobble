class_name Enemy
extends Node3D
## Gemeinsames Verhalten: auf der Insel stehen, hochgeworfen werden, zerplatzen, Klecks berühren.
## Unterklassen überschreiben _behave() und bei Bedarf wave_hit(), whirled(), stomped_at().

signal popped(pos: Vector3)
signal split(child: Enemy) ## ein starker hat sich geteilt

var island: Walkable
var tossed := false
var body: Node3D
var skin: MeshInstance3D
var burst_color := Color(0.5, 0.3, 1.0)
var touch_radius := 0.95
var tall := 1.2
var bounce_power := 12.0
var kind := "gummi" ## Zutat und Art, siehe balance.gd
var strong := false ## starke Variante mit neuem Verhalten
var held := false ## hängt am Karamellfaden
var cream := 0 ## Sahnetreffer aus dem Spritzbeutel
var small := false ## Teilstück eines starken Gegners

var _vy := 0.0
var _dir := Vector3.ZERO
var _fling := 0.0
var _home := Vector3.ZERO
var _alert := 0.0


func _init(on: Walkable = null) -> void:
	island = on


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("hittable")
	add_to_group("lasso")
	add_to_group("creamable")
	_home = global_position
	body = Node3D.new()
	add_child(body)
	_build()
	if strong:
		_crown()


func _build() -> void:
	pass


## Starke Varianten: größer und mit Zuckerkrone, von Weitem erkennbar.
func _crown() -> void:
	body.scale = Vector3.ONE
	skin.scale = Vector3.ONE * 1.3
	touch_radius *= 1.2
	var gold := {"rough": 0.15, "glow": 1.0}
	var ring := PackedVector3Array()
	for k in 24:
		ring.append(Vector3(cos(TAU * k / 24.0) * 0.36, 0, sin(TAU * k / 24.0) * 0.36))
	var hat := Node3D.new()
	skin.add_child(hat)
	hat.position.y = tall * 0.92
	Kit.candy(hat, Kit.tube(ring, 0.08, 8, true), Color(1, 0.75, 0.15), Vector3.ZERO, gold)
	for k in 5:
		var a := TAU * k / 5.0
		Kit.candy(hat, Kit.cyl(0.0, 0.11, 0.42), Color(1, 0.75, 0.15), Vector3(cos(a) * 0.36, 0.2, sin(a) * 0.36), gold)
		Kit.candy(hat, Kit.sphere(0.07), Color(1, 0.2, 0.4), Vector3(cos(a) * 0.36, 0.44, sin(a) * 0.36), gold)


func _behave(_delta: float, _player: Player) -> void:
	pass


## Haltung für BandeLeben.
func pose() -> int:
	return BandeLeben.TOSSED if tossed else BandeLeben.STAND


func _physics_process(delta: float) -> void:
	var player := Player.current
	if player == null:
		return
	if held:
		return
	if tossed:
		_fly(delta)
		return
	# Weit weg schläft der Gegner
	if absf(player.global_position.x - global_position.x) + absf(player.global_position.z - global_position.z) > 60.0:
		return
	_watch_out(delta, player)
	_behave(delta, player)
	if not tossed and not is_queued_for_deletion() and not player.dead and not player.frozen: # in Szenen tut niemand Klecks etwas
		_contact(player)


func _fly(delta: float) -> void:
	_vy -= 24.0 * delta
	global_position += (_dir * _fling + Vector3.UP * _vy) * delta
	body.rotation.x += 11.0 * delta
	if _fling > 13.0: # ein geworfener Gegner reißt andere mit
		for other: Node3D in get_tree().get_nodes_in_group("enemy"):
			var o := other as Enemy
			if o and o != self and not o.tossed and not o.held and o.global_position.distance_to(global_position) < 1.8:
				o.bowled(_dir, 14.0)
				Juice.freeze(0.05)
				Sfx.play("bonk", 1.3, -6.0)
	var landed := island.edge_distance(global_position) > 0.0 and _vy < 0.0 and global_position.y <= island.height(global_position)
	if landed or global_position.y < Tuning.SEA_Y:
		pop()


func feels_wave(limit := 0.45) -> bool:
	return Waves.lift(global_position.x, global_position.z, island.wave_base(), true) * island.gain > limit


## Wer frontal angerannt kommt, wird durchschaut: der Gegner weicht aus und kontert.
## Nach einem Angriff oder mit einer Welle ist er dagegen offen.
func _watch_out(delta: float, player: Player) -> void:
	_alert -= delta
	if _alert > 0.0 or player.form or not player.grounded or player.dash_left > 0.0 or not _can_dodge():
		return
	var to := _to(player)
	var flat := Vector3(player.velocity.x, 0, player.velocity.z)
	if to.length() > 4.2 or flat.length() < 4.0 or flat.normalized().dot(-to.normalized()) < 0.8:
		return
	_alert = 1.6
	if Brawl.roll("dodge"):
		_dodge(player, -to.normalized())


func _can_dodge() -> bool:
	return false


func _dodge(_player: Player, _away_dir: Vector3) -> void:
	pass


func _contact(player: Player) -> void:
	var d := player.global_position - global_position
	if Vector2(d.x, d.z).length() > touch_radius or d.y > tall + 0.1 or d.y < -1.4:
		return
	if d.y > tall * 0.45 and player.velocity.y < 0.0:
		player.bounce(bounce_power)
		jumped_on(player)
	elif player.whirl_left <= 0.0 and player.dash_left <= 0.0:
		player.hurt(global_position)


func jumped_on(_player: Player) -> void:
	pop()


func toss(up := 12.5, dir := Vector3.ZERO, fling := 0.0) -> void:
	tossed = true
	_dir = dir
	_fling = fling
	_vy = up
	skin.set_instance_shader_parameter("flash", 0.0)
	Sfx.play("jump", 0.6)


func whirled(from: Vector3) -> void:
	if tossed:
		return
	toss(7.0, _away(from), 11.0)
	Juice.freeze(0.06)
	Juice.add_shake(0.2)


func stomped_at(pos: Vector3) -> void:
	if not tossed and pos.distance_to(global_position) < touch_radius + 0.9:
		pop()


func _away(from: Vector3) -> Vector3:
	var d := global_position - from
	d.y = 0
	return d.normalized()


func _face(dir: Vector3, delta: float, speed := 8.0) -> void:
	if dir.length() > 0.01:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-speed * delta))


func _to(player: Player) -> Vector3:
	var d := player.global_position - global_position
	d.y = 0
	return d


func pop() -> void:
	if is_queued_for_deletion():
		return
	Kit.burst(get_parent(), global_position + Vector3.UP * 0.6, burst_color, 34, 9.0, 0.16)
	Kit.ring(get_parent(), global_position + Vector3.UP * 0.4, burst_color.lightened(0.5), 2.2, 0.3)
	Sfx.play("pop", 1.0, -3.0)
	Juice.freeze(0.04)
	Brawl.done(self)
	if Player.current:
		Player.current.rush.beaten(kind)
		if Player.current.global_position.distance_to(global_position) < 9.0:
			Player.current.visual.won()
	var drop := Zutat.new("gold" if strong and randf() < 0.25 else kind)
	get_parent().add_child(drop)
	drop.global_position = global_position + Vector3.UP * 0.5
	popped.emit(global_position)
	queue_free()


# --- Reaktionen auf Verwandlungen. Unterklassen dürfen abweichen. ---

## Karamellfaden: true = lässt sich einfangen und wirbeln.
func snared() -> bool:
	return not tossed


func lasso_kind() -> String:
	return "" if tossed or held else "enemy"


func lasso_point(_from: Vector3) -> Vector3:
	return global_position + Vector3.UP * tall * 0.6


## Ruck am Faden bei einem, der sich nicht einfangen lässt.
func yanked(_from: Vector3) -> void:
	pass


## Luftstoß aus dem Windbeutel.
func blown(dir: Vector3, power: float) -> void:
	if not tossed:
		toss(5.0 + power * 0.25, dir, power)


## Die Bonbonkugel rollt ihn um. true = umgekegelt, false = zu hart, die Kugel prallt ab.
func bowled(dir: Vector3, power: float) -> bool:
	if not tossed:
		toss(9.0, dir, minf(power, 18.0))
	return true


func cream_ready() -> bool:
	return not tossed and not held


func cream_point() -> Vector3:
	return body.global_position + Vector3.UP * tall * 0.55


func cream_radius() -> float:
	return 0.75


## Sahnetreffer: nach dem dritten steckt er fest und dient als Tritt.
func creamed(_from: Vector3) -> void:
	if tossed or held:
		return
	cream += 1
	skin.set_instance_shader_parameter("flash", 0.5)
	create_tween().tween_method(func(v: float) -> void: skin.set_instance_shader_parameter("flash", v), 0.5, 0.0, 0.2)
	if cream >= Tuning.CREAM_HITS:
		get_parent().add_child(CreamStatue.new(self))
