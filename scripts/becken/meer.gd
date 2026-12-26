class_name Meer
extends Sea
## Das Meer einer ganzen Schüssel (Meer.new) oder eines Zimmers (Meer.room). Alle sind verbunden:
## Kippt eines, kippen alle, die Farbgrenze läuft bis zum Horizont. Gezeichnet wird ein Netz, das der
## Kamera folgt: in der Nähe fein, zum Schüsselrand hin grob. Die Höhe rechnen level() und
## surface_height() in shaders/becken/meer.gdshaderinc gleich (Test b90-formel).

const LAYER_CRUMB := 4 ## Ebene 3: darauf liegen Streusel, Perlen und anderer Kleinkram
const FINE := 0.45 ## feinste Netzzelle
const NEAR := 28.0 ## so weit reicht das feine Netz
const COARSE := 16.0 ## größte Netzzelle, sonst wird der runde Rand eckig
# Höchstzahlen, auch in meer.gdshaderinc
const BUMPS := 4
const THINS := 8
const HOLES := 8

var radius := 230.0 ## 0 = rechteckiges Zimmer
var dry: Array[AABB] = [] ## hier ist kein Meer (Zimmer der Konditorei, Schächte)
var holes: Array[Rect2] = [] ## Öffnungen in der Haut (x, z); darunter sieht man das klare Wasser
var round_holes: Array[Vector3] = [] ## runde Öffnungen: x, z, Radius; zackiger Rand
var bumps: Array[Vector4] = [] ## wandernde Hügel: x, z, Radius, Höhe
var bump_speed: Array[Vector3] = [] ## Tempo je Hügel; wer darauf steht, wird mitgenommen
var thin: Array[Vector4] = [] ## glasige Stellen: x, z, Radius, Risse 0…1
var air := 20.0 ## so hoch über dem Pegel gehört ein Punkt noch zu diesem Meer
var sway := 1.0 ## Seegang, 1 = offenes Meer

var _ground: CollisionShape3D ## Boden für Kleinkram, nur im festen Zustand
var _bottom := 0.0 ## Zimmer: Boden und Decke bleiben stehen, wenn der Pegel wandert
var _top := 0.0
var _since := 99.0 ## echte Sekunden seit dem Kippen
var _still := true ## die Farbgrenze ist durch: nur noch eine Fläche zeichnen
var _drawn := 0 ## Bilder seit dem Aufstellen
var _grow := 1.0 ## Maßstab des Netzes unter der Kamera

static var _flows: Array[WeakRef] = [] ## Materialien aus flow_materials()
static var _flow_frame := -1


func _init(r: float, starts_solid := true) -> void:
	super(Vector3(r * 2.0, 44.0, r * 2.0), starts_solid)
	radius = r


## Rechteckiges Meer für ein Zimmer. area = Breite, Tiefe unter dem Pegel, Länge; Ursprung = Mitte der
## Oberfläche. Der Pegel wandert mit position.y, der Boden bleibt dabei stehen. room_air = Luft über dem
## Pegel, die noch zum Zimmer gehört. Die große Schüssel spart das Zimmer über dry aus.
static func room(area: Vector3, starts_solid := true, room_air := 12.0) -> Meer:
	var m := Meer.new(0.0, starts_solid)
	m.size = area
	m.air = room_air
	m.sway = 0.3
	return m


func _ready() -> void:
	_front = Vector4(global_position.x, global_position.z, 0.0, 1.0 if solid else 0.0)
	_bottom = global_position.y - size.y
	_top = global_position.y + air
	var mesh := _grid() if radius > 0.0 else _sheet()
	for shader: Shader in [preload("res://shaders/becken/meer_fluessig.gdshader"), preload("res://shaders/becken/meer_fest.gdshader")]:
		var m := ShaderMaterial.new()
		dress(m, shader)
		m.set_shader_parameter("swell_width", Tuning.SWELL_WIDTH)
		m.set_shader_parameter("bowl", Vector3(global_position.x, global_position.z, radius if radius > 0.0 else 1e6))
		_mats.append(m)
		var mi := Kit.part(self, mesh, m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var reach := maxf(radius * 4.0, maxf(size.x, size.z))
		mi.custom_aabb = AABB(Vector3(-reach, -8, -reach), Vector3(reach * 2, 20, reach * 2))
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		Waves.bind(mi, m)
		_faces.append(mi)
	_mats[0].render_priority = -20 # vor allem anderen Durchsichtigen, sonst deckt das Meer es zu
	_add_extras(mesh)
	skin = Decke.new(self)
	add_child(skin)
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_CRUMB
	body.collision_mask = 0
	_ground = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 2.0, size.z)
	_ground.shape = box
	_ground.position.y = -1.0
	_ground.disabled = not solid
	body.add_child(_ground)
	add_child(body)


## Die Haut dieses Meers, mit Löchern. Wer auf einem wandernden Hügel steht, wird mitgenommen.
class Decke extends Sea.Haut:
	func edge_distance(pos: Vector3) -> float:
		var m := sea as Meer
		if not m.solid:
			return -1.0
		var d := pos - m.global_position
		var rim := m.radius - Vector2(d.x, d.z).length() if m.radius > 0.0 else minf(m.size.x / 2 - absf(d.x), m.size.z / 2 - absf(d.z))
		if rim < 0.0:
			return rim
		var at := Vector2(pos.x, pos.z)
		for h in m.holes:
			if h.has_point(at):
				return -1.0
		for h in m.round_holes:
			if at.distance_to(Vector2(h.x, h.y)) < h.z:
				return -1.0
		for box in m.dry:
			if box.has_point(Vector3(pos.x, m.global_position.y - 0.05, pos.z)):
				return -1.0
		return rim

	func carry() -> Vector3:
		var m := sea as Meer
		if m.bumps.is_empty() or Player.current == null:
			return Vector3.ZERO
		var at := Player.current.global_position
		var push := Vector3.ZERO
		for i in mini(m.bumps.size(), m.bump_speed.size()):
			push += m.bump_speed[i] * Meer.bump_weight(m.bumps[i], at.x, at.z)
		return Vector3(push.x, 0, push.z) * get_physics_process_delta_time()


# --- Netze ---

## Netz aus zwei Scharen von Linien: innen gleichmäßig, außen immer weiter auseinander.
func _grid() -> ArrayMesh:
	var line := PackedFloat32Array()
	var x := 0.0
	var step := FINE
	while x < radius * 2.0:
		line.append(x)
		if x > NEAR:
			step = minf(step * 1.2, COARSE)
		x += step
	line.append(radius * 2.0)
	var all_lines := PackedFloat32Array()
	for i in range(line.size() - 1, 0, -1):
		all_lines.append(-line[i])
	all_lines.append_array(line)
	return _net(all_lines, all_lines)


## Gleichmäßiges Netz für ein Zimmer.
func _sheet() -> ArrayMesh:
	var sides: Array[PackedFloat32Array] = []
	for wide: float in [size.x, size.z]:
		var n := maxi(int(ceilf(wide / 0.3)), 2)
		var line := PackedFloat32Array()
		for i in n + 1:
			line.append(wide * (float(i) / n - 0.5))
		sides.append(line)
	return _net(sides[0], sides[1])


static func _net(xs: PackedFloat32Array, zs: PackedFloat32Array) -> ArrayMesh:
	var nx := xs.size()
	var nz := zs.size()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	verts.resize(nx * nz)
	normals.resize(nx * nz)
	normals.fill(Vector3.UP)
	index.resize((nx - 1) * (nz - 1) * 6)
	for j in nz:
		for i in nx:
			verts[j * nx + i] = Vector3(xs[i], 0, zs[j])
	var k := 0
	for j in nz - 1:
		for i in nx - 1:
			var p := j * nx + i
			for corner: int in [p, p + 1, p + nx, p + 1, p + nx + 1, p + nx]:
				index[k] = corner
				k += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- Ort und Höhe ---

func covers(pos: Vector3) -> bool:
	var d := pos - global_position
	if radius > 0.0:
		if d.y < -size.y - 2.0 or d.y > air or Vector2(d.x, d.z).length() > radius:
			return false
	elif pos.y < _bottom - 2.0 or pos.y > _top or absf(d.x) > size.x / 2 or absf(d.z) > size.z / 2:
		return false
	for box in dry:
		if box.has_point(pos):
			return false
	return true


func depth(pos: Vector3) -> float:
	if solid or not covers(pos):
		return -1.0
	return level(pos) - pos.y


## Höhe der Oberfläche ohne das Atmen und die Stampfwellen der Haut, die kommen in skin.height() dazu.
func level(pos: Vector3) -> float:
	var h := global_position.y + swell_at(pos.x, pos.z)
	if not bumps.is_empty():
		h += bump_at(pos.x, pos.z)
	if not solid:
		h += sway_at(pos.x, pos.z)
		if not Waves.active.is_empty():
			h += Waves.lift(pos.x, pos.z, global_position.y) * 0.6
	return h


static func bump_weight(b: Vector4, x: float, z: float) -> float:
	var d := Vector2(x - b.x, z - b.y).length() / maxf(b.z, 0.01)
	return 0.5 + 0.5 * cos(PI * d) if d < 1.0 else 0.0


func bump_at(x: float, z: float) -> float:
	var h := 0.0
	for b in bumps:
		h += b.w * bump_weight(b, x, z)
	return h


## Seegang des flüssigen Meers. MUSS sway_lift() in meer.gdshaderinc gleichen.
func sway_at(x: float, z: float) -> float:
	var t: float = Waves.time
	return sway * (0.085 * sin(x * 0.21 + z * 0.09 + t * 1.05) + 0.06 * sin(x * -0.13 + z * 0.37 - t * 1.3 + 1.7) \
			+ 0.035 * sin(x * 0.62 - z * 0.41 + t * 1.9 + 0.6) + 0.02 * sin(x * 0.9 + z * 1.13 - t * 2.5))


# --- Kippen ---

## Ein Schlag kippt die ganze Welt.
func tip(from: Vector3) -> void:
	tip_world(not solid, from)


## Alle verbundenen Meere auf einen Zustand bringen.
static func tip_world(to_solid: bool, from: Vector3) -> void:
	for w: Water in all.duplicate():
		var s := w as Sea
		if s and s.solid != to_solid:
			s.turn(to_solid, from)


func turn(to_solid: bool, from: Vector3) -> void:
	solid = to_solid
	aim = 0.0
	_since = 0.0
	_still = false
	_front = Vector4(from.x, from.z, 0.0, 1.0 if solid else 0.0)
	_ground.set_deferred("disabled", not solid)
	for n: Node in get_tree().get_nodes_in_group("tippy"):
		if n.sea == self:
			n.tip(solid)
	tipped.emit(solid)


## Ohne Lauf der Farbgrenze, z. B. beim Neustart am Rückkehrpunkt.
func settle(to_solid: bool) -> void:
	if solid != to_solid:
		turn(to_solid, global_position)
	_front = Vector4(global_position.x, global_position.z, 99999.0, 1.0 if solid else 0.0)
	_since = 99.0
	swells.clear()


## Fließendes Wasser und feste Puddingbahn für eigene Netze (Stromschnelle, Wasserfall, Strudel): [flüssig, fest].
## UV in Metern: x quer, y entlang der Strömung (+y = Fließrichtung). Uniform flow = Tempo in m/s, wide = halbe
## Breite für den Uferschaum (0 = keiner). Beide Netze gleichzeitig sichtbar lassen, die Farbgrenze trennt sie;
## oder flow_band() benutzen, das macht es selbst.
static func flow_materials() -> Array[ShaderMaterial]:
	var pair: Array[ShaderMaterial] = []
	for shader: Shader in [preload("res://shaders/becken/meer_strom.gdshader"), preload("res://shaders/becken/meer_bahn.gdshader")]:
		var m := ShaderMaterial.new()
		dress(m, shader)
		pair.append(m)
		_flows.append(weakref(m))
	pair[0].render_priority = -19 # nach dem Meer
	return pair


## Fertiges Band aus einem Netz: zeigt fest oder flüssig und beim Kippen beides mit der Farbgrenze.
static func flow_band(parent: Node3D, mesh: Mesh, flow := 8.0, wide := 0.0) -> Band:
	var b := Band.new()
	b.mats = flow_materials()
	for m in b.mats:
		m.set_shader_parameter("flow", flow)
		m.set_shader_parameter("wide", wide)
		var mi := Kit.part(b, mesh, m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(b)
	return b


class Band extends Node3D:
	var mats: Array[ShaderMaterial] = [] ## flüssig, fest

	func _process(_delta: float) -> void:
		for w in Water.all:
			var m := w as Meer
			if m:
				var through := m._front.z > 1500.0
				(get_child(0) as Node3D).visible = not (through and m.solid)
				(get_child(1) as Node3D).visible = not (through and not m.solid)
				return


# --- Zeichnen ---

const CREAM := preload("res://models/becken/welt_sahne.res")
const SKIN := preload("res://models/becken/welt_haut.res")
const WATER := preload("res://models/becken/welt_wellen.res")


## Texturen und Farben an ein Material des Meers hängen; Lichtwelt hält die Farben aktuell.
static func dress(m: ShaderMaterial, shader: Shader) -> void:
	m.shader = shader
	m.set_shader_parameter("t_cream", CREAM)
	m.set_shader_parameter("t_skin", SKIN)
	m.set_shader_parameter("t_skin2", SKIN)
	m.set_shader_parameter("t_water", WATER)
	Lichtwelt.paint(m)


## Saum, mit dem sich die Haut an Felsen und Füßen hochwölbt, und bei Zimmern die Seiten des Wasserkörpers.
func _add_extras(mesh: ArrayMesh) -> void:
	var line := PackedFloat32Array()
	for i in range(-55, 56):
		line.append(i * FINE)
	var pieces: Array = [[_net(line, line) if radius > 0.0 else mesh, preload("res://shaders/becken/meer_saum.gdshader")]]
	if radius <= 0.0:
		pieces.append([_sides(), preload("res://shaders/becken/meer_wand.gdshader")])
	for piece: Array in pieces:
		var m := ShaderMaterial.new()
		dress(m, piece[1])
		m.set_shader_parameter("swell_width", Tuning.SWELL_WIDTH)
		m.set_shader_parameter("bowl", _mats[0].get_shader_parameter("bowl"))
		m.render_priority = -19
		_mats.append(m)
		var mi := Kit.part(self, piece[0], m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = _faces[0].custom_aabb
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		Waves.bind(mi, m)
		_faces.append(mi)


## Vier Seitenwände des Wasserkörpers; oben folgen sie der Oberfläche.
func _sides() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := size.x / 2.0
	var l := size.z / 2.0
	var corners: Array[Vector3] = [Vector3(-w, 0, -l), Vector3(w, 0, -l), Vector3(w, 0, l), Vector3(-w, 0, l), Vector3(-w, 0, -l)]
	var down := Vector3.DOWN * size.y
	for i in 4:
		var n := maxi(int(corners[i].distance_to(corners[i + 1]) / 0.4), 1)
		for k in n:
			var a := corners[i].lerp(corners[i + 1], float(k) / n)
			var c := corners[i].lerp(corners[i + 1], float(k + 1) / n)
			for v: Vector3 in [a, c, c + down, a, c + down, a + down]:
				s.set_normal(Vector3.UP)
				s.add_vertex(v)
	return s.commit()


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.05)
	_since += real
	if _front.z < 9999.0: # weit draußen läuft die Grenze immer schneller
		_front.z += Tuning.TIP_FRONT * real * (1.0 + maxf(_front.z - 140.0, 0.0) / 120.0)
	var middle := Vector2(global_position.x, global_position.z)
	_still = _front.z > middle.distance_to(Vector2(_front.x, _front.y)) + maxf(radius, size.length()) + 6.0
	var cam := get_viewport().get_camera_3d()
	if cam and radius > 0.0:
		_follow(cam.global_position)
	upload()
	if _flow_frame != Engine.get_process_frames():
		_flow_frame = Engine.get_process_frames()
		_upload_flows()


## Das Netz liegt immer unter der Kamera, höchstens am Rand der Schüssel. Aus der Ferne reicht es gröber.
func _follow(eye: Vector3) -> void:
	var middle := Vector2(global_position.x, global_position.z)
	var off := Vector2(eye.x, eye.z) - middle
	var away := maxf(off.length() - radius, absf(eye.y - global_position.y) * 0.7)
	var grow := 1.0
	while away > 45.0 * grow and grow < 16.0:
		grow *= 2.0
	_grow = grow
	var grid := FINE * 2.0 * grow
	var at := middle + off.limit_length(radius)
	for mi in _faces:
		mi.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3(grow, 1, grow)), Vector3(snappedf(at.x, grid), global_position.y, snappedf(at.y, grid)))


func upload() -> void:
	_drawn += 1
	var open := not (holes.is_empty() and round_holes.is_empty()) or _drawn < 5 # am Anfang alles einmal zeichnen, dann ruckelt das erste Kippen nicht
	_faces[0].visible = not (_still and solid) or open
	_faces[1].visible = not (_still and not solid) or _drawn < 5
	_faces[2].visible = _faces[1].visible and WorldLook.quality > 0 and _grow <= 1.0
	var back := 0.0 if solid else (1.0 - Engine.get_physics_interpolation_fraction()) / Engine.physics_ticks_per_second * Engine.time_scale
	var list := PackedVector4Array()
	list.resize(SWELLS)
	for i in swells.size():
		var w := swells[i]
		var t := maxf(w.age - back, 0.0)
		list[i] = Vector4(w.origin.x, w.origin.z, w.radius_at(t), w.height_at(t))
	var hills := PackedVector4Array()
	var hill_dirs := PackedVector4Array()
	hills.resize(BUMPS)
	hill_dirs.resize(BUMPS)
	for i in mini(bumps.size(), BUMPS):
		hills[i] = bumps[i]
		var v := bump_speed[i] if i < bump_speed.size() else Vector3.ZERO
		var pace := Vector2(v.x, v.z)
		var way := pace.normalized()
		hill_dirs[i] = Vector4(way.x, way.y, pace.length(), 0.0)
	var glass := PackedVector4Array()
	glass.resize(THINS)
	for i in mini(thin.size(), THINS):
		glass[i] = thin[i]
	var rects := PackedVector4Array()
	var rounds := PackedVector4Array()
	var dries := PackedVector4Array()
	rects.resize(HOLES)
	rounds.resize(HOLES)
	dries.resize(HOLES)
	for i in mini(holes.size(), HOLES):
		rects[i] = Vector4(holes[i].position.x, holes[i].position.y, holes[i].end.x, holes[i].end.y)
	for i in mini(round_holes.size(), HOLES):
		rounds[i] = Vector4(round_holes[i].x, round_holes[i].y, round_holes[i].z, 0.0)
	var n_dry := 0
	for box in dry:
		if n_dry < HOLES and box.position.y < global_position.y and box.end.y > global_position.y - 0.1:
			dries[n_dry] = Vector4(box.position.x, box.position.z, box.end.x, box.end.z)
			n_dry += 1
	var cam := get_viewport().get_camera_3d()
	var over := 1.0 if cam and cam.global_position.y > level(cam.global_position) + 0.3 else 0.0
	for i in _faces.size():
		if not _faces[i].visible:
			continue
		var m := _mats[i]
		m.set_shader_parameter("base_y", global_position.y)
		m.set_shader_parameter("sway", sway)
		m.set_shader_parameter("swell", list)
		m.set_shader_parameter("swell_count", swells.size())
		m.set_shader_parameter("bump", hills)
		m.set_shader_parameter("bump_dir", hill_dirs)
		m.set_shader_parameter("bump_count", mini(bumps.size(), BUMPS))
		m.set_shader_parameter("thin", glass)
		m.set_shader_parameter("thin_count", mini(thin.size(), THINS))
		m.set_shader_parameter("hole_rect", rects)
		m.set_shader_parameter("hole_rect_count", mini(holes.size(), HOLES))
		m.set_shader_parameter("hole_round", rounds)
		m.set_shader_parameter("hole_round_count", mini(round_holes.size(), HOLES))
		m.set_shader_parameter("dry_rect", dries)
		m.set_shader_parameter("dry_count", n_dry)
		m.set_shader_parameter("front", _front)
		m.set_shader_parameter("since", _since)
		m.set_shader_parameter("aim", aim)
		m.set_shader_parameter("eye_over", over)


func _upload_flows() -> void:
	var pools := PackedVector4Array()
	for w in Water.all:
		var sea := w as Meer
		if sea and sea.radius > 0.0 and pools.size() < 2:
			pools.append(Vector4(sea.global_position.x, sea.global_position.z, sea.radius, sea.global_position.y))
	pools.resize(2)
	for i in range(_flows.size() - 1, -1, -1):
		var m := _flows[i].get_ref() as ShaderMaterial
		if m == null:
			_flows.remove_at(i)
			continue
		m.set_shader_parameter("pool", pools)
		m.set_shader_parameter("front", _front)
		m.set_shader_parameter("since", _since)
		m.set_shader_parameter("wave_time", Waves.time)
