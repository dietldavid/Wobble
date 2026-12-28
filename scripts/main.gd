extends Node
## Einstieg. Ohne Angaben startet das Titelbild.
##   -- --scene=level1     springt direkt in eine Szene (title, hub, level1..3, boss, test, credits)
##   -- --test --group=x   Testlauf, siehe tests/run.ps1


func _ready() -> void:
	Game.stage = self
	var first := "title"
	var test := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="):
			first = arg.trim_prefix("--scene=")
		elif arg == "--test":
			test = true
	if test:
		Controls.allow_capture = false
		Game.save_path = "user://test_%d.json" % OS.get_process_id()
	else:
		if Game.only_becken: # eigener Spielstand neben dem des ganzen Spiels
			Game.save_path = "user://puddingbecken.json"
		Game.load_save()
		if DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS): # override.cfg gilt den Testläufen, hier spielt jemand
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, false)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			get_window().grab_focus()
	if test and ResourceLoader.exists("res://tests/autotest.gd"):
		var tests := load("res://tests/autotest.gd") as GDScript
		if tests == null or not tests.can_instantiate():
			get_tree().quit(2) # Skriptfehler: nicht bis zum Zeitlimit warten
			return
		add_child(tests.new())
	else:
		Game.goto(first)
