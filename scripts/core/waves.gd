extends Node
## Autoload "Waves": das Wellenfeld der Welt.
##
## Radius und Stärke jeder Welle werden nur hier berechnet. Shader und Spiellogik
## bekommen dieselben Zahlen und setzen sie in dieselbe Formel ein:
##   lift() hier  ==  wave_lift() in shaders/wave.gdshaderinc
## tests/ vergleicht beide Seiten Punkt für Punkt.

const MAX := 16 ## auch in wave.gdshaderinc
const RIPPLE := 1.9 ## auch in wave.gdshaderinc
const TERRAIN := 9000.0 ## Bezugshöhe ab hier: Gelände, dem Wellen bergauf und bergab folgen (auch in wave.gdshaderinc)


class Wave:
	var id := 0
	var origin := Vector3.ZERO
	var age := 0.0
	var amp := 1.0
	var speed := Tuning.WAVE_SPEED
	var width := Tuning.WAVE_WIDTH
	var by_player := false
	var harm := false ## stachelig: tut weh und trägt nicht

	func radius_at(t: float) -> float:
		return t * speed

	func strength_at(t: float) -> float:
		return amp * smoothstep(0.0, Tuning.WAVE_RISE_TIME, t) * exp(-t * Tuning.WAVE_DECAY) \
				* (1.0 - smoothstep(Tuning.WAVE_LIFE - 0.6, Tuning.WAVE_LIFE, t))


## Ergebnis von crest_near(): wo man relativ zum nächsten Wellenkamm steht.
class Crest:
	var wave: Wave
	var offset := 0.0 ## Meter; negativ = hinter dem Kamm
	var amp := 0.0
	var dir := Vector3.ZERO ## Laufrichtung der Welle an dieser Stelle


var time := 0.0
var active: Array[Wave] = []
## Stelle, an der gerade ein Wellensprung möglich ist (x, z, Helligkeit) - lässt den Kamm leuchten.
var hot := Vector3.ZERO

## Gemeinsames Lackmaterial aller Figuren und Dekorationen.
var candy := ShaderMaterial.new()
## Klecks' Füße; Gras und Schokolade reagieren darauf.
var feet := Vector3(0, -999, 0)

var _materials: Array[ShaderMaterial] = []
var _next_id := 1


func _ready() -> void:
	process_physics_priority = -100
	process_priority = 100
	candy.shader = preload("res://shaders/candy.gdshader")
	register(candy)


func _physics_process(delta: float) -> void:
	time += delta
	for i in range(active.size() - 1, -1, -1):
		active[i].age += delta
		if active[i].age >= Tuning.WAVE_LIFE:
			active.remove_at(i)


## Gezeichnet wird zwischen zwei Physikschritten, passend zur Interpolation der Figuren.
func _process(_delta: float) -> void:
	var back := (1.0 - Engine.get_physics_interpolation_fraction()) / Engine.physics_ticks_per_second
	upload(back)


func upload(back := 0.0) -> void:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	a.resize(MAX)
	b.resize(MAX)
	for i in active.size():
		var w := active[i]
		var t := maxf(w.age - back, 0.0)
		a[i] = Vector4(w.origin.x, w.origin.z, w.radius_at(t), w.strength_at(t))
		b[i] = Vector4(w.origin.y, w.width, 2.0 if w.harm else (1.0 if w.by_player else 0.0), 0.0)
	for m in _materials:
		m.set_shader_parameter("wave_a", a)
		m.set_shader_parameter("wave_b", b)
		m.set_shader_parameter("wave_count", active.size())
		m.set_shader_parameter("wave_time", time - back)
		m.set_shader_parameter("wave_hot", hot)
		m.set_shader_parameter("feet", feet)


func register(material: ShaderMaterial) -> void:
	if not material in _materials:
		_materials.append(material)


## Meldet ein Material an, solange node im Baum ist, auch wenn er herausgenommen und wieder eingesetzt wird.
func bind(node: Node, material: ShaderMaterial) -> void:
	if node.is_inside_tree():
		register(material)
	node.tree_entered.connect(register.bind(material))
	node.tree_exiting.connect(unregister.bind(material))


func unregister(material: ShaderMaterial) -> void:
	_materials.erase(material)


func clear() -> void:
	active.clear()
	hot = Vector3.ZERO
	feet = Vector3(0, -999, 0)


func add(origin: Vector3, amp: float, by_player: bool, speed := Tuning.WAVE_SPEED, width := Tuning.WAVE_WIDTH) -> Wave:
	if active.size() >= MAX:
		active.remove_at(0)
	var w := Wave.new()
	w.id = _next_id
	_next_id += 1
	w.origin = origin
	w.amp = amp
	w.speed = speed
	w.width = width
	w.by_player = by_player
	active.append(w)
	return w


## Wellen wirken nur auf Flächen in ähnlicher Höhe.
static func reach(wave_y: float, base_y: float) -> float:
	if base_y >= TERRAIN:
		return 1.0
	return 1.0 - smoothstep(2.0, 4.0, absf(wave_y - base_y))


## Leichtes Atmen des Gelees, auch ohne Wellen.
func idle(x: float, z: float) -> float:
	return 0.05 * sin(x * 0.9 + time * 1.7) * sin(z * 0.8 + time * 1.3)


func lift(x: float, z: float, base_y: float, only_player := false) -> float:
	var h := 0.0
	for w in active:
		if only_player and not w.by_player:
			continue
		var dx := x - w.origin.x
		var dz := z - w.origin.z
		var k := (sqrt(dx * dx + dz * dz) - w.radius_at(w.age)) / w.width
		if absf(k) > 4.0:
			continue
		h += w.strength_at(w.age) * exp(-k * k) * cos(k * RIPPLE) * reach(w.origin.y, base_y)
	return h


## Der nächstgelegene tragfähige Kamm, oder null. toward: bevorzugte Laufrichtung.
func crest_near(pos: Vector3, base_y: float, max_dist: float, toward := Vector3.ZERO) -> Crest:
	var best: Crest = null
	var best_score := INF
	for w in active:
		var r := w.radius_at(w.age)
		var amp := w.strength_at(w.age) * reach(w.origin.y, base_y)
		if w.harm or r < Tuning.RIDE_MIN_RADIUS or amp < Tuning.RIDE_MIN_AMP:
			continue
		var d := Vector3(pos.x - w.origin.x, 0, pos.z - w.origin.z)
		var dist := d.length()
		var offset := dist - r
		if absf(offset) > max_dist:
			continue
		var dir := d / dist if dist > 0.3 else toward
		var score := absf(offset) + (0.0 if toward.dot(dir) > 0.3 else 1.0)
		if score < best_score:
			best_score = score
			best = Crest.new()
			best.wave = w
			best.offset = offset
			best.amp = amp
			best.dir = dir
	return best
