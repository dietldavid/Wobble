class_name BaronKampf
extends Node3D
## Kampf gegen Baron Blubber im Kessel. Jede Phase prüft etwas Gelerntes:
## 1 Zeitgefühl: Er springt, in der Luft fest machen, dann steckt er bis zum Hut im Pudding: draufstampfen.
## 2 Fest und flüssig: Beim Ansaugen fest stehen, vor dem Bohrer weg, Stacheln mit dem Druckstoß zurück.
## 3 Kette: Riesig aufgeblasen rollt er herum, die Knallperlen ringsum mit einer Stampfwelle zünden.

signal beaten
signal hit(left: int)
signal begun(phase: int)

enum { SLEEP, LURK, WARN, RISE, HOVER, DROP, STUCK, SULK, HURT, TAUNT, INHALE, DRILL, BURST, AIM, SPIT, BIG_AIM, BIG_ROLL, BIG_REST, GONE }

const SEA := Karte.LOW
const C := Vector3(0, SEA, -2060)
const R := 36.0
const PEARLS := 8
const PEARL_R := 14.0
const NAMES := ["schläft", "lauert", "warnt", "steigt", "schwebt", "fällt", "steckt", "schmollt", "getroffen", "prahlt", "saugt", "bohrt", "bricht durch", "zielt", "spuckt", "holt aus", "rollt", "verschnauft", "weg"]

var level: Becken
var sea: Meer
var baron: Baron
var chain: WalTeile.Kette
var state := SLEEP
var phase := 1
var left := 2 ## Treffer, die in dieser Phase noch fehlen
var time := 0.0
var rounds := 0 ## Angriffe seit dem letzten Treffer; danach hilft das Tastenbild
var hat: Hut
var _pos := C + Vector3.DOWN * 12.0
var _old := _pos
var _new := _pos
var _v := Vector3.ZERO
var _aim := Vector3.ZERO
var _mark: MeshInstance3D
var _mark_mat: StandardMaterial3D
var _wind: CPUParticles3D
var _bubbles: CPUParticles3D
var _shots := 0
var _wait := 0.0
var _bounces := 0
var _side := 1.0
var _crumb := 0.0
var _solid := false
var _far := 13.0
var _look := Vector3.ZERO
var _tafel: BaronTafel


## Oberseite des Zylinders: hier landet der Stampfer.
class Hut extends Walkable:
	var fight: BaronKampf
	var on := false

	func edge_distance(pos: Vector3) -> float:
		return 1.75 - Vector2(pos.x - global_position.x, pos.z - global_position.z).length() if on else -1.0

	func touched(_pos: Vector3, impact: float) -> void:
		if on and impact >= 1.0:
			fight.stomped.call_deferred()


## Sog zum Maul, auch unter Wasser.
class Zug extends DiveThings.Current:
	var fight: BaronKampf

	func _init(of: BaronKampf) -> void:
		super(Vector3.ONE, Vector3.ZERO)
		fight = of

	func _ready() -> void:
		add_to_group("current")

	func push(pos: Vector3, v := Vector3.ZERO) -> Vector3:
		if fight.state != INHALE or fight.time > 2.9:
			return Vector3.ZERO
		var way := fight.baron.throat() - pos
		return way.normalized() * (34.0 if v.dot(way.normalized()) < 15.0 else 0.0)


## Zuckerstachel: fliegt auf Klecks zu. Druckstoß oder Schneebesen schicken ihn zurück.
class Stachel extends Node3D:
	var fight: BaronKampf
	var v := Vector3.ZERO
	var back := false
	var _age := 0.0
	var _look: MeshInstance3D

	func _ready() -> void:
		add_to_group("pulse")
		add_to_group("hittable")
		add_to_group("thorn")
		_look = Konfekt.model(self, "baron_stachel", Vector3.ZERO, {"glow": 0.5, "scale": 1.3})

	func pulsed(from: Vector3, strength: float) -> void:
		if strength > 0.12:
			turn(from)

	func whirled(from: Vector3) -> void:
		if global_position.distance_to(from) < 3.6:
			turn(from)

	func turn(_from: Vector3) -> void:
		if back:
			return
		back = true
		_age = 0.0
		Sfx.at("bonk", global_position, 1.5, 0.0)
		Kit.burst(get_parent(), global_position, Color(1, 0.9, 0.5), 16, 7.0, 0.12)
		_look.set_instance_shader_parameter("glow", 1.6)

	func _physics_process(delta: float) -> void:
		_age += delta
		var p := Player.current
		if back:
			var way := fight.baron.global_position - global_position
			v = v.lerp(way.normalized() * 25.0, 1.0 - exp(-14.0 * delta))
			if way.length() < fight.baron.radius() + 0.7:
				Kit.burst(get_parent(), global_position, Color(1, 0.85, 0.6), 24, 9.0, 0.15)
				fight.thorn_hit()
				queue_free()
				return
		elif p:
			var way := p.global_position + Vector3.UP * 0.8 - global_position
			if _age < 0.7:
				v = v.lerp(way.normalized() * v.length(), 1.0 - exp(-2.4 * delta))
			if way.length() < 1.15:
				p.hurt(global_position)
				Kit.burst(get_parent(), global_position, Color(1, 0.5, 0.6), 18, 7.0, 0.12)
				queue_free()
				return
		global_position += v * delta
		if v.length() > 0.1:
			_look.basis = Basis(Quaternion(Vector3.UP, v.normalized())).scaled(Vector3.ONE * 1.3)
		if _age > 5.0 or global_position.distance_to(C) > R + 14.0:
			queue_free()


func _init(of: Becken) -> void:
	level = of


func _ready() -> void:
	sea = level.sea_low
	add_to_group("hittable")
	baron = Baron.new()
	add_child(baron)
	baron.global_position = _pos
	hat = Hut.new()
	hat.fight = self
	hat.step_sound = "step"
	hat.safe = false
	add_child(hat)
	add_child(Zug.new(self))
	_mark_mat = StandardMaterial3D.new()
	_mark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mark_mat.vertex_color_use_as_albedo = true
	_mark = Kit.part(self, Kit.surface(40, 6, func(u: float, k: float) -> Vector3:
		return Vector3(cos(u * TAU), 0, sin(u * TAU)) * (0.05 + 0.95 * k), func(_u: float, k: float) -> Color: return Color(1, 1, 1) * (0.25 + 0.75 * k ** 6.0)), _mark_mat)
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_wind = Kit.particles(Color(0.85, 1, 1), 90, 15.0, 0.13)
	_wind.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_wind.emission_sphere_radius = 5.0
	_wind.gravity = Vector3.ZERO
	_wind.spread = 5.0
	_wind.emitting = false
	add_child(_wind)
	_bubbles = Kit.particles(Color(0.9, 1, 0.95), 40, 4.0, 0.28)
	_bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_bubbles.emission_sphere_radius = 1.6
	_bubbles.emitting = false
	add_child(_bubbles)
	chain = WalTeile.Kette.new()
	chain.closed = true
	chain.on = false
	for i in PEARLS:
		var a := TAU * i / PEARLS
		var p := WalTeile.Perle.new(sea, C + Vector3(cos(a), 0, sin(a)) * PEARL_R)
		p.speed = 14.0
		chain.add(p)
	add_child(chain)
	chain.done.connect(_zap)
	_pearls(false)
	baron.visible = false


func full() -> int:
	return 3 if Balance.level == 2 and phase != 2 else 2


func total() -> int:
	return 8 if Balance.level == 2 else 6


## Treffer, die insgesamt noch fehlen (für die Anzeige).
func rest() -> int:
	var sum := left
	for i in range(phase + 1, 4):
		sum += 3 if Balance.level == 2 and i != 2 else 2
	return sum


## Der erste Angriff einer Phase zeigt nur vor, was kommt: ruhiger, mit Tafel und Tastenbild.
func fresh() -> bool:
	return left == full() and rounds == 0


## Wer in dieser Phase noch nicht getroffen hat oder zweimal scheitert, bekommt Hilfe.
func lost() -> bool:
	return state != SLEEP and state != GONE and (left == full() or rounds >= 2)


func quick() -> float:
	return (0.8 if fresh() else float(Balance.of("speed"))) * (1.0 + 0.12 * (full() - left))


func warn() -> float:
	return maxf(float(Balance.of("warn")), 1.25 if fresh() else 0.0)


# --- Ablauf ---

func start() -> void:
	if _tafel == null:
		_tafel = BaronTafel.new(self)
		level.hud.add_child(_tafel)
	phase = 1
	left = full()
	baron.visible = true
	_solid = sea.solid
	_begin_phase()


## Nach einer Niederlage: die Phase beginnt von vorn.
func again() -> void:
	if state == SLEEP or state == GONE:
		return
	_clear()
	left = full()
	_begin_phase()


func _begin_phase() -> void:
	rounds = 0
	Music.stage(phase)
	level.hud.boss_bar("Baron Blubber", rest(), total())
	begun.emit(phase)
	baron.puff(1.0 if phase == 3 else 0.0)
	baron.spikes(0.0)
	_pearls(phase == 3)
	match phase:
		1:
			_put(C + Vector3(0, -8, -10))
			_tip(false)
			_go(LURK, 2.4)
		2:
			_put(Vector3(C.x, SEA + 0.5, C.z - 14))
			_go(TAUNT, 1.6)
		3:
			_put(Vector3(C.x, SEA + 6.0, C.z))
			_go(TAUNT, 1.9)


func _put(at: Vector3) -> void:
	_pos = at
	_old = at
	_new = at
	_v = Vector3.ZERO


func _go(next: int, seconds: float) -> void:
	state = next
	time = seconds
	hat.on = false
	_wind.emitting = next == INHALE
	match next:
		LURK:
			baron.mood("hochmut")
			baron.spikes(0.0)
			baron.mouth(0.0)
			_side = -_side
		WARN:
			Sfx.at("wal_1", _pos, 1.7, -3.0)
		RISE:
			_aim.y = SEA
			_put(Vector3(_aim.x, SEA - 5.0, _aim.z))
			baron.mood("lachen")
			baron.spikes(1.0)
			_splash(1.2)
			Sfx.at("rocket", _aim, 0.8, -2.0)
		HOVER:
			baron.mood("hochmut")
			Sfx.at("baron_lach", _pos, 1.0, 0.0)
		DROP:
			baron.mood("wut")
			_v = Vector3.ZERO
			Sfx.at("whistle", _pos, 0.6, -4.0)
		STUCK:
			baron.mood("schwindlig")
			baron.spikes(0.0)
			baron.squash(1.0)
			Sfx.at("baron_ohje", _pos, 1.0, 0.0)
			Sfx.at("stomp", _pos, 0.6, 2.0)
			Juice.add_shake(0.5)
			for i in 14:
				var a := TAU * i / 14.0
				Kit.burst(level, _pos * Vector3(1, 0, 1) + Vector3(cos(a) * 3.2, SEA + 0.6, sin(a) * 3.2), Color(1, 0.8, 0.45), 6, 6.0, 0.25)
		SULK:
			baron.mood("wut")
		TAUNT:
			baron.mood("wut" if phase == 2 else "angestrengt")
			Sfx.at("baron_wut" if phase == 2 else "aufblasen", _pos, 1.0, 2.0)
			baron.hat_pop()
		INHALE:
			baron.mood("angestrengt")
			baron.mouth(1.0)
			baron.puff(0.25)
			Sfx.at("aufblasen", _pos, 0.7, 2.0)
		DRILL:
			baron.mouth(0.0)
			baron.puff(0.0)
			baron.mood("wut")
			baron.spikes(1.0)
			Sfx.at("windup", _pos, 0.7, 0.0)
		BURST:
			_splash(1.4)
			Sfx.at("haut_reiss" if sea.solid else "splash", _aim, 0.9, 2.0)
			Juice.add_shake(0.5)
			_put(Vector3(_aim.x, SEA - 4.0, _aim.z))
			_v = Vector3.UP * 19.0
		AIM:
			baron.mood("wut")
			baron.spikes(1.0)
			baron.puff(0.4)
			Sfx.at("baron_wut", _pos, 1.1, 0.0)
		SPIT:
			_shots = [5, 6, 8][Balance.level]
			_wait = 0.0
		BIG_AIM:
			baron.mood("wut")
			baron.spikes(1.0)
			_bounces = 1 + (1 if left < full() else 0) + (1 if Balance.level == 2 else 0)
			Sfx.at("growl", _pos, 0.6, 0.0)
		BIG_ROLL:
			Sfx.at("rush", _pos, 0.7, 0.0)
		BIG_REST:
			baron.mood("schwindlig")
			baron.spikes(0.2)
			Sfx.at("puff", _pos, 0.7, 0.0)


func _physics_process(delta: float) -> void:
	if state == SLEEP or state == GONE:
		return
	var p := level.player
	if p == null or p.dead or level.in_scene:
		return
	time -= delta
	if sea.solid != _solid:
		_solid = sea.solid
		_tipped(_solid)
	if not level.camera.stage.is_valid():
		level.camera.stage = view
		level.camera.stage_fov = 60.0
	_old = _new
	match state:
		LURK: _lurk(p, delta)
		WARN:
			_pos.y = lerpf(_pos.y, SEA - 4.0, 1.0 - exp(-6.0 * delta))
			if time <= 0.0:
				_go(RISE, 0.62)
		RISE:
			var k := 1.0 - clampf(time / 0.62, 0.0, 1.0)
			_pos.y = lerpf(SEA - 5.0, SEA + 11.5, 1.0 - (1.0 - k) ** 2.2)
			if k < 0.45:
				_slam(p, 3.5, 4.4)
			if time <= 0.0:
				_go(HOVER, 2.6 if fresh() else (1.15 if left == full() else 0.9) * warn())
		HOVER:
			_pos += _flat(p.global_position - _pos).limit_length(1.0) * 4.5 * quick() * delta
			_pos.y += sin(Waves.time * 5.0) * delta
			_help("hold")
			if time <= 0.0:
				_go(DROP, 9.0)
		DROP:
			_v.y -= 52.0 * delta
			_pos.y += _v.y * delta
			_slam(p, 3.7, 4.2)
			if sea.solid and _pos.y < SEA - 3.3:
				_pos.y = SEA - 3.4
				_go(STUCK, 7.0 if fresh() else [6.5, 5.2, 4.2][Balance.level])
			elif not sea.solid and _pos.y < SEA - 2.0:
				_splash(1.8)
				sea.swell(_pos, 1.8)
				rounds += 1
				_go(LURK, 2.6 * float(Balance.of("pause")) + 0.6)
		STUCK:
			_pos.y = SEA - 3.4 + 0.12 * sin(Waves.time * 30.0) * smoothstep(1.6, 0.0, time)
			_help("jump" if p.grounded else "tap")
			if time <= 0.0:
				_burst_free()
		SULK:
			_crumb -= delta
			if _crumb <= 0.0: # er klopft von unten gegen die Decke
				_crumb = 0.42
				Sfx.at("haut_knack", _pos, 0.8, 0.0)
				Kit.burst(level, Vector3(_pos.x, SEA + 0.5, _pos.z), Color(1, 0.8, 0.45), 12, 5.0, 0.2)
				Juice.add_shake(0.12)
			if time <= 0.0:
				_burst_free()
		HURT:
			_pos.y = move_toward(_pos.y, SEA + (baron.radius() if phase == 3 else 1.0), 9.0 * delta)
			if time <= 0.0:
				_after_hurt()
		TAUNT:
			_pos.y = lerpf(_pos.y, SEA + (baron.radius() if phase == 3 else 0.8), 1.0 - exp(-3.0 * delta))
			if time <= 0.0:
				if phase == 2:
					_go(INHALE, 3.4)
				else:
					_belly_flop()
					_go(BIG_AIM, 1.5 * warn())
		INHALE: _inhale(p, delta)
		DRILL: _drill(p, delta)
		BURST:
			_v.y -= 34.0 * delta
			_pos.y += _v.y * delta
			if time > 0.75:
				_slam(p, 4.6 if _crumb > 0.5 else 2.9, 5.0)
			if time <= 0.0 or _v.y < 0.0 and _pos.y < SEA + 0.4:
				_pos.y = SEA + 0.4
				_splash(1.0)
				_go(AIM, 1.0 * warn() + 0.25)
		AIM:
			var away := _flat(_pos - p.global_position)
			if away.length() < 13.0:
				_pos += (away.normalized() if away.length() > 0.5 else Vector3.BACK) * 14.0 * delta
			_pos = _inside(_pos, 5.0)
			_pos.y = SEA + 0.6 + 0.3 * sin(Waves.time * 3.0)
			if time <= 0.0:
				_go(SPIT, 9.0)
		SPIT: _spit(p, delta)
		BIG_AIM:
			_float_big(delta)
			if time > 0.4:
				_aim = _flat(p.global_position - _pos).normalized()
				if _aim.length() < 0.5:
					_aim = Vector3.FORWARD
			_pos -= _aim * 1.2 * delta
			if time <= 0.0:
				_v = _aim
				_go(BIG_ROLL, 7.0)
		BIG_ROLL: _roll(p, delta)
		BIG_REST:
			_float_big(delta)
			baron.upright(delta)
			if left == full() or chain.idle > 6.0 and rounds > 0:
				_help("tap")
			if time <= 0.0:
				if not sea.solid:
					_belly_flop()
				_go(BIG_AIM, 1.2 * warn())
	_new = _pos
	if state in [HOVER, DROP, STUCK, INHALE, AIM, SPIT, TAUNT, BIG_AIM, LURK, HURT]:
		baron.look_to(p.global_position + Vector3.UP)
	hat.global_position = baron.hat_top()
	hat.on = state == STUCK and time > 0.15
	_show_mark(p)


## Mit dem Gesicht zu einem Punkt drehen.
func face(to: Vector3, delta: float) -> void:
	var d := to - baron.global_position
	if Vector2(d.x, d.z).length() > 1.0:
		baron.rotation.y = lerp_angle(baron.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-5.0 * delta))


func _process(delta: float) -> void:
	if state == SLEEP or state == GONE:
		return
	baron.global_position = _old.lerp(_new, Engine.get_physics_interpolation_fraction())
	if state not in [BIG_ROLL, RISE, DRILL]:
		face(level.player.global_position, delta)
	if state == INHALE:
		var mouth := baron.throat()
		var p := level.player.global_position + Vector3.UP
		_wind.global_position = p.lerp(mouth, -0.15)
		_wind.direction = (mouth - p).normalized()


## Kampfkamera: hinter Klecks, der Baron bleibt mit im Bild, auch hoch in der Luft. Der Spieler darf drehen.
func view(delta: float) -> Transform3D:
	var cam := level.camera
	var p := level.player
	var at := p.get_global_transform_interpolated().origin
	var b := baron.global_position
	var d := _flat(b - at)
	if cam._idle > 0.7 and d.length() > 3.5:
		cam.yaw = lerp_angle(cam.yaw, atan2(-d.x, -d.z), 1.0 - exp(-(2.6 if state != INHALE else 1.2) * delta))
		cam.pitch = lerpf(cam.pitch, -0.42, 1.0 - exp(-1.5 * delta))
	p.camera_yaw = cam.yaw
	var high := maxf(b.y - maxf(at.y, SEA) - 2.0, 0.0) if state in [RISE, HOVER, DROP, BURST] else 0.0
	var want_far := clampf(11.0 + d.length() * 0.16 + high * 1.15 + (baron.radius() - 3.0) * 1.1, 11.0, 27.0)
	_far = lerpf(_far, want_far, 1.0 - exp(-3.5 * delta))
	var goal := Vector3(at.x, maxf(at.y, SEA - 1.0) + 1.2, at.z) + d.limit_length(14.0) * 0.22 + Vector3.UP * high * 0.6
	_look = goal if _look == Vector3.ZERO else _look.lerp(goal, 1.0 - exp(-7.0 * delta))
	var tilt := clampf(cam.pitch + minf(high * 0.018, 0.2), -1.25, -0.12)
	var pos := _look + Basis.from_euler(Vector3(tilt, cam.yaw, 0)) * Vector3.BACK * _far
	pos.y = maxf(pos.y, SEA + 2.4)
	var mid := _flat(pos - C)
	var over := maxf(mid.length() - 33.0, 0.0) # hinter dem Rand: statt hinaus nach oben, sonst verdeckt er Klecks
	pos += mid.normalized() * -over * 0.5 + Vector3.UP * over * 0.55
	return Transform3D(Basis.IDENTITY, pos).looking_at(_look - mid.normalized() * over * 0.45, Vector3.UP) # Blick zur Mitte, damit auch der Baron im Bild bleibt


# --- Phase 1 ---

func _lurk(p: Player, delta: float) -> void:
	var to := _flat(p.global_position - _pos)
	var want := p.global_position
	if time > 0.7: # er umkreist Klecks
		want += to.normalized().rotated(Vector3.UP, 2.2 * _side) * 8.0
	var move := _flat(want - _pos)
	_pos += move.limit_length(1.0) * minf(12.0 * quick(), move.length() / maxf(delta, 0.001)) * delta
	_pos = _inside(_pos, 3.0)
	_pos.y = lerpf(_pos.y, SEA - 6.0, 1.0 - exp(-4.0 * delta))
	if time <= 0.0:
		_aim = _inside(p.global_position, 3.5)
		_go(WARN, 0.85 * warn() + 0.2) # 1,05 / 0,92 / 0,8 s: reicht mit normaler Reaktion zum Wegschwimmen


func _tipped(solid: bool) -> void:
	if solid:
		match state:
			LURK, WARN:
				_go(SULK, 1.7)
			RISE:
				if _pos.y < SEA + 1.0:
					_go(SULK, 1.7)
				else:
					_go(DROP, 9.0)
			HOVER:
				_go(DROP, 9.0)
	elif state == STUCK or state == SULK:
		_go(LURK, 2.0)


## Er schmilzt sich frei: Fest bleiben hilft auf Dauer nicht.
func _burst_free() -> void:
	Sfx.at("baron_lach", _pos, 1.0, 1.0)
	_splash(1.4)
	_tip(false)
	rounds += 1
	_go(LURK, 2.2)


func stomped() -> void:
	if state == STUCK:
		_hurt()


func stomped_at(at: Vector3) -> void:
	if state == STUCK and hat.on and at.y > hat.global_position.y - 0.6 and hat.edge_distance(at) > -0.4:
		_hurt()


# --- Phase 2 ---

func _inhale(p: Player, delta: float) -> void:
	_pos.y = SEA + 0.7 + 0.25 * sin(Waves.time * 4.0)
	var way := _flat(p.global_position - _pos)
	if time > 2.9: # erst Abstand nehmen
		if way.length() < 15.0:
			_pos = _inside(_pos - way.normalized() * 24.0 * delta, 5.0)
		return
	if p.grounded and not (p.form is DiveForm and (p.form as DiveForm).swimming):
		p.gust = -way.normalized() * (3.6 if sea.solid else 9.0)
	_help("hold" if not sea.solid else "")
	if p.global_position.distance_to(baron.throat() - Vector3.UP * 0.8) < 2.7:
		p.hurt(baron.throat())
		baron.mouth(0.0)
		baron.squash(0.6)
		Sfx.at("bubble", _pos, 0.45, 4.0)
		Wurf.fling(p, way.normalized() * 13.0 + Vector3.UP * 13.0)
		time = 0.0
	if time <= 0.0:
		_crumb = 0.0
		_go(DRILL, 2.9)


func _drill(p: Player, delta: float) -> void:
	var lock := 0.62 * warn()
	if time > lock:
		var way := _flat(p.global_position - _pos)
		_pos += way.limit_length(1.0) * 10.5 * quick() * delta
		_aim = _pos
	_pos.y = lerpf(_pos.y, SEA - 4.5, 1.0 - exp(-5.0 * delta))
	baron.roll(Quaternion(Vector3.UP, 16.0 * delta))
	_crumb -= delta
	if _crumb <= 0.0:
		_crumb = 0.11
		var at := Vector3(_pos.x + randf_range(-1, 1), SEA + 0.4, _pos.z + randf_range(-1, 1))
		Kit.burst(level, at, Color(1, 0.75, 0.35) if sea.solid else Color(0.9, 1, 0.95), 7, 5.0, 0.22)
		if sea.solid:
			Sfx.at("haut_knack", at, randf_range(0.8, 1.2), -7.0)
			Juice.add_shake(0.05)
	if not sea.solid:
		_slam(p, 2.6, 3.0)
	if time <= 0.0:
		_crumb = 1.0 if sea.solid else 0.0 # 1 = er sprengt die Decke, das trifft weiter
		if sea.solid:
			_tip(false)
		_go(BURST, 1.15)


func _spit(p: Player, delta: float) -> void:
	_pos.y = SEA + 0.6 + 0.3 * sin(Waves.time * 3.0)
	_help("tap")
	_wait -= delta
	if _shots > 0 and _wait <= 0.0:
		_shots -= 1
		_wait = 0.42 / quick()
		var s := Stachel.new()
		s.fight = self
		var way := (p.global_position + Vector3.UP * 0.8 - _pos).normalized()
		s.v = way.rotated(Vector3.UP, randf_range(-0.12, 0.12)) * 11.0 * quick()
		s.position = _pos + way * (baron.radius() + 0.8)
		level.add_child(s)
		Sfx.at("pop", _pos, randf_range(1.2, 1.5), 0.0)
		baron.squash(0.25)
		if _shots == 0:
			time = 2.6
	if _shots == 0 and time <= 0.0:
		rounds += 1
		_go(INHALE, 3.4)


func thorn_hit() -> void:
	if state == SPIT or state == AIM:
		_hurt()


# --- Phase 3 ---

func _pearls(on: bool) -> void:
	chain.visible = on
	chain.on = on
	chain.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	chain.reset()


func _float_big(delta: float) -> void:
	var y := SEA + baron.radius() * (0.96 if sea.solid else 0.45)
	_pos.y = lerpf(_pos.y, y, 1.0 - exp(-7.0 * delta))


## Er lässt sich fallen, dass alles fest wird.
func _belly_flop() -> void:
	_tip(true)
	Sfx.at("stomp", _pos, 0.45, 4.0)
	Juice.add_shake(0.7)
	Juice.rumble(0.8, 0.9, 0.35)
	baron.squash(0.8)
	Kit.ring(level, Vector3(_pos.x, SEA + 0.6, _pos.z), Color(1, 0.85, 0.5), 16.0, 0.6)


func _roll(p: Player, delta: float) -> void:
	_float_big(delta)
	var fat := baron.radius()
	var pace := 15.5 * quick() * clampf((7.0 - time) * 2.5, 0.25, 1.0)
	_pos += _v * pace * delta
	baron.roll(Quaternion(Vector3.UP.cross(_v).normalized(), pace * delta / fat))
	var off := _flat(_pos - C)
	if off.length() > R - fat and off.dot(_v) > 0.0:
		var n := off.normalized()
		_v = (_v - 2.0 * _v.dot(n) * n).normalized()
		_v = _v.lerp(_flat(p.global_position - _pos).normalized(), 0.45).normalized()
		_bounces -= 1
		baron.squash(0.5)
		Sfx.at("boing", _pos, 0.5, 2.0)
		Juice.add_shake(0.35)
		if _bounces < 0:
			_go(BIG_REST, 2.4 * float(Balance.of("pause")) + 0.8)
			rounds += 1
	for q in chain.pearls: # platt gewalzte Perlen schweigen kurz
		if _flat(q.global_position - _pos).length() < 4.6:
			q.sleep(2.0)
	var way := p.global_position + Vector3.UP * 0.8 - _pos
	if way.length() < fat + 0.4:
		p.hurt(_pos)
		if p.ride == null and p.grounded:
			Wurf.fling(p, _flat(way).normalized() * 11.0 + Vector3.UP * 11.0)


## Die Kette ist rundum: Blitze von allen Perlen.
func _zap() -> void:
	if state in [HURT, GONE, SLEEP] or phase != 3:
		return
	for q in chain.pearls:
		var from := q.global_position + Vector3.UP * 0.6
		var line := PackedVector3Array()
		for i in 9:
			var k := i / 8.0
			line.append(from.lerp(_pos, k) + (Vector3(randf_range(-1, 1), randf_range(-0.5, 1.5), randf_range(-1, 1)) * 1.1 if i > 0 and i < 8 else Vector3.ZERO))
		var bolt := MeshInstance3D.new()
		bolt.mesh = Kit.tube(line, 0.2, 6)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.6, 1.6, 1.9)
		bolt.material_override = m
		level.add_child(bolt)
		var fade := bolt.create_tween()
		fade.tween_interval(0.28)
		fade.tween_callback(bolt.queue_free)
		Kit.burst(level, from, Color(0.6, 1, 1), 22, 10.0, 0.16)
	Sfx.play("boom", 1.0, 2.0)
	_hurt()


# --- Treffer ---

func _hurt() -> void:
	if state == HURT or state == GONE:
		return
	left -= 1
	rounds = 0
	for s: Node in get_tree().get_nodes_in_group("thorn"):
		s.queue_free()
	var was := state
	_go(HURT, 1.5)
	baron.mood("schreck")
	baron.mouth(0.0)
	baron.spikes(0.0)
	baron.squash(1.2)
	baron.hat_pop()
	Sfx.at("baron_ohje", _pos, 1.1, 3.0)
	Sfx.play("bonk", 0.6, 2.0)
	Juice.freeze(0.11)
	Juice.add_shake(0.6)
	Juice.rumble(0.8, 1.0, 0.35)
	Kit.confetti(level, _pos + Vector3.UP * 4.0, 90)
	level.hud.boss_bar("Baron Blubber", rest(), total())
	hit.emit(rest())
	var p := level.player
	if was == STUCK:
		var way := _flat(p.global_position - _pos)
		Wurf.fling(p, (way.normalized() if way.length() > 0.4 else Vector3.BACK) * 9.0 + Vector3.UP * 15.0)


func _after_hurt() -> void:
	if left > 0:
		match phase:
			1:
				_tip(false)
				_go(LURK, 1.8)
			2: _go(INHALE, 3.4)
			3:
				chain.reset()
				baron.puff(1.0)
				_go(BIG_AIM, 1.6 * warn())
		return
	if phase < 3:
		phase += 1
		left = full()
		_begin_phase()
		return
	state = GONE
	_pearls(false)
	_mark.visible = false
	hat.on = false
	level.hud.boss_bar("Baron Blubber", 0, total())
	beaten.emit()


# --- Hilfen ---

func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


func _inside(at: Vector3, edge: float) -> Vector3:
	var off := _flat(at - C).limit_length(R - edge)
	return Vector3(C.x + off.x, at.y, C.z + off.z)


## Trifft Klecks, wenn er zu nah ist.
func _slam(p: Player, wide: float, tall: float) -> void:
	var way := _flat(p.global_position - _pos)
	if p.invincible > 0.0 or Vector2(way.length() / wide, (p.global_position.y + 0.8 - _pos.y) / tall).length() > 1.0: # nur echte Berührung zählt
		return
	p.hurt(_pos)
	if p.ride == null:
		Wurf.fling(p, (way.normalized() if way.length() > 0.4 else Vector3.BACK) * 10.0 + Vector3.UP * 12.0)


func _tip(solid: bool) -> void:
	if sea.solid != solid:
		Meer.tip_world(solid, _pos)
		Sfx.at("kipp_fest" if solid else "kipp_fluessig", _pos, 0.8, 0.0)
	_solid = solid


func _splash(strength: float) -> void:
	var at := Vector3(_pos.x, SEA + 0.4, _pos.z)
	Kit.burst(level, at, Color(0.9, 1, 0.95) if not sea.solid else Color(1, 0.8, 0.45), int(60 * strength), 12.0 * strength, 0.25)
	Sfx.at("splash", at, 0.7, 2.0)


## Marke auf der Oberfläche: Hier kommt er heraus oder herunter.
func _show_mark(p: Player) -> void:
	var on := state in [LURK, WARN, RISE, HOVER, DROP, DRILL]
	_mark.visible = on
	_bubbles.emitting = state in [LURK, WARN, DRILL] and not sea.solid
	if not on:
		return
	var at := _aim if state in [WARN, RISE] or state == DRILL and time < 0.62 * warn() else _pos
	at.y = (sea.skin.height(at) if sea.solid else sea.level(at)) + 0.16
	_mark.global_position = at
	_bubbles.global_position = at
	var hot := state in [WARN, DROP] or state == DRILL and time < 0.62 * warn()
	var beat := 0.6 + 0.4 * sin(Waves.time * 22.0) if hot else 0.35
	_mark.scale = Vector3.ONE * (3.8 if hot else 2.6 + 0.3 * sin(Waves.time * 4.0))
	_mark_mat.albedo_color = Color(1.0, 0.25, 0.15) * beat if hot or state == HOVER else Color(0.5, 0.3, 0.9) * beat
	if p.global_position.distance_to(at) > 60.0:
		_mark.visible = false


## Tastenbild bis zum ersten Treffer der Phase, später erst wieder nach zwei vergeblichen Angriffen.
func _help(how: String) -> void:
	if how.is_empty() or not lost() or level.in_scene:
		return
	var form := level.player.form as DiveForm
	if how == "hold" and form and form.armed:
		how = "release"
	level.show_key("jump" if how == "jump" else "stomp", "tap" if how == "jump" else how)


func _clear() -> void:
	for s: Node in get_tree().get_nodes_in_group("thorn"):
		s.queue_free()
	baron.mouth(0.0)
	_wind.emitting = false
	hat.on = false
