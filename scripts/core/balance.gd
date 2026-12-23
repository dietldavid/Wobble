class_name Balance
## Schwierigkeit, Kampf, Zuckerrausch, Zutaten und Rezepte: alle Zahlen an einer Stelle.
## Bewegungswerte stehen in tuning.gd.

enum { EASY, NORMAL, MASTER }

const NAMES: Array[String] = ["Gemütlich", "Normal", "Meisterbäcker"]

## Je Schwierigkeitsgrad ein Wert: [Gemütlich, Normal, Meisterbäcker]
const TABLE := {
	"hearts": [3, 3, 2],
	"attackers": [99, 2, 3], ## so viele Gegner greifen höchstens gleichzeitig an
	"pause": [1.0, 0.72, 0.5], ## Faktor auf die Zeit zwischen zwei Angriffen
	"warn": [1.0, 0.85, 0.7], ## Faktor auf die Dauer der Ankündigung
	"speed": [1.0, 1.15, 1.3],
	"dodge": [0.0, 0.65, 0.9], ## Chance, dem Schneebesen auszuweichen
	"feint": [0.0, 0.3, 0.5], ## Chance, einen Angriff nur anzutäuschen
	"hop_over": [0.0, 1.0, 1.3], ## Gummidrops überspringen Wellen, die flacher sind
	"volley": [1, 2, 3], ## Kleckse je Salve des Sahnespritzers
	"track": [0.0, 0.9, 1.7], ## wie stark der Knacker im Lauf nachlenkt (rad/s)
	"dives": [1, 1, 2], ## Sturzflüge des Brummbonbons hintereinander
	"wave_size": [0.75, 1.0, 1.3], ## Gegnerzahl in Arenen
	"rush": [1.0, 1.0, 0.8], ## wie schnell sich der Zuckerrausch füllt
}

static var level := NORMAL


static func of(key: String) -> Variant:
	return TABLE[key][level]


# --- Zuckerrausch ---
const RUSH_TIME := 8.0
const RUSH_SPEED := 1.3
const RUSH_AMP := 3.0 ## Höhe der goldenen Riesenwelle
const RUSH_WIDTH := 2.3
const RUSH_PER_FOE := 0.17
const RUSH_NEW_KIND := 1.6 ## Faktor, wenn es ein anderer Gegner als der letzte ist
const RUSH_CHAIN := 0.35 ## Zuschlag je Sieg innerhalb von CHAIN_TIME
const RUSH_CHAIN_TIME := 4.0
const RUSH_HIT := 0.3 ## so viel kostet ein Treffer

# --- Zutaten: Gegnerart -> Name und Farbe ---
const ZUTATEN := {
	"gummi": {"name": "Gummisaft", "color": Color(0.45, 0.2, 1.0)},
	"keks": {"name": "Keksbrösel", "color": Color(0.85, 0.5, 0.2)},
	"sahne": {"name": "Schlagsahne", "color": Color(1.0, 0.95, 0.88)},
	"honig": {"name": "Brummhonig", "color": Color(1.0, 0.7, 0.08)},
	"brause": {"name": "Brause", "color": Color(0.3, 0.9, 0.75)},
	"lakritz": {"name": "Lakritz", "color": Color(0.35, 0.2, 0.55)},
	"eis": {"name": "Eiszucker", "color": Color(0.6, 0.9, 1.0)},
	"gold": {"name": "Goldzucker", "color": Color(1.0, 0.85, 0.3)},
}

# --- Rezepte ---
const REZEPTE := {
	"sahne": {"name": "Doppelte Sahne", "text": "Jeder Stampfer schickt eine zweite Welle", "cost": {"sahne": 2, "gummi": 1}, "color": Color(1.0, 0.95, 0.88)},
	"brause": {"name": "Brausepulver", "text": "Ein zweiter Sprung in der Luft", "cost": {"honig": 2, "gummi": 1}, "color": Color(0.3, 0.9, 0.75)},
	"guss": {"name": "Zuckerguss", "text": "Fängt einen Treffer ab und härtet nach", "cost": {"keks": 2, "sahne": 1}, "color": Color(1.0, 0.55, 0.75)},
}
const SAHNE_DELAY := 0.45
const SAHNE_AMP := 0.85
const BRAUSE_HEIGHT := 1.7
const GUSS_REFILL := 18.0
