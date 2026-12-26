class_name Rast
extends Pickups.Checkpoint
## Rückkehrpunkt im Puddingbecken: ein Windlicht aus Zucker, das an Land, auf dem Wasser und unter
## Wasser brennt. Merkt sich Ort, Blickrichtung und den Zustand des Meers.

var nr := 0 ## Abschnitt
var yaw := 0.0
var state := Karte.ANY
var stand := Vector3.ZERO ## hier kommt Klecks zurück (Füße, Welt)
var wide := 0.0 ## > 0: gilt für jeden, der auf dieser Breite vorbeikommt, egal in welcher Höhe
var near := 5.0 ## so nah zählt als erreicht


func _init(at: Vector3, back_at: Vector3, turn: float, sea_state: int) -> void:
	super(null)
	position = at
	stand = back_at
	yaw = turn
	state = sea_state


func _ready() -> void:
	super()


func _physics_process(_delta: float) -> void:
	if lit:
		_flame.scale = Vector3(0.9, 1.5 + sin(Waves.time * 13.0) * 0.18, 0.9)
		return
	var p := Player.current
	if p == null or p.dead:
		return
	var d := p.global_position - global_position
	if d.length() < near or absf(d.x) < wide and absf(d.z) < 4.0 and absf(d.y) < 30.0:
		light(true)
		p.checkpoint = stand
		p.heal()
		reached.emit()
