extends SceneTree
## Backt alle Figuren nach models/*.res. Aufruf:
##   godot --headless --path . --script tools/bake_models.gd [-- name name ...]

const CREAM := Color(0.96, 0.92, 0.84)
const MINT := Color(0.03, 0.6, 0.53)
const BERRY := Color(0.82, 0.05, 0.24)
const DARK := Color(0.035, 0.025, 0.06)
const WHITE := Color(1, 1, 1)
const TINT := Color(1, 1, 1, 0) # wird im Spiel eingefärbt
const J := Sculpt.Op.JOIN
const CUT := Sculpt.Op.CUT
const P := Sculpt.Op.PAINT


func _initialize() -> void:
	var all := {
		"klecks_body": _klecks_body, "klecks_head": _klecks_head, "klecks_arm": _klecks_arm,
		"klecks_foot": _klecks_foot, "gummidrop": _gummidrop, "konditor": _konditor,
		"knacker": _knacker, "spritzer": _spritzer, "brummer": _brummer,
		"brummer_wing": _brummer_wing, "baronesse_body": _baronesse_body,
		"baronesse_head": _baronesse_head, "baronesse_arm": _baronesse_arm,
		"strawberry": _strawberry, "cupcake": _cupcake, "bear": _bear,
	}
	var want := OS.get_cmdline_user_args()
	for key: String in all:
		if want and not key in want:
			continue
		var t := Time.get_ticks_msec()
		var mesh: ArrayMesh = (all[key] as Callable).call()
		ResourceSaver.save(mesh, "res://models/%s.res" % key, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d Punkte, %d ms" % [key, (mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), Time.get_ticks_msec() - t])
	quit()


# Klecks schaut nach +Z. Ursprung Körper = Füße, Kopf = Hals, Arm = Schulter, Fuß = Fußmitte.

func _klecks_body() -> ArrayMesh:
	var s := Sculpt.new().with(J, 0.12)
	s.egg(Vector3(0, 0.47, 0), Vector3(0.355, 0.31, 0.33), CREAM)
	s.egg(Vector3(0, 0.66, 0), Vector3(0.27, 0.22, 0.25), CREAM)
	s.with(J, 0.03).ring(Vector3(0, 0.845, 0), 0.155, 0.045, BERRY)
	# Schürze: aufgemalt und leicht erhaben
	s.with(J, 0.012).egg(Vector3(0, 0.44, 0.03), Vector3(0.335, 0.29, 0.32), MINT)
	s.with(P).box(Vector3(0, 0.5, -0.32), Vector3(0.5, 0.5, 0.36), 0.02, CREAM)
	s.with(J, 0.02).ring(Vector3(0, 0.47, 0), 0.345, 0.022, MINT)
	s.with(J, 0.03).egg(Vector3(0, 0.4, 0.335), Vector3(0.13, 0.085, 0.03), Color(0.08, 0.75, 0.66))
	s.with(J, 0.01).ball(Vector3(0, 0.63, 0.285), 0.042, BERRY).ball(Vector3(0, 0.745, 0.235), 0.036, BERRY)
	# Schleife am Rücken
	s.with(J, 0.02).egg(Vector3(0.11, 0.5, -0.35), Vector3(0.11, 0.07, 0.04), MINT, Vector3(0, 0, 20))
	s.egg(Vector3(-0.11, 0.5, -0.35), Vector3(0.11, 0.07, 0.04), MINT, Vector3(0, 0, -20)).ball(Vector3(0, 0.48, -0.36), 0.05, MINT)
	return s.bake(Vector3(-0.45, 0.05, -0.48), Vector3(0.45, 0.95, 0.45), 0.0145)


func _klecks_head() -> ArrayMesh:
	var s := Sculpt.new().with(J, 0.14)
	s.egg(Vector3(0, 0.3, 0), Vector3(0.5, 0.4, 0.45), CREAM).egg(Vector3(0, 0.2, 0.03), Vector3(0.43, 0.27, 0.4), CREAM)
	# Mulde fürs Visier mit weichem Rand
	s.with(J, 0.05).ring(Vector3(0, 0.28, 0.34), 0.315, 0.05, CREAM, Vector3(90, 0, 0))
	s.with(CUT, 0.035).egg(Vector3(0, 0.28, 0.2), Vector3(0.375, 0.275, 0.33), DARK)
	# Ohrmuscheln
	for x: float in [-1.0, 1.0]:
		s.with(J, 0.05).disc(Vector3(x * 0.485, 0.29, 0), 0.155, 0.06, 0.05, BERRY, Vector3(0, 0, 90))
		s.with(J, 0.015).disc(Vector3(x * 0.55, 0.29, 0), 0.085, 0.03, 0.025, MINT, Vector3(0, 0, 90))
	# Kochmütze: Band und aufgeplusterte Haube, leicht schief
	s.with(J, 0.035).disc(Vector3(0.0, 0.7, -0.03), 0.27, 0.085, 0.05, BERRY, Vector3(-4, 0, -4))
	s.with(J, 0.09)
	for i in 6:
		var a := TAU * i / 6.0
		s.ball(Vector3(cos(a) * 0.18 + 0.02, 0.9 + sin(a * 2.0 + 1.0) * 0.02, sin(a) * 0.17 - 0.04), 0.15, WHITE)
	s.ball(Vector3(0.05, 1.03, -0.04), 0.17, WHITE)
	return s.bake(Vector3(-0.66, -0.12, -0.54), Vector3(0.66, 1.26, 0.52), 0.0165)


func _klecks_arm() -> ArrayMesh:
	var s := Sculpt.new().with(J, 0.05)
	s.limb(Vector3(-0.03, 0.02, 0), Vector3(0.06, -0.22, 0), 0.085, 0.065, CREAM)
	s.with(J, 0.02).ring(Vector3(0.062, -0.235, 0), 0.062, 0.03, BERRY, Vector3(0, 0, 18))
	s.with(J, 0.04).egg(Vector3(0.075, -0.33, 0.01), Vector3(0.1, 0.115, 0.11), MINT).egg(Vector3(0.03, -0.31, 0.095), Vector3(0.045, 0.06, 0.05), MINT)
	return s.bake(Vector3(-0.15, -0.48, -0.15), Vector3(0.22, 0.14, 0.18), 0.0115)


func _klecks_foot() -> ArrayMesh:
	var s := Sculpt.new().with(J, 0.06)
	s.egg(Vector3(0, 0, 0.05), Vector3(0.165, 0.125, 0.23), BERRY).ball(Vector3(0, 0.07, -0.03), 0.1, BERRY)
	s.with(J, 0.02).ring(Vector3(0, 0.14, -0.03), 0.085, 0.032, CREAM)
	s.with(P).box(Vector3(0, -0.12, 0.05), Vector3(0.3, 0.06, 0.4), 0.01, CREAM)
	return s.bake(Vector3(-0.2, -0.15, -0.22), Vector3(0.2, 0.2, 0.32), 0.0125)


func _gummidrop() -> ArrayMesh:
	var c := Color(0.2, 0.06, 0.72)
	var light := Color(0.42, 0.2, 0.95)
	var s := Sculpt.new().with(J, 0.22)
	s.egg(Vector3(0, 0.42, 0), Vector3(0.68, 0.46, 0.68), c).egg(Vector3(0, 0.82, 0), Vector3(0.42, 0.4, 0.42), c).ball(Vector3(0.05, 1.24, -0.03), 0.12, light)
	s.with(J, 0.08)
	for i in 7:
		var a := TAU * (i + 0.5) / 7.0
		s.egg(Vector3(cos(a) * 0.5, 0.13, sin(a) * 0.5), Vector3(0.23, 0.15, 0.23), light)
	s.with(J, 0.03)
	for x: float in [-1.0, 1.0]:
		s.with(J, 0.03).egg(Vector3(x * 0.2, 0.74, 0.43), Vector3(0.15, 0.18, 0.12), WHITE)
		s.with(P).ball(Vector3(x * 0.17, 0.73, 0.56), 0.075, DARK)
		s.with(J, 0.02).limb(Vector3(x * 0.06, 0.88, 0.53), Vector3(x * 0.34, 1.0, 0.4), 0.045, 0.035, DARK)
	s.with(CUT, 0.02).egg(Vector3(0, 0.46, 0.7), Vector3(0.17, 0.07, 0.12), DARK, Vector3(-10, 0, 0))
	s.with(J, 0.01).box(Vector3(0.07, 0.505, 0.625), Vector3(0.035, 0.035, 0.03), 0.015, WHITE)
	return s.bake(Vector3(-0.8, -0.05, -0.8), Vector3(0.8, 1.42, 0.82), 0.025)


func _konditor() -> ArrayMesh:
	# Mini-Konditor; Schürze und Mützenband sind einfärbbar.
	var skin := Color(0.95, 0.72, 0.5)
	var s := Sculpt.new().with(J, 0.06)
	s.egg(Vector3(0, 0.2, 0), Vector3(0.17, 0.18, 0.16), WHITE)
	s.with(P).egg(Vector3(0, 0.15, 0.13), Vector3(0.14, 0.15, 0.13), TINT)
	s.with(J, 0.03).ball(Vector3(0.08, 0.04, 0.03), 0.06, DARK.lightened(0.2)).ball(Vector3(-0.08, 0.04, 0.03), 0.06, DARK.lightened(0.2))
	s.limb(Vector3(0.15, 0.28, 0), Vector3(0.23, 0.17, 0.04), 0.05, 0.045, WHITE).limb(Vector3(-0.15, 0.28, 0), Vector3(-0.23, 0.17, 0.04), 0.05, 0.045, WHITE)
	s.with(J, 0.02).egg(Vector3(0, 0.46, 0), Vector3(0.19, 0.17, 0.17), skin).ball(Vector3(0, 0.44, 0.175), 0.032, Color(0.95, 0.5, 0.4))
	s.with(P)
	for x: float in [-1.0, 1.0]:
		s.ball(Vector3(x * 0.075, 0.48, 0.16), 0.03, DARK).ball(Vector3(x * 0.125, 0.42, 0.13), 0.035, Color(1.0, 0.45, 0.4))
	s.with(J, 0.02).disc(Vector3(0, 0.61, -0.01), 0.14, 0.045, 0.025, TINT)
	s.with(J, 0.05).ball(Vector3(0.07, 0.72, 0), 0.095, WHITE).ball(Vector3(-0.07, 0.72, 0.02), 0.095, WHITE).ball(Vector3(0, 0.74, -0.06), 0.1, WHITE).ball(Vector3(0, 0.79, 0), 0.09, WHITE)
	return s.bake(Vector3(-0.32, -0.04, -0.24), Vector3(0.32, 0.92, 0.26), 0.0125)


func _knacker() -> ArrayMesh:
	# Keksknacker: dicker Keks mit Zuckerguss-Rüstung. Origin = Boden.
	var dough := Color(0.72, 0.38, 0.12)
	var ice := Color(0.95, 0.35, 0.5)
	var s := Sculpt.new().with(J, 0.05)
	s.disc(Vector3(0, 0.85, 0), 0.72, 0.26, 0.16, dough, Vector3(90, 0, 0))
	for i in 12:
		var a := TAU * i / 12.0
		s.ball(Vector3(cos(a) * 0.68, 0.85 + sin(a) * 0.68, 0), 0.13, dough)
	s.with(J, 0.03).disc(Vector3(0, 0.95, 0.2), 0.58, 0.12, 0.09, ice, Vector3(90, 0, 0))
	for i in 5:
		var x := -0.44 + i * 0.22
		s.limb(Vector3(x, 0.8, 0.24), Vector3(x, 0.52 - 0.1 * (i % 2), 0.24), 0.1, 0.075, ice)
	s.with(J, 0.03).limb(Vector3(0.25, 0.2, 0), Vector3(0.27, 0.08, 0.08), 0.13, 0.12, Color(0.35, 0.15, 0.05)).limb(Vector3(-0.25, 0.2, 0), Vector3(-0.27, 0.08, 0.08), 0.13, 0.12, Color(0.35, 0.15, 0.05))
	for x: float in [-1.0, 1.0]:
		s.with(J, 0.02).egg(Vector3(x * 0.2, 1.05, 0.31), Vector3(0.13, 0.15, 0.09), WHITE)
		s.with(P).ball(Vector3(x * 0.17, 1.04, 0.41), 0.065, DARK)
		s.with(J, 0.02).limb(Vector3(x * 0.05, 1.17, 0.39), Vector3(x * 0.36, 1.28, 0.33), 0.05, 0.04, DARK)
	s.with(J, 0.01)
	for i in 4:
		s.box(Vector3(-0.15 + i * 0.1, 0.8, 0.33), Vector3(0.045, 0.05, 0.03), 0.015, WHITE)
	return s.bake(Vector3(-0.95, -0.08, -0.36), Vector3(0.95, 1.75, 0.56), 0.027)


func _spritzer() -> ArrayMesh:
	# Sahnespritzer: Sahnetüte mit Mund in einem Förmchen.
	var cup := Color(0.1, 0.5, 0.85)
	var s := Sculpt.new().with(J, 0.05)
	s.limb(Vector3(0, 0.12, 0), Vector3(0, 0.42, 0), 0.5, 0.64, cup)
	for i in 14:
		var a := TAU * i / 14.0
		s.limb(Vector3(cos(a) * 0.5, 0.1, sin(a) * 0.5), Vector3(cos(a) * 0.63, 0.5, sin(a) * 0.63), 0.06, 0.075, cup.lightened(0.25))
	s.with(CUT, 0.03).box(Vector3(0, -0.5, 0), Vector3(1, 0.5, 1), 0.01, cup)
	s.with(J, 0.05)
	for k in 4:
		s.ring(Vector3(0, 0.62 + k * 0.23, 0), 0.42 - k * 0.1, 0.2 - k * 0.025, WHITE)
	s.egg(Vector3(0, 0.85, 0), Vector3(0.42, 0.45, 0.42), WHITE)
	s.with(J, 0.06).limb(Vector3(0, 1.4, 0), Vector3(0.05, 1.62, 0.03), 0.15, 0.05, WHITE)
	for x: float in [-1.0, 1.0]:
		s.with(P).egg(Vector3(x * 0.19, 1.05, 0.42), Vector3(0.07, 0.11, 0.14), DARK)
		s.with(J, 0.015).limb(Vector3(x * 0.07, 1.16, 0.47), Vector3(x * 0.3, 1.25, 0.38), 0.035, 0.03, BERRY)
	s.with(J, 0.03).ring(Vector3(0, 0.78, 0.6), 0.12, 0.05, BERRY, Vector3(80, 0, 0))
	s.with(CUT, 0.02).ball(Vector3(0, 0.78, 0.64), 0.11, DARK)
	return s.bake(Vector3(-0.78, -0.02, -0.78), Vector3(0.78, 1.75, 0.82), 0.027)


func _brummer() -> ArrayMesh:
	# Brummbonbon: gestreiftes Bonbon mit Papierzipfeln. Origin = Mitte.
	var y := Color(1.0, 0.68, 0.03)
	var s := Sculpt.new().with(J, 0.06)
	s.egg(Vector3.ZERO, Vector3(0.5, 0.42, 0.46), y)
	s.with(P)
	for x: float in [-0.27, 0.0, 0.27]:
		s.disc(Vector3(x, 0, -0.35), 0.62, 0.055, 0.01, Color(0.25, 0.08, 0.04), Vector3(0, 0, 90))
	for x: float in [-1.0, 1.0]:
		s.with(J, 0.05).limb(Vector3(x * 0.45, 0, 0), Vector3(x * 0.62, 0, 0), 0.1, 0.08, BERRY)
		for i in 5:
			var a := TAU * i / 5.0
			s.limb(Vector3(x * 0.58, 0, 0), Vector3(x * 0.82, cos(a) * 0.2, sin(a) * 0.2), 0.07, 0.085, BERRY)
		s.with(J, 0.02).egg(Vector3(x * 0.18, 0.1, 0.38), Vector3(0.13, 0.15, 0.1), WHITE)
		s.with(P).ball(Vector3(x * 0.15, 0.09, 0.48), 0.065, DARK)
		s.with(J, 0.015).limb(Vector3(x * 0.04, 0.22, 0.46), Vector3(x * 0.32, 0.31, 0.37), 0.04, 0.035, DARK)
	s.with(J, 0.03).limb(Vector3(0, -0.3, -0.2), Vector3(0, -0.45, -0.5), 0.1, 0.02, DARK)
	return s.bake(Vector3(-1.0, -0.56, -0.58), Vector3(1.0, 0.52, 0.6), 0.023)


func _brummer_wing() -> ArrayMesh:
	var s := Sculpt.new().with(J, 0.05)
	s.egg(Vector3(0.3, 0.12, 0), Vector3(0.34, 0.03, 0.17), Color(0.85, 0.97, 1.0), Vector3(0, 0, 20))
	return s.bake(Vector3(-0.08, -0.1, -0.22), Vector3(0.7, 0.34, 0.22), 0.018)


func _baronesse_body() -> ArrayMesh:
	# Rock aus Baiserschichten, enge Taille, Kragen. Origin = Boden.
	var s := Sculpt.new().with(J, 0.1)
	var pink := Color(1.0, 0.72, 0.82)
	for k in 5:
		var r := 1.25 - k * 0.2
		var y := 0.28 + k * 0.36
		for i in 11 - k:
			var a := TAU * (i + 0.5 * (k % 2)) / (11 - k)
			s.ball(Vector3(cos(a) * r, y, sin(a) * r), 0.3 - k * 0.025, WHITE if k % 2 == 0 else pink)
	s.with(J, 0.15).limb(Vector3(0, 0.3, 0), Vector3(0, 1.9, 0), 1.15, 0.32, WHITE)
	s.with(J, 0.1).egg(Vector3(0, 2.25, 0), Vector3(0.42, 0.5, 0.36), BERRY)
	s.with(J, 0.05).ring(Vector3(0, 1.93, 0), 0.32, 0.07, Color(1.0, 0.7, 0.1))
	for i in 9:
		var a := TAU * i / 9.0
		s.with(J, 0.05).egg(Vector3(cos(a) * 0.36, 2.66, sin(a) * 0.36), Vector3(0.17, 0.08, 0.17), WHITE)
	return s.bake(Vector3(-1.62, -0.05, -1.62), Vector3(1.62, 2.82, 1.62), 0.05)


func _baronesse_head() -> ArrayMesh:
	# Origin = Hals. Baiserfrisur mit Krönchen, spitze Nase, strenger Blick.
	var skin := Color(1.0, 0.86, 0.8)
	var s := Sculpt.new().with(J, 0.06)
	s.egg(Vector3(0, 0.45, 0), Vector3(0.44, 0.47, 0.42), skin)
	s.with(J, 0.04).limb(Vector3(0, 0.42, 0.38), Vector3(0, 0.46, 0.6), 0.075, 0.035, skin.darkened(0.06))
	s.with(J, 0.09)
	for k in 5:
		var r := 0.44 - k * 0.085
		s.ring(Vector3(0, 0.82 + k * 0.2, -0.08), r, 0.17 - k * 0.012, WHITE if k % 2 == 0 else Color(1.0, 0.8, 0.88))
	s.limb(Vector3(0, 1.6, -0.08), Vector3(0.1, 1.95, -0.05), 0.14, 0.03, WHITE)
	for x: float in [-1.0, 1.0]:
		s.with(J, 0.07).ball(Vector3(x * 0.45, 0.62, -0.05), 0.2, WHITE).ball(Vector3(x * 0.48, 0.36, -0.04), 0.15, Color(1.0, 0.8, 0.88))
		s.with(J, 0.015).egg(Vector3(x * 0.17, 0.52, 0.36), Vector3(0.1, 0.11, 0.07), WHITE)
		s.with(P).ball(Vector3(x * 0.155, 0.5, 0.44), 0.052, DARK)
		s.with(J, 0.015).egg(Vector3(x * 0.17, 0.585, 0.385), Vector3(0.12, 0.045, 0.07), Color(0.62, 0.2, 0.75), Vector3(0, 0, x * 18))
		s.with(J, 0.01).limb(Vector3(x * 0.06, 0.65, 0.41), Vector3(x * 0.3, 0.76, 0.33), 0.03, 0.02, DARK)
		s.with(P).ball(Vector3(x * 0.27, 0.34, 0.34), 0.085, Color(1.0, 0.45, 0.55))
	s.with(J, 0.01).egg(Vector3(0, 0.24, 0.375), Vector3(0.085, 0.035, 0.05), BERRY)
	s.with(J, 0.02).ring(Vector3(0, 1.28, 0.1), 0.17, 0.035, Color(1.0, 0.7, 0.1), Vector3(14, 0, 0))
	for i in 5:
		var a := TAU * i / 5.0
		s.limb(Vector3(cos(a) * 0.17, 1.28, 0.1 + sin(a) * 0.17), Vector3(cos(a) * 0.21, 1.46, 0.14 + sin(a) * 0.21), 0.04, 0.03, Color(1.0, 0.7, 0.1))
	return s.bake(Vector3(-0.72, -0.08, -0.72), Vector3(0.72, 2.05, 0.7), 0.0245)


func _baronesse_arm() -> ArrayMesh:
	var s := Sculpt.new().with(J, 0.07)
	s.ball(Vector3(0.02, 0, 0), 0.19, WHITE).ball(Vector3(0.1, -0.13, 0), 0.16, Color(1.0, 0.8, 0.88))
	s.limb(Vector3(0.1, -0.1, 0), Vector3(0.3, -0.62, 0.05), 0.095, 0.075, BERRY)
	s.with(J, 0.04).ball(Vector3(0.33, -0.72, 0.06), 0.115, WHITE).egg(Vector3(0.27, -0.72, 0.15), Vector3(0.04, 0.06, 0.05), WHITE)
	return s.bake(Vector3(-0.24, -0.9, -0.24), Vector3(0.5, 0.24, 0.26), 0.02)


func _strawberry() -> ArrayMesh:
	var red := Color(0.85, 0.03, 0.08)
	var s := Sculpt.new().with(J, 0.2)
	s.limb(Vector3(0, 0.42, 0), Vector3(0, 0.95, 0), 0.24, 0.5, red)
	s.with(P)
	for k in 6:
		for i in 9:
			var a := TAU * (i + 0.5 * (k % 2)) / 9.0
			var r := lerpf(0.26, 0.5, k / 5.0)
			s.egg(Vector3(cos(a) * r, 0.32 + k * 0.17, sin(a) * r), Vector3(0.035, 0.055, 0.035), Color(1.0, 0.75, 0.2))
	s.with(J, 0.04)
	for i in 6:
		var a := TAU * i / 6.0
		s.egg(Vector3(cos(a) * 0.27, 1.42, sin(a) * 0.27), Vector3(0.27, 0.04, 0.12), Color(0.1, 0.6, 0.12), Vector3(0, -rad_to_deg(a), -12))
	s.limb(Vector3(0, 1.42, 0), Vector3(0.05, 1.65, 0), 0.06, 0.045, Color(0.1, 0.6, 0.12))
	return s.bake(Vector3(-0.62, 0.1, -0.62), Vector3(0.62, 1.74, 0.62), 0.024)


func _cupcake() -> ArrayMesh:
	# Backform einfärbbar.
	var s := Sculpt.new().with(J, 0.05)
	s.limb(Vector3(0, 0.45, 0), Vector3(0, 0.72, 0), 0.62, 0.8, TINT)
	for i in 16:
		var a := TAU * i / 16.0
		s.limb(Vector3(cos(a) * 0.6, 0.05, sin(a) * 0.6), Vector3(cos(a) * 0.82, 0.95, sin(a) * 0.82), 0.07, 0.09, TINT)
	s.with(CUT, 0.03).box(Vector3(0, -0.5, 0), Vector3(2, 0.5, 2), 0.01, TINT).box(Vector3(0, 2.0, 0), Vector3(2, 0.95, 2), 0.01, TINT)
	s.with(J, 0.07)
	for k in 4:
		s.ring(Vector3(0, 1.12 + k * 0.32, 0), 0.62 - k * 0.17, 0.27 - k * 0.03, Color(1.0, 0.75, 0.84) if k % 2 == 0 else CREAM)
	s.egg(Vector3(0, 1.4, 0), Vector3(0.55, 0.6, 0.55), CREAM)
	s.with(J, 0.03).ball(Vector3(0, 2.4, 0), 0.24, BERRY)
	return s.bake(Vector3(-1.02, -0.02, -1.02), Vector3(1.02, 2.72, 1.02), 0.036)


func _bear() -> ArrayMesh:
	# Gummibär, ganz einfärbbar.
	var s := Sculpt.new().with(J, 0.1)
	s.egg(Vector3(0, 0.62, 0), Vector3(0.42, 0.5, 0.34), TINT).egg(Vector3(0, 1.28, 0.02), Vector3(0.36, 0.34, 0.32), TINT)
	s.with(J, 0.06).egg(Vector3(0, 1.2, 0.3), Vector3(0.16, 0.12, 0.12), TINT)
	for x: float in [-1.0, 1.0]:
		s.with(J, 0.05).ball(Vector3(x * 0.27, 1.56, 0), 0.13, TINT)
		s.with(J, 0.08).limb(Vector3(x * 0.33, 0.85, 0.12), Vector3(x * 0.3, 0.68, 0.38), 0.13, 0.12, TINT).limb(Vector3(x * 0.24, 0.25, 0.1), Vector3(x * 0.28, 0.16, 0.42), 0.19, 0.16, TINT)
		s.with(CUT, 0.02).ball(Vector3(x * 0.13, 1.35, 0.34), 0.035, TINT)
	return s.bake(Vector3(-0.56, -0.04, -0.42), Vector3(0.56, 1.76, 0.62), 0.027)
