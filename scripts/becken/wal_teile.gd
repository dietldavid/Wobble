class_name WalTeile
## Bausteine im Bauch des Wals: Knallperlen geben eine Stampfwelle weiter, Klappen gehen auf, wenn
## eine ganze Kette geklungen hat, Magenbitter verschlucken Wellen.

const CYAN := Color(0.35, 0.95, 1.0)
const FLESH := Color(0.86, 0.2, 0.46)
const DEEP := Color(0.45, 0.08, 0.36)


## Steckt im Pudding. Läuft im festen Pudding eine Welle vorbei, klingt sie und schickt eine eigene los.
class Perle extends Node3D:
	signal rang

	var sea: Meer
	var home := Vector3.ZERO
	var drift := Callable() ## drift.call(clock) -> Vector3: treibt so, solange das Meer flüssig ist
	var clock := 0.0
	var row: Kette
	var number := 0
	var lit := 0.0
	var at := Vector3.ZERO ## Ort auf dem Meer
	var speed := 8.0
	var _quiet := 0.0
	var _due := -1.0
	var _flat := 0.0 ## s, die sie platt gewalzt schweigt
	var _mine := -1
	var _skin: MeshInstance3D
	var _halo: MeshInstance3D
	var _glow: StandardMaterial3D

	func _init(of: Meer, pos: Vector3) -> void:
		sea = of
		home = pos
		position = pos
		at = pos

	func _ready() -> void:
		_skin = Konfekt.model(self, "bauch_perle", Vector3.ZERO, {"scale": Teig.fit("bauch_perle", 1.9), "glow": 0.5})
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_halo = Kit.part(self, Kit.sphere(1.25), _glow)
		_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	## Platt gewalzt: hört und klingt eine Weile nicht.
	func sleep(seconds: float) -> void:
		_flat = seconds
		_due = -1.0
		lit = 0.0

	func place_at(time: float) -> Vector3:
		return home + (drift.call(time) as Vector3 if drift.is_valid() else Vector3.ZERO)

	func _physics_process(delta: float) -> void:
		if not sea.solid:
			clock += delta
			_due = -1.0
		at = place_at(clock)
		at.y = sea.skin.height(at) if sea.solid else sea.level(at)
		position = at + Vector3.UP * (0.25 if sea.solid else 0.1)
		lit = move_toward(lit, 0.0, delta * 0.3)
		_quiet -= delta
		_flat -= delta
		if _flat > 0.0:
			_quiet = maxf(_quiet, 0.05)
		var k := lit * lit
		_glow.albedo_color = Color(0.3, 0.95, 1.1) * (0.26 + 0.08 * sin(Waves.time * 3.0 + number) + 1.2 * k)
		_halo.scale = Vector3.ONE * (1.0 + 0.7 * k)
		_skin.scale = Vector3.ONE * Teig.fit("bauch_perle", 1.9) * (1.0 + 0.35 * k * sin(Waves.time * 30.0))
		if _flat > 0.0:
			_skin.scale *= Vector3(1.25, 0.3, 1.25)
			_glow.albedo_color *= 0.15
		if not sea.solid:
			return
		if _due >= 0.0:
			_due -= delta
			if _due < 0.0:
				ring_out()
			return
		if _quiet > 0.0:
			return
		for w in Waves.active:
			if not w.by_player or w.id == _mine or absf(w.origin.y - at.y) > 4.0:
				continue
			var d := Vector2(w.origin.x - at.x, w.origin.z - at.z).length()
			var r := w.radius_at(w.age)
			if d > row.hears or r < d or r - w.speed * delta * 2.0 > d:
				continue
			if row.swallowed(w.origin, at):
				continue
			_due = 0.08
			return

	func ring_out() -> void:
		_quiet = 3.6 # länger als hin und zurück, sonst hallt die Kette endlos
		lit = 1.0
		var loud := row.rings(self)
		_mine = Waves.add(at, loud, true, speed).id
		Sfx.note("perle", Music.tone(row.count() + 1), -4.0)
		Kit.ring(get_parent(), global_position + Vector3.UP * 0.4, CYAN, 4.0, 0.5)
		Kit.burst(get_parent(), global_position + Vector3.UP * 0.6, Color(0.7, 1, 1), 14, 6.0, 0.1)
		Juice.rumble(0.15, 0.1, 0.08)
		rang.emit()


## Eine Reihe von Perlen. Haben alle kurz nacheinander geklungen, kommt done. Leuchtpunkte zeigen,
## welche Perlen einander hören.
class Kette extends Node3D:
	signal done
	signal heard(share: float) ## wieder eine mehr

	const DOTS := 9

	var pearls: Array[Perle] = []
	var bitters: Array[Bitter] = []
	var closed := false ## Ring: die letzte grenzt an die erste
	var hears: float: ## so weit hören sie einander
		get: return [13.0, 12.0, 11.4][Balance.level]
	var grows := 0.0 ## so viel höher wird die Welle mit jeder Perle
	var base := 0.9
	var on := true
	var finished := false
	var idle := 0.0 ## s, seit zuletzt etwas geklungen hat
	var spent := 0.0 ## s, die Klecks schon vor dieser Reihe steht
	var gulps := 0 ## so viele Wellen hat ein Magenbitter schon verschluckt
	var _times := {}
	var _dots: MultiMesh

	func add(p: Perle) -> Perle:
		p.row = self
		p.number = pearls.size()
		pearls.append(p)
		add_child(p)
		return p

	func _ready() -> void:
		_dots = MultiMesh.new()
		_dots.transform_format = MultiMesh.TRANSFORM_3D
		_dots.use_colors = true
		_dots.mesh = Kit.sphere(0.17)
		_dots.instance_count = links() * DOTS
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _dots
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(mi)

	func links() -> int:
		return pearls.size() if closed else pearls.size() - 1

	func other(i: int) -> Perle:
		return pearls[(i + 1) % pearls.size()]

	## Hören sich Perle i und die nächste? ahead = Sekunden in der Zukunft, falls es flüssig bleibt.
	func link(i: int, ahead := 0.0) -> bool:
		var a := pearls[i].place_at(pearls[i].clock + ahead)
		var b := other(i).place_at(other(i).clock + ahead)
		return Vector2(a.x - b.x, a.z - b.z).length() < hears

	func linked(ahead := 0.0) -> bool:
		var broken := 0
		for i in links():
			if not link(i, ahead):
				broken += 1
		return broken <= (1 if closed else 0) # im Ring darf eine Verbindung fehlen, die Welle kommt von beiden Seiten

	## Der erste Magenbitter, der zwischen zwei Perlen sitzt und die Welle verschluckt.
	func in_the_way() -> Bitter:
		for m in bitters:
			if is_instance_valid(m) and not m.is_queued_for_deletion():
				for i in links():
					if m.sits_between(pearls[i].at, other(i).at):
						return m
		return null

	func count() -> int:
		return _times.size()

	func rings(p: Perle) -> float:
		var limit := pearls.size() * 1.7 + 1.0
		for key: Perle in _times.keys():
			if Waves.time - _times[key] > limit:
				_times.erase(key)
		_times[p] = Waves.time
		idle = 0.0
		var share := float(_times.size()) / pearls.size()
		if on and not finished:
			heard.emit(share)
			if _times.size() == pearls.size():
				finished = true
				done.emit()
		return base + grows * (_times.size() - 1)

	func share() -> float:
		return float(_times.size()) / pearls.size()

	func reset() -> void:
		finished = false
		spent = 0.0
		gulps = 0
		_times.clear()

	## Sitzt zwischen a und b ein Magenbitter, ist die Welle weg.
	func swallowed(a: Vector3, b: Vector3) -> bool:
		for m in bitters:
			if is_instance_valid(m) and not m.is_queued_for_deletion() and m.sits_between(a, b):
				m.gulp()
				gulps += 1
				return true
		return false

	func _process(delta: float) -> void:
		idle += delta
		for key: Perle in _times.keys():
			if Waves.time - _times[key] > pearls.size() * 1.7 + 1.0:
				_times.erase(key)
		for i in links():
			var a := pearls[i]
			var b := other(i)
			var fine := link(i)
			var blocked := false
			for m in bitters:
				if is_instance_valid(m) and m.sits_between(a.at, b.at):
					blocked = true
			var heat := maxf(a.lit, b.lit)
			var tone := Color(0.25, 0.75, 0.85) * (0.75 + 2.2 * heat)
			if blocked:
				tone = Color(0.12, 0.3, 0.1)
			elif not fine:
				tone = Color(0.5, 0.12, 0.35)
			for k in DOTS:
				var f := (k + 1.0) / (DOTS + 1.0)
				if not fine: # die Reihe reißt in der Mitte auf
					f = f * 0.62 if f < 0.5 else 1.0 - (1.0 - f) * 0.62
				var pos := a.at.lerp(b.at, f)
				pos.y = a.sea.skin.height(pos) if a.sea.solid else a.sea.level(pos)
				var run := 0.7 + 0.5 * maxf(0.0, sin(Waves.time * 4.0 - (i * DOTS + k) * 0.5)) if fine and not blocked else 0.6
				_dots.set_instance_transform(i * DOTS + k, Transform3D(Basis.from_scale(Vector3.ONE * run), pos + Vector3.UP * 0.12))
				_dots.set_instance_color(i * DOTS + k, tone)


## Magenbitter: grün, griesgrämig, verschluckt jede Welle, die an ihm vorbei will. Schneebesen hilft.
class Bitter extends Rowdy:
	var _full := 0.0
	var _spot := Vector3.ZERO

	func _init(of: Meer, pos: Vector3) -> void:
		super(of, 1.0 + randf())
		position = pos
		_spot = pos
		middle = pos
		radius = 6.0
		rubber = false
		wave = 0.0

	func _build() -> void:
		super()
		burst_color = Color(0.35, 0.75, 0.2)
		skin.queue_free()
		var m := Teig.Masse.new() # ein bauchiges Fläschchen mit Etikett und Korken
		m.add(Kit.lathe([Vector2(0.0, 2.0), Vector2(0.3, 1.98), Vector2(0.34, 1.8), Vector2(0.27, 1.7), Vector2(0.28, 1.45), Vector2(0.62, 1.15), Vector2(0.86, 0.75), Vector2(0.88, 0.35), Vector2(0.7, 0.05), Vector2(0.0, 0.0)] as Array[Vector2], 36), Transform3D.IDENTITY, Color(0.2, 0.62, 0.18), Teig.GUMMI, 0.9)
		m.add(Kit.lathe([Vector2(0.72, 1.06), Vector2(0.885, 0.76), Vector2(0.905, 0.36), Vector2(0.82, 0.2)] as Array[Vector2], 36), Transform3D.IDENTITY, Color(0.98, 0.9, 0.72), Teig.GUSS)
		m.add(Kit.cyl(0.24, 0.2, 0.5), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0, 2.15, 0)), Color(0.72, 0.48, 0.28), Teig.KEKS)
		for side: float in [-1.0, 1.0]:
			m.add(Kit.sphere(0.17), Transform3D(Basis.from_scale(Vector3(1, 1.15, 0.6)), Vector3(side * 0.27, 0.82, 0.8)), Color(1, 1, 1), Teig.GUSS)
			m.add(Kit.sphere(0.085), Transform3D(Basis.IDENTITY, Vector3(side * 0.24, 0.8, 0.91)), Color(0.05, 0.02, 0.08), Teig.GUSS)
			m.add(Teig.brick(Vector3(0.42, 0.1, 0.12), 0.04), Transform3D(Basis(Vector3.BACK, side * 0.45), Vector3(side * 0.28, 1.06, 0.83)), Color(0.1, 0.25, 0.08), Teig.GUSS)
		m.add(Kit.tube(PackedVector3Array([Vector3(-0.26, 0.34, 0.88), Vector3(-0.1, 0.45, 0.94), Vector3(0.1, 0.45, 0.94), Vector3(0.26, 0.34, 0.88)]), 0.045, 6), Transform3D.IDENTITY, Color(0.1, 0.05, 0.1), Teig.GUSS)
		skin = Teig.show(body, m.mesh())

	func sits_between(a: Vector3, b: Vector3) -> bool:
		var me := Vector2(global_position.x, global_position.z)
		var near := Geometry2D.get_closest_point_to_segment(me, Vector2(a.x, a.z), Vector2(b.x, b.z))
		return not tossed and me.distance_to(near) < 3.0

	func gulp() -> void:
		if _full > 0.6:
			return
		_full = 1.0
		Sfx.at("bubble", global_position, 0.55, 0.0)
		Kit.burst(get_parent(), global_position + Vector3.UP, Color(0.5, 1, 0.4), 12, 4.0)

	func _physics_process(delta: float) -> void:
		_full = move_toward(_full, 0.0, delta * 0.7)
		super(delta)
		skin.scale = Vector3.ONE * (1.0 + 0.45 * _full * (1.0 + 0.3 * sin(Waves.time * 24.0)))

	func feels_wave(_limit := 0.45) -> bool:
		return false

	func _sees_wave() -> bool:
		return false

	func _hop(player: Player) -> void:
		if _to(player).length() < 6.5:
			super(player)
			return
		var back := (_spot - global_position) * Vector3(1, 0, 1)
		_dir = back.limit_length(1.0)
		_hop_speed = 2.5
		_vy = 6.0
		_air = true


## Magenklappe aus sechs Gummilappen. Am Rand leuchtet für jede Perle ein Licht.
class Klappe extends Node3D:
	var radius := 8.4
	var open := false
	var lights := 4
	var _petals: Array[Node3D] = []
	var _bulbs: Array[MeshInstance3D] = []
	var _wall: StaticBody3D
	var _share := 0.0
	var _twitch := 0.0
	var _k := 0.0 ## 0 zu, 1 auf
	var _speed := 0.0
	var _fade := 5.0

	func _ready() -> void:
		var rim := PackedVector3Array()
		for i in 48:
			rim.append(Vector3(cos(TAU * i / 48.0), sin(TAU * i / 48.0), 0) * radius)
		Teig.part(self, Kit.tube(rim, 0.95, 12, true), Color(1.0, 0.45, 0.6), Teig.GUMMI)
		for n in 6:
			var a := TAU * n / 6.0
			var hinge := Node3D.new()
			hinge.position = Vector3(cos(a), sin(a), 0) * radius
			hinge.rotation.z = a
			add_child(hinge)
			var m := Teig.Masse.new()
			for side: int in [0, 1]: # gepolsterter Lappen mit Rippen, zur Mitte hin heller, am Rand eine dicke Lippe
				var swell := func(i: int, j: int) -> float:
					var f := i / 20.0
					var g := j / 9.0 - 1.0
					return (0.95 * sin(PI * clampf(0.12 + f * 0.88, 0, 1)) + 0.14) * sqrt(maxf(1.0 - pow(absf(g), 4.0), 0.02)) * (0.8 + 0.2 * absf(cos(g * PI * 1.5)) + 0.1 * sin(f * 21.0))
				m.sheet(20, 18, func(i: int, j: int) -> Vector3:
					var f := i / 20.0 # 0 Rand, 1 Mitte
					var w := (j / 18.0 - 0.5) * TAU / 6.0 * 1.05
					var r := radius * (1.0 - f)
					var thick: float = swell.call(i, j)
					return Vector3(r * cos(w) - radius, r * sin(w), (thick if side == 0 else -thick) + 0.5 * f), Color.WHITE, Teig.GUMMI, func(_i: int, j: int) -> float: return 0.55 + 0.45 * sqrt(maxf(1.0 - pow(absf(j / 9.0 - 1.0), 4.0), 0.0)), side == 0, func(i: int, j: int) -> Color:
					var g := absf(j / 9.0 - 1.0)
					return Color(0.98, 0.32, 0.54).lerp(Color(0.86, 0.2, 0.56), n % 2).lerp(Color(1.0, 0.76, 0.8), smoothstep(0.45, 1.0, i / 20.0) * 0.75).lerp(Color(1.0, 0.62, 0.72), 0.6 * smoothstep(0.75, 0.95, g)))
			Teig.show(hinge, m.mesh(), Vector3.ZERO, {"fade": 5.0})
			_petals.append(hinge)
		for i in lights:
			var a := PI / 2 + (i - (lights - 1) / 2.0) * -0.28
			var b := Kit.candy(self, Kit.sphere(0.42), Color(0.3, 0.12, 0.3), Vector3(cos(a) * radius, sin(a) * radius, 0.95), {"glow": 0.1, "rough": 0.1})
			_bulbs.append(b)
		_wall = StaticBody3D.new()
		_wall.collision_layer = Walkable.LAYER_SOLID # die Kamera darf durch, die Lappen lösen sich dann auf
		_wall.collision_mask = 0
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(radius * 2.2, radius * 2.2, 1.6)
		col.shape = box
		_wall.add_child(col)
		add_child(_wall)

	## Kitzeln: Die Lappen zucken, die Lichter gehen an.
	func tickle(share: float) -> void:
		_share = share
		_twitch = 1.0

	func set_open(on: bool) -> void:
		if open == on:
			return
		open = on
		(_wall.get_child(0) as CollisionShape3D).set_deferred("disabled", on)
		if on:
			_share = 1.0
			Sfx.at("gong", global_position, 0.9, -3.0)
			Sfx.at("squeak", global_position, 0.5, 0.0)

	func _process(delta: float) -> void:
		_twitch = move_toward(_twitch, 0.0, delta * 1.2)
		_clear_view(delta)
		if not open:
			_share = move_toward(_share, 0.0, delta * 0.12)
		_speed += ((1.0 if open else 0.0) - _k) * 40.0 * delta - _speed * 5.0 * delta
		_k += _speed * delta
		for i in _petals.size():
			var jig := 0.07 * _twitch * sin(Waves.time * 38.0 + i * 2.0) + 0.02 * sin(Waves.time * 1.6 + i)
			_petals[i].basis = Basis(Vector3.BACK, TAU * i / 6.0) * Basis(Vector3.UP, -(_k * 2.0 + jig + 0.12 * _share * (1.0 - _k)))
		for i in _bulbs.size():
			var on := _share > (i + 0.5) / _bulbs.size()
			_bulbs[i].set_instance_shader_parameter("tint", CYAN if on else Color(0.3, 0.12, 0.3))
			_bulbs[i].set_instance_shader_parameter("glow", 2.5 if on else 0.1)

	## Steht die Klappe zwischen Kamera und Klecks, löst sie sich auf.
	func _clear_view(delta: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null or Player.current == null or cam.global_position.distance_squared_to(global_position) > 1600.0:
			return
		var between := signf(to_local(cam.global_position).z) != signf(to_local(Player.current.global_position).z)
		_fade = lerpf(_fade, 30.0 if between else 5.0, 1.0 - exp(-10.0 * delta))
		for hinge in _petals:
			(hinge.get_child(0) as MeshInstance3D).set_instance_shader_parameter("fade", _fade)


## Rutsche durch den Schlund: Klecks saust in einer Röhre, lenkt links und rechts die Wand hinauf und hüpft.
class Rutsche extends Fahrt:
	var way: Bahn
	var r := 4.4
	var s := 0.0
	var speed := 12.0
	var _a := 0.0 ## Winkel an der Röhrenwand
	var _va := 0.0
	var _h := 0.0
	var _vh := 0.0
	var _p: Player
	var _eye := Vector3.INF

	func start(p: Player, level: Becken) -> void:
		_p = p
		s = 2.0
		p.global_position = way.at(s)
		begin(p)
		level.camera.stage_fov = 74.0
		level.camera.stage = _look
		ended.connect(func() -> void: level.camera.stage = Callable(), CONNECT_ONE_SHOT)

	func _look(delta: float) -> Transform3D:
		var back := maxf(s - 6.0, 0.0)
		var want := way.at(back, 0.0, r + 0.2) - way.dir(back) * maxf(6.0 - s, 0.0)
		_eye = want if _eye == Vector3.INF else _eye.lerp(want, 1.0 - exp(-14.0 * delta))
		return Transform3D(Basis.IDENTITY, _eye).looking_at(way.at(s + 5.0, 0.0, r * 0.7), Vector3.UP.rotated(way.dir(s), _a * 0.15))

	func drive(p: Player, delta: float) -> bool:
		speed = move_toward(speed, 18.0, 6.0 * delta)
		s += speed * delta
		if s >= way.length - 0.5:
			finish(p, way.dir(way.length) * 15.0 + Vector3.UP * 5.0)
			return false
		var want := Input.get_axis("left", "right")
		_va += (want * 9.0 - _a * 5.0 - _va * 2.6) * delta
		_a = clampf(_a + _va * delta, -1.7, 1.7)
		_vh -= 26.0 * delta
		_h = maxf(_h + _vh * delta, 0.0)
		if _h <= 0.0 and Input.is_action_pressed("jump"):
			_vh = 8.5
			Sfx.play("jump", 1.1, -10.0)
		var f := way.frame(s)
		var rr := r - _h
		p.global_position = way.at(s, sin(_a) * rr, r - cos(_a) * rr)
		p.velocity = way.dir(s) * speed
		p.visual.basis = f * Basis(Vector3.BACK, _a) * Basis(Vector3.RIGHT, 0.35 + 0.1 * sin(Waves.time * 20.0))
		Sfx.loop("whirl", true, delta, 0.8, -16.0)
		return true

	func facing() -> float:
		var d := way.dir(s)
		return atan2(-d.x, -d.z)


## Ein Sog zieht Klecks in einem Bogen an einen bewegten Ort.
class Sog extends Fahrt:
	var goal: Callable
	var seconds := 1.6
	var wait := 1.0
	var _t := 0.0
	var _from := Vector3.INF

	func drive(p: Player, delta: float) -> bool:
		if _from == Vector3.INF:
			_from = p.global_position
		_t += delta
		var k := clampf((_t - wait) / seconds, 0.0, 1.0)
		k = k * k
		var to: Vector3 = goal.call()
		p.velocity = Vector3.ZERO
		p.global_position = _from.lerp(to, k) + Vector3.UP * 5.0 * sin(PI * k)
		p.visual.basis = Basis(Vector3.UP, 0).rotated(Vector3.RIGHT, k * 14.0)
		return true
