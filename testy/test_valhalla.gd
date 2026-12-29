extends TestCase
## Mapa Schody do Valhaly: tvar cesty, brány s obřím brkem, stánky a volný výhled kamery.

const LENGTHS := [30, 45, 60]


func _box(name: String) -> AABB:
	var root := Node3D.new()
	var box := SightCheck.bounds(Look.add(root, name), root)
	root.free()
	return box


## Rozměry, se kterými počítá mapa i minihra: křídla mají závěs v počátku a vyplní otvor rámu.
func test_gate_models_fit_together() -> void:
	var left := _box("valhala_brana_leva")
	var right := _box("valhala_brana_prava")
	ok(absf(left.end.x - 2.2) < 0.03 and left.position.x > -0.1, "levé křídlo %s" % left)
	ok(absf(right.position.x + 2.2) < 0.03 and right.end.x < 0.1, "pravé křídlo %s" % right)
	var frame := _box("valhala_brana_ram")
	ok(frame.size.y > left.size.y + 1.0 and frame.position.y > -0.01, "rám %s" % frame)
	var joint := _box("valhala_brko")
	ok(joint.size.y > 4.8 and joint.size.y < 5.6, "brko je obří: %s" % joint)
	ok(absf(_box("valhala_schod").end.y) < 0.08, "po schodu se chodí ve výšce 0")


func _board(length: int) -> Board:
	var random := RandomNumberGenerator.new()
	random.seed = 3
	return Board.generate(length, random)


func _map(length := 45) -> Valhalla:
	return Valhalla.new(_board(length))


## Nejhorší případ: aktivita na každém políčku.
func _busy_map(length: int) -> Valhalla:
	var board := _board(length)
	for i in range(1, length):
		board.fields[i] = "aktivita"
	return Valhalla.new(board)


func _decor(map: Valhalla, name: String) -> Array[Node]:
	return map.find_children("*", "Node3D", true, false).filter(func(c: Node) -> bool: return c.get_meta("decor", "") == name)


func _pawns(map: Valhalla, a: int, b: int) -> void:
	map.set_pawns(["pepa", "bob"] as Array[String], [a, b] as Array[int])


func test_board_map_creates_every_map() -> void:
	for pair: Array in [["valhala", Valhalla], ["sidliste", Estate], ["kopec", Hill], ["neznama", Hill]]:
		var map := BoardMap.create(pair[0], _board(30))
		ok(is_instance_of(map, pair[1]), pair[0])
		map.free()


# --- Brána ---

func test_gates_open_only_for_who_arrives() -> void:
	var map := _map(30)
	tree.root.add_child(map)
	_pawns(map, 0, 29)
	ok(not map.gate.is_open() and not map.gate.joint.visible, "dole je zavřeno a brko se neprozradí")
	eq(map.gate._doors[0].rotation.y, 0.0)
	var started := Time.get_ticks_msec()
	await map.arrive(1)
	ok(Time.get_ticks_msec() - started < 5000, "otevření trvá nejvýš 5 s")
	ok(map.gate.is_open() and map.gate.joint.visible)
	ok(map.gate._doors[0].rotation.y > 1.5 and map.gate._doors[1].rotation.y < -1.5, "křídla jsou dokořán")
	ok(map.gate.joint.position.is_equal_approx(ValhallaGate.JOINT), "brko stojí na místě")
	map.queue_free()


func test_gates_stay_open_after_loading() -> void:
	var map := _map(30)
	_pawns(map, 30, 12)
	ok(map.gate.is_open() and map.gate.joint.visible)
	ok(map.gate._doors[0].rotation.y > 1.5)
	map.free()


# --- Políčka, stánky a figurky ---

func test_steps_carry_every_field() -> void:
	for n: int in LENGTHS:
		var spots := ValhallaGeometry.spots(n)
		var points := ValhallaGeometry.points(n)
		var treads := ValhallaStairs.treads(n)
		for i in range(1, treads.size()):
			ok(is_equal_approx(treads[i][0], treads[i - 1][1]), "schody na sebe navazují")
			ok(treads[i][2] - treads[i - 1][2] < 0.21, "schod není vyšší než 20 cm")
		for i in spots.size():
			for t in treads:
				if t[0] <= spots[i] and spots[i] <= t[1]:
					ok(absf(t[2] - points[i].y) < 0.03, "%d: políčko %d leží na rovném stupni" % [n, i])


func test_labels_and_faces_look_at_the_viewer() -> void:
	var map := _map()
	var labels := 0
	for l: Label3D in map.find_children("*", "Label3D", false, false):
		labels += 1
		ok(l.basis.x.dot(Vector3.RIGHT) > 0.99 and l.basis.y.dot(Vector3.FORWARD) > 0.99, l.text)
	ok(labels > 20, "políčka mají popisky")
	for i in 46:
		_pawns(map, i, 45 - i)
		ok(map.pawn(0).basis.z.z > 0.85, "%d: obličej je vidět" % i)
	map.free()


func test_stands_touch_nothing_around() -> void:
	for n: int in LENGTHS:
		var map := _map(n)
		var stands := _decor(map, "stanek")
		eq(stands.size(), Board.STANDS[n], "%d políček" % n)
		var things := map.find_children("*", "Node3D", true, false).filter(func(c: Node) -> bool:
			return c.has_meta("decor") and not ["schody", "palice", "valhala_pole", "valhala_hora"].has(c.get_meta("decor")))
		for s: Node3D in stands:
			var box := SightCheck.bounds(s, map).grow(-0.05)
			for p: Vector3 in map._points:
				if p.y < box.end.y and p.y > box.position.y - 0.4:
					var near := p.clamp(box.position, box.end)
					ok(Vector2(near.x - p.x, near.z - p.z).length() > 0.6, "%d: stánek %s stojí na políčku %s" % [n, s.position, p])
			for other: Node3D in things:
				if other != s:
					ok(not box.intersects(SightCheck.bounds(other, map)), "%d: do stánku %s zasahuje %s" % [n, s.position, other.get_meta("decor")])
		map.free()


func test_activity_fields_have_a_hammer() -> void:
	var board := _board(30)
	for i in range(1, 30):
		board.fields[i] = "klid"
	board.fields[4] = "aktivita"
	board.fields[15] = "aktivita"
	var map := Valhalla.new(board)
	var hammers := _decor(map, "kladivo")
	eq(hammers.size(), 2)
	ok(ValhallaGeometry.points(30)[4].distance_to(hammers[0].position) < 1.9, "kladivo je u svého políčka")
	map.free()


# --- Kamera ---

## Kamera projede celou cestu tak jako při hře. Nesmí vletět do věci a musí vidět obličej.
func test_camera_always_sees_the_pawn() -> void:
	for n: int in LENGTHS:
		var map := _busy_map(n)
		tree.root.add_child(map)
		_pawns(map, 0, 0)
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
				map._hammers._process(0.03)
				if k % 3 == 0:
					_look(world, map, "%d políček, cesta na %d" % [n, i + 1], false, false)
			for k in 12:
				map._process(0.05)
				map._hammers._process(0.05)
			_look(world, map, "%d políček, stojí na %d" % [n, i + 1], true, i % 2 == 0)
		map.queue_free()
		await tree.process_frame


func _look(world: SightCheck, map: Valhalla, where: String, resting: bool, touch: bool) -> void:
	var eye := map._camera.global_position
	if touch:
		eq(world.near(eye, 0.45), "", where + ": kamera narazila")
	var pawn := map.pawn(0).position
	eq(world.between(eye, pawn + Vector3(0, 0.95, 0.12)), "", where + ": obličej zakrývá")
	# Za chůze smí nohy na chvilku minout roh stánku, ve stoje ne.
	if resting:
		eq(world.between(eye, pawn + Vector3(0, 0.55, 0.25)), "", where + ": tělo zakrývá")


## Z místa u cíle je vidět žhavý konec brka i obě figurky, které tam můžou stát.
func test_joint_is_in_full_view_from_the_top() -> void:
	var map := _map(30)
	tree.root.add_child(map)
	_pawns(map, 30, 30)
	map.follow(0)
	for i in 120:
		map._process(1.0 / 30.0)
	var world := SightCheck.new(map)
	var joint := map.gate.position + ValhallaGate.JOINT
	var eye := map._camera.global_position
	eq(world.between(eye, joint + Vector3(0, 5.0, 0.95)), "")
	eq(world.between(eye, joint + Vector3(0, 3.0, 0.9)), "")
	# Nahoře je titulek s vítězem, brko nesmí být schované za ním.
	var screen := map.get_viewport().get_visible_rect().size.y
	ok(map._camera.unproject_position(joint + Vector3(0, 5.3, 0)).y / screen > 0.335, "žhavý konec je pod titulkem")
	ok(map._camera.unproject_position(map.pawn(0).position).y / screen < 0.92)
	for p: Vector3 in [joint + Vector3(0, 5.3, 0), map.pawn(0).position, map.pawn(1).position]:
		ok(map._camera.is_position_in_frustum(p), "%s je v záběru" % p)
	map.queue_free()
