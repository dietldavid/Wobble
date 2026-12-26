class_name Abschnitt
extends Node3D
## Ein Abschnitt des Puddingbeckens. Unterklassen (a01_haut.gd …) bauen in build() alles in
## Weltkoordinaten, denn der Abschnitt selbst steht im Ursprung. Schläft er, ist alles darunter
## unsichtbar und rechnet nicht; nur was unter fern hängt, bleibt immer sichtbar.

var nr := 0
var level: Becken
var fern := Node3D.new() ## Gelände und große Silhouetten, die man von überall sehen soll
var path := Curve3D.new() ## Weg durch den Abschnitt: führt Kamera, Fischschwarm und Testläufe
var song := "pudding"
var mood := "" ## Stimmung aus Lichtwelt.MOODS, leer = Nummer des Abschnitts
var active := true:
	set(on):
		if on == active:
			return
		active = on
		visible = on
		process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		if on:
			wake()
		else:
			sleep()


func _init() -> void:
	path.bake_interval = 1.0


# --- Von Unterklassen gefüllt ---

## Einmal beim Laden, noch ohne Klecks.
func build() -> void:
	pass


## Der Abschnitt wird sichtbar (Klecks ist hier oder nebenan) oder schläft ein.
func wake() -> void:
	pass


func sleep() -> void:
	pass


## Klecks kommt an oder geht weiter.
func enter() -> void:
	pass


func leave() -> void:
	pass


## Alle Herzen verloren, Klecks steht wieder am Rückkehrpunkt: Rätsel und Gegner zurücksetzen.
func restart() -> void:
	pass


# --- Bausteine ---

func player() -> Player:
	return level.player


## Weg aus einzelnen Punkten, weich gerundet.
func lay_path(points: Array) -> void:
	path.clear_points()
	for i in points.size():
		var reach: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		path.add_point(points[i], -reach, reach)


## Gierwinkel des Wegs dort, wo Klecks gerade ist; INF = keine Führung.
func guide_yaw() -> float:
	if path.point_count < 2:
		return INF
	var s := path.get_closest_offset(level.player.global_position)
	var d := path.sample_baked(minf(s + 9.0, path.get_baked_length())) - path.sample_baked(s)
	if Vector2(d.x, d.z).length() < 1.0:
		return INF
	return atan2(-d.x, -d.z)


func coin(pos: Vector3, on: Walkable = null) -> Coin:
	var c := Coin.new(on)
	c.position = pos
	add_child(c)
	level.total += 1
	return c


## Reihe von a nach b; arc hebt die Mitte an und zeigt so eine Sprungbahn.
func coins(a: Vector3, b: Vector3, n: int, arc := 0.0, on: Walkable = null) -> void:
	for i in n:
		var f := float(i) / maxi(n - 1, 1)
		coin(a.lerp(b, f) + Vector3.UP * 4.0 * f * (1.0 - f) * arc, on)


## Taler, die erst durch etwas herausfallen (Krug, Gegner, Spielerei). worth schon beim Bauen anmelden: level.total += worth.
func spill(pos: Vector3, n: int, on: Walkable = null) -> void:
	for i in n:
		var a := TAU * i / n
		var c := Coin.new(on)
		c.position = pos + Vector3(cos(a), 0.4, sin(a)) * 1.2
		add_child(c)


## Unsichtbarer fester Kasten (Wände, Kamera). Für sichtbares Gelände Konfekt.land benutzen.
func wall(pos: Vector3, size: Vector3, turn := 0.0, layers := Walkable.LAYER_SOLID | Walkable.LAYER_CAMERA) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layers
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)
	body.position = pos
	body.rotation.y = turn
	add_child(body)
	return body


## Rückkehrpunkt. at = Windlicht, stand = hier kommt Klecks zurück, state = Karte.SOLID, LIQUID oder ANY.
func rast(at: Vector3, stand: Vector3, yaw := 0.0, state := Karte.ANY) -> Rast:
	var r := Rast.new(at, stand, yaw, state)
	r.nr = nr
	add_child(r)
	level.add_rast(r)
	return r


## Mini-Konditor. index 0..4 = Versteck 1..5.
func konditor(index: int, pos: Vector3) -> Pickups.Konditor:
	var k := Pickups.Konditor.new(index, level.id != "" and index in Game.konditoren(level.id))
	k.position = pos
	k.rescued.connect(level.found)
	add_child(k)
	return k
