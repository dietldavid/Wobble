extends BeckenProbe
## Ganzes Level.

func loads(_nr: int) -> Array:
	return []


func spots() -> Array:
	return [
		{"name": "start", "at": Vector3(0, 90.5, 10)},
		{"name": "hinab", "cam": Vector3(40, 120, -395), "look": Vector3(0, 40, -1000), "near": Vector3(0, 90.5, -390)},
	]


## Kippt die Welt von selbst (der Wal), kommt ein tauchender Klecks trotzdem nach oben.
func kork(_id := "") -> void:
	p.become(DiveForm.new(p))
	b.settle(false)
	p.place(Vector3(20, 84, -60))
	await t._wait(0.5)
	ok("schwimmt", (p.form as DiveForm).swimming, "")
	Meer.tip_world(true, Vector3(60, 88, -90))
	var up: bool = await t._until(func() -> bool: return p.grounded and p.global_position.y > 89.0, 3.0)
	ok("ploppt von selbst nach oben", up, str(p.global_position))
