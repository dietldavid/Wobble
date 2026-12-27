class_name Form
extends Node3D
## Eine Verwandlung. Hängt als Kind an Klecks und greift nur über die Funktionen hier ein;
## player.gd kennt keine einzelne Verwandlung. Werte stehen in tuning.gd.

var p: Player
var title := ""
var plain := false ## nimmt das normale Schweben weg
var hands_free := true ## Düsenstoß und langer Kreisel gehen auch verwandelt
var facing := INF ## feste Blickrichtung (rad), INF = Klecks dreht sich selbst


func _init(player: Player) -> void:
	p = player


## Nach dem Ofen: Aussehen anbauen, Körper ändern.
func enter() -> void:
	pass


## Rückverwandlung: alles wiederherstellen.
func leave() -> void:
	pass


## Klecks wurde versetzt (Neustart, Checkpoint).
func reset() -> void:
	pass


## Eigene Bewegung. true = dieser Schritt ist erledigt, die normale Bewegung entfällt.
func drive(_delta: float) -> bool:
	return false


## Eigene senkrechte Bewegung in der Luft. true = Schwerkraft und Schweben entfallen.
func lift(_delta: float) -> bool:
	return false


## Schneebesen-Taste. true = verbraucht.
func whirl() -> bool:
	return false


## Stampf-Taste. true = verbraucht.
func stomp() -> bool:
	return false


func stomped(_power: float) -> void:
	pass


## Treffer. true = abgefangen.
func shields(_from: Vector3) -> bool:
	return false


func speed() -> float:
	return 1.0


## Halt in der Luft: klein = Schwung bleibt nach einem Wurf erhalten.
func air_grip() -> float:
	return 1.0


## Eigene Kamera. true = die normale Kamera entfällt in diesem Bild.
func camera(_cam: FollowCamera, _delta: float) -> bool:
	return false


## Eigene Haltung: arm_l, arm_r (Vector2), lean (float), mood, foot (float). Leer = normal.
func pose() -> Dictionary:
	return {}
