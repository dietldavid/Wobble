class_name Becken
extends Level
## Level 2, das Puddingbecken: zehn Abschnitte an einem Weg, siehe PLAN_PUDDINGBECKEN.md.
## Geladen wird alles auf einmal; gezeichnet und gerechnet wird nur der Abschnitt, in dem Klecks
## ist, mit seinen Nachbarn. Kippt Klecks ein Meer, kippt die ganze Welt.

signal tipped(solid: bool)

const FILES := {1: "a01_haut", 2: "a02_einbruch", 3: "a03_fontaenen", 4: "a04_stroemung", 5: "a05_konditorei",
	6: "a06_krawall", 7: "a07_im_wal", 8: "a08_walritt", 9: "a09_sprung", 10: "a10_baron"}
const NEXT_TO := {1: [2], 2: [1, 3], 3: [2, 4], 4: [3, 5], 5: [4, 6, 7], 6: [5, 7], 7: [5, 6, 8], 8: [7, 9], 9: [8, 10], 10: [9]}

static var only: Array = [] ## Tests: nur diese Abschnitte laden, leer = alle
static var first := 1 ## hier beginnt Klecks

var sections := {} ## Nummer -> Abschnitt
var here := 0
var sea_high: Meer
var sea_low: Meer
var rasts: Array[Rast] = []
var last: Rast ## zuletzt erreichter Rückkehrpunkt
var in_scene := false
var last_ride_end := -9.0 ## Waves.time, als die letzte Fahrt endete
var warming := false ## wird gerade vorab gezeichnet: Kippen zählt nicht
var _scene_time := 0.0


func _init() -> void:
	room = true
	home = "title" if Game.only_becken else "spielplatz"
	title = "Puddingbecken"
	subtitle = "Fest oder flüssig?"
	song = ""
	title_later = first == 1 and ResourceLoader.exists("res://scripts/becken/%s.gd" % FILES[1])


func make_look() -> WorldLook:
	return Lichtwelt.new()


func build() -> void:
	_konditoren = 5
	var seam: Array = Karte.SEAMS[first]
	var solid: bool = seam[2] != Karte.LIQUID
	sea_high = Meer.new(Karte.BOWL_HIGH_R, solid)
	sea_high.position = Karte.BOWL_HIGH
	add_child(sea_high)
	sea_low = Meer.new(Karte.BOWL_LOW_R, solid)
	sea_low.position = Karte.BOWL_LOW
	add_child(sea_low)
	add_child(Etagere.new())
	sea_high.tipped.connect(func(now: bool) -> void:
		if not warming:
			tipped.emit(now))
	for nr: int in FILES:
		var file := "res://scripts/becken/%s.gd" % FILES[nr]
		if not (only.is_empty() or nr in only) or not ResourceLoader.exists(file):
			continue
		var s := (load(file) as GDScript).new() as Abschnitt
		s.nr = nr
		s.level = self
		s.name = FILES[nr]
		s.fern.name = FILES[nr] + "_fern"
		add_child(s.fern)
		add_child(s)
		sections[nr] = s
		s.build()
		BandeOrte.fill(s)
	spawn = seam[0] + Vector3.UP * 0.6
	spawn_yaw = seam[1]


func started() -> void:
	if not Game.data.snack.is_empty():
		player.snack.take(Game.data.snack)
	if Karte.SEAMS[first][3]:
		player.become(DiveForm.new(player))
	player.defeated.connect(func() -> void: _back_to_rast.call_deferred())
	player.went_back.connect(_called_back)
	_go_to(first)


func _physics_process(delta: float) -> void:
	super(delta)
	_ambience()
	if player == null or player.dead or in_scene:
		return
	var nr := Karte.nr_at(player.global_position)
	if nr != here and sections.has(nr):
		_go_to(nr)


## Klangkulisse unter der Musik, je nach Ort und ob der Kopf unter Wasser ist.
func _ambience() -> void:
	var bed := ["bett_haut", -17.0]
	if here == 7:
		bed = ["bett_bauch", -13.0]
	elif here == 5 and sections.has(5) and sections[5].inside:
		bed = ["bett_haus", -13.0]
	elif here == 4:
		bed = ["bett_strom", -14.0]
	elif here == 6:
		bed = ["bett_menge", -14.0]
	elif Music.is_under():
		bed = ["bett_tief", -14.0]
	elif here == 10:
		bed = ["bett_menge", -16.0]
	elif here >= 8:
		bed = ["bett_abend", -15.0]
	Sfx.bed(bed[0], bed[1])


func _go_to(nr: int) -> void:
	if sections.has(here):
		sections[here].leave()
	here = nr
	for n: int in sections:
		sections[n].active = n == nr or n in NEXT_TO[nr]
	var s: Abschnitt = sections.get(nr)
	if s == null:
		return
	(look as Lichtwelt).mood(s.mood if s.mood else str(nr))
	if s.song:
		Music.play(s.song)
	camera.guide = s.guide_yaw
	s.enter()


# --- Rückkehrpunkte ---

func add_rast(r: Rast) -> void:
	var index := rasts.size()
	rasts.append(r)
	r.reached.connect(func() -> void:
		last = r
		if id:
			Game.remember_checkpoint(id, index, player.coins))


## Über das Pausenmenü zurück. Geführte Fahrten (Walmaul, Walritt, Strudel) laufen weiter: An ihnen hängt, wie es weitergeht.
func _called_back() -> void:
	if player.ride and not player.ride is Wurf and here != 4:
		return
	_back_to_rast()


## Alle Herzen verloren: Meer wie am Rückkehrpunkt, Abschnitt neu aufstellen.
func _back_to_rast() -> void:
	if player.ride:
		(player.ride as Fahrt).finish(player)
	var state: int = last.state if last else Karte.SEAMS[first][2]
	if state != Karte.ANY:
		settle(state == Karte.SOLID)
	if last:
		camera.yaw = last.yaw
	for n: int in sections:
		if sections[n].active:
			sections[n].restart()


## Ganze Welt ohne laufende Farbgrenze auf einen Zustand setzen.
func settle(solid: bool) -> void:
	for w: Water in Water.all.duplicate():
		if w is Meer:
			(w as Meer).settle(solid)
		elif w is Sea and (w as Sea).solid != solid:
			(w as Sea).turn(solid, w.global_position)


func is_solid() -> bool:
	return sea_high.solid


func found(index: int) -> void:
	if id:
		Game.rescue(id, index)
	hud.found_konditor(index)


# --- Regie ---

## Kurze Szene, mit await aufrufen. shot(t) liefert das Kamerabild (Transform3D) zur Sekunde t.
## Klecks hält still. Springen, Stampfen oder Wirbeln kürzen ab, dann kommt true zurück.
## opt: fov, frozen (false = Klecks bleibt steuerbar), skip (false = nicht abkürzbar)
func play_scene(seconds: float, shot: Callable, opt := {}) -> bool:
	in_scene = true
	_scene_time = 0.0
	var skipped := false
	player.frozen = opt.get("frozen", true)
	hud.cinema(true)
	camera.stage_fov = opt.get("fov", 60.0)
	camera.stage = func(delta: float) -> Transform3D:
		_scene_time += delta
		return shot.call(minf(_scene_time, seconds))
	while _scene_time < seconds and not skipped:
		await get_tree().physics_frame
		if opt.get("skip", true) and _scene_time > 0.5 and not get_tree().paused:
			skipped = Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("stomp") or Input.is_action_just_pressed("whirl")
	camera.stage = Callable()
	hud.cinema(false)
	player.frozen = false
	in_scene = false
	return skipped


## Tastenbild neben Klecks, solange es jeden Schritt aufgerufen wird. how: "tap", "hold" oder "release".
func show_key(action: String, how := "tap") -> void:
	hud.key_bubble(action, how)


## Hinter der geschlossenen Blende einmal jeden Abschnitt zeichnen, fest und flüssig, damit
## später nichts ruckelt.
func prewarm_views() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var scout := Camera3D.new()
	scout.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(scout)
	scout.make_current()
	var start := is_solid()
	warming = true
	for nr: int in sections:
		var s: Abschnitt = sections[nr]
		var was := s.active
		s.active = true
		for k: float in [0.1, 0.6]:
			if s.path.point_count < 2:
				break
			var at := s.path.sample_baked(s.path.get_baked_length() * k)
			var to := s.path.sample_baked(s.path.get_baked_length() * minf(k + 0.2, 1.0))
			settle(k < 0.5)
			scout.global_position = at + Vector3.UP * 4.0
			if (to - at).length() > 1.0:
				scout.look_at(to)
			for i in 2:
				await get_tree().process_frame
		s.active = was
	settle(start)
	warming = false
	camera.make_current()
	scout.queue_free()
