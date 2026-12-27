extends BeckenProbe
## Ganzes Level ohne Versetzen, in vier Teilen, damit sie gleichzeitig laufen. Jeder Teil beginnt am
## Rückkehrpunkt eines Abschnitts und endet im nächsten: b00-oben-<Grad> (1 bis 4), b00-stadt-<Grad>
## (4 bis in den Wal), b00-wal-<Grad> (7 bis 9), b00-ziel-<Grad> (9 bis ins Ziel), b00-kuchen-<Grad>
## (vom Turm in die Arena und zum Wal).

const PARTS := {"oben": 1, "stadt": 4, "wal": 7, "ziel": 9, "kuchen": 5}


func loads(_nr: int) -> Array:
	var part: String = t._group.get_slice("-", 1)
	Becken.first = PARTS[part if part != "rund" else t._group.get_slice("-", 2)]
	return []


func _of(nr_: int) -> BeckenProbe:
	var one := (load("res://tests/becken/t%02d.gd" % nr_) as GDScript).new() as BeckenProbe
	one.t = t
	one.level = level
	one.b = b
	one.p = p
	one.through = true
	add_child(one)
	print("== Abschnitt %d, %.0f s, %d Herzen, %d Taler, %s" % [nr_, Waves.time, p.hearts, p.coins, p.global_position])
	return one


func oben() -> void:
	await _of(1).weg()
	await _of(2).weg()
	await _of(3).weg()
	await _of(4).weg()
	_done(5)


func stadt() -> void:
	await _of(4).weg()
	await _of(5).weg()
	await _to_mouth()
	await _of(7)._swallowed()
	_done(7)


func _to_mouth() -> void:
	await make(true)
	ok("vom Turm zum Wal", await walk_to_near(Karte.SEAMS[7][0], 2.5, 14.0), p.global_position)


func kuchen() -> void:
	p.place(b.sections[5].LAND + Vector3.UP)
	await make(true)
	await _of(6).klug()
	ok("aus der Arena zum Wal", await walk_to_near(Karte.ARENA + Vector3(cos(Karte.GATE), 0, sin(Karte.GATE)) * 10.0, 2.5, 9.0) and await walk_to_near(Karte.SEAMS[7][0], 2.5, 14.0), p.global_position)
	await _of(7)._swallowed()


func wal() -> void:
	await _of(7).weg()
	await _of(8).weg()
	_done(9)


func ziel() -> void:
	await _of(9).weg()
	var last: BeckenProbe = _of(10)
	await last.klug()
	ok("Strudel beginnt von selbst", await t._until(func() -> bool: return b.sections[10].strudel.fluss.on, 14.0), p.global_position)
	await last.surf()


func _done(next: int) -> void:
	ok("kommt in Abschnitt %d an" % next, b.here == next, "%d, %.0f s, %d Herzen, %d Taler, %s" % [b.here, Waves.time, p.hearts, p.coins, p.global_position])


## Bilderfolge eines ganzen Teils aus der Spielkamera: b00-rund-<Teil>-<Grad> (werk.sh bild). Zum Beurteilen der Grafik.
func rund() -> void:
	var part: String = t._group.get_slice("-", 2)
	_snap(part)
	await call(part)
	set_meta("fertig", true)


func _snap(part: String) -> void:
	var i := 0
	while not has_meta("fertig") and i < 70:
		await t._wait(2.6)
		await t._shot("r_%s_%02d" % [part, i])
		i += 1
