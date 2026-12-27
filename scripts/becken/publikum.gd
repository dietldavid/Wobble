class_name Publikum
extends MultiMeshInstance3D
## Gummibärchen, die zuschauen: wippen im Takt und springen, wenn cheer() kommt.

const TONES := [Color(1, 0.25, 0.3), Color(1, 0.75, 0.15), Color(0.35, 0.85, 0.35), Color(1, 0.5, 0.15), Color(0.95, 0.95, 0.85)]

var seats: Array[Transform3D] = []
var _joy := 0.0
var _mm: MultiMesh


## Eine Schar Bärchen (Modell stadt_baer), bunt eingefärbt. Ort und Lage setzt, wer sie braucht.
static func herd(n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Konfekt.mesh("stadt_baer")
	mm.instance_count = n
	for i in n:
		var c: Color = (TONES[(i * 7) % 5] as Color).srgb_to_linear()
		mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, 1.0))
	return mm


func _ready() -> void:
	_mm = herd(seats.size())
	for i in seats.size():
		_mm.set_instance_transform(i, seats[i])
	multimesh = _mm
	Konfekt.look(self, {"glow": 0.12, "shadow": false})
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func cheer(much := 1.0) -> void:
	_joy = maxf(_joy, much)
	Sfx.play("cheer", 1.0, -4.0)


func _process(delta: float) -> void:
	_joy = move_toward(_joy, 0.0, delta * 0.35)
	var beat := Music.beat() * PI
	for i in seats.size():
		var hop := absf(sin(beat + i * 0.35)) * (0.12 + _joy * 1.3)
		_mm.set_instance_transform(i, Transform3D(seats[i].basis * Basis(Vector3.BACK, sin(beat + i) * 0.12), seats[i].origin + Vector3.UP * hop))
