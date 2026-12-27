extends BeckenProbe
## Die Anzeige von nah: b95-views (werk.sh bild).

func loads(_nr: int) -> Array:
	return [1]


func views(_id := "") -> void:
	var h: Hud = b.hud
	await t._wait(0.5)
	await t._shot("b95_0")
	await t._wait(0.7)
	await t._shot("b95_1")
	await t._wait(2.6)
	h.total = 372
	p.coins = 148
	p.coins_changed.emit(148)
	h.found_konditor(1)
	h.found_konditor(3)
	p.rush.fill = 0.6
	p.invincible = 0.0
	p.hurt(p.global_position + Vector3.BACK)
	for i in 20:
		h.key_bubble("stomp", "hold")
		await t._wait(0.05)
	await t._shot("b95_2")
	h.got("honig")
	p.rush.fill = 1.0
	h.boss_bar("Baron Blubber", 6, 6)
	await t._wait(0.6)
	h.boss_bar("Baron Blubber", 4, 6)
	for i in 6:
		h.hint("{move} und {jump}: über die Kante, {whirl} für den Schneebesen")
		h.key_bubble("jump", "tap")
		await t._wait(0.05)
	await t._shot("b95_3")
	h.say("Der Baron ist da unten irgendwo!", 3.0)
	p.hurt(p.global_position)
	for i in 12:
		h.key_bubble("whirl", "tap")
		await t._wait(0.05)
	await t._shot("b95_4")
	h.boss_bar("", 0, 1)
	await t._wait(1.2)
	h.show_result("Puddingbecken", 148, 372, 0, 5)
	await t._wait(2.8)
	await t._shot("b95_5")


## Pause und Optionen: b95-menues (werk.sh bild).
func menues() -> void:
	await t._wait(3.0)
	var menu: PauseMenu
	for c in b.get_children():
		if c is PauseMenu:
			menu = c
	menu.toggle(true)
	await t._wait(0.5)
	await t._shot("b95_m0")
	menu._list.visible = false
	menu._options.open()
	await t._wait(0.5)
	await t._shot("b95_m1")
	menu._options.close()
	menu.toggle(false)
	ok("Spiel läuft weiter", not t.get_tree().paused)
