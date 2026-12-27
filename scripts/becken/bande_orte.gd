class_name BandeOrte
## Wo die Gummibande im Puddingbecken steht. Alles an einer Stelle, damit man das Maß im Blick behält:
## wenige, klare Begegnungen, jede mit eigener Aufgabe, dazwischen Ruhe.

const WORTH := 3 ## Taler je Gegner


static func fill(s: Abschnitt) -> void:
	var high := s.level.sea_high
	var low := s.level.sea_low
	match s.nr:
		1: # der Erste allein, dann einer, der über die dünne Haut schießt
			s.add_child(Lehre.new(s.level))
			_put(s, Gummidrop.new(high.skin, 1.8), Vector3(4, 0, -38))
			_put(s, Kanonier.new(high.skin, 1.4), Vector3(-8, 0, -96))
		2: # Rettungsringe über der Strömung: fest machen, dann stecken sie
			_rowdys(s, high, Vector3(0, 0, -166), 8.0, [Vector3(-5, 0, -165), Vector3(5, 0, -169)])
		3: # Terrassen; die schmale dritte und die mit der Aussicht bleiben frei
			_put(s, Kanonier.new(s.walls[1], 2.2), Vector3(14.5, 0, -249.5))
			_put(s, Gummidrop.new(s.walls[4], 1.6), Vector3(-7, 0, -352))
			_put(s, Gummidrop.new(s.walls[4], 2.4), Vector3(-13, 0, -352))
		4: # Kegel auf der Bobbahn
			var river: Fluss = s.get("fluss")
			for at: Vector2 in [Vector2(82, 0.6), Vector2(143, -1.0), Vector2(222, 1.0)]:
				var spots: Array[Vector3] = []
				for k: Vector2 in [Vector2(0, 0), Vector2(2.2, -1.25), Vector2(2.2, 1.25)]:
					spots.append(river.track.at(at.x + k.x, at.y + k.y))
				_pins(s, spots, func() -> Vector4: return _spot(river.track.at(river.s, river.x, river.h), 1.9 if river.on and not river.wet else 0.0), river.solid)
		5: # einer hinter der Ladentür, Quallen in der Bucht
			var shop: Meer = s.get("shop")
			_rowdys(s, shop, Vector3(-29.5, 0, -1030), 7.5, [Vector3(-30, 0, -1030)])
			var floor_under: Walkable = s.get_children().filter(func(c: Node) -> bool: return c is Grund)[0]
			for at: Vector3 in [Vector3(8, 33, -976), Vector3(-14, 31, -1006)]:
				var q := Getier.Brausequalle.new(low, floor_under)
				q.position = at
				s.add_child(q)
		7: # sie bewachen den schlafenden Wal
			_rowdys(s, low, Vector3(21, 0, -1121), 9.0, [Vector3(26, 0, -1118), Vector3(17, 0, -1120), Vector3(20, 0, -1127)])
		8: # der Wal schubst sie aus dem Weg
			var ride: Walritt = s.get("ride")
			for time: float in [6.0, 21.0, 27.6, 34.6, 47.6, 54.2]:
				var spots: Array[Vector3] = []
				for k in 3:
					spots.append(ride.track.at(ride.place_at(time + 0.12 * k), float(s.call("lane", time + 0.12 * k)) + [-2.6, 0.0, 2.6][k]))
				_pins(s, spots, func() -> Vector4: return _spot(ride.track.at(ride.place_at(ride.t) + 6.0, ride.x), 5.0 if ride.on and absf(ride.h) < 2.5 else 0.0), low.get.bind("solid"), 1.5)
		9: # zwischen Floß und Wasserkrone
			_rowdys(s, low, Vector3(-15, 0, -1939), 6.0, [Vector3(-14, 0, -1936), Vector3(-13, 0, -1942)])


static func _rowdys(s: Abschnitt, sea: Meer, middle: Vector3, radius: float, spots: Array) -> void:
	for i in spots.size():
		var r := Rowdy.new(sea, 1.4 + 0.5 * i)
		r.middle = Vector3(middle.x, sea.global_position.y, middle.z)
		r.radius = radius
		_put(s, r, spots[i])


## Eine Gruppe im Schwimmreifen auf einer Fahrbahn.
static func _pins(s: Abschnitt, spots: Array[Vector3], by: Callable, solid: Callable, big := 1.0) -> void:
	var team: Array = []
	for at in spots:
		var g := Strampler.new(s.level.sea_low.skin)
		g.position = at
		g.hitter = by
		g.solid = solid
		g.team = team
		team.append(g)
		s.add_child(g)
		g.scale = Vector3.ONE * big
		s.level.total += Strampler.WORTH


static func _spot(at: Vector3, reach: float) -> Vector4:
	return Vector4(at.x, at.y, at.z, reach)


static func _put(s: Abschnitt, e: Enemy, at: Vector3, leash := 5.0) -> void:
	e.position = Vector3(at.x, e.island.position.y if e.island is Terrasse else (e.island as Sea.Haut).sea.global_position.y, at.z)
	if e is Kanonier:
		(e as Kanonier).leash = leash
	s.level.total += WORTH
	e.popped.connect(func(pos: Vector3) -> void:
		var ground := e.island.height(pos)
		s.spill(Vector3(pos.x, maxf(pos.y, ground) + 0.5, pos.z), WORTH, e.island))
	s.add_child(e)
