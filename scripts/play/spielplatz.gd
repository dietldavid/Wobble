class_name Spielplatz
extends Level
## Lobby zum Ausprobieren: Tore zu den Testräumen.

const ROOMS := [
	["raum_kugel", "Bonbonkugel", Color(1.0, 0.35, 0.55)],
	["raum_glocke", "Taucherglocke", Color(0.2, 0.75, 1.0)],
	["raum_lasso", "Karamell-Lasso", Color(1.0, 0.6, 0.1)],
	["raum_arena", "Krawallkuchen", Color(0.9, 0.12, 0.25)],
	["raum_puddingbecken", "Puddingbecken", Color(0.15, 0.85, 0.8)],
	["raum_wind", "Windbeutel", Color(0.95, 0.75, 0.5)],
	["raum_lampe", "Knisterlampe", Color(0.6, 0.35, 1.0)],
	["raum_sahne", "Spritzbeutel", Color(0.6, 0.9, 1.0)],
]

var doors: Array[Backstube.Door] = []


static func make_room(id: String) -> Level:
	match id:
		"raum_kugel": return RoomBall.new()
		"raum_glocke": return RoomDive.new()
		"raum_lasso": return RoomLasso.new()
		"raum_wind": return RoomPuff.new()
		"raum_lampe": return RoomLamp.new()
		"raum_sahne": return RoomCream.new()
		"raum_arena": return RoomArena.new()
		"raum_puddingbecken": return Becken.new()
		"raum_kipp": return RoomKipp.new()
		"raum_hafen": return RoomHafen.new()
		"raum_becken": return RoomBecken.new()
	push_error("Unbekannter Raum: " + id)
	return Spielplatz.new()


func _init() -> void:
	look_name = "backstube"
	song = "hub"
	title = "Spielplatz"
	subtitle = "Verwandlungen, Arena und das neue Puddingbecken"
	spawn = Vector3(0, 0.8, 8)


func build() -> void:
	look.add_backdrop(Vector3.ZERO, 80, 140, 24, 2)
	var isle := island(Vector3.ZERO, 21.0, {"clear": 18.0, "bumps": 0.0})
	for i in ROOMS.size():
		var a := lerpf(-1.25, 1.25, i / (ROOMS.size() - 1.0))
		var d := Backstube.Door.new(ROOMS[i][0], ROOMS[i][2], ROOMS[i][1])
		d.position = Vector3(sin(a), 0, -cos(a)) * 17.5
		d.rotation.y = -a
		add_child(d)
		doors.append(d)
	decorate(isle, ["lolly", "bear", "cane"], 5, 4)


func started() -> void:
	if not Game.data.snack.is_empty():
		player.snack.take(Game.data.snack)
