extends TestCase


func _check(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			var s: GDScript = load(dir + "/" + f)
			ok(s != null and s.can_instantiate(), dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with(".") and d != "build":
			_check(dir.path_join(d))


func test_all_scripts_compile() -> void:
	_check("res://")
