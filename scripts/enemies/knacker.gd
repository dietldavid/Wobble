class_name Knacker
extends Enemy
## Keksknacker: rennt wie ein Stier los. Der Schneebesen prallt an ihm ab - erst eine Welle
## (oder ein Stampfer daneben) wirft ihn auf den Rücken, dann ist er wehrlos.
## Ab Normal lenkt er im Lauf nach und täuscht an; der starke wendet sofort und rennt nochmal.

enum State { WATCH, ANGRY, CHARGE, TIRED, FLIPPED }

const SPEED := 9.0

var state := State.WATCH
var _time := 0.6
var _step := 0.0
var _again := 0 ## so oft wendet der starke noch


func _build() -> void:
	skin = Kit.model(body, "knacker", Color.WHITE, Vector3.ZERO, {"rough": 0.45, "coat": 0.4})
	burst_color = Color(0.9, 0.55, 0.25)
	kind = "keks"
	touch_radius = 1.15
	tall = 1.5


func _behave(delta: float, player: Player) -> void:
	_time -= delta
	var to := _to(player)
	var lean := 0.0
	if state != State.FLIPPED and feels_wave(0.4):
		_flip()
	match state:
		State.WATCH:
			_face(to, delta, 4.0)
			if to.length() < 13.0 and absf(player.global_position.y - global_position.y) < 4.0 and _time <= 0.0 and Brawl.may(self, 2.4):
				_again = 2 if strong else 0
				_switch(State.ANGRY, 0.65 * float(Balance.of("warn")))
				Sfx.at("growl", global_position, 1.0, -4.0)
		State.ANGRY: # Ankündigung: scharrt und lehnt sich zurück
			_face(to, delta, 10.0)
			lean = -0.35
			body.position.x = sin(_time * 60.0) * 0.05
			if _time <= 0.0:
				if _again == 0 and Brawl.roll("feint"): # angetäuscht: noch einmal Luft holen
					_again = -1
					_switch(State.ANGRY, 0.45)
					Sfx.at("growl", global_position, 1.3, -6.0)
					return
				_dir = to.normalized()
				body.position.x = 0.0
				_switch(State.CHARGE, 1.25)
		State.CHARGE:
			lean = 0.4
			var turn := float(Balance.of("track")) * delta
			_dir = _dir.rotated(Vector3.UP, clampf(_dir.signed_angle_to(to.normalized(), Vector3.UP), -turn, turn) if to.length() > 2.5 else 0.0)
			_face(_dir, delta, 14.0)
			if _ram():
				return
			var next := global_position + _dir * SPEED * float(Balance.of("speed")) * delta
			if island.edge_distance(next) < 0.9 or _time <= 0.0:
				if _again > 0:
					_again -= 1
					_switch(State.ANGRY, 0.4 * float(Balance.of("warn")))
				else:
					_switch(State.TIRED, 1.3)
					Brawl.done(self)
			else:
				global_position = next
				_step += delta * 26.0
				if fmod(_step, PI) < delta * 26.0:
					Kit.burst(get_parent(), global_position, Color(1, 0.85, 0.7), 4, 3.0, 0.1)
		State.TIRED:
			lean = 0.15 + sin(_time * 12.0) * 0.08
			if _time <= 0.0:
				_switch(State.WATCH, 0.3)
		State.FLIPPED:
			body.rotation.y += delta * 2.5
			if _time <= 0.0:
				_switch(State.WATCH, 0.8)
				body.position.y = 0.0
	global_position.y = island.height(global_position)
	var want := -PI / 2 if state == State.FLIPPED else lean
	skin.rotation.x = lerp_angle(skin.rotation.x, want, 1.0 - exp(-12.0 * delta))
	skin.position.y = lerpf(skin.position.y, 0.25 if state == State.FLIPPED else absf(sin(_step)) * 0.12 * float(state == State.CHARGE), 0.2)
	tall = 0.7 if state == State.FLIPPED else 1.5


func _switch(next: State, time: float) -> void:
	state = next
	_time = time


## Im Lauf gegen eine Keksmauer: sie zerbricht, und er sitzt benommen da.
func _ram() -> bool:
	for wall: Node3D in get_tree().get_nodes_in_group("smashable"):
		var at := wall.global_transform.affine_inverse() * global_position
		if wall.visible and absf(at.z) < 1.5 and absf(at.x) < 3.5 and absf(at.y) < 3.0:
			wall.rammed()
			_flip()
			return true
	return false


func _can_dodge() -> bool:
	return state == State.WATCH


## Frontal hat man bei ihm keine Chance: er rennt sofort los.
func _dodge(_player: Player, _away_dir: Vector3) -> void:
	if Brawl.may(self, 2.0):
		_again = 1 if strong else 0
		_switch(State.ANGRY, 0.3)


func _on_back() -> bool:
	return state == State.FLIPPED


func snared() -> bool:
	return not tossed and _on_back()


## Ein Ruck am Faden wirft ihn um.
func yanked(_from: Vector3) -> void:
	_flip()


func bowled(dir: Vector3, power: float) -> bool:
	if power < 9.0 and not _on_back():
		return false
	return super(dir, power)


func blown(dir: Vector3, power: float) -> void:
	if _on_back() or power > 16.0:
		super(dir, power)
	else:
		_flip()


func _flip() -> void:
	Brawl.done(self)
	_switch(State.FLIPPED, 4.0)
	Kit.burst(get_parent(), global_position, Color(1, 0.8, 0.6), 14, 6.0)
	Sfx.play("boing", 0.7, -8.0)


func whirled(from: Vector3) -> void:
	if state == State.FLIPPED:
		super(from)
	elif _time > -5.0 and skin.scale.x < 1.02: # prallt ab
		Sfx.play("clang", 1.0, -8.0)
		skin.scale = Vector3.ONE * 1.12
		create_tween().tween_property(skin, "scale", Vector3.ONE, 0.25)
		var p := Player.current
		var push := -_away(p.global_position) * 9.0
		p.velocity.x = push.x
		p.velocity.z = push.z


func jumped_on(_player: Player) -> void:
	if state == State.FLIPPED:
		pop()
	else:
		Sfx.play("clang", 1.2, -10.0)


func stomped_at(pos: Vector3) -> void:
	if pos.distance_to(global_position) > 2.4:
		return
	if state == State.FLIPPED:
		pop()
	else:
		_flip()
