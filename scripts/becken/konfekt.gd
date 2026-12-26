class_name Konfekt
## Gebackene Modelle und Gelände aus models/becken/ einsetzen. Erzeugt werden sie von tools/baecker.


## Ein Modell. opt: tint (Farbe der einfärbbaren Stellen), glow, sway, scale, turn (rad), shadow (false = keiner)
static func model(parent: Node, _name: String, pos := Vector3.ZERO, _opt := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.position = pos
	parent.add_child(mi)
	return mi
