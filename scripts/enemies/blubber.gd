class_name Blubber
extends Node3D
## Zwischenboss Baron Blubber, ein Kugelfisch voller Brause. Man besiegt ihn mit seinen eigenen
## Stachelbonbons: zurückstoßen, bis ihm die Luft entweicht, dann rammen.
## Er wechselt zwischen Spucken, Anrollen und Einsaugen.

signal hit(left: int)
signal beaten

enum State { SLEEP, REST, AIM, SPIT, PUFF, ROLL, DIZZY, INHALE, LEAK, GONE }

const LIVES := 3

var state := State.SLEEP
var lives := LIVES
var gas := 2 ## so viele Treffer noch, bis er Luft verliert
var center := Vector3.ZERO
var radius := 18.0
var echoes: Array[PuddingThings.Echo] = []
var _time := 1.0
var _count := 0
var _v := Vector3.ZERO
var _last := State.REST
var _body: Node3D
var _skin: MeshInstance3D
var _thorns: Node3D
var _fat := 1.0


func _ready() -> void:
	add_to_group("pulse")
	add_to_group("enemy") # für Musik und Warnungen
	_body = Node3D.new()
	add_child(_body)
	_skin = Kit.candy(_body, Kit.sphere(2.0), Color(1, 0.75, 0.1), Vector3.ZERO, {"rough": 0.08, "glow": 0.3})
	Kit.candy(_body, Kit.sphere(1.75), Color(1, 0.96, 0.85), Vector3(0, -0.4, 0.25), {"rough": 0.2})
	for x: float in [-0.85, 0.85]:
		Kit.candy(_body, Kit.sphere(0.5), Color.WHITE, Vector3(x, 0.7, 1.6))
		Kit.candy(_body, Kit.sphere(0.26), Color(0.08, 0.03, 0.12), Vector3(x * 0.95, 0.7, 2.02))
		var brow := Kit.candy(_body, Kit.sphere(0.5), Color(0.6, 0.25, 0.05), Vector3(x, 1.25, 1.75))
		brow.scale = Vector3(1.1, 0.25, 0.3)
		brow.rotation.z = x * 0.5
		var fin := Kit.candy(_body, Kit.sphere(0.9), Color(1, 0.45, 0.1), Vector3(x * 2.5, -0.1, 0), {"glow": 0.3})
		fin.scale = Vector3(0.9, 0.7, 0.2)
	var mouth := PackedVector3Array()
	for k in 24:
		mouth.append(Vector3(cos(TAU * k / 24.0) * 0.5, sin(TAU * k / 24.0) * 0.4, 0))
	Kit.candy(_body, Kit.tube(mouth, 0.18, 8, true), Color(1, 0.3, 0.45), Vector3(0, -0.15, 2.0))
	_thorns = Node3D.new()
	_body.add_child(_thorns)
	for i in 40:
		var y := 1.0 - 2.0 * (i + 0.5) / 40.0
		var a := i * 2.399
		var dir := Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y))
		if dir.z > 0.6:
			continue
		var thorn := Kit.candy(_thorns, Kit.cyl(0.0, 0.2, 0.9), Color(1, 0.3, 0.35), dir * 2.3, {"glow": 0.5})
		thorn.basis = Basis(Quaternion(Vector3.UP, dir))


func wake() -> void:
	_switch(State.REST, 1.6)
	gas = _full()
	for e in echoes:
		e.asleep = lives > 1


## Nach einer Niederlage: am Anfang der Phase, auf Meisterbäcker ganz von vorn.
func again() -> void:
	if Balance.level == 2:
		lives = LIVES
	_clear()
	global_position = center + Vector3(0, 0, -8)
	_v = Vector3.ZERO
	_switch(State.SLEEP, 1.0)


func _full() -> int:
	return 2 + (1 if Balance.level > 0 and lives < LIVES else 0)


func _clear() -> void:
	for t in get_tree().get_nodes_in_group("thorn"):
		t.queue_free()


func _switch(next: State, time: float) -> void:
	state = next
	_time = time


func _physics_process(delta: float) -> void:
	var p := Player.current
	if p == null or state == State.SLEEP or state == State.GONE:
		return
	_time -= delta
	var me := global_position
	var to := p.global_position + Vector3.UP * 0.8 - me
	to.y = 0.0
	var fast: float = float(Balance.of("speed")) * (1.0 + 0.12 * (LIVES - lives))
	var warn: float = float(Balance.of("warn"))
	var want_fat := 1.0
	var glow := 0.3
	match state:
		State.REST: # umkreist Klecks und hält Abstand
			var side := to.cross(Vector3.UP).normalized()
			_v = _v.lerp((side * 3.5 + to.normalized() * clampf(to.length() - 10.0, -4.0, 4.0)) * fast, 1.0 - exp(-2.0 * delta))
			_look(to, delta)
			if _time <= 0.0:
				_choose()
		State.AIM: # Backen füllen sich
			_v = _v.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * delta))
			_look(to, delta)
			want_fat = 1.25
			glow = 1.5 + 1.5 * sin(_time * 30.0)
			if _time <= 0.0:
				_count = 2 + (LIVES - lives) + (1 if Balance.level == 2 else 0)
				_switch(State.SPIT, 0.0)
		State.SPIT:
			_look(to, delta)
			if _time <= 0.0:
				if _count <= 0:
					_switch(State.REST, 1.7 * float(Balance.of("pause")))
				else:
					_count -= 1
					_time = 0.6 / fast
					var t := Thorn.new()
					t.owner_fish = self
					get_parent().add_child(t)
					t.global_position = me + _body.global_basis.z * 2.6
					var lead := p.velocity * 0.35 * float(_count % 2)
					t.velocity = (p.global_position + Vector3.UP * 0.8 + Vector3(lead.x, 0, lead.z) - t.global_position).normalized() * 8.5 * fast
					_fat = 0.9
					Sfx.at("puff", me, 1.2, -1.0)
		State.PUFF: # Stacheln raus, gleich rollt er los
			_v = _v.lerp(-to.normalized() * 1.5, 1.0 - exp(-4.0 * delta))
			_look(to, delta)
			want_fat = 1.45
			glow = 2.0 + 2.0 * sin(_time * 40.0)
			if _time <= 0.0:
				_v = to.normalized() * 15.0 * fast
				_switch(State.ROLL, 2.2)
				Sfx.at("whirl", me, 0.5, 0.0)
		State.ROLL:
			want_fat = 1.45
			_body.rotate(Vector3.UP.cross(_v.normalized()).normalized(), 9.0 * delta)
			if Vector2(me.x - center.x, me.z - center.z).length() > radius - 1.5 and (me - center).dot(_v) > 0.0:
				_v = (center - me).normalized() * 3.0
				_switch(State.DIZZY, 2.4)
				Juice.add_shake(0.4)
				Sfx.at("boom", me, 0.9, -2.0)
			elif _time <= 0.0:
				_switch(State.REST, 1.0)
		State.DIZZY: # am Rand angestoßen: ein Stoß aus der Nähe zählt wie ein Bonbon
			_v = _v.lerp(Vector3.ZERO, 1.0 - exp(-2.0 * delta))
			_look(to, delta * 0.2)
			_body.rotation.z = sin(Waves.time * 9.0) * 0.3
			if _time <= 0.0:
				_switch(State.REST, 0.8)
		State.INHALE: # saugt Klecks an: ins Maul stoßen, dann verschluckt er sich
			_v = _v.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * delta))
			_look(to, delta)
			want_fat = 1.1 + 0.25 * sin(_time * 12.0)
			glow = 1.0
			if to.length() < 20.0:
				p.velocity -= to.normalized() * 19.0 * delta
			if _time <= 0.0:
				_switch(State.REST, 1.2)
		State.LEAK: # Luft raus: zischt herum, jetzt rammen
			want_fat = 0.62
			_v = _v.lerp(Vector3(sin(_time * 3.1), 0, cos(_time * 2.3)) * 5.0, 1.0 - exp(-2.0 * delta))
			_body.rotation.y += 5.0 * delta
			if _time <= 0.0:
				gas = 1
				_switch(State.REST, 1.0)
	global_position += _v * delta
	var off := global_position - center
	off.y = 0.0
	global_position = center + off.limit_length(radius)
	_fat = lerpf(_fat, want_fat, 1.0 - exp(-7.0 * delta))
	_body.scale = Vector3.ONE * _fat
	_thorns.visible = state != State.LEAK
	_skin.set_instance_shader_parameter("glow", glow)
	_touch(p)


func _look(dir: Vector3, delta: float) -> void:
	if dir.length() > 0.1:
		_body.basis = _body.basis.orthonormalized().slerp(Basis.looking_at(-dir.normalized(), Vector3.UP), 1.0 - exp(-6.0 * delta))


func _choose() -> void:
	var warn: float = float(Balance.of("warn"))
	var list: Array[State] = [State.AIM, State.PUFF]
	if lives < LIVES:
		list.append(State.INHALE)
	list.erase(_last)
	var next: State = list.pick_random()
	if not get_tree().get_nodes_in_group("thorn").is_empty():
		next = State.PUFF if _last != State.PUFF else State.REST
	_last = next
	match next:
		State.AIM: _switch(State.AIM, 0.9 * warn)
		State.PUFF: _switch(State.PUFF, 1.1 * warn)
		State.INHALE: _switch(State.INHALE, 2.8)
		_: _switch(State.REST, 0.8)
	if next != State.REST:
		Sfx.at("windup", global_position, 0.7 if next == State.PUFF else 1.0, 0.0)


func _touch(p: Player) -> void:
	var d := (p.global_position + Vector3.UP * 0.8).distance_to(global_position)
	if d > 2.0 * _fat + 0.8:
		return
	if state == State.LEAK:
		if p.whirl_left > 0.0 or p.surfing:
			_wound(p)
	elif state != State.DIZZY:
		p.hurt(global_position)


func _wound(p: Player) -> void:
	lives -= 1
	hit.emit(lives)
	_clear()
	Juice.freeze(0.12)
	Juice.add_shake(0.6)
	Kit.burst(get_parent(), global_position, Color(1, 0.9, 0.3), 80, 14.0, 0.2)
	Sfx.play("boom", 1.3, 0.0)
	p.velocity = (p.global_position - global_position).normalized() * 9.0
	p.invincible = 1.2
	if lives <= 0:
		state = State.GONE
		remove_from_group("enemy")
		var t := create_tween()
		t.tween_property(self, "global_position", global_position + Vector3.UP * 22.0, 1.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		t.parallel().tween_property(_body, "rotation:y", 40.0, 1.6)
		t.tween_callback(func() -> void:
			Kit.confetti(get_parent(), global_position, 160)
			visible = false
			beaten.emit())
		return
	gas = _full()
	for e in echoes:
		e.asleep = lives > 1
	_v = (global_position - p.global_position).normalized() * 12.0
	_switch(State.REST, 2.0)


## Ein eigenes Bonbon oder ein gut gesetzter Stoß hat getroffen.
func puncture() -> void:
	if state in [State.LEAK, State.GONE, State.SLEEP]:
		return
	gas -= 1
	Juice.freeze(0.07)
	Juice.add_shake(0.35)
	Kit.burst(get_parent(), global_position, Color.WHITE, 40, 9.0, 0.14)
	Sfx.at("pop", global_position, 0.7, 2.0)
	if gas <= 0:
		_switch(State.LEAK, 5.5 * float(Balance.of("pause")))
		Sfx.at("fizz", global_position, 0.7, 2.0)
	else:
		_v = Vector3.ZERO
		_switch(State.REST, 0.9)


func pulsed(from: Vector3, strength: float) -> void:
	if state == State.DIZZY and strength > 0.45:
		puncture()
	elif state == State.INHALE and strength > 0.35:
		puncture()
	elif state == State.REST:
		_v += (global_position - from).normalized() * 6.0 * strength


## Stachelbonbon: ein Stoß dreht es um, dann fliegt es zurück.
class Thorn extends Node3D:
	var velocity := Vector3.ZERO
	var owner_fish: Blubber
	var back := false
	var _life := 6.0

	func _ready() -> void:
		add_to_group("pulse")
		add_to_group("thorn")
		Kit.candy(self, Kit.sphere(0.5), Color(1, 0.8, 0.1), Vector3.ZERO, {"glow": 0.8})
		for i in 12:
			var y := 1.0 - 2.0 * (i + 0.5) / 12.0
			var a := i * 2.399
			var dir := Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y))
			Kit.candy(self, Kit.cyl(0.0, 0.12, 0.45), Color(1, 0.2, 0.3), dir * 0.65, {"glow": 1.0}).basis = Basis(Quaternion(Vector3.UP, dir))

	func pulsed(from: Vector3, strength: float) -> void:
		if strength < 0.2 or not is_instance_valid(owner_fish):
			return
		var away := global_position - from
		away.y = 0.0
		var home := owner_fish.global_position - global_position
		home.y = 0.0
		# Zielhilfe: grob in Richtung Boss reicht
		velocity = (away.normalized() if away.normalized().dot(home.normalized()) < 0.2 else (away.normalized() * 0.35 + home.normalized()).normalized()) * 16.0
		back = true
		_life = 2.5
		Sfx.at("bonk", global_position, 1.4, -2.0)
		Kit.ring(get_parent(), global_position, Color(1, 0.9, 0.4), 1.6, 0.25)

	func _physics_process(delta: float) -> void:
		_life -= delta
		rotate_y(5.0 * delta)
		global_position += velocity * delta
		var p := Player.current
		if back and is_instance_valid(owner_fish) and global_position.distance_to(owner_fish.global_position) < 2.8:
			owner_fish.puncture()
			_end()
		elif not back and p and (p.global_position + Vector3.UP * 0.8).distance_to(global_position) < 1.2:
			p.hurt(global_position)
			_end()
		elif _life <= 0.0:
			_end()

	func _end() -> void:
		Kit.burst(get_parent(), global_position, Color(1, 0.8, 0.3), 18, 6.0, 0.12)
		queue_free()
