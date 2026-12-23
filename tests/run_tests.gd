# Run: godot --headless --import, then godot --headless -s tests/run_tests.gd
# A test file is a RefCounted script; each test_* method returns "" on pass or a failure message.
extends SceneTree


# A typed test that hits a runtime error still returns "", so errors are caught here instead.
class ErrorCatcher extends Logger:
	var errors: PackedStringArray = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			errors.append("%s:%d %s" % [file, line, rationale if rationale else code])


func _initialize() -> void:
	var failed := 0
	var ran := 0
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	for f in DirAccess.get_files_at("res://tests"):
		if not (f.begins_with("test_") and f.ends_with(".gd")):
			continue
		var script: GDScript = load("res://tests/" + f)
		if script == null or not script.can_instantiate():
			failed += 1
			printerr("FAIL %s: script does not compile" % f)
			continue
		var t: Object = script.new()
		for m in t.get_method_list():
			if not m.name.begins_with("test_"):
				continue
			ran += 1
			catcher.errors.clear()
			var err := str(t.call(m.name))
			if not catcher.errors.is_empty():
				err += "crashed: " + "; ".join(catcher.errors)
			if err != "":
				failed += 1
				printerr("FAIL %s.%s: %s" % [f, m.name, err])
	if ran == 0:
		failed += 1
		printerr("FAIL no tests found")
	print("tests done, %d run, %d failed" % [ran, failed])
	quit(1 if failed > 0 else 0)
