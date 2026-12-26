extends Abschnitt
## Strömung: Stromschnelle von der oberen in die untere Schüssel. Unten reißender Strom, oben Bobbahn;
## ein Tipp auf Stampfen wechselt. Hindernisse liegen auf dem Takt der Musik.

const STOPS := [ # Punkt, halbe Breite, Querneigung
	[Vector3(0, 89.4, -392), 7.0], [Vector3(0, 88.8, -422), 6.0], [Vector3(16, 85.5, -478), 5.0, -9.0], [Vector3(-14, 82, -540), 5.0, 10.0],
	[Vector3(-34, 79, -600), 5.0, -8.0], [Vector3(6, 75.5, -650), 5.0, -12.0], [Vector3(38, 72.5, -704), 5.5, 6.0], [Vector3(22, 69.5, -764), 5.5, 12.0],
	[Vector3(-18, 67, -812), 5.5, 8.0], [Vector3(-10, 65, -862), 6.0, -6.0], [Vector3(0, 64.2, -905), 8.0]]

## Takt für Takt: O = Schranke oben (abtauchen), U = Gitter unten (fest), L/R/M = Pfeiler links, rechts, Mitte
const PLAN := {2: "O", 4: "U", 6: "O", 7: "L", 8: "U", 9: "R", 10: "O", 11: "U", 13: "M", 14: "O", 15: "U", 16: "O", 18: "L", 19: "U", 20: "O", 21: "U", 22: "O"}

var fluss: Fluss
var bar := 27.7 ## Meter je Takt


func build() -> void:
	song = "pudding"
	var track := Bahn.new(STOPS)
	fluss = Fluss.new(level, track)
	add_child(fluss)
	add_child(Fluss.Rinne.new(track, level.sea_high.solid))
	fluss.exit_push = Vector3(0, 7.5, -23)
	fluss.land_y = Karte.LOW + 0.5
	var points := []
	for s in range(0, int(track.length), 40):
		points.append(track.at(s))
	lay_path(points)
	_channel(track)
	for beat: int in PLAN:
		for kind in (PLAN[beat] as String):
			_hurdle(kind, 18.0 + beat * bar)


func _channel(track: Bahn) -> void:
	var bed := track.ribbon(func(k: float, s: float) -> Vector2:
		var w := track.half(s) + 1.5
		return Vector2(k * w, -7.0 * (1.0 - pow(absf(k), 5.0)) + 1.6 * smoothstep(0.86, 1.0, absf(k))), 20)
	Kit.candy(self, bed, Color(0.45, 0.2, 0.12), Vector3.ZERO, {"rough": 0.6})
	var top := track.ribbon(func(k: float, s: float) -> Vector2: return Vector2(k * (track.half(s) + 0.6), 0.0), 8)
	for liquid: bool in [true, false]:
		var m := Kit.mat(Color(0.2, 0.8, 0.8, 0.45) if liquid else Color(1.0, 0.8, 0.4), 0.2, 0.3)
		if liquid:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := Kit.part(self, top, m)
		mi.visible = not liquid
		level.tipped.connect(func(solid: bool) -> void: mi.visible = solid != liquid)


func _hurdle(kind: String, at_s: float) -> void:
	var track := fluss.track
	var w := track.half(at_s) + 0.6
	var from := Vector3(at_s, -w, 0.25)
	var to := Vector3(at_s + 0.8, w, 4.6)
	var tone := Color(1.0, 0.5, 0.1)
	match kind:
		"U":
			from.z = -6.0
			to.z = -0.45
			tone = Color(0.6, 0.2, 0.9)
		"L": 
			to.y = -0.6
			from.z = -6.0
		"R":
			from.y = 0.6
			from.z = -6.0
		"M":
			from.y = -1.7
			to.y = 1.7
			from.z = -6.0
	var box := BoxMesh.new()
	box.size = Vector3(to.y - from.y, to.z - from.z, to.x - from.x)
	var node := Kit.candy(self, Kit.uncolored(box), tone, track.at(at_s, (from.y + to.y) / 2, (from.z + to.z) / 2), {"glow": 0.4})
	node.basis = track.frame(at_s)
	var o := Fluss.Hurdle.new(from, to, node)
	o.broke = func() -> void:
		node.visible = false
		Kit.burst(self, node.global_position, tone, 30, 10.0, 0.2)
		Sfx.play("crack", 1.0, -4.0)
	fluss.hurdles.append(o)


func _physics_process(_delta: float) -> void:
	var p := level.player
	if p and not p.dead and not fluss.on and p.global_position.y < Karte.HIGH + 3.0 and p.global_position.z < -398.0 and p.global_position.z > -420.0 and p.form:
		fluss.reset_hurdles()
		fluss.begin(p)
