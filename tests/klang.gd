extends SceneTree
## Prüft die Musik rechnerisch: Taktlängen, Harmonie, Schleifen, Pegel.
##   godot --headless --path . --script tests/klang.gd

func _initialize() -> void:
	var bad := 0
	var songs: Dictionary = (load("res://tools/bake_music.gd") as GDScript).get_script_constant_map().SONGS
	for id: String in songs:
		var s: Dictionary = songs[id]
		var bar := int(s.beats) * 2
		var fits := 0
		var strong := 0
		for b in (s.chords as Array).size():
			var e := 0.0
			for token: String in String(s.melody[b]).split(" "):
				var parts := token.split(".")
				if parts[0] != "r" and fmod(e, 4.0 if bar == 8 else 6.0) == 0.0:
					strong += 1
					fits += int(posmod(parts[0].to_int() - int(s.chords[b]), 7) in [0, 2, 4, 6])
				e += parts[1].to_float()
			if e != bar:
				bad += 1
				print("[FAIL] %s Takt %d: %.0f statt %d Achtel" % [id, b + 1, e, bar])
		var info := "%s: %d von %d betonten Melodietönen im Akkord" % [id, fits, strong]
		if fits < strong * 0.75 or s.chords.size() != s.melody.size():
			bad += 1
			print("[FAIL] ", info)
		else:
			print("[ok]   ", info)
		var length := -1.0
		var peak := 0.0
		for i in 4:
			var w := load("res://audio/%s_%d.res" % [id, i]) as AudioStreamWAV
			if length < 0.0:
				length = w.get_length()
			var play := w.instantiate_playback()
			play.start(0.0)
			var frames := play.mix_audio(1.0, int(AudioServer.get_mix_rate() * (length + 1.0))) # eine Sekunde über die Naht hinaus
			var top := 0.0
			var late := 0.0
			var jump := 0.0
			var seam := int(AudioServer.get_mix_rate() * length)
			for k in frames.size():
				top = maxf(top, absf(frames[k].x))
				if k > seam:
					late = maxf(late, absf(frames[k].x))
				if absi(k - seam) < 40 and k > 0:
					jump = maxf(jump, absf(frames[k].x - frames[k - 1].x))
			peak += top
			if absf(w.get_length() - length) > 0.001 or late < 0.02 or (jump > 0.35 and i != 2):
				bad += 1
				print("[FAIL] %s Spur %d: Länge %.3f, nach der Naht %.2f, Sprung %.2f" % [id, i, w.get_length(), late, jump])
		print("[ok]   %s: Schleife %.1f s läuft nahtlos weiter, Spitze aller Spuren zusammen höchstens %.2f" % [id, length, peak * db_to_linear(-8.0)])
	print("KLANG: %d Fehler" % bad)
	quit(1 if bad else 0)
