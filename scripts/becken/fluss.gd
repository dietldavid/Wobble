class_name Fluss
extends Fahrt
## Schnelle Fahrt auf einer Bahn mit zwei Ebenen: Flüssig reißt der Strom Klecks unter Wasser mit,
## fest rutscht er obendrauf. Ein Tipp auf Stampfen kippt die Welt sofort, das Tempo bleibt.
## Hindernisse sind Kästen in Bahnkoordinaten (Bahn: s, x, h), siehe Hurdle.

signal flipped(solid: bool)
signal crashed(what: Hurdle)
signal arrived ## Ende der Bahn; Klecks fliegt mit exit_push weiter
signal landed

const DEPTH := -2.2 ## so tief trägt der Strom (Füße)
const SIDE := 10.0 ## quer, m/s
const JUMP := 10.4 ## aus der Rutschbahn, 2,1 m hoch
const LEAP := 13.0 ## Delfinsprung aus dem Strom, gut 3 m hoch
const CORK := 21.0 ## Auftauchen beim Festwerden
const POP := 6.5 ## Hüpfer danach
const PLUNGE := -13.0 ## Einbrechen
const FLIP_WAIT := 0.22


## Hindernis in Bahnkoordinaten. from/to: s, x, h der Ecken. Wer es trifft, verliert Tempo und ein Herz,
## das Hindernis gibt nach: Man bleibt nie hängen.
class Hurdle:
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var node: Node3D ## Darstellung; broke wird beim Treffer aufgerufen
	var broke := Callable()
	var done := false

	func _init(a: Vector3, b: Vector3, shown: Node3D = null) -> void:
		from = a.min(b)
		to = a.max(b)
		node = shown

	func touches(s: float, x: float, h: float) -> bool:
		return s > from.x - 0.5 and s < to.x + 0.5 and x > from.y - 0.45 and x < to.y + 0.45 and h + 1.5 > from.z and h < to.z



## Das Wasser in der Rinne: kippt mit der Welt, die Oberfläche folgt der Bahn. Gezeichnet wird es vom Abschnitt.
class Rinne extends Sea:
	var track: Bahn
	var _box := AABB()

	func _init(along: Bahn, starts_solid: bool) -> void:
		super(Vector3(20, 9, 20), starts_solid)
		track = along
		_box = AABB(along.points[0], Vector3.ZERO)
		for p in along.points:
			_box = _box.expand(p)
		_box = _box.grow(14.0)

	func _ready() -> void:
		skin = Haut.new(self)
		add_child(skin)

	## x, h und s an einer Stelle.
	func locate(pos: Vector3) -> Vector3:
		var at_s := track.locate(pos)
		var f := track.frame(at_s)
		var d := pos - track.at(at_s)
		return Vector3(d.dot(f.x), d.dot(f.y), at_s)

	func covers(pos: Vector3) -> bool:
		if not _box.has_point(pos):
			return false
		var q := locate(pos)
		return absf(q.x) < track.half(q.z) + 1.5 and q.y > -9.0 and q.y < 12.0 and q.z > 0.5 and q.z < track.length - 0.5

	func depth(pos: Vector3) -> float:
		return -locate(pos).y if not solid and covers(pos) else -1.0

	func level(pos: Vector3) -> float:
		return pos.y - locate(pos).y

	func turn(to_solid: bool, _from: Vector3) -> void:
		solid = to_solid
		aim = 0.0
		tipped.emit(solid)

	func _process(_delta: float) -> void:
		pass

	func _physics_process(_delta: float) -> void:
		pass


var track: Bahn
var pace := 18.0
var hurdles: Array[Hurdle] = []
var ramps: Array[Vector3] = [] ## Schanzen im festen Zustand: s, Länge, Höhe
var can_flip := true
var surf := false ## obenauf gleiten, auch wenn das Meer flüssig ist (Strudel)
var gentle := false ## Rempler bremsen nur, sie kosten kein Herz
var view := 1.0 ## 1 = Kamera hinter Klecks, -1 = Kamera fährt voraus und schaut ihm entgegen
var exit_push := Vector3.ZERO
var land_y := -INF ## gesetzt: Nach dem Ende fliegt Klecks in einem Bogen bis auf diese Höhe, erst dann ist die Fahrt vorbei
var wide := 70.0
var hits := 0
var on := false

var s := 0.0
var x := 0.0
var h := 0.0
var speed := 0.0
var wet := false
var boost := 0.0 ## Sekunden Extratempo, z. B. durch einen Ring

var _vx := 0.0
var _vh := 0.0
var _wait := 0.0
var _hurt := 0.0
var _was := Vector3.ZERO ## s, x, h des letzten Schritts, zum Glätten der Kamera
var _cam := Vector4(6.5, 3.0, 0.0, 1.0) ## Abstand, Höhe, quer, Seite
var _level: Becken
var _nose := 0.0
var _fly := Vector3.ZERO ## Tempo im Bogen nach dem Ende
var _look := Transform3D.IDENTITY


func _init(level: Becken, along: Bahn) -> void:
	_level = level
	track = along
	exit_push = along.dir(along.length) * 20.0


## Klecks steigt an seiner Stelle ein und behält sein Tempo.
func begin(p: Player) -> void:
	if on:
		return
	super(p)
	on = true
	_fly = Vector3.ZERO
	s = track.locate(p.global_position)
	var f := track.frame(s)
	var d := p.global_position - track.at(s)
	x = clampf(d.dot(f.x), -track.half(s) + 1.0, track.half(s) - 1.0)
	h = d.dot(f.y)
	speed = maxf(p.velocity.dot(-f.z), 8.0)
	_vx = 0.0
	_vh = clampf(p.velocity.y, -8.0, 4.0)
	wet = h < -0.8
	_was = Vector3(s, x, h)
	_cam = Vector4(8.0, h + 2.5, x, view)
	var form := p.form as DiveForm
	if form:
		form.reset()
		form.held = true
	_level.camera.stage_fov = wide
	_level.camera.stage = _frame


func finish(p: Player, push := Vector3.ZERO) -> void:
	if not on:
		return
	on = false
	var form := p.form as DiveForm
	if form:
		form.held = false
	_level.camera.stage = Callable()
	_level.camera.yaw = atan2(track.dir(s).x, track.dir(s).z) + PI
	p.sliding = false
	super(p, push)


func solid() -> bool:
	return surf or _level.is_solid()


## Höhe der Bahn an einer Stelle: im festen Zustand mit Schanzen.
func floor_at(at_s: float) -> float:
	var top := 0.0
	if solid():
		for r in ramps:
			var k := (at_s - r.x) / r.y
			if k > 0.0 and k < 1.0:
				top = maxf(top, r.z * k * k * (3.0 - 2.0 * k))
	return top


func drive(p: Player, delta: float) -> bool:
	if not on:
		return false
	if _fly != Vector3.ZERO:
		_glide(p, delta)
		return true
	_was = Vector3(s, x, h)
	_wait -= delta
	_hurt -= delta
	boost -= delta
	speed = move_toward(speed, pace * (1.35 if boost > 0.0 else 1.0), (30.0 if speed < pace else 14.0) * delta)
	s += speed * delta
	if s >= track.length:
		s = track.length
		_place(p, delta)
		arrived.emit()
		if land_y > -INF:
			_fly = exit_push
			p.visual.jumped(true)
		else:
			finish(p, exit_push)
		return true
	_steer(p, delta)
	if can_flip and _wait <= 0.0 and p._pressed("stomp"):
		flip(p)
	_height(p, delta)
	_place(p, delta)
	_bump(p)
	return true


## Der weite Bogen nach dem Ende der Bahn, seitlich etwas lenkbar.
func _glide(p: Player, delta: float) -> void:
	_fly.y -= Tuning.GRAVITY * 0.7 * delta
	var ahead := Vector3(exit_push.x, 0, exit_push.z).normalized()
	var side := ahead.cross(Vector3.UP)
	var want := 0.0 if p.frozen else Input.get_axis("left", "right") * SIDE
	_fly += side * clampf(want - _fly.dot(side), -40.0 * delta, 40.0 * delta)
	p.global_position += _fly * delta
	p.velocity = _fly
	p.grounded = false
	p.sliding = false
	p.visual.basis = p.visual.basis.orthonormalized().slerp(Basis.looking_at(ahead), 1.0 - exp(-8.0 * delta))
	if p.form:
		p.form.basis = p.visual.basis
	if p.global_position.y < land_y:
		var push := _fly
		finish(p, push)
		landed.emit()


func _steer(p: Player, delta: float) -> void:
	var want := 0.0 if p.frozen else Input.get_axis("left", "right") * signf(view)
	_vx = move_toward(_vx, want * SIDE, (75.0 if want != 0.0 else 40.0) * delta)
	x += _vx * delta
	var edge := track.half(s) - 0.8
	if absf(x) > edge:
		x = clampf(x, -edge, edge)
		_vx *= -0.35


func flip(p: Player) -> void:
	_wait = FLIP_WAIT
	Meer.tip_world(not solid(), p.global_position)
	Sfx.play("set" if solid() else "melt", 1.12, -7.0)
	Sfx.play("kipp_fest" if solid() else "kipp_fluessig", 1.06, -6.0)
	Juice.add_shake(0.3)
	Juice.rumble(0.6, 0.7, 0.2)
	if solid():
		if h < 0.0:
			_vh = CORK
	elif h <= floor_at(s) + 0.6:
		_vh = PLUNGE
	flipped.emit(solid())


func _height(p: Player, delta: float) -> void:
	var ground := floor_at(s)
	var jump := p._buffer > 0.0
	if solid():
		if h < ground - 0.05 and _vh >= CORK - 0.1: # noch auf dem Weg nach oben
			h = minf(h + _vh * delta, ground + 0.01)
			if h >= ground:
				_vh = POP
				_surface(p, true)
			p.grounded = false
			return
		var landed := h <= ground + 0.02 and _vh <= 0.0
		if landed:
			if not p.grounded and _vh < -3.0:
				p.visual.landed(clampf(-_vh / 26.0, 0.0, 1.0))
				Sfx.play("land", 1.0, -14.0)
			var lift := (floor_at(s + 0.4) - ground) / 0.4 * speed
			h = ground
			_vh = 0.0
			if ground > 0.3 and floor_at(s + 0.5) < ground - 0.3: # Schanzenkante
				_vh = maxf(_jump_speed(ground), 6.0)
				h += 0.05
				landed = false
				p.visual.jumped(true)
			elif jump:
				p._buffer = 0.0
				_vh = JUMP + clampf(lift, 0.0, 6.0) * 0.5
				h += 0.03
				landed = false
				p.visual.jumped(false)
				Sfx.play("jump")
		else:
			_vh -= Tuning.GRAVITY * delta
			h = maxf(h + _vh * delta, ground)
		p.grounded = landed
		wet = false
		return
	p.grounded = false
	if h > -0.7: # in der Luft oder an der Oberfläche
		_vh -= Tuning.GRAVITY * delta
	elif jump and _vh < 6.0:
		p._buffer = 0.0
		_vh = LEAP + sqrt(2.0 * 30.0 * maxf(-0.7 - h, 0.0)) * 0.6
		p.visual.jumped(true)
	elif _vh > 6.0: # steigt zum Sprung
		pass
	else:
		_vh = lerpf(_vh, clampf((DEPTH - h) * 6.0, -9.0, 9.0), 1.0 - exp(-9.0 * delta))
	h = maxf(h + _vh * delta, DEPTH - 1.6)
	var under := h < -0.8
	if under != wet:
		wet = under
		_surface(p, not under)


func _jump_speed(height: float) -> float:
	return sqrt(2.0 * Tuning.GRAVITY * height) * 1.25


## Durch die Oberfläche.
func _surface(p: Player, out: bool) -> void:
	wet = not out
	Kit.burst(p.get_parent(), track.at(s, x, 0.1), Color(1, 0.96, 0.7), 34, 9.0, 0.12)
	Sfx.play("splash", 1.6 if out else 1.2, -8.0)


func _place(p: Player, delta: float) -> void:
	var before := p.global_position
	var f := track.frame(s)
	p.global_position = track.at(s, x, h)
	p.velocity = (p.global_position - before) / maxf(delta, 0.001)
	p.wish = -f.z
	p.sliding = not wet and p.grounded
	p.surface = null
	p.over_ground = false
	p.crest = null
	p.surfing = false
	p.hovering = false
	# Klecks liegt im Strom flach, auf der Bahn steht er in der Kurvenlage
	var tilt := Basis.IDENTITY
	if wet:
		_nose = lerpf(_nose, clampf(_vh * 0.06, -0.7, 0.7), 1.0 - exp(-10.0 * delta))
		tilt = Basis(Vector3.RIGHT, -1.05 + _nose)
	else:
		_nose = lerpf(_nose, 0.0, 1.0 - exp(-10.0 * delta))
	p.visual.basis = p.visual.basis.orthonormalized().slerp(f * Basis(Vector3.BACK, -_vx * 0.03) * tilt, 1.0 - exp(-14.0 * delta))
	if p.form:
		p.form.basis = p.visual.basis


func _bump(p: Player) -> void:
	for o in hurdles:
		if o.done or not o.touches(s, x, h):
			continue
		o.done = true
		if o.broke.is_valid():
			o.broke.call()
		if _hurt > 0.0:
			continue
		_hurt = 0.9
		speed *= 0.45
		crash(p)
		crashed.emit(o)


## Treffer: Tempo weg und ein Herz; auf Gemütlich kostet erst jeder zweite eins.
func crash(p: Player) -> void:
	hits += 1
	if gentle or Balance.level == 0 and hits % 2 == 1:
		Sfx.play("bonk", 0.9, -3.0)
		Juice.add_shake(0.3)
		p.visual.hurt()
	else:
		p.hurt(track.at(s + 2.0, x, h))


func reset_hurdles() -> void:
	for o in hurdles:
		o.done = false


func facing() -> float:
	return PI # Ausrichtung kommt aus visual.basis


func pose() -> Dictionary:
	if wet:
		var k := sin(Waves.time * 16.0) * 0.25
		return {"arm_l": Vector2(0, 2.75), "arm_r": Vector2(0, 2.75), "foot": k, "lean": 0.0, "mood": PlayerVisual.Mood.STAR}
	return {}


## Kamera: dicht hinter Klecks, taucht mit ihm ab und auf; view = -1 fährt voraus.
func _frame(delta: float) -> Transform3D:
	if _fly != Vector3.ZERO: # steigt über Klecks und zeigt, wohin er fliegt
		var at := Player.current.get_global_transform_interpolated().origin
		var ahead := Vector3(exit_push.x, 0, exit_push.z).normalized()
		var goal := Transform3D(Basis.IDENTITY, at - ahead * 9.0 + Vector3.UP * 4.5).looking_at(at + ahead * 8.0 - Vector3.UP * 1.5)
		_look = _look.interpolate_with(goal, 1.0 - exp(-3.5 * delta))
		_look.origin = _look.origin.lerp(goal.origin, 1.0 - exp(-6.0 * delta))
		return _look
	var k := Engine.get_physics_interpolation_fraction()
	var now := _was.lerp(Vector3(s, x, h), k)
	var deep := smoothstep(-0.4, -1.6, now.z) * clampf(view, 0.0, 1.0) # beim Blick zurück bleibt sie über Wasser: Man sieht, was über Klecks hinwegrollt
	var fast := smoothstep(12.0, 26.0, speed)
	_cam.x = lerpf(_cam.x, lerpf(7.6, 6.4, deep) + fast * 1.2, 1.0 - exp(-4.0 * delta))
	_cam.y = lerpf(_cam.y, lerpf(3.3 + maxf(now.z, 0.0) * 0.55, -1.0, deep), 1.0 - exp(-7.0 * delta))
	_cam.z = lerpf(_cam.z, now.y * 0.8, 1.0 - exp(-7.0 * delta))
	_cam.w = lerpf(_cam.w, view, 1.0 - exp(-2.6 * delta))
	var side := signf(_cam.w) if absf(_cam.w) > 0.15 else 0.15 * (1.0 if _cam.w >= 0.0 else -1.0)
	var back := clampf(now.x - _cam.x * _cam.w * (1.0 if view > 0.0 else 0.8), 0.0, track.length)
	var from := track.at(back, _cam.z + (1.0 - absf(_cam.w)) * 5.0, _cam.y)
	var to := track.at(clampf(now.x + 9.0 * side, 0.0, track.length), now.y * 0.6, lerpf(1.0 + now.z * 0.4, -1.7, deep))
	var up := track.frame(now.x).y.lerp(Vector3.UP, 0.45)
	_look = Transform3D(Basis.IDENTITY, from).looking_at(to, up)
	return _look
