extends SceneTree
## Spouštěč testů: godot --headless --path . -s testy/run.gd -- [filtr] [--cast=1/3]
## S --cast běží jen každý třetí test, od druhého v pořadí. Všechny části dohromady dají celý soubor.


class ErrorCounter extends Logger:
	var errors: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		errors.append("%s:%d %s %s" % [file, line, code, rationale])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var args := OS.get_cmdline_user_args()
	var filter := args[0] if args.size() > 0 and not args[0].begins_with("--") else ""
	var part := Main.option(args, "cast", "0/1").split("/")
	var seen := 0
	var total := 0
	var failed := 0
	for file in DirAccess.get_files_at("res://testy"):
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_case.gd":
			continue
		if filter != "" and not file.trim_prefix("test_").begins_with(filter):
			continue
		var script: GDScript = load("res://testy/" + file)
		if script == null or not script.can_instantiate():
			print("FAIL %s: nejde načíst" % file)
			total += 1
			failed += 1
			continue
		for m in script.get_script_method_list():
			var method: String = m.name
			if not method.begins_with("test_"):
				continue
			seen += 1
			if (seen - 1) % int(part[1]) != int(part[0]):
				continue
			total += 1
			counter.errors.clear()
			var case: TestCase = script.new()
			case.tree = self
			await case.call(method)
			var problems: Array[String] = case.failures.duplicate()
			for e in counter.errors:
				problems.append("chyba skriptu: " + e)
			if problems.is_empty():
				print("PASS %s::%s" % [file, method])
			else:
				failed += 1
				print("FAIL %s::%s" % [file, method])
				for p in problems:
					print("     ", p)
	print("%d testů, %d chyb" % [total, failed])
	OS.remove_logger(counter)
	quit(1 if failed > 0 or total == 0 else 0)
