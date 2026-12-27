class_name Rowdy
extends Gummidrop
## Raufbold im Krawallkuchen. Auf festem Pudding hüpft er und weicht dem Schneebesen aus. Wird das Meer
## flüssig, plumpst er bis zum Bauch hinein; wird es wieder fest, steckt er. Dann ist er ein Puck.

enum { HOP, SUNK, STUCK, PUCK }

const PUCK_SPEED := 24.0

var sea: Meer
var middle := Vector3.ZERO ## Mitte der Arena
var radius := 15.0
var mode := HOP
var crown := false ## Anführer: hält einen Treffer aus
var rubber := true ## federt den Schneebesen ab, solange er hüpft
var _slide := Vector3.ZERO
var _free_in := 0.0
var _ring: MeshInstance3D
var _hits := 0


func _init(of: Meer, wait := 1.2) -> void:
	super(of.skin, wait)
	sea = of


func _build() -> void:
	super()
	add_to_group("pulse")
	if crown:
		_crown()
		burst_color = Color(1, 0.8, 0.2)
	var hoop := PackedVector3Array()
	for k in 24:
		hoop.append(Vector3(cos(TAU * k / 24.0), 0, sin(TAU * k / 24.0)) * 0.95)
	_ring = Teig.part(self, Kit.tube(hoop, 0.24, 10, true), Color(1.0, 0.45, 0.5), Teig.GUSS) # Schwimmreifen, sobald er planscht
	_ring.visible = false


func pose() -> int:
	match mode:
		SUNK: return BandeLeben.SWIM
		STUCK: return BandeLeben.STUCK
		PUCK: return BandeLeben.TOSSED
	return super()


func _physics_process(delta: float) -> void:
	var p := Player.current
	if p == null or tossed:
		super(delta)
		return
	if not sea.solid:
		_float(delta)
		return
	if mode == SUNK:
		mode = STUCK
		_free_in = [6.5, 5.0, 3.6][Balance.level]
		_ring.visible = false
		Kit.ring(get_parent(), global_position + Vector3.UP * 0.6, Color(1, 0.9, 0.6), 2.2)
	match mode:
		STUCK: _wriggle(delta, p)
		PUCK: _glide(delta)
		_:
			super(delta)
			_fence()


func _float(delta: float) -> void:
	if mode != SUNK:
		mode = SUNK
		_air = false
		_vy = -7.0
		_ring.visible = true
		Sfx.at("splash", global_position, 1.2, -8.0)
		Kit.burst(get_parent(), global_position, Color(0.8, 1, 1), 24, 7.0)
	var goal := sea.level(global_position) - 0.55
	_vy += ((goal - global_position.y) * 40.0 - _vy * 6.0) * delta
	_slide *= exp(-1.2 * delta)
	global_position += (Vector3.UP * _vy + _slide) * delta
	body.scale = body.scale.lerp(Vector3.ONE, 1.0 - exp(-8.0 * delta))
	body.rotation.y += delta * (1.4 if get_instance_id() % 2 else -1.4)
	body.rotation.z = sin(Waves.time * 5.0 + position.x) * 0.22
	_ring.position.y = 0.55
	_fence()


func _wriggle(delta: float, p: Player) -> void:
	_free_in -= delta
	var top := sea.skin.height(global_position)
	global_position.y = lerpf(global_position.y, top - 0.55, 1.0 - exp(-10.0 * delta))
	var hurry := 1.0 - clampf(_free_in / 1.5, 0.0, 1.0) # kurz vorm Loskommen zappelt er stärker
	body.rotation.z = sin(Waves.time * (16.0 + 14.0 * hurry)) * (0.08 + 0.18 * hurry)
	body.scale = Vector3(1.0, 1.0 + 0.12 * hurry * sin(Waves.time * 30.0), 1.0)
	if _free_in <= 0.0:
		mode = HOP
		_timer = 0.9
		_vy = 8.0
		_dir = Vector3.ZERO
		_air = true
		body.rotation.z = 0.0
		Sfx.at("pop", global_position, 1.3, -6.0)
		return
	var d := p.global_position - global_position # draufspringen geht auch
	if Vector2(d.x, d.z).length() < 1.2 and d.y > 0.5 and d.y < 1.7 and p.velocity.y < -2.0:
		p.bounce(bounce_power)
		_take_hit()


func _glide(delta: float) -> void:
	global_position += _slide * delta
	global_position.y = sea.skin.height(global_position) - 0.3
	body.rotation.y += delta * 22.0
	_slide *= exp(-0.35 * delta)
	var off := (global_position - middle) * Vector3(1, 0, 1)
	if off.length() > radius - 1.0: # Bande
		var n := -off.normalized()
		if _slide.dot(n) < 0.0:
			_slide = _slide.bounce(n) * 0.85
			_hits += 1
			Sfx.at("bonk", global_position, 1.0, -5.0)
			Juice.add_shake(0.15)
	for o: Node in get_tree().get_nodes_in_group("enemy"):
		var e := o as Rowdy
		if e and e != self and not e.is_queued_for_deletion() and e.global_position.distance_to(global_position) < 2.2 and e.mode != PUCK:
			Juice.freeze(0.05)
			Juice.add_shake(0.25)
			Sfx.play("bonk", 1.4, -3.0)
			e._take_hit()
			_hits += 1
	if _hits >= 2 or _slide.length() < 7.0:
		pop()


## Einer mit Krone verliert erst die Krone und steckt weiter.
func _take_hit() -> void:
	if crown:
		crown = false
		skin.scale = Vector3.ONE
		for c in skin.get_children():
			c.queue_free()
		Sfx.at("crack", global_position, 1.3, -2.0)
		Kit.burst(get_parent(), global_position + Vector3.UP, Color(1, 0.8, 0.2), 40, 9.0)
		return
	pop()


func _fence() -> void:
	var off := (global_position - middle) * Vector3(1, 0, 1)
	if off.length() > radius - 1.2:
		global_position -= off.normalized() * (off.length() - radius + 1.2)


func whirled(from: Vector3) -> void:
	match mode:
		STUCK:
			mode = PUCK
			_hits = 0
			_slide = _away(from) * PUCK_SPEED
			var best := 0.6 # leichte Zielhilfe auf den nächsten in dieser Richtung
			for o: Node in get_tree().get_nodes_in_group("enemy"):
				var e := o as Rowdy
				if e and e != self:
					var to := ((e.global_position - global_position) * Vector3(1, 0, 1)).normalized()
					var fit := to.dot(_away(from))
					if fit > best:
						best = fit
						_slide = to * PUCK_SPEED
			Juice.freeze(0.07)
			Juice.add_shake(0.25)
			Juice.rumble(0.5, 0.6, 0.15)
			Sfx.at("bonk", global_position, 0.8, 0.0)
		SUNK:
			_slide = _away(from) * 7.0
		HOP: # Gummi: Draufhauen lässt ihn nur zurückfedern
			if not rubber or Balance.level == Balance.EASY and not crown:
				super(from)
				return
			if Balance.level == Balance.EASY: # der erste Schlag kostet die Krone
				_take_hit()
			mode = HOP
			_dir = _away(from)
			_stay_inside()
			_hop_speed = 9.0
			_vy = 6.5
			_air = true
			_timer = 0.5
			body.scale = Vector3(1.4, 0.6, 1.4)
			Sfx.at("boing", global_position, 1.3, -5.0)


func pulsed(from: Vector3, strength: float) -> void:
	if mode == SUNK and from.distance_to(global_position) < 9.0:
		_slide = _away(from) * 8.0 * strength


## Nach einem Rempler hüpft er zurück, damit niemand in der Ecke festgehalten wird.
func _contact(player: Player) -> void:
	var had := player.hearts
	super(player)
	if player.hearts < had and not is_queued_for_deletion():
		_dir = _away(player.global_position)
		_stay_inside()
		_hop_speed = 7.0
		_vy = 7.0
		_air = true
		_timer = 1.6


func stomped_at(pos: Vector3) -> void:
	if mode == STUCK and pos.distance_to(global_position) < 2.2:
		_take_hit()
	elif mode == HOP and not crown:
		super(pos)


func _sees_wave() -> bool:
	return super() if mode == HOP else false


func _stay_inside() -> void: # die Arena, nicht das ganze Meer
	if ((global_position + _dir * 4.0 - middle) * Vector3(1, 0, 1)).length() > radius - 2.0:
		_dir = ((middle - global_position) * Vector3(1, 0, 1)).normalized()
