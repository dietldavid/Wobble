class_name Halstuch
extends MeshInstance3D
## Zwei Zipfel am roten Halstuch, die im Fahrtwind flattern: je eine Punktkette mit Trägheit, daraus ein
## weiches Band. Rechnet in Weltkoordinaten, hängt am Rumpf.

const LINKS := 8
const LONG := 0.15 ## Meter je Glied
const TONE := Color(0.82, 0.05, 0.24)
const FINE := 3 ## Zwischenpunkte je Glied
const WIDE := [0.04, 0.06, 0.075, 0.085, 0.09, 0.09, 0.075, 0.012] ## halbe Breite je Glied

var _p: Player
var _base: Node3D
var _now: Array[PackedVector3Array] = []
var _old: Array[PackedVector3Array] = []
var _im := ImmediateMesh.new()


func _init(player: Player, base: Node3D) -> void:
	_p = player
	_base = base


func _ready() -> void:
	mesh = _im
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := Kit.mat(TONE, 0.75, 0.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = m
	for i in 2:
		_now.append(PackedVector3Array())
		_old.append(PackedVector3Array())


func _root(i: int, at: Transform3D) -> Vector3:
	return at * Vector3(0.09 if i == 0 else -0.06, 0.9, -0.16)


func _process(delta: float) -> void:
	var at := _base.get_global_transform_interpolated()
	var step := minf(delta, 0.033)
	global_transform = Transform3D(Basis.IDENTITY, at.origin)
	var wet := _p.form is DiveForm and (_p.form as DiveForm).swimming
	var fall := Vector3(0, -1.2 if wet else -6.0, 0)
	var back := -at.basis.z.normalized()
	if _p.velocity.length() > 9.0: # im Fahrtwind zählt die Richtung der Bewegung, nicht die Haltung
		back = -_p.velocity.normalized()
	var t := Waves.time
	_im.clear_surfaces()
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var pts := _now[i]
		var root := _root(i, at)
		if pts.size() != LINKS or pts[0].distance_to(root) > 2.0: # neu oder versetzt
			pts = PackedVector3Array()
			for k in LINKS:
				pts.append(root + (Vector3.DOWN + back * 0.4).normalized() * LONG * k)
			_old[i] = pts.duplicate()
		var was := _old[i]
		var side := at.basis.x.normalized() * (1.0 if i == 0 else -1.0)
		var flap := sin(t * 11.0 + i * 1.7) * 0.5 + sin(t * 17.0 + i) * 0.3
		var wind := clampf(_p.velocity.length() / 8.0, 0.12, 1.6)
		if _p.dash_left > 0.0:
			wind = 2.6
		for k in LINKS:
			var here := pts[k]
			if k == 0:
				pts[k] = root
			else:
				var push := fall + back * (1.0 + 10.0 * wind) + side * (1.6 + flap * 7.0 * wind * k / LINKS)
				pts[k] = here + (here - was[k]) * (0.86 if wet else 0.93) + push * step * step
			was[k] = here
		for loop in 3:
			for k in range(1, LINKS):
				var d := pts[k] - pts[k - 1]
				pts[k] = pts[k - 1] + d.normalized() * LONG
				var inner := at.affine_inverse() * pts[k] # nicht durch Rumpf und Rucksack
				if at.basis.y.y > 0.6 and _p.dash_left <= 0.0 and inner.y < 0.93 and inner.z > -0.7 and absf(inner.x) < 0.42:
					if inner.z > -0.6: # liegt oben auf dem Rucksack
						inner.y = 0.93
					else: # hängt dahinter herunter
						inner.z = -0.7
					pts[k] = at * inner
		_now[i] = pts
		_old[i] = was
		_band(pts, side)
	_im.surface_end()


## Weiches Band: Zwischenpunkte auf einer Kurve, quer leicht gewölbt, Lichtrichtung je Ecke gemittelt.
func _band(pts: PackedVector3Array, side: Vector3) -> void:
	var o := global_position
	var rows: Array[PackedVector3Array] = []
	var tilts: Array[PackedVector3Array] = []
	var last := side
	var many := (LINKS - 1) * FINE + 1
	for j in many:
		var k := mini(j / FINE, LINKS - 2)
		var f := float(j) / FINE - k
		var before := pts[maxi(k - 1, 0)]
		var after := pts[mini(k + 2, LINKS - 1)]
		var mid := pts[k].cubic_interpolate(pts[k + 1], before, after, f) - o
		var along := pts[k].cubic_interpolate(pts[k + 1], before, after, minf(f + 0.05, 1.0)) - pts[k].cubic_interpolate(pts[k + 1], before, after, maxf(f - 0.05, 0.0))
		along = along.normalized() if along.length_squared() > 1e-8 else Vector3.DOWN
		var across := last - along * last.dot(along)
		across = across.normalized() if across.length_squared() > 1e-4 else last
		last = across
		var up := along.cross(across)
		var wide := lerpf(WIDE[k], WIDE[k + 1], f)
		rows.append(PackedVector3Array([mid - across * wide, mid + up * wide * 0.28, mid + across * wide]))
		tilts.append(PackedVector3Array([(up - across * 0.55).normalized(), up, (up + across * 0.55).normalized()]))
	for j in many - 1:
		for q in 2:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
				_im.surface_set_normal(tilts[j + c.x][q + c.y])
				_im.surface_add_vertex(rows[j + c.x][q + c.y])
