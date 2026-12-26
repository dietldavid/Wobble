extends BeckenProbe
## Ganzes Level.

func loads(_nr: int) -> Array:
	return []


func spots() -> Array:
	return [
		{"name": "start", "at": Vector3(0, 90.5, 10)},
		{"name": "hinab", "cam": Vector3(40, 120, -395), "look": Vector3(0, 40, -1000), "near": Vector3(0, 90.5, -390)},
	]
