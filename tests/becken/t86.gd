extends "res://tests/becken/t10.gd"
## Bildtafel im Kampf gegen den Baron: werk.sh bild b86-tafel -> shots/b86_*.png

func loads(_nr: int) -> Array:
	Becken.first = 10
	return [10]


func tafel() -> void:
	grade(2)
	await _enter()
	var f: BaronKampf = s().fight
	for n in [1, 2, 3]:
		f.phase = n
		f.left = f.full()
		f._begin_phase()
		p.invincible = 60.0
		p.place(BaronKampf.C + Vector3(0, 0.6, 15))
		var want: int = [BaronKampf.HOVER, BaronKampf.INHALE, BaronKampf.BIG_REST][n - 1]
		await t._until(func() -> bool: return f.state == want, 14.0)
		await t._wait(0.5)
		await t._shot("b86_phase_%d" % n)
	ok("Tafel gezeigt", true, "")
