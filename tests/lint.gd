extends SceneTree
## Lädt jedes Skript neu und behandelt dabei alle GDScript-Warnungen als Fehler.
##   godot --headless --path . --script tests/lint.gd [-- datei ...]

const SKIP := ["untyped_declaration", "inferred_declaration", "unsafe_property_access", "unsafe_method_access",
	"unsafe_cast", "unsafe_call_argument", "return_value_discarded", "missing_await", "integer_division"]


func _initialize() -> void:
	for p in ProjectSettings.get_property_list():
		var n: String = p.name
		if n.begins_with("debug/gdscript/warnings/") and p.type == TYPE_INT and not n.get_file() in SKIP:
			ProjectSettings.set_setting(n, 2)
	var bad := 0
	var count := 0
	var only := OS.get_cmdline_user_args()
	for path: String in _scripts("res://") if only.is_empty() else Array(only):
		if not path.begins_with("res://"):
			path = "res://" + path.replace("\\", "/")
		count += 1
		var s := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as GDScript
		if s == null or not s.can_instantiate():
			bad += 1
			print("[FAIL] ", path)
	print("LINT: %d Skripte, %d mit Warnungen oder Fehlern" % [count, bad])
	quit(1 if bad else 0)


func _scripts(dir: String) -> Array[String]:
	var found: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and f != "lint.gd":
			found.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			found.append_array(_scripts(dir.path_join(d)))
	return found
