class_name Kanonier
extends Enemy
## Gummiklops mit Waffelrohr auf dem Kopf: spuckt Marmelade im hohen Bogen, ein Ring zeigt, wo sie landet.
## Der Schneebesen schlägt sie zurück. Kommt Klecks heran, hüpft er davon und kann dabei nicht schießen.
## Ab Normal zielt er dorthin, wohin Klecks läuft.

const EVERY := 2.6
const LOADS := 0.8 ## so lange pumpt er vor dem Schuss
const RANGE := 21.0
const SHY := 4.6

var leash := 5.0 ## so weit entfernt er sich höchstens von seinem Platz
var _wait := 1.6
var _pump := 0.0
var _kick := 0.0
var _air := false
var _life: BandeLeben


func _init(on: Walkable = null, wait := 1.6) -> void:
	super(on)
	_wait = wait


func _build() -> void:
	skin = Konfekt.model(body, "bande_kanonier", Vector3.DOWN * 0.06, {"glow": 0.08})
	_life = BandeLeben.new(self, Vector3(0.18, 0.8, 0.43), Vector3(0.14, 0.157, 0.101), Color("#e8265f"))
	skin.add_child(_life)
	burst_color = Color(1.0, 0.3, 0.5)
	kind = "sahne"
	touch_radius = 0.95
	tall = 1.5


func pose() -> int:
	if tossed:
		return BandeLeben.TOSSED
	if _air:
		return BandeLeben.FLY
	return BandeLeben.LOAD if _pump > 0.0 else BandeLeben.STAND


func _behave(delta: float, player: Player) -> void:
	var to := _to(player)
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-8.0 * delta))
	if _air:
		_vy -= 26.0 * delta
		global_position += (_dir * 5.5 + Vector3.UP * _vy) * delta
		if _vy < 0.0 and global_position.y <= island.height(global_position):
			_air = false
			_kick = 0.3
			Sfx.at("land", global_position, 1.0, -10.0)
		return
	global_position.y = island.height(global_position)
	if feels_wave():
		toss()
		return
	_face(to, delta, 6.0)
	var high := player.global_position.y - global_position.y
	if to.length() < SHY and absf(high) < 2.0 and player.grounded and _pump <= 0.0 and _kick < 0.1:
		_flee(to)
		return
	var target := to.length() < RANGE and absf(high) < 10.0 and not player.frozen and not (player.form is DiveForm and (player.form as DiveForm).swimming)
	if _pump > 0.0:
		_pump -= delta
		var full := 1.0 - _pump / (LOADS * float(Balance.of("warn")))
		body.scale = Vector3(1.0 + 0.22 * full, 1.0 - 0.16 * full, 1.0 + 0.22 * full) * (1.0 + 0.02 * sin(_pump * 60.0))
		skin.set_instance_shader_parameter("glow", 0.08 + 0.3 * full)
		if _pump <= 0.0:
			_shoot(player)
		return
	body.scale = Vector3(1.0 - _kick * 0.6, 1.0 + _kick, 1.0 - _kick * 0.6)
	if not target:
		_wait = maxf(_wait, 0.7)
		return
	_wait -= delta
	if _wait <= 0.0:
		if not Brawl.may(self, 1.6):
			_wait = 0.3
			return
		_wait = EVERY * float(Balance.of("pause"))
		_pump = LOADS * float(Balance.of("warn"))
		Sfx.at("windup", global_position, 1.3, -8.0)


## Zwei Hüpfer Abstand: weg von Klecks, aber nie weit von seinem Platz und nie über den Rand.
func _flee(to: Vector3) -> void:
	_dir = -to.normalized()
	var next := global_position + _dir * 3.0
	if Vector2(next.x - _home.x, next.z - _home.z).length() > leash or island.edge_distance(next) < 1.2:
		_dir = _dir.rotated(Vector3.UP, 1.9 if randf() < 0.5 else -1.9)
		next = global_position + _dir * 3.0
		if Vector2(next.x - _home.x, next.z - _home.z).length() > leash or island.edge_distance(next) < 1.2:
			_kick = 0.35 # in die Enge getrieben: zittert nur noch
			return
	_vy = 6.5
	_air = true
	_wait = maxf(_wait, 0.9)
	Sfx.at("squeak", global_position, 1.0, -9.0)


func _shoot(player: Player) -> void:
	_kick = 0.42
	skin.set_instance_shader_parameter("glow", 0.08)
	var from := skin.to_global(Vector3(0, 1.62, 0.18))
	for i in 2 if strong else 1:
		var lead := Vector3(player.velocity.x, 0, player.velocity.z) * (0.0 if Balance.level == Balance.EASY else 0.7) * (1.0 - i)
		var goal := player.global_position + lead
		var under := Walkable.below(goal + Vector3.UP, 1.0)
		goal.y = under.height(goal) if under else player.global_position.y
		var blob := Marmelade.new()
		blob.owner_enemy = self
		get_parent().add_child(blob)
		blob.launch(from, goal, 1.25 + 0.25 * i)
	Kit.burst(get_parent(), from, Color(1.0, 0.25, 0.4), 10, 4.0, 0.12)
	Sfx.at("squirt", global_position, 0.8, -4.0)


## Marmeladenkugel.
class Marmelade extends CreamBlob:
	func _ready() -> void:
		super()
		_mesh.mesh = Kit.sphere(0.4)
		_mesh.position = Vector3.ZERO
		for part: Array in [["tint", Color(0.95, 0.08, 0.25)], ["rough", 0.06], ["glow", 0.35]]:
			_mesh.set_instance_shader_parameter(part[0], part[1])
		tone = Color(1.0, 0.25, 0.4)
