class_name Etagere
extends Node3D
## Die Welt um das Level: zwei Porzellanschüsseln einer Etagere, Säulen, Tortenspitze, Wolkenmeer aus
## Zuckerwatte, ferne Torten, Sahnegipfel und Ballons. Becken hängt sie nach den beiden Meeren ein.
## Weit unten auf dem Weg hebt sich die obere Schüssel für die Kamera an (nur das Bild, nie der Körper),
## damit sie im Rückblick hoch am Himmel steht.

const GAP := 9.0 ## halbe Breite des Ausgusses der oberen Schüssel
const LIP := -8.5 ## so tief liegt sein Boden unter dem Pegel
const LAYER := 1 | 2
const RAISE := 470.0 ## Rückblick: so hoch steigt die obere Schüssel
const GROW := 1.0

var _porcelain := {} ## Anzahl der Musterkacheln -> Material
var _high := Node3D.new()
var _fall: Node3D ## großer Bogen Limonade im Rückblick
var _balloons: Array[Node3D] = []
var _homes: Array[Vector3] = []
var _clouds: MeshInstance3D
var _far_mat := ShaderMaterial.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_far_mat.shader = preload("res://shaders/becken/ferne.gdshader")
	Lichtwelt.paint(_far_mat)
	add_child(_high)
	_high.position = Karte.BOWL_HIGH
	_bowl(_high, Karte.BOWL_HIGH, Karte.BOWL_HIGH_R, 32.0, _rim_high, _turns_high(), 7.0, 26.0)
	_column(_high, 32.0, 62.0, 640.0)
	var low := Node3D.new()
	low.position = Karte.BOWL_LOW
	add_child(low)
	_bowl(low, Karte.BOWL_LOW, Karte.BOWL_LOW_R, 34.0, _rim_low, _turns(400), 9.0, 34.0)
	_lace(low)
	_cloud_sea()
	_far_cakes()
	_fly_balloons()
	_waterfall()


# --- Schüsseln ---

## Winkel 0 zeigt nach -Z, zum Ausguss.
static func _dir(a: float) -> Vector3:
	return Vector3(sin(a), 0, -cos(a))


static func _turns(n: int) -> PackedFloat32Array:
	var list := PackedFloat32Array()
	for i in n + 1:
		list.append(TAU * i / n)
	return list


func _turns_high() -> PackedFloat32Array: # am Ausguss fein, sonst grob
	var near := 24.0 / Karte.BOWL_HIGH_R
	var list := PackedFloat32Array()
	for i in 81:
		list.append(lerpf(-near, near, i / 80.0))
	for i in range(1, 261):
		list.append(lerpf(near, TAU - near, i / 260.0))
	return list


## 1 = mitten im Ausguss, 0 = Rand
static func _spout(a: float) -> float:
	var x := absf(wrapf(a, -PI, PI)) * Karte.BOWL_HIGH_R
	return 1.0 - smoothstep(GAP - 0.4, GAP + 3.4, x)


func _rim_high(a: float) -> float:
	var x := absf(wrapf(a, -PI, PI)) * Karte.BOWL_HIGH_R
	var h := 12.5 + 1.8 * absf(cos(a * 20.0)) + 3.6 * exp(-pow((x - 15.5) / 4.2, 2.0)) # Schnörkel neben dem Ausguss
	return lerpf(h, LIP, _spout(a))


func _rim_low(a: float) -> float: # vorn flach, damit man hineinsieht, hinten hoch
	var back := smoothstep(-0.75, 0.9, cos(a))
	return lerpf(5.0, 24.0, back) + (1.0 + 1.2 * back) * absf(cos(a * 26.0))


## Schnitt der Schüssel an einem Winkel: innen vom Boden zum Rand, außen zurück zum Fuß.
## Liefert Punkte (r, y); INNER und LIP_AT sagen, wo Wand und Rand beginnen.
func _cut(r: float, deep: float, h: float, open: float) -> PackedVector2Array:
	var list := PackedVector2Array()
	var wall := r - 0.4
	for t: float in [0.0, 0.3, 0.5, 0.65, 0.76, 0.84, 0.9, 0.94, 0.965, 0.985, 1.0]:
		var y := -deep * (1.0 - pow(t, 10.0))
		list.append(Vector2(wall * t, lerpf(y, minf(y, LIP), open)))
	var from := lerpf(0.0, LIP, open)
	var flare := 0.2 * maxf(h, 0.0)
	for k: float in [0.2, 0.45, 0.7, 0.9, 1.0]:
		list.append(Vector2(wall + flare * pow(k, 1.6), lerpf(from, h, k)))
	var thick := 1.0 + r * 0.004
	for o: Vector2 in [Vector2(0.35, 0.34), Vector2(0.9, 0.5), Vector2(1.5, 0.3), Vector2(1.75, -0.3), Vector2(1.5, -1.0)]:
		list.append(Vector2(wall + flare, h) + o * thick)
	for t: float in [1.0, 0.985, 0.965, 0.94, 0.9, 0.84, 0.76, 0.65, 0.5, 0.3]:
		var y := -deep * (1.0 - pow(t, 10.0)) - 2.0 - 4.0 * smoothstep(1.0, 0.94, t) # immer unter dem Innenboden
		list.append(Vector2(wall * t + 2.6 * thick, minf(y, h - 1.6 * thick)))
	return list


const INNER := 10 ## Index in _cut(): Wand am Pegel
const RIM := 17 ## Scheitel des Randes


func _bowl(parent: Node3D, middle: Vector3, r: float, deep: float, rim: Callable, turns: PackedFloat32Array, inside: float, outside: float) -> void:
	var high := middle == Karte.BOWL_HIGH
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	var rows := 0
	for a in turns:
		var cut := _cut(r, deep, rim.call(a), _spout(a) if high else 0.0)
		rows = cut.size()
		var walk := 0.0 # Weg entlang des Schnitts, 0 am Rand, innen negativ
		for i in RIM:
			walk -= cut[i].distance_to(cut[i + 1])
		for i in rows:
			if i > 0:
				walk += cut[i].distance_to(cut[i - 1])
			verts.append(_dir(a) * cut[i].x + Vector3.UP * cut[i].y)
			uvs.append(Vector2(a / TAU, walk))
			colors.append(Color(smoothstep(0.985, 0.9, float(cut[i].x) / r) if i <= INNER else 0.0, _spout(a) if high else 0.0, 0, 1))
	for s in turns.size() - 1:
		for i in rows - 1:
			var p := s * rows + i
			for k: int in [p, p + 1, p + rows, p + 1, p + rows + 1, p + rows]:
				index.append(k)
	var st := SurfaceTool.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	st.create_from_arrays(arrays)
	st.generate_normals()
	var mi := Kit.part(parent, st.commit(), _glaze(roundi(TAU * r / (2.0 * inside)), roundi(TAU * r / (2.0 * outside)), inside, outside, middle.y))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_solid(middle, verts, rows, turns.size(), high)


## Grober Körper: Boden, Wand und Rand. Am Ausguss bleiben die feinen Winkel.
func _solid(middle: Vector3, verts: PackedVector3Array, rows: int, count: int, high: bool) -> void:
	var picks := PackedInt32Array()
	for s in count:
		if s == count - 1 or s % 5 == 0 or high and s > 24 and s < 56 and s % 2 == 0:
			picks.append(s)
	var lines := [0, 3, 5, 7, 9, 10, 13, 15, 17, 19]
	var faces := PackedVector3Array()
	for k in picks.size() - 1:
		for j in lines.size() - 1:
			var a := verts[picks[k] * rows + int(lines[j])]
			var b := verts[picks[k] * rows + int(lines[j + 1])]
			var c := verts[picks[k + 1] * rows + int(lines[j])]
			var d := verts[picks[k + 1] * rows + int(lines[j + 1])]
			faces.append_array([a, b, c, b, d, c])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var hull := CollisionShape3D.new()
	hull.shape = shape
	var body := StaticBody3D.new()
	body.collision_layer = LAYER
	body.collision_mask = 0
	body.position = middle
	body.add_child(hull)
	add_child(body)


func _glaze(inner_count: int, outer_count: int, inside: float, outside: float, level: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/becken/porzellan.gdshader")
	m.set_shader_parameter("t_onion", preload("res://models/becken/welt_zwiebel.res"))
	m.set_shader_parameter("t_skin", preload("res://models/becken/welt_haut.res"))
	m.set_shader_parameter("counts", Vector2(inner_count, outer_count))
	m.set_shader_parameter("bands", Vector2(inside, outside))
	m.set_shader_parameter("level", level)
	return m


## Gedrechselte Säule unter der oberen Schüssel, bis weit unter die Wolken.
func _column(parent: Node3D, deep: float, wide: float, length: float) -> void:
	var prof: Array[Vector2] = [Vector2(wide * 1.25, -deep - 3.0), Vector2(wide * 1.3, -deep - 6.0), Vector2(wide, -deep - 9.0), Vector2(wide * 0.62, -deep - 16.0),
		Vector2(wide * 0.5, -deep - 24.0), Vector2(wide * 0.66, -deep - 27.0), Vector2(wide * 0.68, -deep - 30.0), Vector2(wide * 0.5, -deep - 33.0)]
	var y := -deep - 33.0
	while y > -length:
		prof.append_array([Vector2(wide * 0.46, y - 14.0), Vector2(wide * 0.6, y - 38.0), Vector2(wide * 0.62, y - 46.0), Vector2(wide * 0.46, y - 66.0), Vector2(wide * 0.56, y - 70.0), Vector2(wide * 0.46, y - 74.0)])
		y -= 74.0
	var m := _glaze(8, 8, 30.0, 30.0, -9999.0)
	m.set_shader_parameter("rod", 1.0)
	Kit.part(parent, Kit.lathe(prof, 48), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Tortenspitze unter der unteren Schüssel.
func _lace(parent: Node3D) -> void:
	var prof: Array[Vector2] = [Vector2(450, -37), Vector2(640, -35.0), Vector2(720, -35.5), Vector2(770, -37.5), Vector2(800, -41)]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/becken/spitze.gdshader")
	Lichtwelt.paint(m)
	Kit.part(parent, Kit.lathe(prof, 180), m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Wolkenmeer und Ferne ---

func _cloud_sea() -> void:
	var rings := PackedFloat32Array([0.0])
	var step := 16.0
	while rings[-1] < 3900.0:
		rings.append(rings[-1] + step)
		step *= 1.045
	var prof: Array[Vector2] = []
	for r in range(rings.size() - 1, -1, -1):
		prof.append(Vector2(rings[r], 0))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/becken/watte.gdshader")
	m.set_shader_parameter("t_puff", preload("res://models/becken/welt_watte.res"))
	Lichtwelt.paint(m)
	_clouds = Kit.part(self, Kit.lathe(prof, 160), m)
	_clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_clouds.custom_aabb = AABB(Vector3(-4000, -90, -4000), Vector3(8000, 180, 8000))


## Etwas weit weg, mit Dunst nach Entfernung. tint färbt helle Teile.
func _distant(mesh: Mesh, pos: Vector3, size: float, tint := Color.WHITE) -> MeshInstance3D:
	var mi := Kit.part(self, mesh, _far_mat, pos, Vector3.ONE * size)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("tint", tint)
	return mi


## Torte aus Stockwerken: Teigfarben, Glasur mit Nasen, Sahnetupfen, Kirsche.
static func _cake(tiers: Array, icing: Color, dough: Color, filling: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blob: Array[Vector2] = [Vector2(1.0, 0), Vector2(1.05, 0.3), Vector2(0.72, 0.62), Vector2(0.78, 0.8), Vector2(0.4, 1.2), Vector2(0.42, 1.3), Vector2(0.0, 1.9)]
	var dab := Kit.lathe(blob, 14, Vector2(7.0, 0.09)) # wenige Dreiecke, davon stehen Hunderte in der Ferne
	var y := 0.0
	var top := 0.0
	for tier: Vector2 in tiers: # Radius, Höhe
		var r := tier.x
		var h := tier.y
		var prof: Array[Vector2] = []
		var tones: Array[Color] = []
		for k in 7:
			prof.append(Vector2(r * (1.0 + (0.012 if k % 2 == 0 else -0.012)), y + h * 0.68 * k / 6.0))
			tones.append(dough if k % 4 < 2 else filling)
		prof.append_array([Vector2(r * 0.8, y + h)])
		tones.append(icing)
		prof.append(Vector2(0.0, y + h))
		tones.append(icing)
		st.append_from(Kit.lathe(prof, 48, Vector2.ZERO, tones), 0, Transform3D.IDENTITY)
		var hood: Array[Vector2] = [Vector2(r * 1.05, y + h * 0.6), Vector2(r * 1.09, y + h * 0.7), Vector2(r * 1.07, y + h * 0.92), Vector2(r, y + h * 1.03), Vector2(r * 0.86, y + h * 1.05), Vector2(0, y + h * 1.04)]
		var coat: Array[Color] = [icing, icing, icing, icing, icing, icing]
		st.append_from(Kit.lathe(hood, 96, Vector2(14.0, 0.022), coat), 0, Transform3D.IDENTITY)
		y += h
		top = r
		for i in 12:
			var a := TAU * i / 12.0
			st.append_from(dab, 0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * r * 0.13), Vector3(cos(a) * r * 0.86, y + h * 0.03, sin(a) * r * 0.86)))
	var cherry: Array[Vector2] = []
	var red: Array[Color] = []
	for i in 9:
		var a := PI * i / 8.0
		cherry.append(Vector2(sin(a) * top * 0.3, y + top * 0.42 - cos(a) * top * 0.3))
		red.append(Color(0.9, 0.05, 0.16))
	st.append_from(Kit.lathe(cherry, 20, Vector2.ZERO, red), 0, Transform3D.IDENTITY)
	return st.commit()


func _far_cakes() -> void:
	var cakes: Array[ArrayMesh] = [
		_cake([Vector2(1.0, 0.62), Vector2(0.7, 0.55), Vector2(0.42, 0.5)], Color(1.0, 0.72, 0.82), Color(0.98, 0.82, 0.55), Color(0.95, 0.35, 0.5)),
		_cake([Vector2(1.0, 0.8), Vector2(0.62, 0.7)], Color(0.45, 0.22, 0.13), Color(0.75, 0.45, 0.25), Color(1.0, 0.93, 0.82)),
		_cake([Vector2(1.0, 0.5), Vector2(0.78, 0.5), Vector2(0.56, 0.5), Vector2(0.34, 0.5)], Color(0.62, 0.9, 0.8), Color(1.0, 0.9, 0.7), Color(1.0, 0.6, 0.35))]
	# x, z, Größe, Art (3 = Sahnegipfel); immer weit neben dem Weg
	for f: Array in [[-1250, -520, 230, 0], [1350, -900, 260, 1], [-980, 420, 170, 2], [1050, 480, 200, 0], [-2100, -1500, 420, 1], [2200, -300, 380, 3], [-2400, -350, 420, 3],
			[1900, -1750, 330, 2], [-1500, -2350, 300, 0], [1450, -2650, 330, 1], [-700, -4300, 420, 2], [-1050, -3500, 380, 3], [1150, -3650, 300, 3], [2600, -3100, 480, 0], [-2700, -3300, 460, 2],
			[-600, 1500, 330, 1], [700, 1700, 360, 3], [2300, 1100, 330, 2], [-2100, 1000, 380, 0], [-1700, -5000, 480, 1], [1600, -5200, 520, 0]]:
		var where := Vector3(f[0], -45.0, f[1])
		if int(f[3]) == 3:
			_distant(Kit.swirl(1.0, 1.75, 1.3), where, f[2], Color(1.0, 0.95, 0.96))
		else:
			_distant(cakes[int(f[3])], where, f[2]).rotation.y = float(f[0])


## Heißluftballons aus Bonbonstreifen mit einem Törtchen als Korb.
func _fly_balloons() -> void:
	var tones: Array[Color] = [Color(1.0, 0.24, 0.42), Color(0.2, 0.62, 1.0), Color(1.0, 0.65, 0.12), Color(0.55, 0.35, 0.95), Color(0.2, 0.8, 0.62)]
	var spots: Array[Vector3] = [Vector3(-150, 150, -330), Vector3(190, 175, -560), Vector3(-330, 210, -820), Vector3(380, 140, -230), Vector3(-260, 165, 90),
		Vector3(300, 190, -1260), Vector3(-420, 150, -1500), Vector3(260, 230, -2060), Vector3(-240, 175, -2380), Vector3(560, 165, -1840)]
	for i in spots.size():
		var tone := tones[i % tones.size()]
		var skin := func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := pow(maxf(sin(PI * minf(v * 0.93 + 0.07, 1.0)), 0.0), 0.8) * (0.62 + 0.4 * v) * (1.0 + 0.035 * absf(cos(a * 6.0)))
			return Vector3(cos(a) * r, v * 2.3, -sin(a) * r)
		var stripes := func(u: float, _v: float) -> Color: return tone if int(floorf(u * 11.999)) % 2 == 0 else Color(1.0, 0.95, 0.88)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(Kit.surface(48, 14, skin, stripes), 0, Transform3D.IDENTITY)
		var pot: Array[Vector2] = [Vector2(0, -0.75), Vector2(0.2, -0.75), Vector2(0.3, -0.4), Vector2(0.36, -0.36), Vector2(0.3, -0.24), Vector2(0, -0.12)]
		var brown := Color(0.8, 0.5, 0.25)
		var pot_tones: Array[Color] = [brown, brown, brown, Color(1, 0.8, 0.87), Color(1, 0.86, 0.9), Color(1, 0.9, 0.93)]
		st.append_from(Kit.lathe(pot, 20, Vector2(10, 0.04), pot_tones), 0, Transform3D.IDENTITY)
		for k in 4:
			var a := TAU * k / 4.0
			st.append_from(Kit.tube(PackedVector3Array([Vector3(cos(a) * 0.28, -0.36, sin(a) * 0.28), Vector3(cos(a) * 0.24, 0.06, sin(a) * 0.24)]), 0.012, 5), 0, Transform3D.IDENTITY)
		var b := _distant(st.commit(), spots[i], 11.0 + 5.0 * fmod(i * 0.37, 1.0))
		_balloons.append(b)
		_homes.append(spots[i])


# --- Rückblick ---

func _waterfall() -> void:
	var from := Karte.BOWL_HIGH + Vector3(0, RAISE - 3.0, -Karte.BOWL_HIGH_R * (1.0 + GROW) - 4.0)
	var to := Vector3(0, Karte.LOW, -1030.0)
	var sheet := func(u: float, v: float) -> Vector3:
		var k := v
		var wide := lerpf(18.0, 27.0, k)
		return Vector3((u * 2.0 - 1.0) * wide, lerpf(from.y, to.y, k * k), lerpf(from.z, to.z, k))
	var mesh := Kit.surface(8, 60, sheet)
	var arrays := mesh.surface_get_arrays(0)
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in uvs.size():
		uvs[i] = Vector2((uvs[i].x * 2.0 - 1.0) * 6.0, uvs[i].y * uvs[i].y * 180.0 + uvs[i].y * 100.0)
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_fall = Meer.flow_band(self, out, 22.0, 6.5)
	(_fall as Meer.Band).mats[0].set_shader_parameter("milky", 1.0)
	_fall.visible = false


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	visible = eye.x < 1000.0 # im Bauch des Wals sieht man nichts davon
	_clouds.global_position = Vector3(snappedf(eye.x, 40.0), 0.0, snappedf(eye.z, 40.0))
	for i in _balloons.size():
		var t := Waves.time * 0.11 + i * 2.1
		_balloons[i].position = _homes[i] + Vector3(sin(t) * 14.0, sin(t * 1.7) * 6.0, cos(t * 0.8) * 14.0)
		_balloons[i].rotation = Vector3(sin(t * 1.3) * 0.05, t * 0.6, cos(t * 1.1) * 0.05)
	var k := smoothstep(-1150.0, -1650.0, eye.z) if eye.x < 1000.0 else 0.0
	_high.position = Karte.BOWL_HIGH + Vector3.UP * RAISE * k
	_high.scale = Vector3.ONE * (1.0 + GROW * k)
	_fall.visible = k > 0.98
	_hide_upstairs(k > 0.0)


## Was oben zurückbleibt, darf im Rückblick nicht unter der angehobenen Schüssel hängen.
func _hide_upstairs(on: bool) -> void:
	var level := get_parent() as Becken
	if level == null or level.sea_high.visible != on:
		return
	level.sea_high.visible = not on
	for nr: int in [1, 2, 3, 4]:
		var s := level.sections.get(nr) as Abschnitt
		if s:
			s.fern.visible = not on
