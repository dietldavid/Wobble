extends Abschnitt
## Walritt: gut eine Minute auf dem Rücken des Wals in den Sonnenuntergang. Zeiten sind Sekunden im
## Stück becken_walritt; jeder Taler liegt auf einer Note der Melodie. Zusammenstöße kosten nur die Serie.

const SEA := Karte.LOW
const SIZE := 1.1
const STOPS := [[Vector3(0, SEA, -1200)], [Vector3(20, SEA, -1262)], [Vector3(120, SEA, -1350)], [Vector3(232, SEA, -1440)], [Vector3(262, SEA, -1560)], [Vector3(190, SEA, -1662)],
	[Vector3(60, SEA, -1690)], [Vector3(-80, SEA, -1640)], [Vector3(-200, SEA, -1620)], [Vector3(-292, SEA, -1690)], [Vector3(-270, SEA, -1795)], [Vector3(-160, SEA, -1840)], [Vector3(-50, SEA, -1825)], [Vector3(-6, SEA, -1862)], [Vector3(0, SEA, -1928)]]
const LANE := [[0.0, 0], [2.2, 0], [4.4, -7], [6.6, -2], [8.8, 5], [11.0, 9], [13.3, 3], [15.5, 0], [17.7, -8], [20.0, -10], [21.9, -2], [24.0, 9], [26.6, 6], [28.8, -4], [30.5, -3], [33.0, 7], [35.2, 2], [38.0, 0], [40.0, -6], [42.2, -11], [44.4, -5], [46.6, 6], [48.8, 4], [50.8, 0], [53.0, -9], [55.0, -4], [57.2, 0], [59.0, 9], [61.0, 3], [63.0, 0], [66.0, 0], [70.0, 0]] ## Zeit, quer
const JUMPS := [13.85, 37.4, 49.7, 56.1, 61.5] ## Absprünge, 2,4 s in der Luft
const DIVES := [8.6, 29.7, 44.1]
const AIR := 2.4

var whale: Wal
var ride: Walritt
var done := false
var _fish: MultiMesh
var _gulls: Array[Node3D] = []
var _jets: Array[Dictionary] = []
var _beams: Node3D
var _ship: Node3D
var _hinted := -1
var _launching := false
var _fire := 0


func build() -> void:
	song = ""
	mood = "8"
	Music.prepare("becken_walritt")
	var track := Bahn.new(STOPS, 13.0)
	for s in range(0, int(track.length), 40):
		path.add_point(track.at(s))
	whale = Wal.new(SIZE)
	add_child(whale)
	ride = Walritt.new(level, track, whale)
	add_child(ride)
	whale.lead(ride._pose(Vector4.ZERO))
	ride.notes = Music.notes("becken_walritt")
	for n: Array in ride.notes:
		var t := float(n[0])
		ride.spots.append(Vector3(t, lane(t), high(t)))
	level.total += ride.spots.size()
	_coins()
	_shoal()
	_birds()
	_sights()
	ride.arrived.connect(_arrive)


## Spur der Taler zu einer Zeit.
static func lane(t: float) -> float:
	for i in LANE.size() - 1:
		if t <= LANE[i + 1][0]:
			return lerpf(LANE[i][1], LANE[i + 1][1], smoothstep(LANE[i][0], LANE[i + 1][0], t))
	return 0.0


## Höhe der Taler: im Bogen der Sprünge, unter Wasser beim Tauchen.
static func high(t: float) -> float:
	for j: float in JUMPS:
		var u := t - j
		if u > 0.0 and u < AIR:
			return Walritt.LEAP * u - 0.5 * Walritt.PULL * u * u
	for d: float in DIVES:
		var u := t - d
		if u > 0.0 and u < Walritt.DIVE:
			return -Walritt.DEEP * pow(sin(PI * u / Walritt.DIVE), 0.8)
	return 0.0


func spot(t: float, x := 0.0, h := 0.0) -> Vector3:
	return ride.track.at(ride.place_at(t), x, h)


func turned(t: float) -> Basis:
	return ride.track.frame(ride.place_at(t))


# --- Taler ---

func _coins() -> void:
	var c := Coin.new()
	add_child(c)
	var mesh := c._model.mesh
	c.queue_free()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = ride.spots.size()
	var mi := MultiMeshInstance3D.new()
	mi.name = "Taler"
	mi.multimesh = mm
	var gold := Coin._gold().duplicate() as StandardMaterial3D
	gold.emission = Color(1.0, 0.55, 0.08)
	gold.emission_energy_multiplier = 0.75
	mi.material_override = gold
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)


func _show_coins() -> void:
	var mm := (get_node("Taler") as MultiMeshInstance3D).multimesh
	for i in ride.spots.size():
		var q := ride.spots[i]
		var gone: bool = ride.taken.size() > i and ride.taken[i] == 1
		var size := 0.0 if gone else 2.7 + 0.35 * sin(Music.beat() * TAU + i) # sie wippen im Takt
		mm.set_instance_transform(i, Transform3D((turned(q.x) * Basis(Vector3.UP, Waves.time * 2.5 + i * 0.3)).scaled(Vector3.ONE * maxf(size, 0.001)), spot(q.x, q.y, q.z + 4.6)))


# --- Begleiter ---

## Fliegende Fische springen links und rechts im Takt mit.
func _shoal() -> void:
	var m := Teig.Masse.new()
	m.sheet(12, 12, func(i: int, j: int) -> Vector3:
		var a := -TAU * i / 12.0
		var v := j / 12.0
		var fat := sin(minf(v * 1.22, 1.0) * PI) * 0.26 + smoothstep(0.78, 1.0, v) * 0.3
		return Vector3(cos(a) * fat * (0.6 if v < 0.75 else 0.15), sin(a) * fat, (v - 0.5) * 1.5), Color.WHITE, Teig.GUMMI)
	for side: float in [-1.0, 1.0]:
		m.sheet(4, 4, func(i: int, j: int) -> Vector3:
			var f := i / 4.0
			return Vector3(side * (0.12 + f * 1.0), 0.1 + 0.35 * f, -0.25 + (j / 4.0) * 0.55 * (1.0 - 0.6 * f) + 0.4 * f), Color(1, 0.9, 0.7), Teig.ZUCKER, Callable(), side < 0)
		m.sheet(4, 4, func(i: int, j: int) -> Vector3:
			var f := i / 4.0
			return Vector3(side * (0.12 + f * 1.0), 0.09 + 0.35 * f, -0.25 + (j / 4.0) * 0.55 * (1.0 - 0.6 * f) + 0.4 * f), Color(1, 0.9, 0.7), Teig.ZUCKER, Callable(), side > 0)
	_fish = MultiMesh.new()
	_fish.transform_format = MultiMesh.TRANSFORM_3D
	_fish.use_colors = true
	_fish.mesh = m.mesh()
	_fish.instance_count = 14
	for i in 14:
		_fish.set_instance_color(i, [Color(1, 0.45, 0.35), Color(1, 0.75, 0.25), Color(0.45, 0.8, 1.0), Color(1, 0.5, 0.75)][i % 4])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _fish
	var mat := Kit.mat(Color.WHITE, 0.14, 0.9)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mi.material_override = mat
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mi.custom_aabb = AABB(Vector3(-800, -50, -2200), Vector3(1600, 200, 1400))
	add_child(mi)


func _show_fish(t: float) -> void:
	for i in 14:
		var side := -1.0 if i % 2 else 1.0
		var ahead := 0.25 + (i / 2) * 0.28
		var x := side * (10.5 + fmod(i * 3.7, 7.0)) + ride.x * 0.5
		var u := fposmod(Music.beat() * 0.5 + i * 0.21, 1.0)
		var up := 5.6 * u * (1.0 - u) * 4.0 * (0.6 + 0.4 * sin(i * 2.0)) - 1.6
		var tilt := (0.5 - u) * 1.7
		var show := smoothstep(2.0, 5.0, t) * (1.0 - smoothstep(63.0, 66.0, t))
		_fish.set_instance_transform(i, Transform3D((turned(t + ahead) * Basis(Vector3.RIGHT, tilt)).scaled(Vector3.ONE * maxf(1.5 * show, 0.001)), spot(t + ahead, x, up)))


## Möwen aus Marshmallow fliegen eine Weile nebenher.
func _birds() -> void:
	for i in 5:
		var g := Node3D.new()
		Konfekt.model(g, "ritt_moewe")
		for side: float in [-1.0, 1.0]:
			var wing := Konfekt.model(g, "ritt_fluegel", Vector3(side * 0.3, 0.15, 0))
			wing.scale.x = side
			wing.name = "R" if side > 0 else "L"
		g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(g)
		_gulls.append(g)


func _show_birds(t: float) -> void:
	var come := smoothstep(16.0, 19.5, t) * (1.0 - smoothstep(33.0, 36.0, t)) + smoothstep(50.0, 53.0, t) * (1.0 - smoothstep(64.0, 67.0, t))
	for i in _gulls.size():
		var g := _gulls[i]
		g.visible = come > 0.01
		if not g.visible:
			continue
		var side := -1.0 if i % 2 else 1.0
		var pos := spot(t + 0.15 + i * 0.22, ride.x * 0.6 + side * (8.0 + i * 1.5), 7.5 + i * 0.8 + sin(t * 1.3 + i * 2.0) * 1.2 + (1.0 - come) * 26.0)
		g.transform = Transform3D(turned(t + 0.2) * Basis(Vector3.BACK, sin(t * 0.8 + i) * 0.2), pos)
		var beat := sin(Music.beat() * PI + i * 0.7)
		g.get_node("R").rotation.z = 0.25 + beat * 0.55
		g.get_node("L").rotation.z = -0.25 - beat * 0.55


# --- Was es zu sehen gibt ---

func _block(t: float, x: float, r: float, low := -3.0, top := 3.0) -> void:
	var b := Walritt.Block.new()
	b.t = t
	b.x = x
	b.r = r
	b.low = low
	b.high = top
	ride.blocks.append(b)


func _sights() -> void:
	# Fontänen im Takt
	for i in 14:
		var t := [2.2, 3.3, 4.4, 5.6, 6.7, 7.8, 51.1, 52.2, 53.3, 54.4, 59.0, 60.0, 61.1, 62.2][i] as float
		var f := Konfekt.model(self, "wal_fontaene", spot(t + 0.25, (17.0 if i % 2 else -17.0)), {"glow": 0.3, "wobble": 0.4})
		f.scale = Vector3.ONE * 0.01
		f.visible = false
		_jets.append({"at": t, "node": f})
	# 8,6: unter der Waffelrolle hindurch
	_log(9.75, 6.5)
	# 11–13: Törtchen-Inseln, 15: Sprung durch den Riesendonut
	for q: Array in [[11.3, -9, 7.0, "toertchen"], [12.6, 15, 6.0, "toertchen"], [17.2, 8, 7.5, "muffin"], [18.8, 1, 6.0, "toertchen"], [21.4, -12, 6.5, "muffin"], [23.2, -4, 6.0, "macaron"], [25.4, -6, 6.5, "macaron"], [27.6, 12, 7.0, "toertchen"], [33.6, -5, 7.0, "muffin"], [41.0, 5, 6.5, "macaron"], [47.6, -7, 7.0, "toertchen"], [53.6, 5, 6.5, "muffin"], [59.6, -4, 6.5, "macaron"]]:
		_isle(q[0], q[1], q[2], q[3])
	_donut(15.05, 0.0, 9.0)
	# 17–28: Zuckerstangen-Slalom und der Waffelleuchtturm
	for q: Array in [[19.6, 3.5], [20.6, -16], [22.6, 7.5], [24.4, -1.0], [26.0, 14.5]]:
		_cane(q[0], q[1])
	_lighthouse(24.6, -34.0)
	# 30: unter der Keksbrücke durch
	_bridge(30.8)
	# 38: über das Bonbonschiff
	_boat(38.6)
	# 44: noch einmal unter Wasser, durch leuchtende Korallen
	_grotto(45.2)
	# 50, 57, 62: drei Tore, jedes höher und größer
	_donut(50.9, 0.0, 9.5)
	_donut(57.3, 0.0, 10.5)
	_donut(62.7, 0.0, 12.0)
	_streusel()


func _isle(t: float, x: float, size: float, kind: String) -> void:
	var tilt := Vector3(randf_range(-0.1, 0.1), t * 2.0, randf_range(-0.1, 0.1))
	Konfekt.model(self, kind, spot(t, x, -size * 0.16), {"scale": Teig.fit(kind, size), "turn": tilt, "glow": 0.1})
	_block(t, x, size * 0.42, -3.0, size * 0.45)


func _cane(t: float, x: float) -> void:
	Konfekt.model(self, "zuckerstange", spot(t, x, -2.0), {"scale": Teig.fit("zuckerstange", 15.0), "turn": Vector3(0.06, t * 3.0, 0.05)})
	_block(t, x, 0.8, -3.0, 12.0)


func _log(t: float, r: float) -> void:
	var f := turned(t)
	Konfekt.model(self, "waffelroellchen", spot(t, 0.0, 1.6) - f.x * r * 2.6, {"scale": Teig.fit("waffelroellchen", r * 5.6), "turn": Vector3(0, atan2(-f.x.z, f.x.x), -PI / 2)})
	for side: float in [-1.0, 1.0]:
		Konfekt.model(self, "sahne_tupfen", spot(t, side * r * 1.9, 1.0), {"scale": Teig.fit("sahne_tupfen", 7.0)})
	_block(t, 0.0, 20.0, -1.5, 4.0)


func _donut(t: float, x: float, size: float) -> void:
	var h := high(t) + 4.0
	var holder := Node3D.new()
	holder.transform = Transform3D(turned(t), spot(t, x, h))
	add_child(holder)
	Konfekt.model(holder, "donut", Vector3.ZERO, {"scale": Teig.fit("donut", size * 2.6), "turn": Vector3(PI / 2, 0, 0), "glow": 0.3, "fade": 16.0})
	for side: float in [-1.0, 1.0]: # Ballons aus Fruchtgummi tragen ihn
		for k in 2:
			var at := Vector3(side * size * (0.75 + 0.25 * k), size * 1.15 + 2.6 + k * 1.2, 0)
			Teig.part(holder, Kit.lathe([Vector2(0.0, 2.4), Vector2(1.2, 2.1), Vector2(1.75, 1.1), Vector2(1.5, -0.2), Vector2(0.6, -1.5), Vector2(0.12, -1.9), Vector2(0.28, -2.15), Vector2(0.0, -2.1)] as Array[Vector2], 28), [Color(1, 0.3, 0.45), Color(0.3, 0.8, 0.9), Color(1, 0.75, 0.2), Color(0.65, 0.4, 1.0)][(k + (2 if side > 0 else 0)) % 4], Teig.GUMMI, at, {"glow": 0.35})
			Teig.part(holder, Kit.tube(PackedVector3Array([at + Vector3.DOWN * 2.0, at.lerp(Vector3(side * size * 0.7, size * 0.7, 0), 0.6), Vector3(side * size * 0.72, size * 0.75, 0)]), 0.07, 6), Teig.CREAM, Teig.ZUCKER)


func _lighthouse(t: float, x: float) -> void:
	var foot := spot(t, x)
	var m := Teig.Masse.new()
	m.add(Kit.lathe([Vector2(0.0, 4.2), Vector2(6.0, 3.9), Vector2(8.5, 2.2), Vector2(9.2, -1.0), Vector2(0.0, -3.0)] as Array[Vector2], 40, Vector2(9, 0.06)), Transform3D.IDENTITY, Color(0.62, 0.36, 0.2), Teig.KEKS)
	m.add(Kit.lathe([Vector2(0.0, 4.9), Vector2(5.4, 4.7), Vector2(7.0, 3.7), Vector2(7.6, 2.6), Vector2(6.0, 3.2), Vector2(0.0, 3.6)] as Array[Vector2], 40, Vector2(7, 0.1)), Transform3D.IDENTITY, Teig.CREAM, Teig.SAHNE)
	for i in 6: # Turm aus Waffelringen, abwechselnd mit Zuckerguss
		var r := 3.4 - i * 0.28
		m.add(Kit.pillow(r, 3.4, 0.35), Transform3D(Basis.IDENTITY, Vector3(0, 4.4 + i * 3.7, 0)), Color(0.95, 0.72, 0.42) if i % 2 == 0 else Color(0.95, 0.2, 0.3), Teig.WAFFEL if i % 2 == 0 else Teig.GUSS)
		m.add(Kit.pillow(r + 0.35, 0.5, 0.2), Transform3D(Basis.IDENTITY, Vector3(0, 7.7 + i * 3.7, 0)), Teig.CREAM, Teig.SAHNE)
	m.add(Kit.pillow(2.9, 0.7, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 26.6, 0)), Color(0.95, 0.72, 0.42), Teig.KEKS)
	for i in 8:
		var a := TAU * i / 8.0
		m.add(Kit.cyl(0.12, 0.12, 3.0), Transform3D(Basis.IDENTITY, Vector3(cos(a) * 1.8, 28.6, sin(a) * 1.8)), Teig.CREAM, Teig.ZUCKER)
	m.add(Kit.swirl(2.6, 3.4), Transform3D(Basis.IDENTITY, Vector3(0, 30.0, 0)), Color(1, 0.6, 0.7), Teig.SAHNE)
	Teig.show(self, m.mesh(), foot)
	Konfekt.model(self, "kirsche", foot + Vector3(0, 33.2, 0), {"scale": Teig.fit("kirsche", 2.6)})
	Teig.part(self, Kit.sphere(1.25), Color(1, 0.85, 0.45), Teig.LICHT, foot + Vector3(0, 28.5, 0), {"glow": 3.0})
	_beams = Node3D.new()
	_beams.position = foot + Vector3(0, 28.5, 0)
	add_child(_beams)
	var ray := StandardMaterial3D.new()
	ray.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ray.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ray.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ray.cull_mode = BaseMaterial3D.CULL_DISABLED
	ray.vertex_color_use_as_albedo = true
	for side: float in [-1.0, 1.0]:
		var cone := Kit.surface(20, 6, func(u: float, v: float) -> Vector3:
			return Vector3(side * (1.0 + v * 46.0), cos(u * TAU) * (0.5 + v * 5.0), sin(u * TAU) * (0.5 + v * 5.0)), func(_u: float, v: float) -> Color: return Color(1, 0.85, 0.5) * 0.3 * (1.0 - v))
		Kit.part(_beams, cone, ray).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Kekssteg auf zwei Zuckerstangen: Wer nicht taucht, stößt an.
func _bridge(t: float) -> void:
	var holder := Node3D.new()
	holder.transform = Transform3D(turned(t), spot(t))
	add_child(holder)
	var m := Teig.Masse.new()
	var cream: Array[Transform3D] = []
	for i in 11:
		var x := (i - 5) * 4.6
		var y := 6.6 - 0.09 * (i - 5) * (i - 5)
		m.add(Teig.brick(Vector3(4.3, 1.1, 6.4), 0.4), Transform3D(Basis(Vector3.BACK, -(i - 5) * 0.036), Vector3(x, y, 0)), Color(0.93, 0.7, 0.42) if i % 2 else Color(0.5, 0.28, 0.16), Teig.KEKS)
		for side: float in [-2.4, 2.4]:
			cream.append(Transform3D(Basis(Vector3.BACK, -(i - 5) * 0.036).scaled(Vector3.ONE * Teig.fit("sahne_tupfen", 2.3)), Vector3(x, y + 0.5, side)))
	for face: float in [-1.0, 1.0]: # Zuckerguss läuft vorn und hinten über den Steg
		m.sheet(7, 220, func(i: int, j: int) -> Vector3:
			var x := (j / 110.0 - 1.0) * 25.2
			var drop := 0.45 + 2.0 * Tortenwand.nose(x + 60.0, 2.1, face)
			var row: Array = [[2.0, 0.62], [2.9, 0.62], [3.3, 0.45], [3.42, 0.0], [3.46, 0.1 - drop * 0.7], [3.42, 0.0 - drop], [3.1, -0.1 - drop], [2.8, 0.1 - drop]][i]
			return Vector3(x, 6.6 - 0.09 * pow(x / 4.6, 2.0) + float(row[1]), face * float(row[0])), Color(1, 0.5, 0.65), Teig.GUSS, func(i: int, _j: int) -> float: return 0.6 if i > 5 else 1.0, face < 0.0)
	for side: float in [-1.0, 1.0]:
		m.add(Kit.cane(13.0, 0.9, 0.0, Color(1, 0.25, 0.35), Teig.CREAM), Transform3D(Basis.IDENTITY, Vector3(side * 17.5, -8, 0)), Color(0, 0, 0, 0), Teig.ZUCKER)
	Teig.show(holder, m.mesh(), Vector3.ZERO, {"fade": 17.0}) # die Kamera fährt auf Höhe des Stegs hindurch
	Konfekt.scatter(holder, "sahne_tupfen", cream, {"fade": 17.0})
	for i in 4:
		Konfekt.model(holder, "kirsche", Vector3((i - 1.5) * 9.0, 7.6, 0), {"scale": Teig.fit("kirsche", 2.4), "fade": 17.0})
	_block(t, 0.0, 30.0, 4.5, 8.5)


## Schiff aus Schokolade mit Gummibärchen, quer zur Fahrt: darüber springen!
func _boat(t: float) -> void:
	_ship = Node3D.new()
	_ship.transform = Transform3D(turned(t) * Basis(Vector3.UP, PI / 2), spot(t, 0.0, 0.0))
	add_child(_ship)
	var m := Teig.Masse.new()
	m.sheet(16, 24, func(i: int, j: int) -> Vector3:
		var v := j / 24.0 * 2.0 - 1.0
		var a := PI * i / 16.0
		var w := 2.8 * sqrt(maxf(1.0 - pow(absf(v), 3.0), 0.0)) + 0.02
		return Vector3(cos(a) * w, -sin(a) * 2.6 + 2.0 + 1.5 * v * v, v * 10.0), Color(0.36, 0.17, 0.1), Teig.SCHOKO)
	m.sheet(8, 24, func(i: int, j: int) -> Vector3:
		var v := j / 24.0 * 2.0 - 1.0
		var w := 2.8 * sqrt(maxf(1.0 - pow(absf(v), 3.0), 0.0))
		return Vector3((i / 4.0 - 1.0) * w, 1.75 + 1.3 * v * v, v * 9.8), Color(0.95, 0.75, 0.45), Teig.WAFFEL)
	for side: float in [-1.0, 1.0]:
		for k in 9: # Bullaugen aus Bonbons
			m.add(Kit.sphere(0.36), Transform3D(Basis.from_scale(Vector3(0.5, 1, 1)), Vector3(side * 2.55 * sqrt(1.0 - pow(absf((k - 4) / 5.0), 3.0)), 0.9 + 0.05 * (k - 4) * (k - 4), (k - 4) * 1.75)), [Color(1, 0.3, 0.4), Color(1, 0.8, 0.2), Color(0.3, 0.8, 0.9)][k % 3], Teig.GUMMI)
	for side: float in [-1.0, 1.0]: # Sahne auf der Reling
		var rail := PackedVector3Array()
		for j in 61:
			var v := j / 30.0 - 1.0
			rail.append(Vector3(side * (2.8 * sqrt(maxf(1.0 - pow(absf(v), 3.0), 0.0)) + 0.02), 2.05 + 1.5 * v * v + 0.12 * absf(sin(j * PI / 3.0)), v * 10.0))
		m.add(Kit.tube(rail, 0.36, 10), Transform3D.IDENTITY, Teig.CREAM, Teig.SAHNE)
	Teig.show(_ship, m.mesh())
	for end: float in [-1.0, 1.0]:
		Konfekt.model(_ship, "kirsche", Vector3(0, 3.6, end * 9.9), {"scale": Teig.fit("kirsche", 1.8)})
	var crew := [Color(1, 0.25, 0.3), Color(1, 0.75, 0.15), Color(0.35, 0.85, 0.35), Color(1, 0.5, 0.15), Color(0.95, 0.95, 0.9), Color(0.7, 0.4, 1.0)]
	for i in 6:
		var bear := Konfekt.model(_ship, "stadt_baer", Vector3(0.7 * (1 if i % 2 else -1), 1.9, (i - 2.5) * 2.5), {"glow": 0.3, "tint": crew[i], "scale": 1.25, "turn": PI * 0.5 + 0.3 * sin(i * 2.0)})
		bear.name = "Bär%d" % i
	_block(t, 0.0, 9.0, -3.0, 3.2)


## Leuchtende Korallengasse unter Wasser und darüber eine Decke aus Kandis.
func _grotto(t: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var lists := {"koralle_ast": [], "koralle_faecher": [], "koralle_roehre": [], "ritt_kandis": []}
	for i in 40:
		var side := -1.0 if i % 2 else 1.0
		var at := t - 1.7 + i * 0.085
		var kind: String = ["koralle_ast", "koralle_faecher", "koralle_roehre"][i % 3]
		var x := lane(at) + side * rng.randf_range(9.0, 15.0)
		lists[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * Teig.fit(kind, rng.randf_range(6.0, 11.0))), spot(at, x, -15.0 + rng.randf_range(0.0, 3.0))))
	for i in 7: # große Brocken in einer Reihe, dazwischen kleinere, die Spitzen unter Wasser zeigen nach unten
		var big := rng.randf_range(7.0, 10.0)
		var x := (i - 3) * 7.5 + lane(t)
		lists["ritt_kandis"].append(Transform3D(Basis(Vector3.UP, i * 2.0).scaled(Vector3.ONE * Teig.fit("ritt_kandis", big)), spot(t, x, -1.2 + 0.4 * sin(i * 3.0))))
		lists["ritt_kandis"].append(Transform3D(Basis(Vector3.UP, i * 1.3 + 0.5).scaled(Vector3.ONE * Teig.fit("ritt_kandis", big * 0.55)), spot(t + 0.09 * (1 if i % 2 else -1), x + 3.8, -0.7)))
		lists["ritt_kandis"].append(Transform3D((Basis(Vector3.UP, i * 2.6) * Basis(Vector3.RIGHT, PI + 0.15 * sin(i * 2.0))).scaled(Vector3.ONE * Teig.fit("ritt_kandis", big * 0.6)), spot(t, x + 1.5, -0.6)))
	for kind: String in lists:
		var list: Array[Transform3D] = []
		list.assign(lists[kind])
		Konfekt.scatter(self, kind, list, {"tints": [Color(1, 0.55, 0.4), Color(1, 0.45, 0.75), Color(0.5, 0.75, 1.0), Color(1, 0.85, 0.4)] if kind != "ritt_kandis" else [Color("#ffb04a"), Color("#ff7fa8"), Color("#ffd9a8"), Color("#d79bff")], "glow": 0.9 if kind != "ritt_kandis" else 0.35})
	_block(t, 0.0, 30.0, -1.2, 4.5)


## Verstreute Dinge auf dem Meer, die nie im Weg liegen.
func _streusel() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var lists := {"macaron": [], "kirsche": [], "sahne_tupfen": [], "donut": []}
	for i in 90:
		var kind: String = lists.keys()[i % 4]
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var t := rng.randf_range(1.0, 64.0)
		var size := rng.randf_range(2.5, 7.0) * (0.6 if kind == "kirsche" else 1.0)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))).scaled(Vector3.ONE * Teig.fit(kind, size))
		lists[kind].append(Transform3D(b, spot(t, side * rng.randf_range(24.0, 75.0), -size * 0.12)))
	for kind: String in lists:
		var list: Array[Transform3D] = []
		list.assign(lists[kind])
		Konfekt.scatter(self, kind, list, {"tints": [Color(1, 0.6, 0.7), Color(0.6, 0.85, 0.75), Color(1, 0.8, 0.5)] if kind == "macaron" else []})


# --- Ablauf ---

func enter() -> void:
	if not done and not ride.on and not _launching:
		launch.call_deferred()


## Klecks schießt aus dem Blasloch, fliegt im Bogen und landet auf dem Rücken.
func launch() -> void:
	if ride.on or _launching:
		return
	_launching = true
	var p := player()
	level.settle(false)
	(level.look as Lichtwelt).mood("8", 0.0)
	Music.stop()
	whale.lead(ride._pose(Vector4.ZERO))
	whale.mood("kitzlig")
	p.place(whale.to_global(Wal.HOLE))
	var hop := Flug.new()
	hop.whale = whale
	add_child(hop)
	hop.begin(p)
	whale.spout(3.2)
	Sfx.play("fontaene", 1.0, -2.0)
	var side := turned(0.0).x
	var front := -turned(0.0).z
	await level.play_scene(Flug.TIME, func(t: float) -> Transform3D:
		var k := smoothstep(0.0, 1.0, t / Flug.TIME)
		var eye := whale.global_position + side.rotated(Vector3.UP, 0.5 - k * 1.5) * lerpf(58.0, 30.0, k) + Vector3.UP * lerpf(9.0, 12.0, k)
		return Transform3D(Basis.IDENTITY, eye).looking_at(whale.global_position.lerp(p.global_position, 0.55) + front * 3.0, Vector3.UP), {"fov": 62.0, "skip": false})
	hop.finish(p)
	hop.queue_free()
	whale.mood("froh")
	Sfx.play("wal_2", 1.1, -3.0)
	Juice.add_shake(0.3)
	Music.play("becken_walritt")
	Music.sing(0.0)
	song = "becken_walritt"
	ride.start(p)
	_hinted = -1
	_fire = 0
	_launching = false


class Flug extends Fahrt:
	const TIME := 2.9
	var whale: Wal
	var _t := 0.0

	func drive(p: Player, delta: float) -> bool:
		_t += delta
		var k := clampf(_t / TIME, 0.0, 1.0)
		var up := 26.0 * 4.0 * k * (1.0 - k)
		p.velocity = Vector3.ZERO
		p.grounded = false
		p.global_position = whale.to_global(Wal.HOLE).lerp(whale.back(0.36), k) + Vector3.UP * up
		p.visual.basis = whale.global_basis.orthonormalized() * Basis(Vector3.RIGHT, -k * TAU * 2.0)
		return true


func _process(_delta: float) -> void:
	if not ride.on and not _launching:
		return
	var t := ride.t
	_show_coins()
	_show_fish(t)
	_show_birds(t)
	for j in _jets:
		var u: float = t - float(j.at)
		var f: MeshInstance3D = j.node
		f.visible = u > 0.0 and u < 1.6
		if f.visible:
			var up := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.9, 1.6, u))
			f.scale = Vector3(1.8, maxf(2.6 * up, 0.01), 1.8)
	if _beams:
		_beams.rotation.y = Music.beat() * TAU / 8.0
	if _ship:
		_ship.position.y = SEA + 0.4 * sin(Waves.time * 1.4)
		for i in 6:
			(_ship.get_node("Bär%d" % i) as Node3D).position.y = 1.9 + 0.8 * absf(sin(Music.beat() * PI + i * 0.9)) * (1.0 if absf(t - 38.6) < 6.0 else 0.0)


func _physics_process(_delta: float) -> void:
	if not ride.on:
		return
	var t := ride.t
	for i in DIVES.size() + JUMPS.size(): # Taste zeigen: beim ersten Mal immer, sonst nur, wer es verpasst hat
		var is_dive := i < DIVES.size()
		var at: float = DIVES[i] if is_dive else JUMPS[i - DIVES.size()]
		if t > at - 0.8 and t < at + 0.5 and ride.h == 0.0 and (i == 0 or i == DIVES.size() or ride.bumps > 1):
			level.show_key("stomp" if is_dive else "jump", "tap")
	for k in 3: # Tore: Konfetti, je weiter, desto mehr
		var gate: float = [50.9, 57.3, 62.7][k]
		if _fire == k and t > gate:
			_fire += 1
			if ride.h > 2.0:
				Sfx.play("cheer", 1.0 + k * 0.08, -6.0)
				for i in 2 + k:
					Kit.confetti(self, spot(gate + 0.4 + i * 0.12, (i - (1 + k) / 2.0) * 9.0, 12.0 + i), 60)


func _arrive() -> void:
	done = true
	song = ""
	var p := player()
	var share := float(ride.got) / ride.spots.size()
	if share > 0.85:
		Music.jingle("becken_staunen")
		Game.stock("gold")
		level.hud.got("gold")
	level.hud.announce("%d von %d Noten" % [ride.got, ride.spots.size()], 2.4)
	var on: Abschnitt = level.sections.get(9)
	ride.stop(p)
	if on and on.has_method("take"):
		on.call("take", whale)
	else:
		whale.rest()
		p.place(whale.back(0.36) + Vector3.UP * 0.4)


func restart() -> void:
	pass
