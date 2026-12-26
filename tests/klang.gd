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
	bad += _check_becken()
	await process_frame
	bad += await _check_running()
	print("KLANG: %d Fehler" % bad)
	quit(1 if bad else 0)


func _report(ok: bool, text: String) -> int:
	print(("[ok]   " if ok else "[FAIL] ") + text)
	return int(not ok)


## Stücke und Töne aus tools/klang: alles da, Spuren gleich lang, Nähte sauber, Notenliste brauchbar.
func _check_becken() -> int:
	var bad := 0
	var rate := AudioServer.get_mix_rate()
	var pieces: Dictionary = (load("res://scripts/core/music.gd") as GDScript).get_script_constant_map().PIECES
	for id: String in pieces:
		var info: Dictionary = (load("res://audio/becken/%s.json" % id) as JSON).data
		var worst := 0.0
		var same := true
		for track: String in pieces[id].tracks:
			var w := load("res://audio/becken/%s.res" % (id + "_" + track if track else id)) as AudioStreamWAV
			same = same and absf(w.get_length() - float(info.length)) < 0.001 and w.mix_rate == 44100 and w.stereo and (w.loop_mode != AudioStreamWAV.LOOP_DISABLED) == bool(info.loop)
			if not info.loop:
				continue
			var play := w.instantiate_playback()
			play.start(w.get_length() - 0.5)
			var frames := play.mix_audio(1.0, int(rate))
			var usual := 0.02
			var seam := 0.0
			for k in range(1, frames.size()):
				var jump := absf(frames[k].x - frames[k - 1].x)
				if absi(k - int(rate * 0.5)) < 60:
					seam = maxf(seam, jump)
				else:
					usual = maxf(usual, jump)
			worst = maxf(worst, seam / usual)
		bad += _report(same and worst < 1.3 and absf(float(info.length) * float(info.bpm) / 60.0 / float(info.beats) - float(info.bars)) < 1.9,
				"%s: %d Spuren zu %.2f s, %.0f BPM, Naht %.2f vom üblichen Sprung" % [id, pieces[id].tracks.size(), info.length, info.bpm, worst])
	var notes: Array = (load("res://audio/becken/becken_walritt.json") as JSON).data.notes
	var clean := notes.size() > 60
	for i in range(1, notes.size()):
		clean = clean and float(notes[i][0]) > float(notes[i - 1][0]) + 0.1 and int(notes[i][1]) in range(60, 90)
	bad += _report(clean, "becken_walritt: Notenliste mit %d Tönen von %.2f bis %.2f s" % [notes.size(), notes[0][0], notes[-1][0]])
	var count := 0
	for file in DirAccess.get_files_at("res://audio/klang"):
		var s := load("res://audio/klang/" + file) as AudioStream
		count += int(s != null and s.get_length() > 0.03 or s is AudioStreamRandomizer)
	bad += _report(count >= 26, "%d fertige Töne laden" % count)
	return bad


## Spielt ein Stück in Echtzeit: Uhr, Gleichlauf, Tauchen, Stufen, Pause, Wechsel.
func _check_running() -> int:
	var bad := 0
	var music := root.get_node("Music")
	var sfx := root.get_node("Sfx")
	music._deaf = false # auch ohne Lautsprecher läuft das Mischpult in Echtzeit
	music.play("becken")
	var began := Time.get_ticks_msec()
	while music._waiting and Time.get_ticks_msec() - began < 8000:
		await process_frame
	bad += _report(not music._waiting, "becken im Hintergrund geladen nach %d ms" % (Time.get_ticks_msec() - began))
	music.mood(false, false, true)
	await create_timer(1.0, true, false, true).timeout
	var ticks := Time.get_ticks_usec()
	var from: float = music.song_time()
	var last := from
	var back := 0
	var apart := 0.0
	while Time.get_ticks_usec() - ticks < 2000000:
		await process_frame
		back += int(music.song_time() < last)
		last = music.song_time()
		AudioServer.lock()
		for p: AudioStreamPlayer in music._deck.players:
			apart = maxf(apart, absf(p.get_playback_position() - (music._deck.players[0] as AudioStreamPlayer).get_playback_position()))
		AudioServer.unlock()
	var off: float = (last - from) - (Time.get_ticks_usec() - ticks) / 1e6
	bad += _report(absf(off) < 0.04 and back == 0, "Uhr: nach 2 s %.0f ms daneben, %d-mal rückwärts" % [off * 1000.0, back])
	bad += _report(apart < 0.001, "alle Spuren höchstens %.2f ms auseinander" % (apart * 1000.0))
	music.dive(true)
	await create_timer(1.2, true, false, true).timeout
	var now: PackedFloat32Array = music._deck.now
	bad += _report(now[0] < 0.01 and now[1] > 0.99 and music._filter.cutoff_hz > 15000.0, "Tauchen: oben %.2f, unten %.2f, kein Tiefpass" % [now[0], now[1]])
	music.dive(false)
	paused = true
	await create_timer(0.2, true, false, true).timeout
	from = music.song_time()
	await create_timer(0.4, true, false, true).timeout
	bad += _report(is_equal_approx(from, music.song_time()), "Pause hält die Uhr an")
	paused = false
	music._deaf = true
	music.play("becken_boss")
	music.stage(3)
	await create_timer(1.3, true, false, true).timeout
	bad += _report(music._deck.now[2] > 0.9 and music._leaving.is_empty() and music.bpm == 148.0, "Wechsel zum Boss, Stufe 3 klingt, altes Stück ist weg")
	music.play("becken_sprung")
	await create_timer(0.5, true, false, true).timeout
	music.stage(2)
	var before: float = music.song_time()
	music.stage(3)
	bad += _report(before > 0.3 and music.song_time() < 0.1, "Sprung: Klettern beginnt von vorn")
	music.play("becken_walritt")
	bad += _report(music.notes("becken_walritt").size() > 60 and music.tone(0) >= 60, "Notenliste und Akkordton lesbar")
	music.restart(30.0)
	await create_timer(0.4, true, false, true).timeout
	var place := (music._deck.players[1] as AudioStreamPlayer).get_playback_position()
	bad += _report(absf(place - 30.4) < 0.15 and absf(music.song_time() - place) < 0.1, "Walritt ab 30 s fortgesetzt: Ton bei %.2f s, Uhr bei %.2f s" % [place, music.song_time()])
	music.play("wiese")
	await create_timer(1.3, true, false, true).timeout
	bad += _report(music._deck == null and music._player.playing and absf(music._player.volume_db + 8.0) < 0.1, "zurück zu einem alten Stück mit alter Lautstärke")
	sfx.play("gibtsnicht")
	sfx.from("wal_1", Vector3(3, 0, 0))
	sfx.note("perle", 76)
	sfx.bed("strudel")
	await process_frame
	bad += _report(sfx._places[0].playing and sfx._beds.size() == 1, "Töne mit Richtung, Klangbett")
	sfx.stop_all()
	music.stop()
	await create_timer(0.3, true, false, true).timeout
	return bad
