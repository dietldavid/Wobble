extends SceneTree
## Macht aus den QOA-Dateien in der Ablage ladbare .res in audio/becken (Musik) und audio/klang (Töne).
## Dateiname: gruppe~name~variante~schleife.qoa. Mehrere Varianten kommen als AudioStreamRandomizer in eine Datei.
##   godot --headless --path build/leser --script tools/klang_einlesen.gd -- projektordner ablage


func _initialize() -> void:
	var base := OS.get_cmdline_user_args()[0]
	var from := OS.get_cmdline_user_args()[1]
	var sets := {}
	for f in DirAccess.get_files_at(from):
		if f.ends_with(".qoa"):
			var p := f.get_basename().split("~")
			var key := base.path_join("audio").path_join(p[0]).path_join(p[1] + ".res")
			sets.get_or_add(key, []).append(f)
	var bytes := 0
	for path: String in sets:
		var streams: Array[AudioStreamWAV] = []
		for f: String in sets[path]:
			streams.append(_wav(FileAccess.get_file_as_bytes(from.path_join(f)), f.get_basename().ends_with("~1")))
		var out: AudioStream = streams[0]
		if streams.size() > 1:
			var r := AudioStreamRandomizer.new()
			for s in streams:
				r.add_stream(-1, s)
			out = r
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var err := ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			print("FEHLER %d bei %s" % [err, path])
			continue
		bytes += FileAccess.get_file_as_bytes(path).size()
		for f: String in sets[path]:
			DirAccess.remove_absolute(from.path_join(f))
	print("eingelesen: %d Dateien, %.1f MB" % [sets.size(), bytes / 1048576.0])
	quit()


## Kopf: "qoaf", Zahl der Abtastwerte; danach im ersten Rahmen Kanäle und Rate.
func _wav(data: PackedByteArray, loop: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_QOA
	w.stereo = data[8] == 2
	w.mix_rate = data[9] << 16 | data[10] << 8 | data[11]
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = (data[4] << 24 | data[5] << 16 | data[6] << 8 | data[7]) - 1 # Godot spielt diese Stelle noch mit; sie gleicht dem Anfang
	return w
