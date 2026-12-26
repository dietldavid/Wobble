class_name TipThings
## Was mit dem Meer erstarrt: Fontänen, springende Fische, treibende Beeren.

const VANILLA := Color(1.0, 0.82, 0.42)


## Fontäne: steigt und fällt im Takt. Flüssig wirft sie Klecks hoch, fest ist sie ein Turm.
class Geyser extends Walkable:
	var sea: Sea
	var low := 0.5
	var high := 8.0
	var beat := 6.0
	var shift := 0.0 ## Vorsprung im Takt (rad)
	var r := 1.55
	var tall := 0.5
	var clock := 0.0
	var _column: MeshInstance3D
	var _crown: MeshInstance3D
	var _spray: CPUParticles3D
	var _core: CollisionShape3D
	var _tint := Color(0.55, 1.0, 0.97)

	func _init(of: Sea) -> void:
		sea = of
		step_sound = "step_wet"
		safe = false

	func _ready() -> void:
		add_to_group("tippy")
		_column = Kit.candy(self, Kit.cached("geyser", func() -> Mesh:
			return Kit.surface(40, 24, func(u: float, v: float) -> Vector3:
				var a := -u * TAU
				var rad := (0.8 + 0.75 * pow(v, 2.5)) * (1.0 + 0.05 * sin(a * 7.0 + v * 5.0))
				return Vector3(cos(a) * rad, v, sin(a) * rad))), _tint, Vector3.ZERO, {"rough": 0.08, "glow": 0.5})
		_crown = Kit.candy(self, Kit.cached("geyser_crown", func() -> Mesh:
			return Kit.surface(48, 16, func(u: float, v: float) -> Vector3:
				var a := u * TAU
				var rad := sin(v * PI * 0.5) * 1.62 * (1.0 + 0.05 * sin(a * 7.0))
				return Vector3(cos(a) * rad, 0.0 - pow(v, 6.0) * 0.5 + 0.06 * sin(a * 7.0) * v, sin(a) * rad))), Color(0.85, 1, 1), Vector3.ZERO, {"rough": 0.1, "glow": 0.5})
		_spray = Kit.particles(Color(0.9, 1, 1), 34, 6.0, 0.13)
		_spray.direction = Vector3.UP
		_spray.spread = 50.0
		_spray.lifetime = 0.8
		add_child(_spray)
		var body := StaticBody3D.new()
		body.collision_layer = LAYER_SOLID | LAYER_CAMERA
		body.collision_mask = 0
		_core = CollisionShape3D.new()
		_core.shape = CylinderShape3D.new()
		(_core.shape as CylinderShape3D).radius = 1.15
		_core.disabled = true
		body.add_child(_core)
		add_child(body)
		var lift := DiveThings.Current.new(Vector3(3.0, 9.0, 3.0), Vector3(0, 30, 0))
		lift.position.y = -5.5
		add_child(lift)
		_stand()

	func at_time(t: float) -> float:
		return low + (high - low) * pow(0.5 + 0.5 * sin(TAU * t / beat + shift), 0.8)

	func _stand() -> void:
		tall = at_time(clock)
		_column.position.y = -11.0
		_column.scale = Vector3(1, tall + 11.0, 1)
		_crown.position.y = tall
		_spray.position.y = tall

	func edge_distance(pos: Vector3) -> float:
		return r - flat_distance(pos) if sea.solid else -1.0

	func height(_pos: Vector3) -> float:
		return global_position.y + tall

	## Wer im Strahl steckt, kommt beim Festwerden oben heraus.
	func cork_to(pos: Vector3) -> float:
		return global_position.y + tall if flat_distance(pos) < r else -INF

	func tip(now_solid: bool) -> void:
		_spray.emitting = not now_solid
		var shape := _core.shape as CylinderShape3D
		shape.height = maxf(tall - 0.15, 0.2)
		_core.position.y = shape.height / 2
		_core.set_deferred("disabled", not now_solid)
		var c := VANILLA if now_solid else _tint
		_column.set_instance_shader_parameter("tint", c)
		_crown.set_instance_shader_parameter("tint", c.lerp(Color.WHITE, 0.5))
		_column.set_instance_shader_parameter("rough", 0.4 if now_solid else 0.08)

	func _physics_process(delta: float) -> void:
		var glow := 0.5 + sea.aim * (1.2 + 0.8 * sin(Time.get_ticks_msec() * 0.012))
		_crown.set_instance_shader_parameter("glow", glow)
		if sea.solid:
			return
		clock += delta
		_stand()
		var p := Player.current
		if p == null or p.dead or flat_distance(p.global_position) > r:
			return
		var up := global_position.y + tall - p.global_position.y
		var form := p.form as DiveForm
		if form and form.swimming:
			if tall > 1.0 and up > 0.0 and p.global_position.y > global_position.y - 2.6 and not form.charging:
				form._leap()
			return
		if form and up > -1.6:
			form.jet = 0.25
		if up > 0.0 and p.global_position.y > global_position.y - 0.5 and not (form and form.swimming):
			p.velocity.y = maxf(p.velocity.y, minf(sqrt(2.0 * Tuning.GRAVITY * up + 4.0), 16.0))
			p._can_cut = false


## Ein Fisch aus dem Zug; fest ist er eine Stufe.
class Leaper extends Walkable:
	var train: Train
	var on := false
	var body: MeshInstance3D

	func _init(of: Train) -> void:
		train = of
		safe = false
		step_sound = "squeak"

	func edge_distance(pos: Vector3) -> float:
		return 1.05 - flat_distance(pos) if on and train.sea.solid else -1.0

	func height(_pos: Vector3) -> float:
		return global_position.y + 0.42


## Fischzug: springt als Regenbogen über einen Damm. Eingefroren ist er eine Treppe.
class Train extends Node3D:
	const N := 20
	var sea: Sea
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var peak := 10.6
	var flight := 4.2
	var gap := 0.047 ## Abstand zweier Fische als Anteil des Flugs
	var pause := 1.6
	var clock := 0.0
	var fish: Array[Leaper] = []
	var _drops: CPUParticles3D

	func _init(of: Sea, a: Vector3, b: Vector3) -> void:
		sea = of
		from = a
		to = b

	func _ready() -> void:
		add_to_group("tippy")
		var mesh := Kit.cached("leaper", func() -> Mesh:
			return Kit.surface(20, 16, func(u: float, v: float) -> Vector3:
				var a := -u * TAU
				var w := sin(minf(v * 1.22, 1.0) * PI)
				var fat := w * 0.52
				var tail := smoothstep(0.76, 1.0, v) * 0.62
				return Vector3(cos(a) * (fat * 0.8 + tail * 0.18), sin(a) * (fat + tail), (v - 0.45) * 2.1)))
		for i in N:
			var f := Leaper.new(self)
			f.name = "Fisch%d" % i
			add_child(f)
			f.top_level = true
			f.body = Kit.candy(f, mesh, Color.from_hsv(fmod(0.95 + i * 0.045, 1.0), 0.72, 1.0), Vector3.ZERO, {"rough": 0.08, "glow": 0.7})
			for x: float in [-1.0, 1.0]:
				Kit.candy(f, Kit.sphere(0.13), Color(0.1, 0.03, 0.12), Vector3(x * 0.33, 0.16, -0.62), {"rough": 0.05})
			f.visible = false
			fish.append(f)
		_drops = Kit.particles(Color(0.9, 1, 1), 40, 5.0, 0.12)
		_drops.direction = Vector3.UP
		_drops.spread = 35.0
		_drops.position = from
		_drops.emitting = false
		add_child(_drops)

	func cycle() -> float:
		return flight * (1.0 + gap * (N - 1)) + pause

	func spot(k: float) -> Vector3:
		return from.lerp(to, k) + Vector3.UP * (peak * sin(PI * k) - 0.6)

	func share(i: int) -> float:
		return (clock - pause) / flight - i * gap

	func cork_to(_pos: Vector3) -> float:
		return -INF

	func tip(now_solid: bool) -> void:
		_drops.visible = not now_solid

	func _physics_process(delta: float) -> void:
		for f in fish:
			f.body.set_instance_shader_parameter("glow", 0.7 + sea.aim * (1.2 + 0.8 * sin(Time.get_ticks_msec() * 0.012)))
		if sea.solid:
			return
		clock += delta
		if clock > cycle():
			clock = 0.0
		_drops.emitting = clock > pause * 0.4 and share(N - 1) < 0.05 # es brodelt, bevor sie springen
		for i in N:
			var k := share(i)
			var f := fish[i]
			var was := f.on
			f.on = k > 0.0 and k < 1.0
			f.visible = f.on
			if not f.on:
				continue
			var here := spot(k)
			f.global_position = here
			f.look_at(spot(k + 0.02))
			if not was:
				f.reset_physics_interpolation()
				if i % 3 == 0:
					Sfx.at("splash", here, 1.7, -12.0)


## Treibt auf dem flüssigen Meer und zeigt, wie hoch die Wogen gehen; fest steckt sie fest.
class Floater extends Node3D:
	var sea: Sea
	var _v := Vector3.ZERO

	func _init(of: Sea, tone: Color, size := 0.8) -> void:
		sea = of
		var ball := Kit.candy(self, Kit.sphere(1.0), tone, Vector3.ZERO, {"rough": 0.1, "glow": 0.5})
		ball.scale = Vector3(size, size * 0.85, size)
		Kit.candy(self, Kit.cyl(0.05, 0.05, 0.5), Color(0.2, 0.6, 0.2), Vector3(0, size, 0), {"rough": 0.4})

	func _ready() -> void:
		add_to_group("tippy")

	func cork_to(_pos: Vector3) -> float:
		return -INF

	func tip(_now_solid: bool) -> void:
		pass

	func _physics_process(delta: float) -> void:
		if sea.solid:
			return
		var here := global_position
		var e := 0.4
		var slope := Vector3(sea.level(here) - sea.level(here + Vector3(e, 0, 0)), 0, sea.level(here) - sea.level(here + Vector3(0, 0, e))) / e
		_v = (_v + slope * 9.0 * delta).limit_length(6.0) * exp(-0.9 * delta)
		var half := Vector3(sea.size.x / 2 - 1.5, 0, sea.size.z / 2 - 5.0)
		here += _v * delta
		here = here.clamp(sea.global_position - half - Vector3.UP * 50, sea.global_position + half + Vector3.UP * 50)
		here.y = sea.level(here) + 0.1 + sin(Waves.time * 1.5 + here.x) * 0.08
		global_position = here
		rotation.z = -slope.x * 0.6
		rotation.x = slope.z * 0.6
