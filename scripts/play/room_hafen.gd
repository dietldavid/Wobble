class_name RoomHafen
extends Room
## Der Hafen in der Puddingschüssel: eine offene Bucht mit Dorf. Das Meer kippt als Ganzes, und
## das Dorf reagiert darauf. Fünf Leute haben je eine Laterne; mit dreien wacht der Wal auf, und
## über ihn kommt man auf den Leuchtturm. Osten = +X, Norden (Leuchtturm) = -Z.

const TOP := 24.0
const HALF := 50.0
const DEEP := 13.0
const NEED := 3 ## Laternen bis zum Finale
const TOWER := Vector3(0, TOP, -33)
const GATE := Vector3(0, TOP, 58) ## zurück zum Spielplatz
const GALLERY := TOP + 15.6
const GOAL := Vector3(-29, TOP, 24)
const KICKOFF := Vector3(-12, TOP, 20)
const ROCK := Vector3(36, TOP, -6)
const ROCK_TOP := 9.4
const WRECK := Vector3(-27, TOP - DEEP, -6)
const RAFT := Vector3(23, TOP, 23)
const TONES := {"enten": Color(1, 0.75, 0.15), "ball": Color(1, 0.25, 0.35), "wrack": Color(0.25, 0.7, 1.0), "brief": Color(0.75, 0.45, 1.0), "piraten": Color(0.4, 0.95, 0.5)}

var sea: Sea
var land: Hills
var whale: HafenWal
var folk: Array[HafenThings.Bewohner] = []
var who := {} ## Aufgabe -> Auftraggeber
var done := {} ## erledigte Aufgaben
var ducks: Array[HafenThings.Ente] = []
var home_ducks := 0
var ball: HafenThings.Ball
var kickers: Array[HafenThings.Kicker] = []
var goals := 0
var geysers: Array[TipThings.Geyser] = []
var train: TipThings.Train
var chest: HafenThings.Truhe
var parcel: Node3D
var pirates: Array[Pirat] = []
var crown: Array[HafenWal.Zacke] = []
var quallen: Array[Qualle] = []
var carry := "" ## was Klecks gerade trägt: "wrack" oder "brief"
var bottles := 0
var festival := false
var night := 0.0
var bell: HafenThings.Glocke
var _night_goal := 0.0
var _carried: Node3D
var _glow: Array = [] ## [Mesh, Leuchten am Tag, Leuchten in der Nacht]
var _lamps: Array = [] ## [Licht, Stärke in der Nacht]
var _beam: Node3D
var _met := {}
var _talk := 0.0
var _badge: HBoxContainer
var _dots := {}
var _sky: Array[Node3D] = []
var _party_time := 0.0


func _init() -> void:
	super()
	key = "raum_hafen"
	form_kind = DiveForm
	look_name = "hafen"
	song = "hafen"
	title = "Der Hafen in der Schüssel"
	subtitle = "Heute ist Laternenfest. Nur der Leuchtturm ist aus."
	spawn = Vector3(0, TOP + 2.4, 48)


# --- Gelände ---

static func shore_at(a: float) -> float:
	return 43.5 + 2.0 * sin(a * 3.0 + 1.0) + 1.4 * sin(a * 5.0)


## Höhe über dem Meeresspiegel.
static func floor_at(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var d := r - shore_at(atan2(x, z))
	var y := -DEEP * smoothstep(0.0, -16.0, d) + 0.7 * sin(x * 0.23) * cos(z * 0.19) * smoothstep(-6.0, -16.0, d)
	y += 1.0 * smoothstep(-0.5, 3.5, d) + 1.5 * smoothstep(9.0, 14.0, d) + 0.18 * sin(x * 0.4) * sin(z * 0.37) * smoothstep(1.0, 4.0, d)
	var isle := Vector2(x - TOWER.x, z - TOWER.z).length()
	return lerpf(y, 1.9, smoothstep(11.5, 6.0, isle))


func ground(pos: Vector3) -> float:
	return land.rest(pos)


## Punkt am Ufer; Grad 0 = Süden, 90 = Osten. inland = Meter landeinwärts.
func shore(deg: float, inland: float) -> Vector3:
	var a := deg_to_rad(deg)
	var r := shore_at(a) + inland
	var x := sin(a) * r
	var z := cos(a) * r
	return Vector3(x, TOP + floor_at(x, z), z)


func build() -> void:
	look.add_backdrop(Vector3.ZERO, 105, 170, 26, 5)
	land = Hills.new(Vector2(156, 156), floor_at)
	land.shader = preload("res://shaders/hafen_ground.gdshader")
	land.position = Vector3(0, TOP, 0)
	add_child(land)
	land.material.set_shader_parameter("shore", TOP)
	for c in land.get_children(): # der Boden wirft keinen sichtbaren Schatten, kostet aber viermal Zeichnen
		if c is MeshInstance3D:
			(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea = Sea.new(Vector3(HALF * 2.0, DEEP + 2.0, HALF * 2.0))
	sea.position = Vector3(0, TOP, 0)
	add_child(sea)
	sea.tipped.connect(_on_tipped)
	_bowl()
	_village()
	_lights()
	_pier()
	_lighthouse()
	_people()
	_ducks()
	_football()
	_wreck()
	_nest()
	_pirates()
	_whale()
	_extras()


## Rand der Porzellanschüssel, dahinter die weite Welt.
func _bowl() -> void:
	var white := Color(0.97, 0.95, 0.98)
	var blue := Color(0.16, 0.36, 0.82)
	var prof: Array[Vector2] = [Vector2(66.5, -1.5), Vector2(67.6, 2.2), Vector2(69.2, 5.0), Vector2(70.3, 6.6), Vector2(70.5, 6.9), Vector2(71.2, 8.0), Vector2(71.4, 8.3), Vector2(72.8, 9.4), Vector2(74.6, 9.7), Vector2(76.0, 8.9), Vector2(76.0, 7.8), Vector2(73.5, 3), Vector2(66, -14), Vector2(50, -32)]
	prof.reverse()
	var colors: Array[Color] = []
	for p in prof:
		colors.append(blue if p.y > 6.8 and p.y < 8.1 and p.x < 74.0 else white)
	var wall := Kit.candy(self, Kit.lathe(prof, 96, Vector2(24, 0.006), colors), Color.WHITE, Vector3(0, TOP, 0), {"rough": 0.12, "coat": 1.0})
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
	body.collision_mask = 0
	for i in 40:
		var a := TAU * i / 40.0
		var s := BoxShape3D.new()
		s.size = Vector3(11.6, 60, 4)
		var col := CollisionShape3D.new()
		col.shape = s
		col.position = Vector3(sin(a) * 69.5, TOP + 20.0, cos(a) * 69.5)
		col.rotation.y = a
		body.add_child(col)
	add_child(body)
	for i in 48: # gemaltes Muster
		var a := TAU * i / 48.0
		var dot := Kit.candy(self, Kit.sphere(0.55), blue if i % 2 else Color(1, 0.4, 0.55), Vector3(sin(a) * 68.9, TOP + 4.6, cos(a) * 68.9), {"rough": 0.2})
		dot.scale = Vector3(1.0, 1.0, 0.25)
		dot.rotation.y = a
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Dorf ---

func _village() -> void:
	var roofs: Array[Color] = [Color(1, 0.35, 0.5), Color(0.3, 0.72, 0.95), Color(1, 0.65, 0.2), Color(0.6, 0.42, 0.95), Color(0.35, 0.8, 0.6)]
	var i := 0
	for deg: float in [24, 43, 64, 86, 108, 131, -24, -45, -66, -88, -110, -133]:
		var at := shore(deg, 15.5 + 1.6 * sin(i * 2.1))
		_house(at, atan2(-at.x, -at.z) + 0.2 * sin(i * 1.3), roofs[i % roofs.size()], i % 3 == 1, 1.25 + 0.12 * sin(i * 1.9))
		i += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 34: # Vorgärten und Uferpflanzen
		var deg := rng.randf_range(-148.0, 148.0)
		if absf(deg) < 9.0:
			continue
		var close := k % 3 == 0
		var at := shore(deg, rng.randf_range(4.2, 5.6) if close else rng.randf_range(11.5, 20.0))
		var kind: String = (["cream", "strawberry"] if close else ["drop", "lolly", "cupcake", "bear", "cane"])[rng.randi() % (2 if close else 5)]
		var pr := Prop.new(kind, roofs[rng.randi() % 5] if kind != "cream" else Color(1, 0.95, 0.9), rng.randf_range(0.8, 1.35))
		pr.position = at - Vector3.UP * 0.05
		pr.rotation.y = atan2(-at.x, -at.z) + rng.randf_range(-0.6, 0.6)
		add_child(pr)


func _house(at: Vector3, turn: float, roof: Color, tower: bool, size: float) -> void:
	var h := Node3D.new()
	h.position = at - Vector3.UP * 0.1
	h.rotation.y = turn
	h.scale = Vector3.ONE * size
	add_child(h)
	Kit.model(h, "turmhaus" if tower else "haus", roof, Vector3.ZERO, {"rough": 0.6, "coat": 0.25, "sugar_amount": 0.35})
	var pane := Color(1.0, 0.72, 0.28)
	if tower:
		var glass := Kit.candy(h, Kit.pillow(0.38, 0.1, 0.03), pane, Vector3(0, 2.85, 1.5), {"rough": 0.2})
		glass.rotation.x = PI / 2
		_glow.append([glass, 0.3, 3.2])
	else:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.56, 0.64, 0.05)
		for x: float in [-1.0, 1.0]:
			_glow.append([Kit.candy(h, Kit.uncolored(mesh), pane, Vector3(x, 1.95, 1.6), {"rough": 0.2}), 0.3, 3.2])
			var bar := BoxMesh.new()
			bar.size = Vector3(0.06, 0.66, 0.08)
			Kit.candy(h, Kit.uncolored(bar), Color.WHITE, Vector3(x, 1.95, 1.61))
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(3.2, 4.4, 3.2) * size
	col.shape = s
	body.add_child(col)
	body.position = at + Vector3.UP * s.size.y / 2
	body.rotation.y = turn
	add_child(body)


## Laternenpfähle am Ufer, dazwischen Lichterketten.
func _lights() -> void:
	var tones: Array[Color] = [Color(1, 0.55, 0.2), Color(1, 0.35, 0.5), Color(1, 0.85, 0.3), Color(0.4, 0.85, 1.0), Color(0.7, 0.5, 1.0)]
	var last := Vector3.INF
	for i in 21:
		var deg := lerpf(-142.0, 142.0, i / 20.0)
		if i == 10: # am Steg bleibt es frei
			last = Vector3.INF
			continue
		var at := shore(deg, 3.8)
		Kit.candy(self, Kit.cane(4.4, 0.13, 0.55, Color(1, 0.3, 0.45), Color(1, 0.97, 0.94)), Color.WHITE, at - Vector3.UP * 0.2).rotation.y = -atan2(at.x, at.z) * 0.0 + deg_to_rad(deg) + PI / 2
		var top := at + Vector3.UP * 4.0
		var lamp := HafenThings.Laterne.new(tones[i % 5], 0.95, i % 2 == 0)
		lamp.position = top - Vector3(sin(deg_to_rad(deg)), 0.95, cos(deg_to_rad(deg))) * Vector3(1.0, 1.0, 1.0)
		add_child(lamp)
		_glow.append([lamp.get_child(0), 0.5, 3.4])
		if lamp.lamp:
			lamp.lamp.omni_range = 13.0
			_lamps.append([lamp.lamp, 2.6])
		if last != Vector3.INF:
			var line := PackedVector3Array()
			for k in 13:
				line.append(last.lerp(top, k / 12.0) + Vector3.DOWN * 5.0 * (k / 12.0) * (1.0 - k / 12.0))
			Kit.candy(self, Kit.tube(line, 0.03, 5), Color(0.3, 0.1, 0.15)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for k in range(1, 12, 2):
				var bulb := Kit.candy(self, Kit.sphere(0.16), tones[(i + k) % 5], line[k] + Vector3.DOWN * 0.16, {"rough": 0.2})
				bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_glow.append([bulb, 0.4, 3.6])
		last = top


func _pier() -> void:
	var wood := Color(0.86, 0.56, 0.28)
	for i in 13:
		box(Vector3(0, TOP + 0.95, 46.0 - i * 1.45), Vector3(4.4, 0.3, 1.32), wood.lightened(0.12 * float(i % 2)), {"rough": 0.8, "coat": 0.0})
	for i in 4:
		for x: float in [-1.0, 1.0]:
			Kit.candy(self, Kit.pillow(0.24, 7.0, 0.1), Color(1, 0.96, 0.92), Vector3(x * 2.25, TOP - 5.2, 45.0 - i * 5.4), {"rough": 0.6})
	bell = HafenThings.Glocke.new()
	bell.position = Vector3(1.0, TOP + 1.1, 30.0)
	add_child(bell)
	bell.rung.connect(func() -> void:
		for b in folk:
			b.hop(4.5)
			b.some(["Mittagessen?", "Wer läutet da?", "Bin schon wach!", "Ding dong!"], 0.3))
	gate_home(Vector3(0, TOP + floor_at(0, 58.0), 58.0), PI, 1.2) # nicht aus Versehen: hier hängt Fortschritt dran


func _lighthouse() -> void:
	var foot := TOP + 1.7
	var tall := GALLERY - 0.4 - foot
	Kit.candy(self, Kit.cached("leuchtturm", func() -> Mesh:
		return Kit.surface(96, 40, func(u: float, v: float) -> Vector3:
			var a := -u * TAU
			var r := lerpf(3.1, 1.95, pow(v, 0.8)) + 0.5 * pow(1.0 - v, 8.0)
			return Vector3(cos(a) * r, v * tall, sin(a) * r),
			func(u: float, v: float) -> Color:
				return Color(1.0, 0.2, 0.34).lerp(Color(1, 0.97, 0.93), smoothstep(-0.12, 0.12, sin((u * 2.0 + v * 2.6) * TAU))))), Color.WHITE, Vector3(TOWER.x, foot, TOWER.z), {"rough": 0.35, "coat": 0.8})
	var at := Vector3(TOWER.x, GALLERY, TOWER.z)
	Kit.candy(self, Kit.pillow(3.7, 0.55, 0.2), Color(1, 0.86, 0.6), at + Vector3.DOWN * 0.55, {"rough": 0.6})
	var rail := PackedVector3Array()
	for k in 48:
		rail.append(Vector3(cos(TAU * k / 48.0), 0, sin(TAU * k / 48.0)) * 3.55)
	for k in 10: # Geländer hinten, vorne offen
		var a := -PI + PI * k / 9.0
		Kit.candy(self, Kit.cyl(0.07, 0.07, 0.9), Color(1, 0.97, 0.94), at + Vector3(cos(a) * 3.5, 0.45, sin(a) * 3.5))
	var glass := Kit.candy(self, Kit.pillow(1.25, 2.3, 0.2), Color(1.0, 0.85, 0.45), at, {"rough": 0.05, "coat": 1.0})
	_glow.append([glass, 0.05, 0.05])
	Kit.candy(self, Kit.swirl(2.0, 2.3), Color(1, 0.35, 0.5), at + Vector3.UP * 2.2, {"rough": 0.35})
	Kit.candy(self, Kit.sphere(0.3), Color(1, 0.85, 0.3), at + Vector3.UP * 4.5, {"glow": 0.6})
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
	body.collision_mask = 0
	for spec: Array in [[2.7, tall, foot + tall / 2.0], [3.6, 0.5, GALLERY - 0.25], [1.25, 4.4, GALLERY + 2.2]]:
		var s := CylinderShape3D.new()
		s.radius = spec[0]
		s.height = spec[1]
		var col := CollisionShape3D.new()
		col.shape = s
		col.position = Vector3(TOWER.x, spec[2], TOWER.z)
		body.add_child(col)
	add_child(body)
	_beam = Node3D.new()
	_beam.position = at + Vector3.UP * 1.2
	_beam.visible = false
	add_child(_beam)
	for turn: float in [0.0, PI]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/beam.gdshader")
		m.set_shader_parameter("power", 2.6)
		var cone := CylinderMesh.new()
		cone.top_radius = 5.0
		cone.bottom_radius = 0.7
		cone.height = 60.0
		cone.cap_top = false
		cone.cap_bottom = false
		var arm := Node3D.new()
		arm.rotation = Vector3(-0.1, turn, 0)
		_beam.add_child(arm)
		var ray := Kit.part(arm, cone, m, Vector3(0, 0, -30))
		ray.rotation.x = -PI / 2
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var spot := SpotLight3D.new()
		spot.light_color = Color(1, 0.85, 0.5)
		spot.light_energy = 14.0
		spot.spot_range = 75.0
		spot.spot_angle = 14.0
		arm.add_child(spot)
	box(Vector3(TOWER.x, foot + 1.1, TOWER.z + 2.85), Vector3(1.3, 2.4, 0.5), Color(0.35, 0.12, 0.06), {"rough": 0.6})


# --- Leute ---

func _person(at: Vector3, tone: Color, skates := true, size := 1.45) -> HafenThings.Bewohner:
	var b := HafenThings.Bewohner.new(sea, ground, at, tone, skates, size)
	add_child(b)
	folk.append(b)
	return b


func _giver(quest: String, at: Vector3, size := 1.8) -> HafenThings.Bewohner:
	var b := _person(at, TONES[quest], false, size)
	b.mark = PlayThings.sign_at(b, "!", Vector3(0, 3.0, 0), 230, TONES[quest])
	who[quest] = b
	return b


func _people() -> void:
	var tones: Array[Color] = [Color(1, 0.45, 0.6), Color(0.3, 0.7, 1), Color(1, 0.8, 0.2), Color(0.6, 0.4, 1), Color(0.3, 0.85, 0.6), Color(1, 0.55, 0.25)]
	var i := 0
	for deg: float in [14, 33, 58, 78, 100, 122, -14, -62, -78, -104, -124]:
		_person(shore(deg, 5.5 + 1.5 * sin(i * 1.7)), tones[i % 6], true, 1.3 + 0.2 * sin(i * 2.7))
		i += 1
	var oma := _giver("enten", shore(-92, 2.6))
	Kit.candy(oma._body, Kit.sphere(0.12), Color(0.8, 0.8, 0.85), Vector3(0, 0.6, -0.2), {"rough": 0.6})
	for x: float in [-1.0, 1.0]: # Brille
		var rim := PackedVector3Array()
		for k in 16:
			rim.append(Vector3(cos(TAU * k / 16.0) * 0.06, sin(TAU * k / 16.0) * 0.06, 0))
		Kit.candy(oma._body, Kit.tube(rim, 0.012, 6, true), Color(0.3, 0.1, 0.2), Vector3(x * 0.075, 0.48, 0.2))
	_giver("ball", shore(-42, 2.2), 1.35)
	var barsch := _giver("wrack", Vector3(-1.4, TOP + 1.1, 33.0))
	barsch.ground = func(_pos: Vector3) -> float: return TOP + 1.1
	Kit.candy(barsch._body, Kit.cyl(0.13, 0.3, 0.2), Color(1, 0.85, 0.1), Vector3(0, 0.68, 0), {"rough": 0.3})
	var rod := Kit.candy(barsch._body, Kit.cyl(0.012, 0.03, 1.9), Color(0.5, 0.25, 0.1), Vector3(-0.3, 0.75, 0.35))
	rod.rotation = Vector3(0.8, 0, 0.4)
	_giver("brief", shore(88, 2.6))
	var captain := _giver("piraten", shore(45, 2.4), 1.95)
	Kit.candy(captain._body, Kit.pillow(0.3, 0.1, 0.04), Color(0.08, 0.1, 0.3), Vector3(0, 0.62, 0), {"rough": 0.4})
	var linus := _person(Vector3(2.4, TOP + 1.9, -26.6), Color(1, 0.9, 0.5), false, 1.8)
	who["turm"] = linus


## Ausrufezeichen mit Namen; Sprechtext je nach Stand.
func _words(quest: String) -> String:
	var fest := sea.solid
	match quest:
		"enten":
			if done.has(quest):
				return "Oma Zimt: Alle wieder da! Ich strick dir einen Pulli, Kind."
			if home_ducks > 0:
				return "Oma Zimt: %d sind da, %d fehlen noch!" % [home_ducks, ducks.size() - home_ducks]
			return "Oma Zimt: Meine fünf Entchen sind ausgebüxt! Im Wasser sind sie flink wie der Teufel. Aber auf festem Pudding …"
		"ball":
			if done.has(quest):
				return "Mimi: Noch ein Spiel? Steht %d zu 0 für dich!" % goals
			return "Mimi: Wer drei Tore schießt, kriegt unsere Laterne! " + ("Der Schneebesen schießt am härtesten." if fest else "Aber dafür muss das Meer fest sein.")
		"wrack":
			if done.has(quest):
				return "Fischer Barsch: Mit Licht beißen sie besser. Petri Heil!"
			if carry == quest:
				return ""
			return "Fischer Barsch: Mein Schiff liegt da drüben am Grund, und meine Laterne ist noch drin. Vorsicht, die Quallen prickeln."
		"brief":
			if done.has(quest):
				return "Postbotin Trudi: Ein Liebesbrief! Und er ist … für den Wal?"
			if carry == quest:
				return ""
			return "Postbotin Trudi: Eine Möwe hat mein Päckchen geklaut! Es liegt oben im Nest. Die Fontänen reichen fast hin, die halten nur nie still."
		"piraten":
			if done.has(quest):
				return "Kapitän Brösel: Bis zum Hals im Pudding! Das erzähl ich noch meinen Enkeln."
			return "Kapitän Brösel: Gummipiraten auf meinem Floß! Lass sie einsinken, mach das Meer wieder fest und kick sie weg."
	if festival:
		return "Linus: Er leuchtet! Er leuchtet wieder!"
	if done.size() >= NEED:
		return "Linus: Der Wal springt! Halt ihn in der Luft fest, dann kommst du über seinen Rücken nach oben."
	return "Linus: Ohne Laternen kein Feuer im Turm. %d brauche ich noch. Frag im Dorf, wer eine übrig hat." % (NEED - done.size())


func _chat(delta: float) -> void:
	_talk -= delta
	var me := player.global_position
	for quest: String in who:
		var b: HafenThings.Bewohner = who[quest]
		var near := b.global_position.distance_to(me) < 5.0
		if near and not _met.get(quest, false) and _talk <= 0.0:
			if carry == quest:
				_deliver(quest)
			else:
				hud.say(_words(quest), 5.5)
			Sfx.play("squeak", 1.5, -10.0)
			b.hop(3.5)
			_met[quest] = true
			_talk = 1.0
		elif not near and b.global_position.distance_to(me) > 7.5:
			_met[quest] = false
	if carry and (who[carry] as Node3D).global_position.distance_to(me) < 5.0:
		_deliver(carry)


func _deliver(quest: String) -> void:
	carry = ""
	if _carried:
		_carried.queue_free()
		_carried = null
	lantern(quest, {"wrack": "Fischer Barsch: Meine Laterne! Weißt du was? Behalt sie, fürs Fest.", "brief": "Postbotin Trudi: Mein Päckchen! Dafür kriegst du meine Laterne."}[quest])


func _take(quest: String, item: Node3D) -> void:
	carry = quest
	if item.get_parent():
		item.get_parent().remove_child(item)
	add_child(item)
	_carried = item
	_carried.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Sfx.play("rescue", 1.0, -5.0)
	Kit.confetti(self, player.global_position + Vector3.UP * 1.5, 40)
	player.visual.cheer(1.2)


# --- Laternen und Abend ---

func lantern(quest: String, words: String) -> void:
	if done.has(quest):
		return
	done[quest] = true
	var b: HafenThings.Bewohner = who[quest]
	if b.mark:
		b.mark.queue_free()
		b.mark = null
	hud.say(words, 5.0)
	Sfx.play("ready", 1.0, -2.0)
	Sfx.play("cheer", 1.0, -8.0)
	Music.excite(6.0)
	player.visual.cheer(2.0)
	player.heal()
	Kit.confetti(self, player.global_position + Vector3.UP * 2.0, 100)
	for f in folk:
		f.hop(5.5)
	_lift_off(player.global_position + Vector3.UP * 2.0, TONES[quest], 1.3)
	(_dots[quest] as Panel).add_theme_stylebox_override("panel", Ui.box(TONES[quest], 16, 4, Color.WHITE))
	hud._pulse(_dots[quest])
	_night_goal = [0.0, 0.28, 0.52, 0.8, 0.86, 0.92][done.size()]
	if done.size() == NEED:
		hud.announce("Drei Laternen! Der Wal wacht auf!", 3.5)
		whale.wake()
		get_tree().create_timer(5.0).timeout.connect(func() -> void: hud.say("Linus vom Leuchtturm ruft: Komm schnell her!", 4.0))
	else:
		hud.announce("Laterne %d / %d" % [done.size(), NEED] if done.size() < NEED else "Noch eine Laterne fürs Fest!", 2.2)


## Eine Laterne steigt in den Himmel und bleibt dort hängen.
func _lift_off(from: Vector3, tone: Color, size := 1.0) -> void:
	var l := HafenThings.Laterne.new(tone, size, false)
	add_child(l)
	l.global_position = from
	_sky.append(l)
	var goal := from + Vector3(randf_range(-14, 14), randf_range(17, 32), randf_range(-14, 14))
	var t := l.create_tween()
	t.tween_property(l, "global_position", goal, randf_range(7.0, 12.0)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


func set_night(k: float) -> void:
	night = k
	look.dusk("hafen_nacht", k)
	land.material.set_shader_parameter("dusk", k)
	var bright := smoothstep(0.1, 0.7, k)
	for g: Array in _glow:
		(g[0] as MeshInstance3D).set_instance_shader_parameter("glow", lerpf(g[1], g[2], bright))
	for l: Array in _lamps:
		(l[0] as OmniLight3D).light_energy = float(l[1]) * bright
		(l[0] as OmniLight3D).visible = bright > 0.02


# --- 1 Entchen ---

func _ducks() -> void:
	var nest: Vector3 = (who["enten"] as Node3D).position + Vector3(1.0, 0, 5.0)
	nest.y = TOP + floor_at(nest.x, nest.z)
	Kit.candy(self, Kit.cached("nest", func() -> Mesh:
		var line := PackedVector3Array()
		for k in 40:
			line.append(Vector3(cos(TAU * k / 40.0), 0.08 * sin(k * 1.7), sin(TAU * k / 40.0)) * 1.9)
		return Kit.tube(line, 0.35, 10, true)), Color(0.85, 0.6, 0.3), nest + Vector3.UP * 0.15, {"rough": 0.9})
	var i := 0
	for at: Vector3 in [Vector3(1, 0, 12), Vector3(12, 0, 4), Vector3(-9, 0, -11), Vector3(4, 0, -9), Vector3(-19, 0, 9)]:
		var e := HafenThings.Ente.new(sea, ground)
		e.position = at + Vector3.UP * TOP
		e.nest = nest + Vector3(cos(i * TAU / 5.0), 0, sin(i * TAU / 5.0)) * 1.0
		add_child(e)
		ducks.append(e)
		e.caught.connect(_duck_caught.bind(e))
		i += 1


func _duck_caught(e: HafenThings.Ente) -> void:
	var last: Node3D = player
	for d in ducks:
		if d != e and d.state == HafenThings.Ente.State.FOLGT and d.leader:
			last = d if not ducks.any(func(o: HafenThings.Ente) -> bool: return o.state == HafenThings.Ente.State.FOLGT and o != e and o.leader == d) else last
	e.leader = last
	var n := ducks.filter(func(d: HafenThings.Ente) -> bool: return d.state != HafenThings.Ente.State.FREI).size()
	hud.announce("Entchen %d / 5" % n + ("   Ab zu Oma Zimt!" if n == 5 else ""), 1.8)


func _watch_ducks() -> void:
	if (who["enten"] as Node3D).global_position.distance_to(player.global_position) > 9.0:
		return
	for d in ducks:
		if d.state == HafenThings.Ente.State.FOLGT:
			d.state = HafenThings.Ente.State.DAHEIM
			home_ducks += 1
			Sfx.play("quack", 1.2 + home_ducks * 0.12, -3.0)
	if home_ducks == ducks.size():
		lantern("enten", "Oma Zimt: Alle fünf! Hier, meine Laterne. Und iss mal was, du bist ja ganz dünn.")


# --- 2 Fußball ---

func _football() -> void:
	ball = HafenThings.Ball.new(sea, ground, KICKOFF)
	ball.goal = GOAL
	add_child(ball)
	var frame := Node3D.new()
	frame.position = GOAL
	add_child(frame)
	var post := {"rough": 0.3}
	for z: float in [-4.2, 4.2]:
		Kit.candy(frame, Kit.pillow(0.2, 8.0, 0.08), Color.WHITE, Vector3(0, -4.4, z), post)
	Kit.candy(frame, Kit.cyl(0.2, 0.2, 8.7), Color(1, 0.3, 0.4), Vector3(0, 3.6, 0), post).rotation.x = PI / 2
	for i in 8: # Netz aus Zuckerfäden
		var z := lerpf(-4.1, 4.1, i / 7.0)
		Kit.candy(frame, Kit.tube(PackedVector3Array([Vector3(0, 3.6, z), Vector3(-1.2, 2.6, z), Vector3(-1.9, 0, z)]), 0.03, 5), Color(1, 0.95, 0.98))
	for i in 5:
		var k := i / 4.0
		Kit.candy(frame, Kit.tube(PackedVector3Array([Vector3(-1.9 + 1.6 * k * k, 3.4 * k, -4.1), Vector3(-1.95 + 1.6 * k * k, 3.4 * k, 0), Vector3(-1.9 + 1.6 * k * k, 3.4 * k, 4.1)]), 0.03, 5), Color(1, 0.95, 0.98))
	for spec: Array in [[Color(0.2, 0.75, 0.4), true], [Color(0.25, 0.5, 1.0), false]]:
		var k := HafenThings.Kicker.new(ball, GOAL, spec[0], spec[1])
		k.position = GOAL + Vector3(2 if spec[1] else 9, 0, 0)
		add_child(k)
		kickers.append(k)


func _watch_ball() -> void:
	var b := ball.global_position
	if not sea.solid or b.x > GOAL.x or b.x < GOAL.x - 3.0 or absf(b.z - GOAL.z) > 4.0 or b.y > TOP + 3.6:
		return
	goals += 1
	Kit.confetti(self, b, 100)
	Sfx.play("cheer", 1.1, -2.0)
	Sfx.play("whistle", 0.9, -8.0)
	Juice.add_shake(0.25)
	ball.reset()
	if goals == 3:
		lantern("ball", "Mimi: TOOOR! Drei Stück! Hier, unsere Laterne!")
	else:
		hud.announce("TOR!  %d%s" % [goals, " / 3" if goals < 3 else ""], 1.8)


# --- 3 Wrack ---

func _wreck() -> void:
	var y := TOP + floor_at(WRECK.x, WRECK.z)
	var hull := Kit.model(self, "boot", Color.WHITE, Vector3(WRECK.x, y + 1.6, WRECK.z), {"rough": 0.8, "coat": 0.0})
	hull.scale = Vector3.ONE * 4.2
	hull.rotation = Vector3(0.12, 0.5, 0.42)
	var mast := PackedVector3Array([Vector3(WRECK.x, y + 1.0, WRECK.z), Vector3(WRECK.x + 1.4, TOP - 4.0, WRECK.z + 0.6), Vector3(WRECK.x + 3.0, TOP + 8.6, WRECK.z + 1.0)])
	Kit.candy(self, Kit.tube(mast, 0.32, 12), Color(0.8, 0.55, 0.32), Vector3.ZERO, {"rough": 0.8})
	var basket := cookie(Vector3(WRECK.x + 3.0, TOP + 8.9, WRECK.z + 1.0), 1.7)
	basket.safe = false
	var flag := Kit.candy(self, _flag(), Color(0.25, 0.7, 1.0), Vector3(WRECK.x + 3.0, TOP + 10.3, WRECK.z + 1.0), {"rough": 0.8, "glow": 0.3})
	flag.rotation.y = 0.5
	Kit.candy(self, Kit.cyl(0.07, 0.07, 3.2), Color(0.8, 0.55, 0.32), Vector3(WRECK.x + 3.0, TOP + 10.4, WRECK.z + 1.0))
	chest = HafenThings.Truhe.new()
	chest.position = Vector3(WRECK.x + 0.5, y + 1.6, WRECK.z + 5.6)
	chest.position.y = TOP + floor_at(chest.position.x, chest.position.z)
	chest.rotation.y = 0.5
	add_child(chest)
	chest.opened.connect(func() -> void:
		var l := HafenThings.Laterne.new(TONES["wrack"], 1.1)
		l.position = chest.position + Vector3.UP * 1.0
		l.name = "Fund"
		add_child(l)
		l.create_tween().tween_property(l, "position:y", chest.position.y + 2.4, 0.8).set_ease(Tween.EASE_OUT))
	for at: Vector3 in [Vector3(-4, 4, 8), Vector3(1, 7, -7)]:
		var q := Qualle.new(land)
		q.position = Vector3(WRECK.x, y, WRECK.z) + at
		add_child(q)
		total += 3
		q.popped.connect(func(pos: Vector3) -> void: _spill(pos, land, 3))
		quallen.append(q)
	coins(Vector3(-6, TOP - 3.0, 6), Vector3(-21, TOP - 9.0, 0), 7)


func _flag() -> Mesh:
	return Kit.cached("flagge", func() -> Mesh:
		return Kit.surface(20, 8, func(u: float, v: float) -> Vector3:
			return Vector3(u * 2.6, v * 1.5 + 0.2 * sin(u * 9.0), 0.35 * sin(u * 7.0))))


# --- 4 Möwennest ---

func _nest() -> void:
	var y := TOP + floor_at(ROCK.x, ROCK.z) - 1.0
	var tall := TOP + ROCK_TOP - y
	for i in 5: # Felsen aus Nougatscheiben
		var k := i / 4.0
		Kit.candy(self, Kit.pillow(4.6 - k * 0.6, tall / 5.0 + 0.5, 0.45), Color(0.62, 0.36, 0.2).lerp(Color(0.95, 0.75, 0.5), float(i % 2)), Vector3(ROCK.x + 0.2 * sin(i * 2.0), y + tall * i / 5.0 - (0.5 if i else 0.0) + (0.0 if i < 4 else 0.0), ROCK.z + 0.2 * cos(i * 3.0)), {"rough": 0.7, "coat": 0.1, "sugar_amount": 0.6})
	var body := StaticBody3D.new()
	body.collision_layer = Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA
	body.collision_mask = 0
	var s := CylinderShape3D.new()
	s.radius = 3.9
	s.height = tall
	var col := CollisionShape3D.new()
	col.shape = s
	body.add_child(col)
	body.position = Vector3(ROCK.x, y + tall / 2.0, ROCK.z)
	add_child(body)
	var steps := [Vector2(9.5, -12), Vector2(13.5, -8.5), Vector2(17, -4), Vector2(22, -1), Vector2(26.8, -5)]
	for i in steps.size():
		var g := TipThings.Geyser.new(sea)
		g.position = Vector3(steps[i].x, TOP, steps[i].y)
		g.shift = 0.65 * i
		add_child(g)
		geysers.append(g)
	var at := Vector3(ROCK.x + 0.8, TOP + ROCK_TOP, ROCK.z)
	var line := PackedVector3Array()
	for k in 30:
		line.append(Vector3(cos(TAU * k / 30.0), 0.06 * sin(k * 2.1), sin(TAU * k / 30.0)) * 1.4)
	Kit.candy(self, Kit.tube(line, 0.3, 10, true), Color(0.75, 0.5, 0.25), at + Vector3.UP * 0.2, {"rough": 0.9})
	for k in 3:
		Kit.candy(self, Kit.sphere(0.3), Color(0.8, 0.92, 1.0), at + Vector3(cos(k * 2.1) * 0.7, 0.3, sin(k * 2.1) * 0.7)).scale.y = 1.3
	parcel = Node3D.new()
	parcel.position = at + Vector3.UP * 0.9
	add_child(parcel)
	var pack := BoxMesh.new()
	pack.size = Vector3(0.9, 0.65, 0.7)
	Kit.candy(parcel, Kit.uncolored(pack), Color(0.9, 0.65, 0.4), Vector3.ZERO, {"rough": 0.8, "glow": 0.3})
	for size: Vector3 in [Vector3(0.93, 0.68, 0.14), Vector3(0.14, 0.68, 0.73)]:
		var band := BoxMesh.new()
		band.size = size
		Kit.candy(parcel, Kit.uncolored(band), TONES["brief"], Vector3.ZERO, {"glow": 0.8})


# --- 5 Gummipiraten ---

func _pirates() -> void:
	var raft := cookie(RAFT + Vector3.UP * 0.45, 3.0)
	raft.name = "Floss"
	Kit.candy(self, Kit.cyl(0.1, 0.12, 5.0), Color(0.6, 0.35, 0.18), RAFT + Vector3(0, 2.9, -0.5))
	var flag := Kit.candy(self, _flag(), Color(0.1, 0.06, 0.12), RAFT + Vector3(0, 3.7, -0.5), {"rough": 0.8})
	flag.rotation.y = -0.5
	for i in 5:
		var a := TAU * i / 5.0 + 0.4
		var e := Pirat.new(sea, 1.0 + i * 0.4)
		e.position = RAFT + Vector3(cos(a), 0, sin(a)) * 6.0
		e.strong = i == 0
		total += 3
		add_child(e)
		pirates.append(e)
		_track(e)


func _track(e: Pirat) -> void:
	e.popped.connect(func(pos: Vector3) -> void:
		pos.y = maxf(pos.y, TOP + 0.5)
		_spill(pos, land, 3)
		pirates.erase(e)
		_check_pirates.call_deferred())
	e.split.connect(func(bit: Enemy) -> void: _bits += 1; bit.popped.connect(func(_p: Vector3) -> void: _bits -= 1; _check_pirates.call_deferred()))


var _bits := 0 ## Teilstücke des Anführers


func _check_pirates() -> void:
	if pirates.is_empty() and _bits <= 0:
		lantern("piraten", "Kapitän Brösel: Freie Fahrt! Die Laterne gehört dir, Matrose.")


# --- Wal, Fischzug, Kleinkram ---

func _whale() -> void:
	whale = HafenWal.new(sea)
	add_child(whale)
	for i in 8:
		var z := HafenWal.Zacke.new(whale, 1.6 * (i + 1))
		z.position = Vector3(-18.0 + 2.9 * i, TOP, -11.5 - 0.62 * i)
		add_child(z)
		crown.append(z)


func _extras() -> void:
	train = TipThings.Train.new(sea, Vector3(-34, TOP, 9), Vector3(-15, TOP, -14))
	add_child(train)
	for i in 5: # Taler auf dem Bogen der Fische
		coin(train.spot(0.28 + i * 0.11) + Vector3.UP * 1.6)
	for spec: Array in [[Vector3(14, TOP, 13), Vector2(8.5, 5.0), 0.0, Color(1, 0.4, 0.5)], [Vector3(-8, TOP, -1), Vector2(6.5, 5.0), 2.0, Color(0.35, 0.75, 1.0)]]:
		add_child(HafenThings.Boot.new(sea, spec[0], spec[1], spec[2], spec[3]))
	for spec: Array in [[17.0, 26.0, 0.0, 0.3], [21.0, 17.0, 2.0, -0.35], [19.0, 33.0, 4.0, 0.25], [15.5, 9.0, 1.0, 0.5]]:
		add_child(HafenThings.Moewe.new(Vector3(ROCK.x * 0.35, TOP + spec[0], -4), spec[1], spec[2], spec[3]))
	for deg: float in [-54, 54, 118]: # Trampoline
		var g := Gugelhupf.new(17.0, Color.from_hsv(fposmod(deg / 300.0, 1.0), 0.7, 1.0))
		g.position = shore(deg, 6.8)
		add_child(g)
		coins(g.position + Vector3.UP * 3.0, g.position + Vector3.UP * 5.5, 3)
	for deg: float in [-118, -98, -72, 24, 68, 96, 128]:
		coin(shore(deg, 7.5) + Vector3.UP * 0.9)
	coins(Vector3(0, TOP + 1.2, 42), Vector3(0, TOP + 1.2, 36), 4)
	coin_ring(Vector3(0, TOP - 9.5, 2), 3.0, 8)
	coin_ring(Vector3(TOWER.x, TOP + 2.0, TOWER.z), 5.2, 8)
	var notes := [
		[Vector3(5, TOP, 20), sea, "Flaschenpost: „Wer das liest, ist nass.“"],
		[Vector3(WRECK.x + 3.0, TOP + 9.9, WRECK.z + 1.0), null, "Flaschenpost: „Tag 3 im Krähennest. Habe die Leiter vergessen.“"],
		[Vector3(-6, TOP - 11.0, -4), null, "Flaschenpost: „Bitte Stöpsel NICHT ziehen. Gezeichnet, das Dorf.“"],
		[Vector3(-4.5, TOP + 2.8, -36.5), null, "Flaschenpost: „Der Wal schnarcht nicht. Er singt im Schlaf.“"],
		[shore(131, 21.0) + Vector3.UP * 0.9, null, "Flaschenpost: „Gutes Versteck, oder? Hier war noch nie jemand.“"],
	]
	for n: Array in notes:
		var f := HafenThings.Flasche.new(n[2], n[1])
		f.position = n[0]
		add_child(f)
		f.read.connect(func(text: String) -> void:
			bottles += 1
			hud.say(text, 4.5)
			hud.announce("Flaschenpost %d / 5" % bottles, 1.6))


# --- Ablauf ---

func started() -> void:
	super()
	hud.total = total
	hud._coins.visible = true
	hud.update()
	player.become(DiveForm.new(player))
	_badge = HBoxContainer.new()
	_badge.position = Vector2(40, 150)
	_badge.add_theme_constant_override("separation", 8)
	hud.add_child(_badge)
	for quest: String in TONES:
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(32, 32)
		dot.pivot_offset = Vector2(16, 16)
		dot.add_theme_stylebox_override("panel", Ui.box(Color(TONES[quest], 0.18), 16, 3, Color(TONES[quest], 0.6)))
		_badge.add_child(dot)
		_dots[quest] = dot
	for g: Array in _glow: # Lämpchen und Scheiben werfen keine Schatten
		(g[0] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_night(0.0)
	look.env.fog_depth_begin = 60.0 # klare Luft in der Bucht
	look.env.fog_density = 0.6


func _on_tipped(solid: bool) -> void:
	for q in quallen: # im festen Pudding bewegt sich niemand
		if is_instance_valid(q):
			q.set_physics_process(not solid)
	if solid:
		Sfx.play("cheer", 1.15, -11.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if player == null:
		return
	Sfx.loop("surf_beach", true, delta, 1.0 if not sea.solid else 0.6, -27.0 if not sea.solid else -38.0)
	var goal := _night_goal
	if not is_equal_approx(night, goal):
		set_night(move_toward(night, goal, delta * 0.09))
	if _beam.visible:
		_beam.rotation.y += delta * 0.7
	for l in _sky:
		l.position.x += sin(Waves.time * 0.5 + l.position.z) * 0.15 * delta
	if festival:
		_party(delta)
	if player.dead:
		return
	_chat(delta)
	_watch_ducks()
	_watch_ball()
	_pick_up()
	if _carried:
		_carried.global_position = player.get_global_transform_interpolated().origin + Vector3.UP * (2.9 + 0.12 * sin(Waves.time * 3.0))
		_carried.rotation.y += delta
	_tower()
	help = "" if player.frozen else _advice()
	if player.form and not player.frozen and (player.form as DiveForm).charging:
		hud.hint(help)


func _pick_up() -> void:
	var me := player.global_position + Vector3.UP * 0.9
	var found := get_node_or_null("Fund") as Node3D
	if found and me.distance_to(found.global_position) < 2.2:
		found.name = "Getragen"
		_take("wrack", found)
		hud.announce("Barschs Laterne! Zurück zum Steg", 2.4)
	if parcel and me.distance_to(parcel.global_position) < 2.2:
		_take("brief", parcel)
		parcel = null
		hud.announce("Das Päckchen! Bring es Trudi ans Ufer", 2.4)


func _tower() -> void:
	var me := player.global_position
	if festival or me.y < GALLERY - 0.3 or Vector2(me.x - TOWER.x, me.z - TOWER.z).length() > 4.4 or not player.grounded:
		return
	if done.size() < NEED:
		hud.hint("Der Turm braucht %d Laternen. Du hast %d." % [NEED, done.size()])
		return
	_celebrate()


## Ein Satz, der zu Ort und Lage passt.
func _advice() -> String:
	var form := player.form as DiveForm
	if form == null:
		return ""
	if form.charging:
		return "Loslassen: %s     {whirl} bricht ab" % ("flüssig" if sea.solid else "fest")
	var me := player.global_position
	var other := "{stomp} halten und loslassen: das Meer wird " + ("flüssig" if sea.solid else "fest")
	var close := func(at: Vector3, r: float) -> bool: return Vector2(me.x - at.x, me.z - at.z).length() < r
	if close.call(GATE, 2.6):
		return "Im Tor stehen bleiben: zurück zum Spielplatz"
	if festival:
		return other + "    Bleib, solange du magst"
	if carry:
		return "Bring das Päckchen zu Trudi am rechten Ufer" if carry == "brief" else "Bring die Laterne zu Barsch auf den Steg"
	if done.size() >= NEED:
		if close.call(TOWER, 34.0):
			return "Rauf: Krone, Walrücken, Leuchtturm!    " + other if sea.solid and whale.leap() > 0.0 else "Halte {stomp}, wenn der Wal springt, und lass los, wenn er ganz oben ist"
		return "Der Wal springt am Leuchtturm. Halte ihn in der Luft fest!"
	if not done.has("piraten") and close.call(RAFT, 13.0):
		return "Jetzt wegkicken!" if sea.solid and pirates.any(func(e: Pirat) -> bool: return is_instance_valid(e) and e.sunk) else ("Piraten: Mach das Meer flüssig, dann sinken sie ein.    " + other if sea.solid else "Sie strampeln!    " + other)
	if not done.has("ball") and close.call(KICKOFF, 16.0) and sea.solid:
		return "Anrennen oder {whirl} schießt die Kirsche"
	if not done.has("wrack") and close.call(WRECK, 12.0) and not sea.solid:
		return "{stomp} tippen: Druckwelle sprengt die Kiste    {whirl} Schub" if not chest.open else "Schnapp dir die Laterne"
	if not done.has("brief") and close.call(Vector3(18, 0, -6), 13.0):
		return "Rauf auf die Fontänen!    Passt es nicht? " + other if sea.solid else "Lass los, wenn die Fontänen eine Treppe bilden"
	return other + "    Wer ein ! hat, braucht dich"


# --- Fest ---

func _celebrate() -> void:
	festival = true
	_done = true
	_night_goal = 1.0
	set_night(maxf(night, 0.9))
	_beam.visible = true
	_glow[_glow.find_custom(func(g: Array) -> bool: return g[2] == 0.05)][2] = 6.0
	whale.party = true
	Music.jingle("win")
	Music.excite(30.0)
	Sfx.play("cheer", 1.0, 0.0)
	Juice.add_shake(0.3)
	hud.show_title("Das Fest beginnt!", "Der Hafen leuchtet wieder")
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.visual.dance(9.0)
	for f in folk:
		f.dancing = true
		f.some(["Er leuchtet!", "Hurra!", "Musik!", "Tanzt!"], 0.5)
	for i in 34:
		var a := randf() * TAU
		var r := randf_range(6.0, 46.0)
		var tone: Color = TONES.values()[i % 5]
		get_tree().create_timer(i * 0.16).timeout.connect(func() -> void: _lift_off(Vector3(cos(a) * r, TOP + 2.0, sin(a) * r), tone, randf_range(1.0, 1.7)))
	var turn := [player.global_position.x * 0.01]
	camera.stage = func(delta: float) -> Transform3D:
		turn[0] += delta * 0.16
		var t := Transform3D(Basis.IDENTITY, Vector3(sin(turn[0]) * 40.0, TOP + 21.0, -14.0 + cos(turn[0]) * 40.0))
		return t.looking_at(Vector3(0, TOP + 9.0, -20))
	await get_tree().create_timer(10.0).timeout
	camera.stage = Callable()
	player.frozen = false
	hud.say("Laternen %d / 5     Flaschenpost %d / 5     Bleib, solange du magst!" % [done.size(), bottles], 6.0)


func _party(delta: float) -> void:
	_party_time -= delta
	if _party_time > 0.0:
		return
	_party_time = randf_range(0.45, 1.3)
	var a := randf() * TAU
	var at := Vector3(cos(a) * randf_range(10, 34), TOP + randf_range(17, 27), -8.0 + sin(a) * randf_range(10, 30))
	Kit.confetti(self, at, 130)
	Kit.ring(self, at, Color.from_hsv(randf(), 0.55, 1.0), 9.0, 0.8)
	Sfx.at("rocket", at, randf_range(0.8, 1.2), -10.0)
	Sfx.at("boom", at, randf_range(1.4, 2.0), -12.0)
