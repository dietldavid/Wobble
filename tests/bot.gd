class_name Bot
extends Node
## Spielt ein Level nach Level.route() mit simulierten Eingaben, ganz ohne Teleportieren.
## Schritte: walk Ziel | jump Ziel | wave Stampfstelle, Ziel | bounce Pudding, Ziel | fight Sekunden
##   mover Keks, Haltepunkt, Wartestelle | jump_from_mover Keks, Haltepunkt, Ziel | slide Rutsche, Absprung?

const HZ := 120.0
const TRIES := 8

var p: Player
var level: Level
var retries := 0
var falls := 0


func _init(l: Level) -> void:
	level = l
	p = l.player
	p.respawned.connect(func() -> void: falls += 1)


func run() -> bool:
	var steps := level.route()
	var i := 0
	var tries := 0
	while i < steps.size():
		if level.ending:
			return true
		var step: Array = steps[i]
		var ok: bool = await callv("do_" + String(step[0]), step.slice(1))
		if ok:
			i += 1
			tries = 0
			continue
		tries += 1
		retries += 1
		print("       ", "Schritt %d %s misslungen (Klecks bei %s)" % [i, step[0], p.global_position.snappedf(0.1)])
		if tries > TRIES:
			return false
		await _settle()
		# Nach einem Rückschlag beim passenden Schritt weitermachen: letzter, dessen Ziel hinter uns liegt
		i = _resume_step(steps, i)
	for k in 240:
		if level.ending:
			return true
		await tick()
	return level.ending


## Zielpunkt eines Schritts, Vector3.INF wenn er keinen hat.
static func goal_of(step: Array) -> Vector3:
	for k in range(step.size() - 1, 0, -1):
		if step[k] is Vector3:
			return step[k]
	return Vector3.INF


func _resume_step(steps: Array, at: int) -> int:
	var under := Walkable.below(p.global_position + Vector3.UP * 0.5, 0.7)
	for k in range(at - 1, -1, -1):
		var goal := goal_of(steps[k])
		if goal == Vector3.INF or steps[k][0] == "mover":
			continue
		if under and under == Walkable.below(goal + Vector3.UP * 1.5, 1.0):
			return k + 1
	return 0 if at < 3 else at


# --- Schritte ---

func do_walk(target: Vector3) -> bool:
	return await walk(target, 0.9, 14.0)


func do_jump(target: Vector3) -> bool:
	# zur Kante laufen, springen, schweben, landen
	var start := p.surface
	for i in 1800:
		if p.dead:
			return false
		var dir := toward(target)
		go(_avoid(dir))
		await tick()
		if not p.grounded:
			continue
		var on := p.surface
		if on == null or on != start and flat(target) < 1.5:
			break
		if on is Marshmallow or on is Pickups.Jar:
			start = on
		var ahead := p.global_position + dir * 0.55
		if on.edge_distance(ahead) < 0.12 and (Walkable.below(ahead + Vector3.UP * 0.3) == null or Walkable.below(ahead + Vector3.UP * 0.3).height(ahead) < p.global_position.y - 1.0):
			break
		if on.edge_distance(target) > 0.0 and flat(target) < 1.0:
			return true
	return await _fly(target, 0.0)


func do_wave(from: Vector3, target: Vector3) -> bool:
	if not await walk(from, 0.9, 10.0):
		return false
	var under := Walkable.below(p.global_position + Vector3.UP * 0.5, 0.7)
	if under == null or absf(p.global_position.y - from.y) > 1.6:
		return false
	go(Vector3.ZERO)
	await wait(0.15)
	await tap("stomp", 0.05)
	await until(func() -> bool: return p.grounded, 2.0)
	var reach := 7.5
	for i in 420:
		if p.dead:
			return false
		go(toward(target))
		if p.can_wave_jump and (flat(target) < reach or (p.surface and p.surface.edge_distance(p.global_position + toward(target) * 1.6) < 0.3)):
			break
		if not p.grounded:
			return false
		if p.surface.edge_distance(p.global_position + toward(target) * 0.4) < 0.1:
			return false
		await tick()
	return await _fly(target, 3.5)


func do_bounce(pudding: Vector3, target: Vector3) -> bool:
	if flat(pudding) > 2.6 and not await walk(pudding, 2.6, 10.0):
		return false
	if p.grounded:
		Input.action_press("jump")
	for i in 400:
		go(toward(pudding) * clampf(flat(pudding) - 0.1, 0.0, 1.0))
		await tick()
		if p.velocity.y < 1.0 and i > 12:
			Input.action_release("jump")
		if p.velocity.y > 12.0:
			break
	Input.action_release("jump")
	if p.velocity.y < 9.0:
		return false
	for i in 40:
		await tick()
	return await _steer_down(target)


func do_fight(seconds: float) -> bool:
	# alle Gegner in der Nähe erledigen: Schneebesen, Stampfer für die harten, Brummer abwarten
	for i in int(seconds * HZ):
		if p.dead:
			return false
		var e := _nearest()
		if e == null:
			break
		await _attack(e)
		i += 10
	go(Vector3.ZERO)
	for a: String in ["jump", "stomp", "whirl"]:
		Input.action_release(a)
	await until(func() -> bool: return p.grounded, 3.0)
	return not p.dead


func do_mover(c: Cookie, stop: int, waiting: Vector3) -> bool:
	if not await walk(waiting, 0.8, 12.0):
		return false
	go(Vector3.ZERO)
	var there := c.path[stop]
	if not await until(func() -> bool: return c.global_position.distance_to(there) < 0.6 and _dwell(c, stop) > 0.7, 14.0):
		return false
	return await do_jump(there)


func do_jump_from_mover(c: Cookie, stop: int, target: Vector3) -> bool:
	if p.surface != c:
		return false
	var there := c.path[stop]
	for i in int(14.0 * HZ):
		go(toward(c.global_position) * clampf(flat(c.global_position) - 0.2, 0.0, 0.6))
		if c.global_position.distance_to(there) < 0.6 and _dwell(c, stop) > 0.4:
			break
		if p.dead:
			return false
		await tick()
	return await do_jump(target)


func do_slide(s: Slide, jump_at_end: bool) -> bool:
	if p.surface != s:
		var start := s.point(0.05)
		for i in 600:
			go(toward(start))
			await tick()
			if p.surface == s:
				break
	for i in int(40.0 * HZ):
		if p.dead:
			return false
		if p.grounded and p.surface != s:
			return not jump_at_end
		var at := s.locate(p.global_position)
		var f := at.x / (s._p.size() - 1)
		var dir := s.direction(p.global_position)
		var side := Vector3(-dir.z, 0, dir.x)
		go((dir + side * clampf(-at.y * 0.4, -0.8, 0.8)).normalized())
		if jump_at_end and f > 0.965:
			Input.action_press("jump")
			for k in 420:
				await tick()
				if k > 20 and p.grounded:
					break
			Input.action_release("jump")
			return p.surface is Slide and p.surface != s
		await tick()
	return false


# --- Kampf ---

func _nearest() -> Enemy:
	var best: Enemy = null
	for e in get_tree().get_nodes_in_group("enemy"):
		var enemy := e as Enemy
		if enemy.is_queued_for_deletion() or enemy.tossed or enemy.island != p.surface and enemy.island != Walkable.below(p.global_position + Vector3.UP * 0.5, 1.0):
			continue
		if best == null or enemy.global_position.distance_squared_to(p.global_position) < best.global_position.distance_squared_to(p.global_position):
			best = enemy
	return best


func _attack(e: Enemy) -> void:
	var d := flat(e.global_position)
	var dir := toward(e.global_position)
	if e is Knacker and (e as Knacker).state != Knacker.State.FLIPPED:
		if d < 6.0 and p.grounded:
			go(Vector3.ZERO)
			await tap("stomp", 0.05)
			await until(func() -> bool: return p.grounded or p.dead, 2.0)
			await wait(0.5)
			return
	elif e is Brummer and (e as Brummer).state != Brummer.State.STUNNED:
		# seitlich ausweichen, bis er am Boden sitzt
		var home := e.island.global_position
		var side := dir.cross(Vector3.UP)
		go((side + toward(home) * 0.6).normalized() * 0.8 if d < 6.0 else toward(home) * 0.5)
		await wait(0.05)
		return
	if e.island.edge_distance(p.global_position + dir * 0.8) < 0.3:
		go(toward(e.island.global_position))
	else:
		go(dir)
	if d < 1.9:
		await tap("whirl", 0.03)
	else:
		await wait(0.03)


# --- Bewegung ---

## Fliegt zum Ziel. hold: Mindesthöhe über dem Ziel, bis zu der die Taste gedrückt bleibt.
func _fly(target: Vector3, _hold: float) -> bool:
	Input.action_press("jump")
	for i in 720:
		var d := flat(target)
		go(toward(target) * clampf(d - 0.3, 0.0, 1.0))
		await tick()
		if p.dead:
			break
		if i > 20 and p.grounded:
			break
		if d < 0.8 and p.velocity.y <= 0.5 and i > 30: # über dem Ziel: fallen lassen
			Input.action_release("jump")
	Input.action_release("jump")
	return await _arrived(target)


func _steer_down(target: Vector3) -> bool:
	Input.action_press("jump")
	for i in 720:
		go(toward(target) * clampf(flat(target) - 0.3, 0.0, 1.0))
		await tick()
		if p.dead or (i > 20 and p.grounded):
			break
	Input.action_release("jump")
	return await _arrived(target)


func _arrived(target: Vector3) -> bool:
	if p.dead or not p.grounded:
		return false
	go(Vector3.ZERO)
	var here := Walkable.below(p.global_position + Vector3.UP * 0.4, 0.6)
	var there := Walkable.below(target + Vector3.UP * 1.5, 1.0)
	return here != null and (here == there or flat(target) < 2.5 and absf(p.global_position.y - target.y) < 1.5)


func walk(target: Vector3, tolerance: float, timeout: float) -> bool:
	var stuck := 0
	var last := p.global_position
	for i in int(timeout * HZ):
		if not is_instance_valid(p) or level.ending:
			return true
		if flat(target) < tolerance and p.grounded:
			return true
		if p.dead:
			return false
		go(_avoid(toward(target)) * clampf(flat(target) / 1.2, 0.35, 1.0))
		await tick()
		if i % 30 == 29:
			stuck = stuck + 1 if p.global_position.distance_to(last) < 0.5 else 0
			last = p.global_position
			if stuck >= 2: # Hindernis: springen
				await tap("jump", 0.25)
				stuck = 0
	return false


## Weicht Gegnern und Stampfkuchen seitlich aus.
func _avoid(dir: Vector3) -> Vector3:
	for n in level.get_children():
		if not (n is Thumper or n is Enemy and not (n as Enemy).tossed):
			continue
		var d := (n as Node3D).global_position - p.global_position
		if absf(d.y) > 2.0:
			continue
		d.y = 0
		var r := 3.2 if n is Thumper else 2.6
		if d.length() < r + 0.8 and d.normalized().dot(dir) > 0.3:
			if n is Enemy and d.length() < 1.9:
				tap("whirl", 0.03)
			var side := d.cross(Vector3.UP).normalized()
			if side.dot(dir) < 0.0:
				side = -side
			return (side + dir * 0.25).normalized()
	return dir


## Restliche Wartezeit an einem Haltepunkt.
func _dwell(c: Cookie, stop: int) -> float:
	var leg := c.travel_time + c.wait_time
	var x := fposmod(Waves.time, leg * c.path.size()) / leg
	var i := int(x)
	var left := (1.0 - (x - i)) * leg
	return left if (i + 1) % c.path.size() == stop and left <= c.wait_time else 0.0


func _settle() -> void:
	go(Vector3.ZERO)
	for a: String in ["jump", "stomp", "whirl"]:
		Input.action_release(a)
	await until(func() -> bool: return not p.dead and p.grounded, 6.0)
	await wait(0.25)


func tick() -> void:
	await get_tree().physics_frame


func wait(seconds: float) -> void:
	for i in maxi(int(seconds * HZ), 1):
		await tick()


func until(cond: Callable, timeout: float) -> bool:
	for i in int(timeout * HZ):
		if cond.call():
			return true
		await tick()
	return false


func tap(action: String, seconds: float) -> void:
	Input.action_press(action)
	await wait(seconds)
	Input.action_release(action)


func toward(target: Vector3) -> Vector3:
	var d := target - p.global_position
	d.y = 0
	return d.normalized()


func flat(target: Vector3) -> float:
	return Vector2(target.x - p.global_position.x, target.z - p.global_position.z).length()


func go(dir: Vector3) -> void:
	var v := dir.rotated(Vector3.UP, -p.camera_yaw)
	for pair: Array in [["right", v.x], ["left", -v.x], ["back", v.z], ["forward", -v.z]]:
		if pair[1] > 0.01:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


## Auf den Pudding stampfen: höherer Absprung.
func do_stomp_bounce(pudding: Vector3, target: Vector3) -> bool:
	if not await walk(pudding, 2.8, 8.0):
		return false
	Input.action_press("jump")
	for i in 60:
		go(toward(pudding) * clampf(flat(pudding) - 0.1, 0.0, 1.0))
		await tick()
		if p.velocity.y < 1.0 and i > 12:
			break
	Input.action_release("jump")
	for i in 40:
		go(toward(pudding) * clampf(flat(pudding) - 0.1, 0.0, 1.0))
		await tick()
		if flat(pudding) < 0.5:
			break
	await tap("stomp", 0.05)
	if not await until(func() -> bool: return p.velocity.y > 12.0, 2.0):
		return false
	return await _steer_down(target)


func do_slide_hop(s: Slide, at: float) -> bool:
	for i in 3000:
		if p.surface == s:
			var where := s.locate(p.global_position)
			var dir := s.direction(p.global_position)
			go((dir + Vector3(-dir.z, 0, dir.x) * clampf(-where.y * 0.4, -0.8, 0.8)).normalized())
			if where.x / (s._p.size() - 1) > at - 0.03:
				await tap("jump", 0.2)
				await wait(0.8)
				return true
		else:
			go(toward(s.point(0.05)))
		await tick()
	return false
