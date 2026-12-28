extends TestCase

const SCENERY := ["jedle", "strom", "ker", "kamen", "houba", "konopi", "chata", "panelak", "stanek",
		"palice", "gauc", "pole", "lucerna", "plot", "kostka", "ctyrsten",
		"auto", "autobus", "zastavka", "garaz", "kontejner", "popelnice", "klepadlo", "lavicka", "prolezacka",
		"piskoviste", "pradlo", "houpacka", "budka", "vozik", "lampa", "kanal", "automat", "satelit",
		"strojovna", "vetrak", "vecerka", "zastavarna", "bar", "leseni_podlaha", "holub", "holub_leti",
		"holub_kridlo", "kocka", "michacka", "pytle", "zabrana", "trafacka", "panelak_velky", "pole_neon",
		"neon_pivo", "silueta", "plachta", "kvetinac",
		"valhala_brana_leva", "valhala_brana_prava", "valhala_brana_ram", "valhala_brko", "valhala_schod",
		"valhala_pochoden", "valhala_pole", "valhala_kladivo", "valhala_socha", "valhala_runa", "valhala_vlajka",
		"valhala_mrak", "valhala_drakkar", "valhala_hora", "valhala_skala"]


func _ids() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/postavy.json")).map(
			func(p: Dictionary) -> String: return p.id)


func _box(node: Node3D) -> AABB:
	var box := AABB()
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var t := m.transform
		var up := m.get_parent()
		while up != node:
			t = (up as Node3D).transform * t
			up = up.get_parent()
		box = t * m.get_aabb() if box.size == Vector3.ZERO else box.merge(t * m.get_aabb())
	return box


func test_every_character_has_a_model() -> void:
	for id: String in _ids():
		var model := Look.model(id)
		var box := _box(model)
		ok(box.end.y > 1.0 and box.end.y < 1.6, "%s je vysoký %f" % [id, box.end.y])
		ok(absf(box.position.y) < 0.06, "%s stojí na zemi: %f" % [id, box.position.y])
		model.free()


func test_scenery_models_load() -> void:
	for name: String in SCENERY:
		var model := Look.model(name)
		ok(_box(model).size.length() > 0.1, name)
		model.free()


func test_surfaces_carry_textures() -> void:
	for pair: Array in [["lubos", "srst"], ["kapr", "supiny"], ["chata", "drevo"], ["strom", "listi"]]:
		var model := Look.model(pair[0])
		var found := false
		for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var mat: StandardMaterial3D = m.get_surface_override_material(i)
				if mat.albedo_texture and pair[1] in mat.albedo_texture.resource_path:
					found = mat.normal_enabled and mat.normal_texture != null
		ok(found, "%s má %s" % pair)
		model.free()


func test_shared_materials() -> void:
	# Stejný povrch se nesmí vyrábět znovu, jinak karta kreslí každý strom zvlášť.
	var a := Look.model("strom")
	var b := Look.model("strom")
	var ma: MeshInstance3D = a.find_children("*", "MeshInstance3D", true, false)[0]
	var mb: MeshInstance3D = b.find_children("*", "MeshInstance3D", true, false)[0]
	ok(ma.get_surface_override_material(0) == mb.get_surface_override_material(0))
	a.free()
	b.free()


func test_ground_keeps_path_level() -> void:
	for p in HillGeometry.points(60):
		ok(absf(Ground.height(atan2(p.z, p.x), Vector2(p.x, p.z).length()) - p.y) < 0.08, str(p))
