class_name Orgel
extends Node3D
## Fontänenorgel: fünf Pfeifen tanzen im Takt durch vier Akkorde. Einer davon ist eine Treppe, in einem
## anderen steht die letzte Pfeife ganz hoch. Einfrieren hält den Akkord fest.

const CHORDS := [ # Höhe je Pfeife
	[6.5, 1.0, 6.5, 1.0, 6.5],
	[2.0, 4.0, 6.0, 8.0, 10.0], # die Treppe
	[9.0, 3.0, 1.0, 3.0, 9.0],
	[1.0, 7.0, 2.0, 7.0, 13.0], # hoch zum Nest
]
const TONES := [[0, 7, 4, 7, 12], [0, 4, 7, 12, 16], [5, 9, 12, 9, 17], [7, 11, 14, 11, 19]]
const HOLD := 1.15
const MOVE := 0.55

var sea: Sea
var pipes: Array[Pfeife] = []
var clock := 0.0
var _beat := -1


class Pfeife extends TipThings.Geyser:
	var organ: Orgel
	var nr := 0

	func at_time(_t: float) -> float:
		return organ.height_at(nr, organ.clock)


func _init(of: Sea) -> void:
	sea = of


## Pfeife an dieser Stelle auf dem Pegel, dazu ein Kragen aus Zuckerguss.
func add(at: Vector3) -> void:
	var g := Pfeife.new(sea)
	g.organ = self
	g.nr = pipes.size()
	g.position = at
	add_child(g)
	pipes.append(g)


static func height_at(i: int, t: float) -> float:
	var step := HOLD + MOVE
	var k := int(t / step) % CHORDS.size()
	var part := fmod(t, step)
	var now: float = CHORDS[k][i]
	var next: float = CHORDS[(k + 1) % CHORDS.size()][i]
	return lerpf(now, next, smoothstep(0.0, 1.0, (part - HOLD) / MOVE)) + 0.08 * sin(t * 9.0 + i)


func beat() -> int:
	return int(clock / (HOLD + MOVE)) % CHORDS.size()


func _physics_process(delta: float) -> void:
	if sea.solid:
		return
	clock += delta
	var now := int((clock + 0.25) / (HOLD + MOVE)) # der Ton kommt, sobald die Pfeifen stehen
	if now == _beat:
		return
	_beat = now
	var p := Player.current
	if p == null or p.global_position.distance_to(pipes[2].global_position) > 45.0:
		return
	var chord := now % CHORDS.size()
	for i in pipes.size():
		var note: int = TONES[chord][i]
		var wait := 0.07 * i if chord == 1 else 0.0 # die Treppe klingt als Lauf nach oben
		get_tree().create_timer(wait, false).timeout.connect(func() -> void:
			if is_instance_valid(self) and not sea.solid:
				Sfx.from("pfeife", pipes[i].global_position, pow(2.0, note / 12.0) * 0.5, -5.0)
				Kit.ring(self, pipes[i].global_position + Vector3.UP * pipes[i].tall, Color(1, 0.95, 0.6) if chord == 1 else Color(0.8, 1, 1), 2.4))
