class_name CreamStatue
extends Marshmallow
## In Sahne gepackter Gegner: eine Weile ein Tritt, ein Stampfer darauf erledigt ihn.

var _who: Enemy
var _left := 0.0


func _init(e: Enemy) -> void:
	super(1.05, 1.5, Color(1, 0.97, 0.93))
	_who = e
	position = e.position


func _ready() -> void:
	super()
	_who.held = true
	_who.visible = false
	_who.remove_from_group("hittable")
	_left = Tuning.CREAM_STATUE_TIME
	Brawl.done(_who)
	Kit.candy(self, Kit.swirl(0.8, 0.7), Color(1, 0.97, 0.93), Vector3(0, 1.4, 0), {"rough": 0.5})
	for x: float in [-0.25, 0.25]:
		Kit.candy(self, Kit.sphere(0.13), Color(0.12, 0.05, 0.1), Vector3(x, 1.0, 0.98))
	Kit.burst(get_parent(), global_position + Vector3.UP * 0.7, Color(1, 0.97, 0.93), 26, 6.0, 0.13)
	Sfx.at("splat", global_position, 0.7, -3.0)


func _physics_process(delta: float) -> void:
	super(delta)
	_left -= delta
	if not is_instance_valid(_who):
		queue_free()
	elif _left <= 0.0:
		_who.held = false
		_who.visible = true
		_who.cream = 0
		_who.add_to_group("hittable")
		Kit.burst(get_parent(), global_position + Vector3.UP * 0.7, Color(1, 0.97, 0.93), 20, 6.0, 0.12)
		queue_free()
	elif _left < 1.5:
		_mesh.position.x = sin(_left * 70.0) * 0.05


func touched(pos: Vector3, impact: float) -> void:
	super(pos, impact)
	if impact >= 1.0 and is_instance_valid(_who):
		_who.visible = true
		_who.pop()
