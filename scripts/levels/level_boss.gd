class_name LevelBoss
extends Level
## Mini-Boss: Baronesse Baiser auf ihrer Sahneplatte.

var arena: JellyIsland
var boss: Baronesse


func _init() -> void:
	id = "boss"
	title = "Baronesse Baiser"
	subtitle = "Die Sternkerze"
	look_name = "boss"
	song = "boss"
	spawn = Vector3(0, 0.6, 36)


func build() -> void:
	look.add_backdrop(Vector3.ZERO, 70, 120, 26, 13)
	var a := island(Vector3(0, 0, 34), 7.5, {"tone": 0})
	decorate(a, ["cream", "cane", "lolly"], 6, 51)
	checkpoint(a, Vector3(-3, 0, 1))
	coins(Vector3(0, 0.2, 27.5), Vector3(0, 0.2, 24.0), 3, 1.0)
	arena = island(Vector3.ZERO, 22.0, {"tone": 0, "bumps": 0.0, "clear": 17.0, "sprinkles": 0.25, "grass": 0.6})
	for i in 12:
		var ang := TAU * (i + 0.5) / 12.0
		if absf(angle_difference(ang, PI / 2)) > 0.4:
			prop("cream" if i % 2 == 0 else "cane", arena, Vector3(cos(ang), 0, sin(ang)) * 20.8, Color(1, 0.75, 0.88), 1.0, -ang)
	coin_ring(arena.position, 16.0, 16, arena)
	boss = Baronesse.new(arena)
	boss.position = Vector3(0, 0.25, -5)
	add_child(boss)
	boss.said.connect(func(text: String) -> void: hud.say(text, 3.5))
	boss.hit.connect(func(left: int) -> void: hud.boss_bar("Baronesse Baiser", left, Baronesse.LIVES))
	boss.beaten.connect(_won)
	Pickups.CakePart.warm(3)


func _physics_process(delta: float) -> void:
	super(delta)
	if player and boss and is_instance_valid(boss) and not boss._awake and arena.edge_distance(player.global_position) > 2.0:
		boss.wake()
		player.checkpoint = Vector3(0, 0.6, 18)
		hud.boss_bar("Baronesse Baiser", boss.lives, Baronesse.LIVES)
		hud.say("Baronesse Baiser: „Die Torte gehört jetzt Baron Baiser!“", 3.5)
		Sfx.play("laugh", 1.0, -4.0)
	Music.levels[2] = 1.0


func _won() -> void:
	Waves.active = Waves.active.filter(func(w: Waves.Wave) -> bool: return not w.harm)
	player.invincible = 30.0
	hud.say("Baronesse Baiser: „Das erzähle ich alles Baron Baiser!“", 4.0)
	await get_tree().create_timer(1.6).timeout
	boss.fly_away()
	Sfx.play("whirl", 0.5, -4.0)
	await get_tree().create_timer(2.0).timeout
	goal(arena, Vector3.ZERO)
	Kit.confetti(self, arena.position + Vector3.UP * 2.0, 120)
	Sfx.play("rescue", 0.8, -4.0)
	player.invincible = 1.0
	hud.say("Die Sternkerze! Hol sie dir!", 4.0)
