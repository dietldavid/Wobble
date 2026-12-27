extends Abschnitt
## Versunkene Konditorei: ein Puppenhaus in Seitenansicht. Ein Gedanke zieht sich durch alle Räume:
## Festes Meer schießt Dinge wie Korken nach oben.
##   Laden: die Beere trifft die Türklingel · Backstube: Ebbe und Flut, fest machen bei Flut
##   Lager: beides zugleich · Turm: Die Limonade steigt, und am Ende ist Klecks selbst der Korken.

const Z := -1030.0
const FRONT := -1026.4
const BACK := -1034.2
const GROUND := 24.0
const HOUSE := Vector2(-42, 47)
const BAY := Vector2(2, -985) ## Mitte der Bucht, Radius BAY_R
const BAY_R := 64.0
const LEVEL_SHOP := 34.35
const TIDE := Vector2(29, 41) ## Ebbe und Flut
const PERIOD := 8.0
const ATTIC := 45.0 ## Boden der Dachkammer
const SILL := 41.4 ## Durchgang zum Lager, knapp über der Flut
const LID := Vector2(25.25, 44.3) ## Schokodecke im Lager: x, y
const STEPS := [[26.6, 28.3, 42.7], [28.3, 30.0, 43.9]] ## Treppe aus dem Lager: x von, bis, Höhe. Links davon bleibt frei, dort macht man fest
const TOWER := Vector2(32, 45)
const TOWER_LOW := 44.0
const TOWER_TOP := 83.0
const TOWER_LID := 66.0
const TOWER_WAIT := 63.8 ## so hoch steigt es unter der Decke: Darüber muss beim Festmachen noch Platz für die Glocke sein
const FOAM_GAP := [15.0, 11.0, 9.0] ## Abstand des Schaums zum Pegel je Grad
const LAND := Karte.ARENA + Vector3(0, 0, 2)
## Die Bucht steckt in einer hohen Torte, das Haus ist in ihre Rückwand gebaut: Es ist der einzige Weg hindurch.
## Linie der Wand: x, Oberkante, z
const CLIFF := [Vector3(-19, 50, -921), Vector3(-39.2, 53, -936), Vector3(-55, 57, -956), Vector3(-61.8, 58, -980.5), Vector3(-58.6, 56, -1005.7), Vector3(-50.5, 55, -1021), Vector3(-45.8, 55, -1028.5), Vector3(-40.5, 55, -1036.4),
	Vector3(-30, 55.5, -1037), Vector3(-14, 58, -1037), Vector3(0, 61, -1037), Vector3(14, 63, -1037), Vector3(28, 65, -1037), Vector3(40, 65, -1037), Vector3(49.5, 63, -1036.4), Vector3(52.5, 61, -1028.5), Vector3(56, 60, -1021),
	Vector3(62.6, 58, -1005.7), Vector3(65.8, 56, -980.5), Vector3(59, 54, -956), Vector3(43.2, 52, -936), Vector3(21, 49, -921)]

var shop: Meer
var bakery: Meer
var store: Meer
var tower: Meer
var berries: Array[HausTeile.Beere] = []
var door: HausTeile.Rollo
var gate: HausTeile.Rollo
var lids: Array[HausTeile.Deckel] = []
var clock := 6.27 ## Gezeiten; laufen nur, solange alles flüssig ist, und erst ab der Backstube: Bis dahin steht der Pegel knapp unter der Türschwelle
var rising := false
var foam := 30.0
var inside := false
var done := false
var _popping := false ## Klecks schießt gerade durch den Flaschenhals
var _cork_flight: Tween
var _foam: Node3D
var _cork: Node3D
var _hands: Array[Node3D] = []
var _cuckoo: Node3D
var _wheels: Array[Node3D] = [] ## Zierräder im Turm
var _deco := {} ## Einrichtung je Modell, siehe _put()
var _lamps: Array[Dictionary] = []
var _room := -1
var _time := 0.0 ## s im selben Raum, ohne weiterzukommen
var _firm := 0.0 ## s auf festem Pudding, ohne dass es weitergeht
var _under := 0.0 ## s unter der Schokodecke im Turm, während der Schaum steigt
var _tune := 0
var _crumbs: Node3D
var _front: HausFront
var _lost := 0.0 ## s in der Bucht auf festem Pudding: Der Eingang liegt darunter


func build() -> void:
	song = "becken_konditorei"
	lay_path([Vector3(0, 34, -950), Vector3(-6, 32, -985), Vector3(-26, 29, -1015), Vector3(-30, 28.5, Z), Vector3(-18, 36, Z), Vector3(-6, 38, Z), Vector3(7, 43, Z), Vector3(20, 40, Z), Vector3(26, 46, Z), Vector3(38, 47, Z), Vector3(38.5, 85, Z)])
	_dry(false)
	shop = _pool(-40, -19, LEVEL_SHOP, 9.0, 10.0)
	bakery = _pool(-16, 4, 35.0, 16.0, 17.0)
	store = _pool(10, 30, 35.0, 8.0, 17.0)
	tower = _pool(TOWER.x, TOWER.y, TOWER_LOW, 60.0, 41.0)
	_bay()
	_front = HausFront.new(level.sea_low, ground)
	add_child(_front)
	_shell()
	_shop()
	_bakery()
	_store()
	_attic()
	_tower()
	_furnish()
	var zone := ViewZone.new(ViewZone.Kind.SIDE, Vector3(HOUSE.y - HOUSE.x, 66, 9), 22.0)
	zone.position = Vector3((HOUSE.x + HOUSE.y) / 2, 55, Z)
	add_child(zone)
	level.tipped.connect(_tipped)
	var first := rast(Vector3(-0.6, ground(-0.6, -978.0), -978), Vector3(-2, 31, -972), 0.35, Karte.LIQUID)
	first.near = 9.0
	first.wide = 60.0 # steht auf dem Grund und gilt für jeden, der darüber hinwegschwimmt
	rast(Vector3(-17.4, 34.4, BACK + 1.4), Vector3(-17.5, 34.4, Z), 0.0, Karte.SOLID)
	rast(Vector3(7, SILL, BACK + 1.4), Vector3(7, SILL, Z), 0.0, Karte.SOLID).near = 4.0
	rast(Vector3(31.2, ATTIC, BACK + 1.4), Vector3(31.0, ATTIC, Z), 0.0, Karte.SOLID).near = 4.0


## deep = so weit reicht die Wasserwand unter den Pegel; was unter dem Boden hängt, verdeckt der Sockel.
func _pool(x0: float, x1: float, y: float, air: float, deep: float) -> Meer:
	var m := Meer.room(Vector3(x1 - x0, deep, FRONT - BACK - 0.4), false, air)
	m.position = Vector3((x0 + x1) / 2, y, (FRONT + BACK) / 2)
	add_child(m)
	return m


## Im Haus ist kein großes Meer; solange Klecks drin ist, auch nicht davor, dort steht die Kamera.
func _dry(wide: bool) -> void:
	var list := level.sea_low.dry
	for i in range(list.size() - 1, -1, -1):
		if list[i].position.z < -1034.0 and list[i].position.z > -1036.0:
			list.remove_at(i)
	if wide:
		list.append(AABB(Vector3(HOUSE.x, 0, -1034.6), Vector3(HOUSE.y - HOUSE.x + 0.5, 120, 46)))
	else:
		list.append(AABB(Vector3(HOUSE.x, 0, -1034.6), Vector3(HOUSE.y - HOUSE.x, 120, -1025.9 + 1034.6)))


# --- Bucht vor dem Haus ---

static func ground(x: float, z: float) -> float:
	var d := Vector2(x - BAY.x, z - BAY.y).length() / BAY_R
	var r := Vector2(x - Karte.BOWL_LOW.x, z - Karte.BOWL_LOW.z).length() / Karte.BOWL_LOW_R
	var shell := Karte.LOW - 34.0 * (1.0 - pow(minf(r, 1.0), 10.0)) + 0.7 # der Sand liegt über der Schüssel, sonst scheint das Porzellan durch
	return maxf(GROUND - 0.6 + 1.0 * sin(x * 0.11) * sin(z * 0.13) * smoothstep(-1020.0, -1008.0, z) + 7.0 * smoothstep(0.72, 1.02, d) * smoothstep(-1015.0, -1000.0, z), minf(shell, Karte.LOW - 3.0))


func _bay() -> void:
	add_child(Grund.new(Rect2(-66, -1040, 136, 124), ground, Color(0.86, 0.72, 0.78), Color(0.45, 0.45, 0.75), 2.2))
	fern.add_child(Tortenwand.new(CLIFF, {"seed": 5}))
	# Garten: Korallen, Tang, ein versunkenes Café
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var sizes := {"saitentang": 5.5, "koralle_faecher": 3.2, "koralle_ast": 2.6, "koralle_roehre": 3.0, "kandis_gross": 3.6}
	for kind: String in sizes:
		var spots: Array[Transform3D] = []
		for i in 26:
			var a := rng.randf_range(0.5, TAU - 0.5)
			var r := BAY_R * rng.randf_range(0.5, 0.93)
			var x := BAY.x + sin(a) * r
			var z := BAY.y + cos(a) * r
			if z < -1016.0 or z < -1000.0 and absf(x) < 52.0 or absf(x + 14.0) < 10.0 and z < -970.0:
				continue
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * Teig.fit(kind, sizes[kind] * rng.randf_range(0.7, 1.3))), Vector3(x, ground(x, z) - 0.1, z)))
		Konfekt.scatter(self, kind, spots, {"sway": 0.5 if kind == "saitentang" else 0.0, "tints": [Color("#8e7bff"), Color("#ff7da6"), Color("#ffc46b"), Color("#5fd8d0")]})
	var plates: Array[Transform3D] = [] # Trittkekse führen vom Wasserfall zur Tür
	var trail := Curve3D.new()
	for q: Vector3 in [Vector3(-1, 0, -966), Vector3(-9, 0, -983), Vector3(-15.5, 0, -994), Vector3(-22, 0, -1005), Vector3(-28, 0, -1015.5), Vector3(-30, 0, -1024)]:
		trail.add_point(q)
	for i in int(trail.get_baked_length() / 2.7):
		var at := trail.sample_baked(1.0 + i * 2.7) + Vector3(0.8 * sin(i * 2.4), 0, 0.5 * cos(i * 1.7))
		plates.append(Transform3D(Basis.from_euler(Vector3(0.05 * sin(i * 3.1), i * 1.3, 0.05 * cos(i * 2.2))).scaled(Vector3.ONE * Teig.fit("stadt_keks", 2.7 + 0.5 * sin(i * 1.9))), Vector3(at.x, ground(at.x, at.z) - 0.02, at.z)))
	Konfekt.scatter(self, "stadt_keks", plates, {"glow": 0.1})
	for i in 4:
		var pos := Vector3([18.0, 30.0, 10.0, 26.0][i], 0, [-985.0, -996.0, -1003.0, -1010.0][i])
		pos.y = ground(pos.x, pos.z)
		var table := Spielerei.Wackel.new()
		table.position = pos
		table.reach = 2.0
		table.tall = 4.0
		table.sound = "glass"
		add_child(table)
		var set_ := Teig.Masse.new()
		set_.add(Zuckerstange.mesh(4.6, 0.16, 0.8), Transform3D.IDENTITY, Color(0, 0, 0, 0), Teig.ZUCKER)
		set_.add(Kit.pillow(0.85, 0.34, 0.15), Transform3D(Basis.IDENTITY, Vector3(0, -0.08, 0)), Teig.CREAM, Teig.GUSS)
		set_.add(Kit.pillow(1.3, 0.22, 0.1), Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0)), Teig.WAFER, Teig.WAFFEL)
		set_.add(Kit.lathe([Vector2(0.0, 0.9), Vector2(0.9, 0.62), Vector2(1.9, 0.1), Vector2(2.2, -0.25), Vector2(2.0, -0.12), Vector2(0.0, 0.6)] as Array[Vector2], 32, Vector2(8, 0.06)), Transform3D(Basis.IDENTITY, Vector3(0, 4.3, 0)), Color.from_hsv(0.9 + i * 0.13, 0.35, 0.95), Teig.GUSS)
		Teig.show(table.skin, set_.mesh())
		Konfekt.model(table.skin, ["toertchen", "macaron", "muffin", "donut"][i], Vector3(0, 1.45, 0), {"scale": Teig.fit("muffin", 0.9)})
	coins(Vector3(-3, 32, -978), Vector3(-22, 29.5, -1010), 7)
	coins(Vector3(-26, 29, -1016), Vector3(-30, 28.6, -1027), 4)
	add_child(Schwarm.new(path, level.sea_low))


# --- Rohbau ---

## Mauerwerk aus Biskuit mit Sahnefugen, dazu die feste Form. floor = oben begehbar.
func _cake(m: Teig.Masse, x0: float, x1: float, y0: float, y1: float, tones: Array, walk := false) -> void:
	var deep := FRONT - BACK + 0.8
	var z := (FRONT + BACK) / 2 + 0.2
	var n := maxi(roundi((y1 - y0) / 1.7), 1)
	var h := (y1 - y0) / n
	for i in n:
		var y := y0 + h * i
		m.add(Teig.brick(Vector3(x1 - x0, h * 0.84, deep), 0.08), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2, y + h * 0.42, z)), tones[i % tones.size()], Teig.BISKUIT)
		m.add(Teig.brick(Vector3(x1 - x0 + 0.24, h * 0.24, deep + 0.3), 0.3), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2, y + h * 0.92 - (0.06 if i == n - 1 else 0.0), z)), Teig.CREAM, Teig.SAHNE)
	if walk:
		add_child(HausTeile.Boden.new(Vector3((x0 + x1) / 2, y1, z), Vector3(x1 - x0, y1 - y0, deep)))
	else:
		wall(Vector3((x0 + x1) / 2, (y0 + y1) / 2, z), Vector3(x1 - x0, y1 - y0, deep), 0.0, Walkable.LAYER_SOLID)


## Rückwand mit gestreifter Tapete.
func _paper(m: Teig.Masse, x0: float, x1: float, y0: float, y1: float, a: Color, b: Color, stoff := Teig.BAISER) -> void:
	var n := maxi(roundi((x1 - x0) / 1.3), 1)
	var w := (x1 - x0) / n
	for i in n:
		m.add(Teig.brick(Vector3(w, y1 - y0, 0.6), 0.1), Transform3D(Basis.IDENTITY, Vector3(x0 + (i + 0.5) * w, (y0 + y1) / 2, BACK - 0.2 + 0.08 * (i % 2))), a if i % 2 else b, stoff)
	m.add(Teig.brick(Vector3(x1 - x0, 0.8, 0.9), 0.2), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2, y0 + 0.4, BACK)), Teig.COCOA, Teig.SCHOKO)


func _shell() -> void:
	var warm := [Color(1.0, 0.8, 0.5), Color(1.0, 0.66, 0.7)]
	var cold := [Color(0.68, 0.92, 0.82), Color(1.0, 0.86, 0.6)]
	var m := Teig.Masse.new()
	_cake(m, -42, 32, 22.3, GROUND, warm, true)
	for i in 4: # Sockel, vorn etwas vorgezogen
		m.add(Teig.brick(Vector3(76.6, 1.6, 10.4), 0.3), Transform3D(Basis.IDENTITY, Vector3(-5, 21.4 - i * 1.7, Z + 0.7)), [Teig.COCOA, Teig.CREAM][i % 2], [Teig.BISKUIT, Teig.SAHNE][i % 2])
	_cake(m, -42, -40, GROUND, 46, cold)
	_cake(m, -19, -16, GROUND, 34.4, cold, true)
	_cake(m, -19, -16, 39, 50, cold)
	_cake(m, -42, -16, 45, 47.5, warm) # Decke Laden
	_cake(m, 4, 10, GROUND, 29.2, cold, true)
	_cake(m, 4, 10, 32.8, SILL, cold, true)
	_cake(m, 9, 10, 29.2, 32.8, cold)
	_cake(m, 4, 10, 46.8, 54, cold)
	_cake(m, -16, 10, 50, 52.5, warm) # Decke Backstube
	_cake(m, 10, 22, ATTIC - 1.5, ATTIC, warm, true) # Boden Dachkammer
	_cake(m, 30, 32, ATTIC - 1.5, ATTIC, warm, true)
	_cake(m, 30, 32, GROUND, ATTIC - 1.5, cold)
	_cake(m, 30, 32, 50, 54, cold)
	_cake(m, 10, 32, 54, 56.5, warm)
	_cake(m, 32, 47, 40.0, 42.4, warm, true) # Turmboden
	for i in 13: # Turmsockel, verdeckt die Wasserwand
		m.add(Teig.brick(Vector3(15.6 + 0.3 * (i % 2), 1.8, 10.4), 0.35), Transform3D(Basis.IDENTITY, Vector3(39.6, 41.4 - i * 1.85, Z + 0.7)), [Color(0.93, 0.74, 0.5), Teig.CREAM, Color(0.6, 0.8, 0.76), Teig.CREAM][i % 4], [Teig.BISKUIT, Teig.SAHNE][i % 2])
	Teig.show(self, m.mesh())
	var p := Teig.Masse.new()
	_paper(p, -40, -19, GROUND, 45, Color(0.6, 0.84, 0.78), Color(0.95, 0.92, 0.84))
	_paper(p, -16, 4, GROUND, 50, Color(0.93, 0.66, 0.7), Color(0.98, 0.9, 0.84))
	_paper(p, -19, -16, 34, 39, Color(0.5, 0.4, 0.62), Color(0.56, 0.46, 0.68))
	_paper(p, 4, 10, 29, 47, Color(0.5, 0.4, 0.62), Color(0.56, 0.46, 0.68))
	_paper(p, 10, 30, GROUND, ATTIC, Color(0.72, 0.5, 0.28), Color(0.8, 0.58, 0.34), Teig.WAFFEL)
	_paper(p, 10, 32, ATTIC, 54, Color(0.58, 0.46, 0.74), Color(0.7, 0.6, 0.82))
	Teig.show(self, p.mesh())
	# Dächer: Zuckerguss, der herunterläuft, Tupfen und Kirschen
	var r := Teig.Masse.new()
	for roof: Array in [[-43.0, -15.4, 47.5, Color(1.0, 0.55, 0.68)], [-16.6, 10.6, 52.5, Color(0.55, 0.85, 0.8)], [9.4, 32.6, 56.5, Color(1.0, 0.55, 0.68)]]:
		var wide: float = roof[1] - roof[0]
		var mid: float = (roof[0] + roof[1]) / 2
		r.add(Teig.brick(Vector3(wide, 1.5, 9.6), 0.3), Transform3D(Basis.IDENTITY, Vector3(mid, roof[2] + 0.5, Z - 0.2)), roof[3], Teig.GUSS)
		r.sheet(8, int(wide * 5.0), func(k: int, j: int) -> Vector3: # Guss läuft in einem Stück über die Kante
			var x: float = roof[0] + wide * j / int(wide * 5.0)
			var drop := 0.35 + 2.2 * Tortenwand.nose(x, 1.9, mid)
			var row: Array = [[1.29, -1.6], [1.34, -0.5], [1.05, 0.1], [0.4, 0.32], [0.1 - drop * 0.45, 0.34], [0.1 - drop * 0.8, 0.42], [0.05 - drop, 0.36], [-0.05 - drop, 0.12], [0.1 - drop, -0.2]][k]
			return Vector3(x, roof[2] + row[0], HausFront.Z + 0.35 + row[1]), roof[3], Teig.GUSS, func(k: int, _j: int) -> float: return [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.9, 0.65, 0.5][k])
		var k := int(wide / 4.0)
		for i in k:
			var at := Vector3(roof[0] + (i + 0.5) * wide / k, roof[2] + 1.15, Z + 1.0)
			Konfekt.model(self, "sahne_tupfen", at, {"scale": Teig.fit("sahne_tupfen", 2.6)})
			if i % 2 == 0:
				Konfekt.model(self, "kirsche", at + Vector3.UP * 1.9, {"scale": Teig.fit("kirsche", 1.5)})
	Teig.show(self, r.mesh())
	# Unsichtbares Schaufensterglas, offen nur am Laden
	for part: Array in [[-42, -37, 21, 60], [-23, 47, 21, 100], [-37, -23, 34, 60]]:
		wall(Vector3((part[0] + part[1]) / 2.0, (part[2] + part[3]) / 2.0, FRONT + 0.9), Vector3(part[1] - part[0], part[3] - part[2], 0.6), 0.0, Walkable.LAYER_SOLID)
	for lamp: Array in [[-30, 41.5, 0], [-6, 46.5, 1], [7, 45.6, 1], [20, 41, 2], [20, 51.5, 3], [38.5, 52, 4], [38.5, 66, 4], [38.5, 78, 4]]:
		_lamp(Vector3(lamp[0], lamp[1], Z + 0.6), lamp[2])


func _lamp(pos: Vector3, room: int) -> void:
	var swing := Spielerei.Wackel.new()
	swing.position = pos
	swing.sound = ""
	swing.reach = 1.4
	add_child(swing)
	var m := Teig.Masse.new()
	m.add(Kit.cyl(0.05, 0.05, 3.0), Transform3D(Basis.IDENTITY, Vector3(0, 2.0, 0)), Color(0.9, 0.65, 0.3), Teig.METALL)
	m.add(Kit.lathe([Vector2(0.0, 0.75), Vector2(0.35, 0.7), Vector2(0.95, 0.05), Vector2(1.0, -0.05), Vector2(0.8, 0.02), Vector2(0.0, 0.5)] as Array[Vector2], 28), Transform3D.IDENTITY, Color(1.0, 0.6, 0.35), Teig.GUMMI)
	Teig.show(swing.skin, m.mesh())
	var bulb := Teig.part(swing.skin, Kit.sphere(0.34), Color(1.0, 0.86, 0.55), Teig.LICHT, Vector3.ZERO, {"glow": 1.0, "shadow": false})
	bulb.visible = false
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, -0.8, 2.2)
	light.light_color = Color(1.0, 0.77, 0.45)
	light.light_energy = 0.0
	light.omni_range = 17.0
	light.omni_attenuation = 0.8
	add_child(light)
	_lamps.append({"room": room, "light": light, "bulb": bulb, "on": false})


func _light_up(room: int) -> void:
	for l in _lamps:
		if l.room == room and not l.on:
			l.on = true
			(l.bulb as Node3D).visible = true
			Sfx.at("tack", (l.light as Node3D).global_position, 1.2, -6.0)
			var t := create_tween()
			t.tween_property(l.light, "light_energy", 5.0, 0.12)
			t.tween_property(l.light, "light_energy", 1.2, 0.1)
			t.tween_property(l.light, "light_energy", 3.6, 0.35)


# --- Einrichtung ---

func _put(kind: String, x: float, y: float, size: float, turn := 0.0, z := 1.1) -> void:
	if not _deco.has(kind):
		_deco[kind] = [] as Array[Transform3D]
	(_deco[kind] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * Teig.fit(kind, size)), Vector3(x, y, BACK + z)))


## Wandbrett mit Sahnekante auf Konsolen, darauf der Reihe nach, was in goods steht.
func _board(m: Teig.Masse, x0: float, x1: float, y: float, goods: Array, size: float) -> void:
	m.add(Teig.brick(Vector3(x1 - x0, 0.32, 1.7), 0.12), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2, y, BACK + 1.0)), Teig.WAFER, Teig.WAFFEL)
	var rim := PackedVector3Array()
	for i in int((x1 - x0) * 4.0) + 1:
		rim.append(Vector3(x0 + 0.1 + i * 0.25 * (x1 - x0 - 0.2) / (x1 - x0), y + 0.02 + 0.06 * absf(sin(i * PI / 4.0)), BACK + 1.86))
	m.add(Kit.tube(rim, 0.15, 8), Transform3D.IDENTITY, Teig.CREAM, Teig.SAHNE)
	for x: float in [x0 + 0.7, x1 - 0.7]:
		m.add(Teig.brick(Vector3(0.28, 0.9, 1.0), 0.13), Transform3D(Basis.IDENTITY, Vector3(x, y - 0.55, BACK + 0.65)), Teig.COCOA, Teig.SCHOKO)
	var n := int((x1 - x0) / (size * 1.12))
	for i in n:
		var kind: String = goods[i % goods.size()]
		_put(kind, x0 + (i + 0.5) * (x1 - x0) / n, y + 0.16, size * (1.0 + 0.12 * sin(i * 2.7)), 0.5 * sin(i * 1.9))


## Täfelung unten an der Wand, Zierleiste oben, dazwischen bleibt die Tapete.
func _panel(m: Teig.Masse, x0: float, x1: float, y0: float, y1: float, tone: Color, high := 3.4) -> void:
	var n := roundi((x1 - x0) / 1.9)
	var w := (x1 - x0) / n
	for i in n:
		m.add(Teig.brick(Vector3(w * 0.96, high, 0.4), 0.12), Transform3D(Basis.IDENTITY, Vector3(x0 + (i + 0.5) * w, y0 + 0.6 + high / 2, BACK + 0.2)), tone, Teig.GUSS)
		m.add(Teig.brick(Vector3(w * 0.62, high * 0.68, 0.2), 0.1), Transform3D(Basis.IDENTITY, Vector3(x0 + (i + 0.5) * w, y0 + 0.65 + high / 2, BACK + 0.42)), tone.lightened(0.28), Teig.GUSS)
	m.add(Teig.brick(Vector3(x1 - x0, 0.36, 0.75), 0.16), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2, y0 + 0.7 + high, BACK + 0.35)), Teig.CREAM, Teig.GUSS)
	var trim := PackedVector3Array() # Sahnestuck unter der Decke
	for i in int((x1 - x0) * 3.0) + 1:
		trim.append(Vector3(x0 + i / 3.0, y1 - 0.45 - 0.16 * absf(sin(i * PI / 5.0)), BACK + 0.45))
	m.add(Kit.tube(trim, 0.34, 9), Transform3D.IDENTITY, Teig.CREAM, Teig.SAHNE)


## Wimpelkette unter der Decke.
func _bunting(m: Teig.Masse, from: Vector3, to: Vector3, sag: float) -> void:
	var rope := PackedVector3Array()
	var n := int(from.distance_to(to) / 1.15)
	for i in n + 1:
		var t := float(i) / n
		rope.append(from.lerp(to, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	m.add(Kit.tube(rope, 0.06, 5), Transform3D.IDENTITY, Teig.CREAM, Teig.ZUCKER)
	for i in n:
		var a := rope[i].lerp(rope[i + 1], 0.12)
		var b := rope[i].lerp(rope[i + 1], 0.88)
		m.sheet(2, 1, func(k: int, j: int) -> Vector3: return a.lerp(b, k / 2.0) if j == 0 else (a + b) / 2 + Vector3(0.12 * (k - 1), -1.05, 0.06), [Color(1, 0.36, 0.48), Color(1, 0.82, 0.3), Color(0.35, 0.8, 0.78), Color(0.68, 0.54, 1.0)][i % 4], Teig.GUSS)


## Was die Zimmer bewohnt macht. Alles steht an der Rückwand, hinter der Spielebene, und hat keine Kollision.
func _furnish() -> void:
	var m := Teig.Masse.new()
	var light := Teig.Masse.new()
	# Laden
	_panel(m, -40, -19, GROUND, 45, Color(0.98, 0.7, 0.74))
	_board(m, -39.6, -29.6, 30.4, ["stadt_glas"], 1.5)
	_board(m, -39.6, -29.6, 33.2, ["stadt_brot", "stadt_brezel", "stadt_brot", "stadt_glas"], 1.5)
	_board(m, -39.6, -27.6, 41.4, ["toertchen", "macaron", "muffin", "donut"], 1.35)
	for i in 3:
		_put(["stadt_glas", "toertchen", "stadt_glas"][i], -38.4 + i * 2.7, GROUND + 2.7, [1.7, 1.5, 1.4][i], 0.3 * i, 1.6)
	_put("stadt_bild", -21.3, 41.0, 2.8, 0.0, 0.2)
	_put("stadt_kiste", -21.4, GROUND, 2.6, -0.2, 1.7)
	_put("stadt_sack", -28.4, GROUND, 2.4, 0.25, 1.4)
	_bunting(m, Vector3(-39.8, 44.6, BACK + 1.9), Vector3(-25.8, 44.7, BACK + 1.9), 0.8)
	# Backstube
	_panel(m, -16, 4, GROUND, 50, Color(0.62, 0.8, 0.78))
	_board(m, -6.4, 3.4, 37.6, ["muffin", "loeffelbiskuit", "toertchen"], 1.5)
	_put("stadt_sack", -5.6, GROUND, 2.7, 0.2, 1.5)
	_put("stadt_sack", -3.4, GROUND, 2.4, -0.3, 1.3)
	_put("stadt_kiste", 1.8, GROUND, 2.8, 0.15, 1.8)
	_board(m, -7.4, 3.4, 42.6, ["stadt_rolle", "stadt_glas", "stadt_brot"], 1.7)
	m.add(Kit.cyl(0.1, 0.1, 10.4), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-2, 48.6, BACK + 0.9)), Color(1.0, 0.8, 0.4), Teig.METALL) # Stange mit Kupferpfannen
	for i in 6:
		_put("stadt_pfanne", -6.6 + i * 1.8, 48.5, [2.6, 2.1, 2.9, 2.0, 2.5, 2.2][i], 0.0, 0.85)
	# Lager
	_panel(m, 10, 30, GROUND, ATTIC - 1.4, Color(0.78, 0.5, 0.36), 2.6)
	for i in 7:
		_put("stadt_sack", 11.6 + (i % 4) * 2.0 + 1.0 * (i / 4), GROUND + 1.75 * (i / 4), 2.5 + 0.2 * sin(i * 2.0), 0.35 * sin(i * 3.1), 1.4)
	for i in 3:
		_put("stadt_kiste", [21.2, 24.2, 22.6][i], GROUND + [0.0, 0.0, 1.95][i], 2.9, [0.1, -0.15, 0.05][i], 1.6)
	_board(m, 23.4, 29.6, 31.4, ["stadt_glas", "stadt_brot"], 1.6)
	_board(m, 23.4, 29.6, 35.0, ["stadt_brezel", "stadt_glas"], 1.6)
	_board(m, 11.0, 23.0, 38.8, ["stadt_glas", "stadt_rolle", "stadt_glas", "loeffelbiskuit"], 1.6)
	# Durchgang und Dachkammer
	_put("stadt_bild", 7.0, 44.6, 2.4, 0.0, 0.2)
	_panel(m, 10, 32, ATTIC, 54, Color(0.74, 0.62, 0.9), 1.7)
	HausFront.window(m, light, Vector3(16.6, 48.0, BACK + 0.35), 3.4, 4.4, Color(0.5, 0.72, 1.0))
	HausFront.window(m, light, Vector3(25.6, 48.0, BACK + 0.35), 3.4, 4.4, Color(0.5, 0.72, 1.0))
	_put("stadt_truhe", 23.2, ATTIC, 3.0, 0.15, 1.6)
	_put("stadt_kiste", 26.6, ATTIC, 2.5, -0.25, 1.6)
	_put("stadt_brezel", 26.6, ATTIC + 1.55, 1.4, 0.4, 1.6)
	_put("stadt_sack", 29.2, ATTIC, 2.3, 0.3, 1.4)
	_put("stadt_bild", 21.1, 49.6, 2.6, 0.0, 0.2)
	_put("stadt_glas", 14.4, ATTIC, 1.7, 0.0, 1.5)
	_bunting(m, Vector3(10.2, 53.6, BACK + 1.9), Vector3(31.0, 53.6, BACK + 1.9), 1.0)
	Teig.show(self, m.mesh())
	Teig.show(self, light.mesh(), Vector3.ZERO, {"glow": 0.7, "shadow": false})
	for kind: String in _deco:
		Konfekt.scatter(self, kind, _deco[kind], {"tints": {"stadt_glas": [Color("#ff6a9a"), Color("#ffc93c"), Color("#5fd8b0"), Color("#8fb8ff")], "stadt_bild": [Color("#8fd8d0"), Color("#ffd9a0"), Color("#c9b0ff")], "macaron": [Color("#ff8fb0"), Color("#8fd8c8"), Color("#ffd36b")]}.get(kind, []), "shadow": true})


# --- Laden ---

func _prop(kind: String, pos: Vector3, size: float, turn := 0.0) -> void:
	Konfekt.model(self, kind, pos, {"scale": Teig.fit(kind, size), "turn": turn})


func _dish(x: float, y: float, m: Teig.Masse) -> void:
	m.add(Kit.lathe([Vector2(0.0, 0.05), Vector2(1.0, 0.08), Vector2(1.75, 0.5), Vector2(1.9, 0.55), Vector2(1.85, 0.4), Vector2(1.1, -0.1), Vector2(0.0, -0.1)] as Array[Vector2], 40), Transform3D(Basis.IDENTITY, Vector3(x, y + 0.05, Z)), Color(0.95, 0.97, 1.0), Teig.PORZELLAN)


## Rezeptkarte an der Rückwand.
func _card(at: Vector3, frames: Array) -> void:
	var card := Rezept.new(frames)
	card.position = Vector3(at.x, at.y, BACK + 0.45)
	add_child(card)


func _berry(sea: Meer, x: float, y: float, range_x: Vector2, dish: float) -> HausTeile.Beere:
	var b := HausTeile.Beere.new(sea)
	b.position = Vector3(x, y + HausTeile.Beere.R, Z)
	b.ground = y
	b.range_x = range_x
	b.dish = dish
	add_child(b)
	berries.append(b)
	return b


func _shop() -> void:
	var m := Teig.Masse.new()
	_dish(-24.5, GROUND, m)
	_card(Vector3(-33.4, 38.0, 0), [
		{"level": 0.55, "berry": Vector2(0.62, 0.13), "bell": Vector2(0.62, 0.88), "klecks": Vector2(0.27, 0.32)},
		{"solid": true, "level": 0.55, "berry": Vector2(0.62, 0.7), "shot": true, "bell": Vector2(0.62, 0.9), "klecks": Vector2(0.24, 0.66)},
		{"solid": true, "level": 0.55, "bell": Vector2(0.4, 0.9), "door": Vector2(0.86, 0.56), "open": true, "klecks": Vector2(0.2, 0.66), "arrows": [[Vector2(0.38, 0.66), Vector2(0.68, 0.66)]]}])
	m.add(Teig.brick(Vector3(7, 2.4, 1.8), 0.1), Transform3D(Basis.IDENTITY, Vector3(-35.6, GROUND + 1.2, BACK + 1.6)), Color(0.9, 0.55, 0.62), Teig.GUSS) # Theke
	m.add(Teig.brick(Vector3(7.6, 0.4, 2.3), 0.2), Transform3D(Basis.IDENTITY, Vector3(-35.6, GROUND + 2.5, BACK + 1.6)), Teig.CREAM, Teig.GUSS)
	for i in 7: # Felder und Guss an der Theke
		m.add(Teig.brick(Vector3(0.78, 1.5, 0.2), 0.12), Transform3D(Basis.IDENTITY, Vector3(-38.6 + i, GROUND + 1.0, BACK + 2.52)), Teig.CREAM if i % 2 else Color(1.0, 0.74, 0.78), Teig.GUSS)
	m.sheet(4, 72, func(k: int, j: int) -> Vector3:
		var x := -39.4 + 7.6 * j / 72.0
		var drop := 0.15 + 0.55 * Tortenwand.nose(x, 0.95, 4.0)
		return Vector3(x, GROUND + [2.6, 2.4, 2.35 - drop * 0.7, 2.3 - drop, 2.35 - drop][k], BACK + [2.78, 2.84, 2.82, 2.78, 2.6][k]), Color(1.0, 0.5, 0.62), Teig.GUSS, Callable(), true)
	Teig.show(self, m.mesh())
	door = HausTeile.Rollo.new(4.6)
	door.position = Vector3(-18.6, 34.4, Z)
	add_child(door)
	var bell := Spielerei.Wackel.new()
	bell.position = Vector3(-24.5, 42.6, Z)
	bell.sound = ""
	bell.stiff = 90.0
	add_child(bell)
	var g := Teig.Masse.new()
	g.add(Kit.lathe([Vector2(0.0, 1.5), Vector2(0.5, 1.4), Vector2(0.85, 0.7), Vector2(1.45, -0.2), Vector2(1.5, -0.4), Vector2(1.25, -0.35), Vector2(0.0, 1.1)] as Array[Vector2], 40), Transform3D.IDENTITY, Color(1.0, 0.78, 0.25), Teig.METALL)
	g.add(Kit.sphere(0.35), Transform3D(Basis.IDENTITY, Vector3(0, -0.45, 0)), Color(0.9, 0.6, 0.2), Teig.METALL)
	Teig.show(bell.skin, g.mesh())
	var b := _berry(shop, -24.5, GROUND, Vector2(-26.7, -22.3), -24.5)
	b.power = 1.0
	b.targets.append({"at": Vector3(-24.5, 42.0, Z), "r": 2.4, "hit": func() -> void:
		bell.poke(bell.global_position + Vector3.LEFT, 1.0)
		Sfx.play("gong", 1.7, -3.0)
		Kit.ring(self, bell.global_position, Color(1, 0.9, 0.5), 7.0, 0.8)
		Kit.confetti(self, bell.global_position, 30)
		door.set_open(true)
		_solved()})
	# Tortenkarussell: dreht sich bei einem Stoß und verstreut Taler
	var stand := Karussell.new()
	stand.position = Vector3(-33.5, GROUND, Z - 0.6)
	add_child(stand)
	level.total += 8
	stand.spun.connect(func() -> void: spill(stand.position + Vector3.UP * 4.5, 8))
	coins(Vector3(-24.5, 27.5, Z), Vector3(-24.5, 39.5, Z), 5) # zeigen, wohin die Beere fliegt
	coins(Vector3(-21, 35.2, Z), Vector3(-17.5, 35.2, Z), 2)


class Karussell extends Node3D:
	signal spun
	var _v := 0.4
	var _used := false
	var _top := Node3D.new()

	func _ready() -> void:
		add_to_group("pulse")
		add_to_group("hittable")
		add_child(_top)
		var m := Teig.Masse.new()
		for i in 3:
			var r := 2.3 - i * 0.65
			m.add(Kit.pillow(r, 0.25, 0.1), Transform3D(Basis.IDENTITY, Vector3(0, 0.6 + i * 1.5, 0)), Color(0.95, 0.97, 1.0), Teig.PORZELLAN)
			m.add(Kit.cyl(0.14, 0.2, 1.5), Transform3D(Basis.IDENTITY, Vector3(0, 1.3 + i * 1.5, 0)), Color(1.0, 0.8, 0.35), Teig.METALL)
			for k in 7 - i * 2:
				var a := TAU * k / (7 - i * 2)
				Konfekt.model(_top, ["toertchen", "macaron", "muffin"][(i + k) % 3], Vector3(cos(a) * (r - 0.55), 0.78 + i * 1.5, sin(a) * (r - 0.55)), {"scale": Teig.fit("muffin", 0.8)})
		Teig.show(_top, m.mesh())
		Konfekt.model(_top, "kirsche", Vector3(0, 5.0, 0), {"scale": Teig.fit("kirsche", 1.1)})

	func pulsed(from: Vector3, _strength: float) -> void:
		if from.distance_to(global_position) < 11.0:
			whirled(from)

	func whirled(_from: Vector3) -> void:
		_v = 14.0
		Sfx.at("whistle", global_position, 1.1, -8.0)
		if not _used:
			_used = true
			spun.emit()

	func _physics_process(delta: float) -> void:
		_v = lerpf(_v, 0.4, 1.0 - exp(-0.7 * delta))
		_top.rotation.y += _v * delta


# --- Backstube ---

func _bakery() -> void:
	var m := Teig.Masse.new()
	_card(Vector3(-2.8, 33.6, 0), [
		{"level": 0.25, "klecks": Vector2(0.3, 0.2), "door": Vector2(0.84, 0.66), "arrows": [[Vector2(0.55, 0.36), Vector2(0.55, 0.66)]]},
		{"level": 0.64, "klecks": Vector2(0.3, 0.52), "door": Vector2(0.84, 0.66)},
		{"solid": true, "level": 0.64, "klecks": Vector2(0.24, 0.75), "door": Vector2(0.84, 0.66), "open": true, "arrows": [[Vector2(0.42, 0.75), Vector2(0.66, 0.75)]]}])
	for i in 13: # Flutmarke rundum
		m.add(Teig.brick(Vector3(0.9, 0.22, 0.3), 0.3), Transform3D(Basis.IDENTITY, Vector3(-15.2 + i * 1.55, TIDE.y, BACK + 0.35)), Color(0.35, 0.75, 1.0), Teig.LICHT)
	Konfekt.model(self, "stadt_ofen", Vector3(-11, GROUND, BACK + 0.15))
	m.add(Kit.cyl(0.55, 0.55, 15.0), Transform3D(Basis.IDENTITY, Vector3(-9.6, 43.4, BACK + 1.25)), Color(0.94, 0.54, 0.31), Teig.METALL) # Ofenrohr bis zur Decke
	var heat := OmniLight3D.new()
	heat.position = Vector3(-11, GROUND + 2.6, BACK + 4.6)
	heat.light_color = Color(1.0, 0.55, 0.25)
	heat.light_energy = 2.4
	heat.omni_range = 8.0
	add_child(heat)
	Teig.show(self, m.mesh())
	# Kuckucksuhr meldet die Flut
	Konfekt.model(self, "stadt_uhr", Vector3(-12.6, 45.9, BACK + 0.15))
	_cuckoo = Node3D.new()
	_cuckoo.position = Vector3(-12.6, 47.0, BACK + 0.6)
	add_child(_cuckoo)
	Teig.part(_cuckoo, Kit.sphere(0.42), Color(1, 0.85, 0.25), Teig.GUMMI)
	Teig.part(_cuckoo, Kit.cyl(0.0, 0.16, 0.45), Color(1, 0.45, 0.1), Teig.ZUCKER, Vector3(0, -0.05, 0.5)).rotation.x = PI / 2
	for at: Vector3 in [Vector3(-14.2, GROUND + 1.3, Z), Vector3(1.6, GROUND + 1.3, Z), Vector3(-4, GROUND + 1.3, Z)]:
		var s := DiveThings.Spikes.new()
		s.position = at
		add_child(s)
	coins(Vector3(-8, 28, Z), Vector3(0, 28, Z), 4)
	coins(Vector3(1.5, 39, Z), Vector3(5, 43.2, Z), 4)
	# Versteck 4: Krümelwand auf Höhe der Ebbe
	_crumbs = Kruemelwand.new()
	_crumbs.position = Vector3(4.5, 30.8, Z)
	add_child(_crumbs)
	konditor(3, Vector3(7.4, 29.3, Z))


## Bröselige Stelle in der Mauer: Der Schneebesen zerlegt sie.
class Kruemelwand extends Node3D:
	var _shape: CollisionShape3D

	func _ready() -> void:
		add_to_group("hittable")
		add_to_group("pulse")
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var spots: Array[Transform3D] = [] # lose geschichtete Tortenstücke, dazwischen Krümel
		for row in 3:
			for k in 6:
				var turn := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), PI / 2 * (rng.randi() % 4) + rng.randf_range(-0.4, 0.4), rng.randf_range(-0.3, 0.3)))
				spots.append(Transform3D(turn.scaled(Vector3.ONE * rng.randf_range(0.95, 1.2)), Vector3(rng.randf_range(-0.15, 0.15), -1.05 + row * 1.12, -3.0 + k * 1.25 + 0.5 * (row % 2) - 0.2)))
		for i in 30:
			spots.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU).scaled(Vector3.ONE * rng.randf_range(0.16, 0.4)), Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-1.55, -1.3) if i % 3 else rng.randf_range(-0.5, 1.6), rng.randf_range(-3.2, 3.4))))
		Konfekt.scatter(self, "stadt_brocken", spots)
		var body := StaticBody3D.new()
		body.collision_layer = Walkable.LAYER_SOLID
		_shape = CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.0, 3.6, 7.4)
		_shape.shape = box
		_shape.position.y = 0.2
		body.add_child(_shape)
		add_child(body)

	func pulsed(from: Vector3, _strength: float) -> void: # rieselt: Hier ist etwas
		if from.distance_to(global_position) < 12.0:
			Kit.burst(get_parent(), global_position + Vector3(-0.8, 0, 0), Color(0.95, 0.8, 0.55), 14, 3.0, 0.16)
			Sfx.at("crumble", global_position, 1.5, -12.0)

	func whirled(_from: Vector3) -> void:
		Kit.burst(get_parent(), global_position, Color(0.95, 0.8, 0.55), 60, 9.0, 0.3)
		Sfx.at("crumble", global_position, 1.0, 0.0)
		Juice.freeze(0.05)
		queue_free()


# --- Lager und Dachkammer ---

func _store() -> void:
	var m := Teig.Masse.new()
	_card(Vector3(17.2, 34.6, 0), [
		{"level": 0.35, "klecks": Vector2(0.16, 0.18), "rings": true, "berry": Vector2(0.55, 0.13), "dish": 0.84, "wall": true},
		{"level": 0.74, "berry": Vector2(0.55, 0.15), "dish": 0.55, "wall": true, "arrows": [[Vector2(0.2, 0.3), Vector2(0.2, 0.68)]]},
		{"solid": true, "level": 0.74, "berry": Vector2(0.5, 0.84), "shot": true, "wall": true, "bang": Vector2(0.5, 0.86)}])
	_dish(LID.x, GROUND, m)
	for i in 13:
		m.add(Teig.brick(Vector3(0.9, 0.22, 0.3), 0.3), Transform3D(Basis.IDENTITY, Vector3(10.8 + i * 1.55, TIDE.y, BACK + 0.35)), Color(0.35, 0.75, 1.0), Teig.LICHT)
	for step: Array in STEPS:
		m.add(Teig.brick(Vector3(step[1] - step[0], 0.5, 6.8), 0.12), Transform3D(Basis.IDENTITY, Vector3((step[0] + step[1]) / 2, step[2] - 0.25, Z)), Teig.WAFER, Teig.WAFFEL)
		add_child(HausTeile.Boden.new(Vector3((step[0] + step[1]) / 2, step[2], Z), Vector3(step[1] - step[0], 0.5, 7.0)))
	Teig.show(self, m.mesh())
	var lid := HausTeile.Deckel.new(Vector3(6.5, 1.4, 7.4))
	lid.position = Vector3(LID.x, LID.y, Z)
	add_child(lid)
	lids.append(lid)
	var b := _berry(store, 15.0, GROUND, Vector2(13.2, LID.x + 2.8), LID.x) # links bleibt immer Platz, um dahinter zu kommen
	b.targets.append({"at": Vector3(LID.x, LID.y - 0.6, Z), "r": 3.0, "hit": func() -> void:
		lid.smash()
		_solved()})
	coins(Vector3(17, 26, Z), Vector3(22, 26, Z), 3)
	coins(Vector3(LID.x, 30, Z), Vector3(LID.x, 43, Z), 4)


func _attic() -> void:
	var keys: Array[HausTeile.Taste] = []
	for i in 8:
		var k := HausTeile.Taste.new(i)
		k.position = Vector3(12.2 + i * 1.12, ATTIC, Z)
		add_child(k)
		keys.append(k)
		k.played.connect(func(nr: int) -> void:
			_tune = _tune + 1 if nr == _tune else 1 if nr == 0 else 0
			if _tune == 8:
				_tune = -99
				Music.jingle("becken_raetsel")
				spill(Vector3(18, 47, Z), 10))
	level.total += 10
	var horn := Spielerei.Wackel.new() # Grammofon
	horn.position = Vector3(11.4, ATTIC, BACK + 2.4)
	horn.reach = 2.4
	add_child(horn)
	var m := Teig.Masse.new()
	m.add(Teig.brick(Vector3(2.0, 1.2, 1.8), 0.12), Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0)), Teig.COCOA, Teig.KEKS)
	m.add(Kit.pillow(0.8, 0.12, 0.05), Transform3D(Basis.IDENTITY, Vector3(0, 1.28, 0)), Teig.DARK, Teig.SCHOKO)
	m.add(Kit.lathe([Vector2(0.12, 0.0), Vector2(0.18, 0.8), Vector2(0.45, 1.5), Vector2(1.3, 2.1), Vector2(1.4, 2.15), Vector2(0.4, 1.4), Vector2(0.05, 0.0)] as Array[Vector2], 40, Vector2(9, 0.05)), Transform3D(Basis(Vector3.BACK, -0.7), Vector3(-0.4, 1.3, 0)), Color(1.0, 0.75, 0.3), Teig.METALL)
	Teig.show(horn.skin, m.mesh())
	horn.poked.connect(func(_s: float) -> void:
		Music.excite(8.0)
		Kit.confetti(self, horn.global_position + Vector3.UP * 2.5, 16))
	# Große Uhr außen am Giebel zeigt Ebbe und Flut
	var face := Node3D.new()
	face.position = Vector3(20, 61.2, FRONT + 0.2)
	add_child(face)
	var c := Teig.Masse.new()
	c.add(Kit.pillow(3.9, 1.0, 0.4), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Color(1.0, 0.6, 0.7), Teig.GUSS)
	c.add(Kit.pillow(3.2, 0.5, 0.2), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 0.5)), Teig.CREAM, Teig.GUSS)
	for i in 12:
		c.add(Kit.sphere(0.28), Transform3D(Basis.IDENTITY, Vector3(sin(TAU * i / 12) * 2.6, cos(TAU * i / 12) * 2.6, 0.75)), Color(0.95, 0.25, 0.4), Teig.GUMMI)
	Teig.show(face, c.mesh())
	for i in 2:
		var hand := Node3D.new()
		hand.position.z = 0.85 + i * 0.1
		face.add_child(hand)
		Teig.part(hand, Kit.pillow(0.5, 1.0, 0.2), Teig.COCOA, Teig.SCHOKO, Vector3(0, 1.0 - i * 0.3, 0)).scale = Vector3(0.35, 2.4 - i * 0.8, 0.2)
		_hands.append(hand)


# --- Turm: eine Limonadenflasche mit Uhrwerk ---

func _tower() -> void:
	var glass := Color(0.35, 0.72, 0.52)
	var m := Teig.Masse.new()
	var mid := (TOWER.x + TOWER.y) / 2
	var deep := 8.4
	var walls := [[31.0, 32.0, 54.0, 80.0], [45.0, 46.2, 44.0, 80.0]]
	for w: Array in walls:
		wall(Vector3((w[0] + w[1]) / 2, (w[2] + w[3]) / 2, Z), Vector3(w[1] - w[0], w[3] - w[2], deep), 0.0, Walkable.LAYER_SOLID)
	for side: float in [-1.0, 1.0]: # Schultern und Hals
		for i in 8:
			var a := i / 7.0
			var x := lerpf(6.9, 2.7, smoothstep(0.0, 1.0, a))
			var y := 80.0 + 6.0 * a
			wall(Vector3(mid + side * (x + 0.3), y, Z), Vector3(1.7, 1.2, deep), 0.0, Walkable.LAYER_SOLID)
		var line := PackedVector3Array() # Wand, Schulter und Hals aus einem Guss
		var shine := PackedVector3Array()
		for i in 61:
			var y := lerpf(54.0 if side < 0.0 else 44.0, 74.0, i / 20.0) if i < 20 else lerpf(74.0, 91.0, (i - 20) / 40.0)
			var at := Vector3(mid + side * lerpf(7.05, 2.75, smoothstep(79.0, 86.5, y)), y, Z)
			line.append(at)
			if y > 58.0 and y < 86.0:
				shine.append(at + Vector3(side * -0.1, 0, deep / 2 + 0.02))
		HausTeile.band(m, line, 1.15, deep, glass, Teig.GUMMI, 0.35, 0.35)
		m.add(Kit.tube(shine, 0.11, 6), Transform3D.IDENTITY, Color(0.86, 1.0, 0.92), Teig.GUSS) # Glanzkante
		m.add(Teig.brick(Vector3(1.6, 1.0, deep * 0.8), 0.3), Transform3D(Basis.IDENTITY, Vector3(mid + side * 2.7, 91, Z)), Color(1.0, 0.8, 0.35), Teig.METALL)
		wall(Vector3(mid + side * 2.7, 88.5, Z), Vector3(1.1, 6.0, deep), 0.0, Walkable.LAYER_SOLID)
	for y: float in [53.5, 74.0]: # Lager der Zahnräder: schließen den Spalt zur Wand
		for side: float in [-1.0, 1.0]:
			m.add(Teig.brick(Vector3(1.0, 3.4, deep), 0.25), Transform3D(Basis.IDENTITY, Vector3(mid + side * 6.1, y, Z)), Color(1.0, 0.78, 0.3), Teig.METALL)
	Teig.show(self, m.mesh())
	var p := Teig.Masse.new()
	_paper(p, TOWER.x, TOWER.y, 42.4, 86, Color(0.22, 0.42, 0.42), Color(0.27, 0.5, 0.47), Teig.GUMMI)
	for i in 5: # stehende Uhrwerke als Zierde
		var at := Vector3(TOWER.x + 2.0 + (i * 4.7) - 9.0 * int(i > 2), 50.0 + i * 7.0, BACK + 0.5)
		var r := 1.5 + 0.6 * (i % 3)
		var wheel := Konfekt.model(self, "stadt_zahnrad", at + Vector3.BACK * 0.15, {"scale": r * 1.15})
		_wheels.append(wheel)
	Teig.show(self, p.mesh())
	gate = HausTeile.Rollo.new(5.5)
	gate.position = Vector3(31.6, ATTIC, Z)
	add_child(gate)
	gate.set_open(true, true)
	for w: Array in [[53.5, 0.36, 3], [74.0, -0.42, 2]]:
		var wheel := HausTeile.Zahnrad.new(tower, 5.0, w[1], w[2])
		wheel.position = Vector3(mid, w[0], Z)
		add_child(wheel)
	var lid := HausTeile.Deckel.new(Vector3(13.0, 1.4, 7.6))
	lid.position = Vector3(mid, TOWER_LID + 0.7, Z)
	add_child(lid)
	lids.append(lid)
	var shelf := Teig.Masse.new() # Schale mit Beere unter der Decke
	_dish(mid, 60.4, shelf)
	for side: float in [-1.0, 1.0]:
		shelf.add(Kit.cyl(0.12, 0.12, 5.4), Transform3D(Basis(Vector3.BACK, side * 0.38), Vector3(mid + side * 2.7, 63.0, Z)), Color(1.0, 0.8, 0.4), Teig.METALL)
	Teig.show(self, shelf.mesh())
	wall(Vector3(mid, 60.2, Z), Vector3(3.2, 0.5, 4.0), 0.0, Walkable.LAYER_SOLID)
	var b := _berry(tower, mid, 60.4, Vector2(mid - 1.5, mid + 1.5), mid)
	b.power = 1.6
	b.targets.append({"at": Vector3(mid, TOWER_LID, Z), "r": 4.0, "hit": func() -> void:
		lid.smash()
		_solved()})
	_cork = Node3D.new()
	_cork.position = Vector3(mid, 90.2, Z)
	add_child(_cork)
	var c := Teig.Masse.new()
	c.add(Kit.lathe([Vector2(0.0, 3.2), Vector2(1.9, 3.1), Vector2(2.4, 2.6), Vector2(2.3, 1.2), Vector2(1.8, 0.9), Vector2(1.9, -1.8), Vector2(0.0, -1.9)] as Array[Vector2], 40), Transform3D.IDENTITY, Color(0.85, 0.65, 0.42), Teig.KEKS)
	c.add(Kit.pillow(2.0, 0.3, 0.12), Transform3D(Basis.IDENTITY, Vector3(0, 3.2, 0)), Color(1.0, 0.8, 0.35), Teig.METALL)
	Teig.show(_cork, c.mesh())
	# Schaum von unten
	_foam = Node3D.new()
	_foam.visible = false
	add_child(_foam)
	var s := Teig.Masse.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 170:
		s.add(Kit.sphere(1.0), Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.35, 1.1)), Vector3(rng.randf_range(-5.9, 5.9), rng.randf_range(-3.2, 0.0), rng.randf_range(-2.4, 3.3))), Color(1.0, 0.72, 0.4).lerp(Color(1, 0.4, 0.3), rng.randf()), Teig.BAISER)
	s.add(Teig.block(Vector3(12.9, 40, 6.6)), Transform3D(Basis.IDENTITY, Vector3(0, -22.4, 0)), Color(1.0, 0.5, 0.32), Teig.BAISER)
	Teig.show(_foam, s.mesh(), Vector3(mid, 0, Z))
	coins(Vector3(mid, 50.5, Z), Vector3(mid, 56.5, Z), 4)
	for i in 6:
		coin(Vector3(mid + cos(TAU * i / 6) * 2.2, 74 + sin(TAU * i / 6) * 2.2, Z))
	coins(Vector3(mid, 80, Z), Vector3(mid, 88, Z), 4)
	for i in 9: # Flugbahn hinaus aufs Meer
		var t := 0.35 + i * 0.27
		var fall := 16.0 * t - 13.0 * t * t if t < 1.6 else 16.0 * 1.6 - 13.0 * 2.56 - 25.6 * (t - 1.6)
		coin(Vector3(mid + 1.7 * t, 92.5 + fall, Z - 14.3 * t))


# --- Ablauf ---

func tide(t: float) -> float:
	return (TIDE.x + TIDE.y) / 2 + (TIDE.y - TIDE.x) / 2 * clampf(1.2 * sin(TAU * t / PERIOD - PI / 2), -1.0, 1.0)


func _physics_process(delta: float) -> void:
	var p := player()
	if p == null:
		return
	if not level.is_solid() and (_room > 0 or absf(bakery.position.y - 33.5) > 0.4):
		clock += delta
		var was := bakery.position.y
		bakery.position.y = tide(clock)
		store.position.y = tide(clock - 1.2)
		if was < TIDE.y - 1.0 and bakery.position.y >= TIDE.y - 1.0 and _room == 1:
			_call_cuckoo()
	if _room == 4 and not level.is_solid():
		for i in _wheels.size():
			_wheels[i].rotation.z += delta * (0.5 if i % 2 else -0.4)
	for i in 2:
		_hands[i].rotation.z = -TAU * clock / PERIOD * (1.0 if i == 0 else 1.0 / 12.0)
	if level.here != nr or p.dead:
		return
	_look_around(p)
	if _room == 4:
		_climb(p, delta)
	_help(p, delta)


func _look_around(p: Player) -> void:
	var at := p.global_position
	var now := at.z < FRONT + 0.8 and at.z > BACK - 1.0 and at.y < 95.0
	if now != inside:
		inside = now
		_dry(inside)
		_front.open(inside)
	if not inside:
		return
	var room := 0 if at.x < -17.5 else 1 if at.x < 7.0 else 2 if at.x < 31.0 and at.y < ATTIC - 0.6 else 3 if at.x < 32.5 else 4
	if room != _room:
		_room = room
		_time = 0.0
		_light_up(room)


func _call_cuckoo() -> void:
	var t := create_tween()
	for i in 2:
		t.tween_callback(func() -> void: Sfx.at("whistle", _cuckoo.global_position, 1.5 - 0.3 * i, -7.0))
		t.tween_property(_cuckoo, "position:z", BACK + 2.4, 0.12)
		t.tween_property(_cuckoo, "position:z", BACK + 0.6, 0.25)


func _solved() -> void:
	_time = 0.0
	Music.jingle("becken_raetsel")


## Zeigt nach einer Weile die Taste, und nur wenn sie gerade etwas bringt.
func _help(p: Player, delta: float) -> void:
	if not inside:
		_lost = _lost + delta if level.is_solid() and p.global_position.z > FRONT else 0.0
		if _lost > 5.0:
			level.show_key("stomp", "hold")
		return
	_time += delta
	_under = _under + delta if _room == 4 and not lids[1].broken and tower.position.y > TOWER_WAIT - 0.6 and not level.is_solid() else 0.0
	if _under > 2.0: # die Beere liegt immer richtig, es fehlt nur das Festmachen
		if (p.form as DiveForm)._room_above(tower): # unter der Schale oder dem Zahnrad ginge es nicht
			level.show_key("stomp", "hold")
		return
	var wait := false # fest, aber so kommt man nicht weiter: erst muss es wieder flüssig werden
	match _room:
		0: wait = not door.open
		1: wait = bakery.position.y < TIDE.y - 2.0
		2: wait = store.position.y < TIDE.y - (0.7 if lids[0].broken else 2.0) or not lids[0].broken
		4: wait = tower.position.y < TOWER_TOP - 1.0 and not done
	_firm = _firm + delta if wait and level.is_solid() else 0.0
	if _firm > (5.0 if _room == 4 else 9.0):
		level.show_key("stomp", "hold")
		return
	if _time < [7.0, 25.0, 25.0, INF, INF][_room] and not (_room == 4 and tower.position.y > TOWER_TOP - 1.0):
		return
	var good := not level.is_solid()
	match _room:
		0: good = good and not door.open and (p.form as DiveForm).swimming
		1: good = good and bakery.position.y > TIDE.y - 2.0
		2: good = good and store.position.y > TIDE.y - (0.5 if lids[0].broken else 2.0) and (lids[0].broken or absf(berries[1].position.x - LID.x) < 2.8)
	if good:
		level.show_key("stomp", "hold")


# --- Turm ---

func _climb(p: Player, delta: float) -> void:
	if level.is_solid() or done:
		return
	if not rising:
		if p.global_position.x < 34.0:
			return
		rising = true
		foam = TOWER_LOW - FOAM_GAP[Balance.level]
		gate.set_open(false)
		Music.stage(2)
		Sfx.play("gong", 0.7, -4.0)
		Juice.add_shake(0.4)
	var pace: float = [1.25, 1.6, 1.95][Balance.level]
	var top := TOWER_TOP if lids[1].broken else TOWER_WAIT
	tower.position.y = move_toward(tower.position.y, top, pace * delta)
	foam = minf(maxf(foam + pace * delta, tower.position.y - FOAM_GAP[Balance.level]), tower.position.y - 3.0)
	_foam.visible = foam > 42.0
	_foam.position.y = foam + 0.2 * sin(Waves.time * 3.0)
	if p.global_position.y < foam - 0.4 and p.invincible <= 0.0:
		p.hurt(p.global_position + Vector3.DOWN)
		p.velocity.y = 14.0
	if tower.position.y > TOWER_TOP - 0.5: # die Flasche steht unter Druck
		_cork.rotation = Vector3(sin(Waves.time * 47.0), 0, cos(Waves.time * 41.0)) * 0.035
		Juice.add_shake(0.25 * delta)


func _tipped(solid: bool) -> void:
	var p := player()
	if not solid or done or p == null or p.dead or level.here != nr or _room != 4 or tower.position.y < TOWER_TOP - 0.6 or p.global_position.y < 74.0:
		return
	_pop_out.call_deferred(p)


## Klecks ist der Korken.
func _pop_out(p: Player) -> void:
	if done or p.dead: # im selben Augenblick verloren
		return
	done = true
	_popping = true
	var form := p.form as DiveForm
	form.held = true
	var mid := (TOWER.x + TOWER.y) / 2
	Sfx.play("rocket", 1.0, -2.0)
	var from := p.global_position
	var time := 0.0
	while time < 0.34:
		await get_tree().physics_frame
		if not _popping or p.dead: # unterwegs verloren oder über das Menü zurück
			form.held = false
			_popping = false
			return
		time += get_physics_process_delta_time()
		p.velocity = Vector3.ZERO
		p.global_position = from.lerp(Vector3(mid, 89.0, Z), smoothstep(0.0, 1.0, minf(time / 0.34, 1.0)))
	form.held = false
	_popping = false
	form.reset()
	p.global_position = Vector3(mid, 92.4, Z)
	Sfx.play("pop", 0.5, 2.0)
	Sfx.play("boom", 1.2, -4.0)
	Juice.freeze(0.09)
	Juice.add_shake(0.8)
	Juice.rumble(1.0, 1.0, 0.5)
	Kit.burst(self, p.global_position, Color(1, 0.97, 0.85), 120, 20.0, 0.3)
	Kit.confetti(self, p.global_position, 80)
	Wurf.fling(p, Vector3(1.7, 16.0, -14.3))
	Music.stage(1)
	var start := _cork.position
	var t := create_tween()
	_cork_flight = t
	t.tween_method(func(s: float) -> void:
		_cork.position = start + Vector3(4.0 * s, 26.0 * s - 13.0 * s * s, -19.0 * s)
		_cork.rotation = Vector3(-6.0 * s, 0, 2.0 * s), 0.0, 4.0, 4.0)
	t.tween_callback(func() -> void: _cork.visible = false)


## Der Korken steckt wieder, der Turm lässt sich noch einmal schaffen.
func _cork_back() -> void:
	done = false
	_popping = false
	if _cork_flight:
		_cork_flight.kill()
	_cork.position = Vector3((TOWER.x + TOWER.y) / 2, 90.2, Z)
	_cork.rotation = Vector3.ZERO
	_cork.visible = true


func restart() -> void:
	for b in berries:
		if b.sea != tower or not lids[1].broken:
			b.reset()
	if rising: # auch nach dem Abflug: Vor dem nächsten Rückkehrpunkt geht es noch einmal durch den Turm
		rising = false
		if not done:
			Music.stage(1)
		_cork_back()
		tower.position.y = TOWER_LOW
		_foam.visible = false
		gate.set_open(true, true)
		if lids[1].broken: # der Aufstieg beginnt neu, also auch die Decke
			lids[1].mend()
			var lid := lids[1]
			berries[2].reset()
			berries[2].targets.append({"at": Vector3(38.5, TOWER_LID, Z), "r": 4.0, "hit": func() -> void:
				lid.smash()
				_solved()})


func enter() -> void:
	for b in berries:
		b.awake = true


func leave() -> void:
	if inside:
		inside = false
		_dry(false)
		_front.open(false)
