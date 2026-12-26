extends BeckenProbe
## Anzeige und Schrift: b91-schrift, b91-anzeige (nur Bilder, mit werk.sh bild).

func loads(_nr: int) -> Array:
	return [1]


func schrift(_id := "") -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var back := ColorRect.new()
	back.color = Color(0.93, 0.62, 0.5)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(back)
	var y := 6.0
	for row: Array in [
		["zuckerguss_dick", 92, "Puddingbecken geschafft! Äpfel & Öl"],
		["zuckerguss_dick", 54, "ABCDEFGHIJKLMNOPQRSTUVWXYZ ÄÖÜ 0123456789"],
		["zuckerguss_dick", 54, "abcdefghijklmnopqrstuvwxyz äöüß é .,:;!?"],
		["zuckerguss", 60, "Versunkene Konditorei, Fischzug, Wellensprung"],
		["zuckerguss", 42, "ABCDEFGHIJKLMNOPQRSTUVWXYZ ÄÖÜ 0123456789 abcdefghijklmnopqrstuvwxyz"],
		["zuckerguss", 42, "( ) [ ] / % + = × · … – — „Ha … haa … HATSCHI!“ ' \" # ° _ → ← ↑ ↓ ✓ < > *"],
		["zuckerguss", 30, "Franz jagt im komplett verwahrlosten Taxi quer durch Bayern. 124 / 380 Taler, Mini-Konditoren 3 / 5"],
		["zuckerguss", 26, "Weiter spielen   Einstellungen   Zurück zur Backstube   Schwierigkeit: Meisterbäcker   Vollbild"],
		["zuckerguss", 20, "Fünf große Mäuse saßen süß über der Küche und aßen Käse. Zwölf Boxkämpfer jagen Viktor quer über den großen Sylter Deich."],
	]:
		var l := Label.new()
		l.text = row[2]
		l.add_theme_font_override("font", load("res://fonts/%s.ttf" % row[0]))
		l.add_theme_font_size_override("font_size", row[1])
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Ui.DARK)
		l.add_theme_constant_override("outline_size", maxi(int(row[1] / 4.0), 8))
		l.position = Vector2(24, y)
		layer.add_child(l)
		y += row[1] * 1.3 + 8
	await t._wait(0.4)
	await t._shot("b91_schrift")
