extends TestCase


func _hill() -> Hill:
	var random := RandomNumberGenerator.new()
	random.seed = 3
	return Hill.new(Board.generate(45, random))


func test_nothing_grows_on_fields() -> void:
	var hill := _hill()
	var points := HillGeometry.points(45)
	for thing: Node3D in hill.find_children("*", "Node3D", false, false):
		if thing.get_meta("decor", "pole") == "pole":
			continue
		for p in points:
			ok(Vector2(thing.position.x - p.x, thing.position.z - p.z).length() > 0.75
					or absf(thing.position.y - p.y) > 1.0, "%s na políčku" % thing.get_meta("decor"))
	hill.free()


func test_camera_has_free_view() -> void:
	# Kamera u figurky stojí nejvýš 16 m od osy. Vysoké věci začínají až za ní.
	var hill := _hill()
	var tall := 0
	for thing: Node3D in hill.find_children("*", "Node3D", false, false):
		if thing.get_meta("decor", "") in ["strom", "jedle", "chata", "panelak"]:
			tall += 1
			ok(Vector2(thing.position.x, thing.position.z).length() > 17.0, "%s překáží" % thing.get_meta("decor"))
	ok(tall > 60, "je tam les i vesnice")
	hill.free()
