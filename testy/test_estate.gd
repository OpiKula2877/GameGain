extends TestCase
## Mapa sídliště: výběr podle nastavení, figurky, stánky a volný výhled kamery.

const LENGTHS := [30, 45, 60]


func _estate(length := 45, seed := 3) -> Estate:
	var random := RandomNumberGenerator.new()
	random.seed = seed
	return Estate.new(Board.generate(length, random))


## Nejhorší případ: aktivita na každém políčku.
func _busy_estate(length: int) -> Estate:
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var board := Board.generate(length, random)
	for i in range(1, length):
		board.fields[i] = "aktivita"
	return Estate.new(board)


func _decor(map: Estate, name: String) -> Array[Node]:
	return map.find_children("*", "Node3D", true, false).filter(func(c: Node) -> bool: return c.get_meta("decor", "") == name)


func test_map_belongs_to_the_game() -> void:
	eq(GameState.create({}, 1).settings.map, "sidliste", "nová partie")
	eq(GameState.from_dict(GameState.create({map = "kopec"}, 1).to_dict()).settings.map, "kopec", "zvolená mapa")
	eq(GameState.from_dict(GameState.create({}, 1).to_dict()).settings.map, "sidliste", "uložené sídliště")
	var old := GameState.create({}, 1).to_dict()
	old.settings.erase("map")
	eq(GameState.from_dict(old).settings.map, "kopec", "stará uložená partie")


func test_walk_ends_on_the_field() -> void:
	var map := _estate(30)
	tree.root.add_child(map)
	map.set_pawns(["pepa", "bob"] as Array[String], [0, 3] as Array[int])
	await map.walk(0, 0, 2)
	var want := EstateGeometry.points(30)[2]
	var got := map.pawn(0).position
	ok(Vector2(got.x - want.x, got.z - want.z).length() < 0.01, "stojí na políčku 2: %s" % got)
	ok(absf(got.y - want.y) < 0.2)
	map.queue_free()


func test_two_pawns_share_a_field_side_by_side() -> void:
	var map := _estate()
	for i in [0, 20, 45]:
		map.set_pawns(["pepa", "bob"] as Array[String], [i, i] as Array[int])
		var a := map.pawn(0).position
		var b := map.pawn(1).position
		ok(absf(a.x - b.x) > 0.75, "vedle sebe, ne za sebou")
		ok(absf(a.y - b.y) < 0.01 and absf(a.z - b.z) < 0.01)
	map.free()


func test_labels_and_faces_look_at_the_viewer() -> void:
	var map := _estate()
	var labels := 0
	for l: Label3D in map.find_children("*", "Label3D", false, false):
		labels += 1
		ok(l.basis.x.dot(Vector3.RIGHT) > 0.99 and l.basis.y.dot(Vector3.FORWARD) > 0.99, l.text)
	ok(labels > 20, "políčka mají popisky")
	for i in 46:
		map.set_pawns(["pepa", "bob"] as Array[String], [i, 45 - i] as Array[int])
		ok(map.pawn(0).basis.z.z > 0.85, "%d: obličej je vidět" % i)
	map.free()


func test_stands_have_their_own_place() -> void:
	for n: int in LENGTHS:
		var map := _estate(n)
		var stands := map.get_children().filter(func(c: Node) -> bool: return c.get_meta("decor", "") == "stanek")
		eq(stands.size(), Board.STANDS[n], "%d políček" % n)
		for s: Node3D in stands:
			ok(Estate.stand_room(s.position) >= 0.6, "%d: stánek %s stojí v cestě" % [n, s.position])
		map.free()


func test_stands_touch_nothing_around() -> void:
	for n: int in LENGTHS:
		var map := _estate(n)
		var things := map.find_children("*", "Node3D", true, false).filter(func(c: Node) -> bool:
			return c.has_meta("decor") and not ["trubky", "palice", "leseni_podlaha", "panelak_velky"].has(c.get_meta("decor")))
		for s: Node3D in things:
			if s.get_meta("decor") != "stanek":
				continue
			var stand := SightCheck.bounds(s, map).grow(-0.05)
			for other: Node3D in things:
				if other.get_meta("decor") == "pole_neon":
					# Políčko je kulaté, obal by rohy přeháněl.
					var at := other.position
					if at.y > stand.end.y + 0.15 or at.y < stand.position.y - 0.3:
						continue
					var near := at.clamp(stand.position, stand.end)
					ok(Vector2(near.x - at.x, near.z - at.z).length() > 0.6, "%d: stánek %s stojí na políčku" % [n, s.position])
				elif other != s:
					ok(not stand.intersects(SightCheck.bounds(other, map)),
							"%d: do stánku %s zasahuje %s" % [n, s.position, other.get_meta("decor")])
		map.free()


func test_activity_fields_have_a_star() -> void:
	var random := RandomNumberGenerator.new()
	var board := Board.generate(30, random)
	for i in range(1, 30):
		board.fields[i] = "klid"
	eq(_decor(Estate.new(board), "hvezda").size(), 0, "bez aktivit žádná hvězda")
	board.fields[4] = "aktivita"
	board.fields[15] = "aktivita"
	var map := Estate.new(board)
	var stars := _decor(map, "hvezda")
	eq(stars.size(), 2)
	ok(EstateGeometry.points(30)[4].distance_to(stars[0].position) < 1.9, "hvězda je u svého políčka")
	map.free()


func test_star_makes_way_for_a_pawn() -> void:
	var map := _busy_estate(30)
	tree.root.add_child(map)
	map.set_pawns(["pepa", "bob"] as Array[String], [4, 11] as Array[int])
	for i in 60:
		map._stars._process(1.0 / 30.0)
	var stars := _decor(map, "hvezda")
	ok(not stars[3].visible and not stars[10].visible, "nad figurkou hvězda není")
	ok(stars[6].visible, "jinde svítí")
	map.queue_free()


func test_stars_do_not_cover_the_stands() -> void:
	for n: int in LENGTHS:
		var map := _busy_estate(n)
		var stars := _decor(map, "hvezda")
		var stands := _decor(map, "stanek")
		for k in stands.size():
			var prize: Vector3 = stands[k].position + Vector3(0, 0.75, 0.1)
			var pawn := map._points[roundi((k + 1) * n / float(stands.size() + 1))]
			for eye: Vector3 in [Estate.OVERVIEW_EYE, Estate.follow_view(pawn)[0]]:
				for star: Node3D in stars:
					var c := star.position
					var gap := Geometry3D.get_closest_point_to_segment(c, eye, prize).distance_to(c)
					ok(gap > 0.42, "%d: hvězda %s zakrývá Palici %s" % [n, c, prize])
		map.free()


func test_steps_carry_every_field() -> void:
	for n: int in LENGTHS:
		var spots := EstateGeometry.spots(n)
		var points := EstateGeometry.points(n)
		var treads := EstatePath.treads(n)
		for i in range(1, treads.size()):
			ok(is_equal_approx(treads[i][0], treads[i - 1][1]), "schody na sebe navazují")
			ok(treads[i][2] - treads[i - 1][2] < 0.2, "schod není vyšší než 20 cm")
		for i in spots.size():
			for t in treads:
				if t[0] <= spots[i] and spots[i] <= t[1]:
					ok(absf(t[2] - points[i].y) < 0.03, "%d: políčko %d leží na odpočívadle" % [n, i])


func test_sight_check_notices_obstacles() -> void:
	var map := _estate()
	var world := SightCheck.new(map)
	ok(world.between(Vector3(-1.9, 2.5, 3), Vector3(-1.9, 2.5, -9)) != "", "krám je vidět jako překážka")
	ok(world.between(Vector3(0, 20, 20), Vector3(0, 18, 0)) == "", "vzduch překáží jen holubům")
	ok(world.near(Vector3(-0.4, 5, -7), 0.5) != "", "kamera ve zdi paneláku")
	map.free()


## Kamera projede celou cestu tak jako při hře. Nesmí vletět do věci a musí vidět obličej.
func test_camera_always_sees_the_pawn_on_a_short_map() -> void:
	await _ride(LENGTHS[0])


func test_camera_always_sees_the_pawn_on_a_middle_map() -> void:
	await _ride(LENGTHS[1])


func test_camera_always_sees_the_pawn_on_a_long_map() -> void:
	await _ride(LENGTHS[2])


func _ride(n: int) -> void:
	var map := _busy_estate(n)
	tree.root.add_child(map)
	map.set_pawns(["pepa", "bob"] as Array[String], [0, 0] as Array[int])
	map.follow(0)
	var world := SightCheck.new(map)
	ok(world.count() > 300, "je co kontrolovat")
	for i in 90:
		map._process(1.0 / 30.0)
	for i in n:
		var from := map._spot(i, 0, false)
		var to := map._spot(i + 1, 0, false)
		map._pos[0] = i + 1
		for k in 8:
			map.pawn(0).position = from.lerp(to, k / 7.0)
			map._process(0.03)
			map._stars._process(0.03)
			_look(world, map, "%d políček, cesta na %d" % [n, i + 1], false)
		for k in 12:
			map._process(0.05)
			map._stars._process(0.05)
		_look(world, map, "%d políček, stojí na %d" % [n, i + 1], true)
	map.queue_free()
	await tree.process_frame


func _look(world: SightCheck, map: Estate, where: String, resting: bool) -> void:
	var eye := map._camera.global_position
	if resting or map._pos[0] % 3 == 0:
		eq(world.near(eye, 0.45), "", where + ": kamera narazila")
	var pawn := map.pawn(0).position
	# Tenké trubky smí za chůze jen probliknout, ve stoje nesmí obličej křížit nic.
	eq(world.between(eye, pawn + Vector3(0, 0.95, 0.12), resting), "", where + ": obličej zakrývá")
	if resting:
		eq(world.between(eye, pawn + Vector3(0, 0.55, 0.25), false), "", where + ": tělo zakrývá")
