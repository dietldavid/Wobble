class_name RoomDive
extends Room
## Testraum Taucherglocke: großes Limonadenbecken mit Muscheln, Strömungstunnel, Blasen,
## Quallen und Stacheln. Das Ziel liegt über Wasser am anderen Ende.

const TOP := 24.0

var pool: Water
var ground: Hills


func _init() -> void:
	super()
	key = "raum_glocke"
	form_kind = DiveForm
	look_name = "pudding"
	song = "pudding"
	title = "Taucherglocke"
	subtitle = "Spring in den Ofen, dann ins Becken"
	help = "Schwimm, wohin du schaust    {jump} hoch    {whirl} Schub    {stomp} Druckwelle"
	spawn = Vector3(0, TOP + 1.2, 18)


static func floor_at(x: float, z: float) -> float:
	return 1.6 + 1.5 * sin(x * 0.16) * cos(z * 0.13) + 9.0 * smoothstep(20.0, 27.0, absf(x)) + 1.2 * sin(z * 0.23 + x * 0.05)


func build() -> void:
	look.add_backdrop(Vector3(0, 0, -30), 100, 160, 20, 9)
	pool = Water.new(Vector3(52, TOP, 84))
	pool.position = Vector3(0, TOP, -38)
	add_child(pool)
	ground = hills(Vector3(0, 0, -38), Vector2(56, 88), floor_at, Color(0.45, 0.25, 0.85), Color(0.12, 0.02, 0.35))
	# Beckenrand
	for x: float in [-27.5, 27.5]:
		box(Vector3(x, 12.2, -38), Vector3(3, 25, 90), Color(0.95, 0.72, 0.42))
	box(Vector3(0, 12.2, -82), Vector3(58, 25, 3), Color(0.95, 0.72, 0.42))
	box(Vector3(0, 12.0, 5.5), Vector3(58, 24.4, 3), Color(0.95, 0.72, 0.42))
	var isle := island(Vector3(0, TOP + 0.5, 17), 10.0, {"tone": 0, "depth": 4.5})
	put_oven(isle, Vector3(0, 0.0, -1))
	gate_home(Vector3(-7, TOP + 0.5, 19), 1.2)
	# Schwärme und Blasen
	for pos: Vector3 in [Vector3(-10, 14, -14), Vector3(12, 9, -34), Vector3(-6, 16, -58)]:
		var f := DiveThings.Fish.new()
		f.position = pos
		add_child(f)
	for pos: Vector3 in [Vector3(8, 6, -14), Vector3(-15, 6, -36), Vector3(10, 7, -64), Vector3(0, 7, -72)]:
		var b := DiveThings.Bubble.new()
		b.position = pos
		add_child(b)
	# Tunnel mit Strömung quer durchs Becken
	for i in 6:
		var ring := PackedVector3Array()
		for k in 30:
			ring.append(Vector3(cos(TAU * k / 30.0) * 3.4, sin(TAU * k / 30.0) * 3.4, 0))
		Kit.candy(self, Kit.tube(ring, 0.42, 10, true, func(_u: float, v: float) -> Color:
			return Color(1, 0.35, 0.55) if fmod(v * 10.0, 1.0) < 0.5 else Color(1, 1, 1)), Color.WHITE, Vector3(16, 12, -20 - i * 6), {"glow": 0.4})
		coin(Vector3(16, 11.1, -23 - i * 6))
	var stream := DiveThings.Current.new(Vector3(6, 6, 36), Vector3(0, 0, -30))
	stream.position = Vector3(16, 12, -36)
	add_child(stream)
	# Muscheln: nur eine Druckwelle öffnet sie
	for pos: Vector3 in [Vector3(-12, 0, -20), Vector3(2, 0, -42), Vector3(-14, 0, -62)]:
		var c := DiveThings.Clam.new()
		c.position = Vector3(pos.x, floor_at(pos.x, pos.z + 38) - 0.1, pos.z)
		add_child(c)
		var above := c.position + Vector3.UP * 2.0
		total += 5
		c.opened.connect(func() -> void:
			for i in 5:
				_drop_coin(above + Vector3(cos(TAU * i / 5.0), 0.3, sin(TAU * i / 5.0)) * 1.2, null))
	# Quallen neben Stacheln
	for pair: Array in [[Vector3(-3, 12, -30), Vector3(-8, 12, -33)], [Vector3(6, 13, -50), Vector3(9, 14, -55)], [Vector3(-8, 12, -50), Vector3(-13, 11, -52)], [Vector3(3, 15, -66), Vector3(-3, 15, -70)]]:
		var q := Qualle.new(ground)
		foe(q, Vector3.ZERO)
		q.position = pair[0]
		q._home = pair[0]
		var s := DiveThings.Spikes.new()
		s.position = pair[1]
		add_child(s)
	# Ziel über Wasser, daneben ein hoher Keks für den Ritt auf der Druckwelle
	var land := island(Vector3(0, TOP + 1.2, -88), 9.0, {"tone": 1, "depth": 4.5})
	finish_at(land.position + Vector3(0, 0, -2), land)
	cookie(Vector3(-15, TOP + 7.0, -66), 2.6)
	coin_ring(Vector3(-15, TOP + 7.1, -66), 1.2, 6)
