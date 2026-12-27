class_name Karte
## Maße des Puddingbeckens: Höhen, Schüsseln und die Nähte zwischen den Abschnitten.
## Beschreibung in PLAN_PUDDINGBECKEN.md. Der Weg läuft nach -Z.

const HIGH := 90.0 ## Meeresspiegel der oberen Schüssel
const LOW := 40.0 ## Meeresspiegel der unteren Schüssel

const BOWL_HIGH := Vector3(0, HIGH, -180) ## Mitte der oberen Schüssel
const BOWL_HIGH_R := 230.0
const BOWL_LOW := Vector3(0, LOW, -1560)
const BOWL_LOW_R := 620.0
const BELLY := Vector3(2000, LOW, 0) ## der Bauch des Wals liegt weit abseits
const ARENA := Vector3(44, LOW, -1078) ## Mitte des Krawallkuchens: Hier landet Klecks nach dem Flaschenturm
const GATE := -2.06 ## Richtung des Arenators, es zeigt zum Wal

enum { ANY, SOLID, LIQUID }

## Je Abschnitt: Startpunkt (Füße), Blickrichtung (rad), Zustand des Meers, mit Glocke?
const SEAMS := {
	1: [Vector3(0, HIGH, 14), 0.0, SOLID, false],
	2: [Vector3(0, HIGH + 1, -101), 0.0, SOLID, false],
	3: [Vector3(0, HIGH - 6, -217), 0.0, LIQUID, true],
	4: [Vector3(0, HIGH - 2, -402), 0.0, LIQUID, true],
	5: [Vector3(0, LOW - 6, -965), 0.0, LIQUID, true],
	6: [Vector3(44, LOW + 2, -1076), 0.0, SOLID, true],
	7: [Vector3(31, LOW + 2, -1103), 0.48, SOLID, true],
	8: [Vector3(0, LOW + 5, -1200), 0.0, LIQUID, true],
	9: [Vector3(-26, LOW + 1.1, -1936), -1.3, LIQUID, true],
	10: [Vector3(0, LOW + 27, -1988), 0.0, LIQUID, true],
}


## Nummer des Abschnitts an einer Stelle.
static func nr_at(pos: Vector3) -> int:
	if pos.x > 3000.0: # der Strudel liegt weit abseits
		return 10
	if pos.x > 1000.0:
		return 7
	if Vector2(pos.x - ARENA.x, pos.z - ARENA.z).length() < 25.0 and pos.y < LOW + 14.0:
		return 6
	var z := pos.z
	if z > -103.0: return 1 # der Ofen auf der Törtcheninsel gehört schon zu 2
	if z > -215.0: return 2
	if z > -400.0: return 3
	if z > -925.0 or z > -960.0 and pos.y > LOW + 4.0: return 4 # am Fuß des Wasserfalls beginnt die Stadt
	if z > -1072.0 and pos.y < LOW + 14.0 or z > -1050.0: return 5
	if z > -1190.0: return 7
	if z > -1930.0: return 8
	if z > -1986.0: return 9
	return 10


## Meeresspiegel an einer Stelle: oben, unten oder im Bauch.
static func sea_at(pos: Vector3) -> float:
	return HIGH if pos.z > -400.0 and pos.x < 1000.0 else LOW
