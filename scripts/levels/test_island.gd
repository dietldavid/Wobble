class_name TestIsland
extends Level
## Testinsel: hier wird das Spielgefühl eingestellt; die Tests in tests/ laufen darauf.
## Hauptinsel (Stampfen, Wellensprung auf die Kekse), hoher Keks (nur mit starker Welle),
## Minzinsel mit Gummidrops.

var main_island: JellyIsland
var mint_island: JellyIsland


func _init() -> void:
	look_name = "wiese"
	song = "wiese"
	spawn = Vector3(0, 1.5, 6)


func build() -> void:
	look.add_backdrop(Vector3(0, 0, -25), 80, 135, 26, 7)
	main_island = island(Vector3.ZERO, 24.0, {"tone": 0, "bumps": 0.0, "clear": 11.0})
	mint_island = island(Vector3(0, 2, -56), 14.0, {"tone": 1, "bumps": 0.0, "clear": 8.0})
	# Kekse in 3,8 m Höhe: ein normaler Sprung reicht nicht, jeder Wellensprung schon.
	for pos: Vector3 in [Vector3(0, 3.8, -13), Vector3(14, 3.8, 3), Vector3(-14, 3.8, 3)]:
		cookie(pos, 2.6)
		coins(pos + Vector3.LEFT, pos + Vector3.RIGHT, 3)
	# Hoher Keks: vom unteren Keks abspringen, stampfen und die stärkere Welle nehmen.
	cookie(Vector3(8, 8.2, -14), 2.4)
	coin_ring(Vector3(8, 8.3, -14), 1.0, 5)
	cookie(Vector3(0, 4.0, -24), 2.0)
	cookie(Vector3(1.5, 4.0, -33), 2.0)
	for z: float in [-17.0, -19.0, -21.0, -27.0, -29.0, -38.0, -40.0]:
		coin(Vector3(0.5, 5.4, z))
	block(main_island, Vector3(-8, 0, 13), 1.5, 1.3, Color(1, 0.93, 0.95))
	block(main_island, Vector3(-11.5, 0, 12), 1.5, 2.6, Color(1, 0.85, 0.55))
	block(main_island, Vector3(-14.5, 0, 9.5), 1.5, 3.9, Color(0.75, 0.9, 1))
	coin(Vector3(-8, 2.2, 13))
	coin(Vector3(-11.5, 3.5, 12))
	coin(Vector3(-14.5, 4.8, 9.5))
	coin_ring(Vector3.ZERO, 9.0, 16, main_island)
	coin_ring(mint_island.position, 7.0, 8, mint_island)
	foe(Gummidrop.new(mint_island, 1.2), Vector3(-4, 0, -4))
	foe(Gummidrop.new(mint_island, 2.4), Vector3(5, 0, -3))
	prop("lolly", main_island, Vector3(18, 0, -9), Color(1, 0.2, 0.4), 1.2)
	prop("bear", main_island, Vector3(19, 0, 8), Color(1, 0.7, 0.05), 1.3)
	prop("cane", main_island, Vector3(-19, 0, -8), Color(0.1, 0.6, 1), 1.2)
	prop("drop", main_island, Vector3(9, 0, 18), Color(0.55, 0.25, 1), 1.0)
	prop("cream", main_island, Vector3(-4, 0, 20), Color(1, 0.95, 0.92), 1.2)
	prop("strawberry", main_island, Vector3(20.5, 0, -2), Color.WHITE, 1.0)
