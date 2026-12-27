class_name Lehre
extends Node
## Zeigt die Tasten für Schub, Düsenstoß und langen Kreisel genau dann, wenn sie gerade helfen, und nur
## bis man sie einmal benutzt hat: Schub bei den Talerbögen, Stoß beim ersten Gegner, Kreisel bei mehreren.

const FIRST := Vector2(-6.0, -34.0) ## z, hier hängen die Taler hoch
const NEAR := 8.5
const TIGHT := 6.0

static var known := {} ## Aktion -> schon benutzt

var level: Becken
var _flown := 0.0
var _rest := 0.0


func _init(of: Becken) -> void:
	level = of


func _physics_process(delta: float) -> void:
	var p := Player.current
	if p == null or p.dead or p.ride or p.frozen or level.in_scene or p.form is DiveForm and (p.form as DiveForm).swimming:
		return
	if p.dash_left > 0.0:
		_learn("dash")
	if p.long_whirl > 0.5:
		_learn("whirl")
	_flown = _flown + delta if p.hovering else 0.0
	if _flown > 0.5:
		_learn("jump")
	if known.size() == 3:
		set_physics_process(false)
		return
	_rest -= delta
	if _rest > 0.0:
		return
	var close := 0
	var tight := 0
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var d := e.global_position.distance_to(p.global_position)
		close += int(d < NEAR)
		tight += int(d < TIGHT)
	if tight >= 2 and not known.has("whirl"):
		level.show_key("whirl", "hold")
	elif close >= 1 and not known.has("dash"):
		level.show_key("dash", "tap")
	elif close == 0 and not known.has("jump") and p.global_position.z < FIRST.x and p.global_position.z > FIRST.y:
		level.show_key("jump", "hold")


## Nach jedem Erfolg kurz Ruhe, damit nicht gleich das nächste Bild kommt.
func _learn(what: String) -> void:
	if not known.has(what):
		known[what] = true
		_rest = 1.5
