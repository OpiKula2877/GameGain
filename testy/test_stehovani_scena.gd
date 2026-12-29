extends TestCase
## Stěhování gauče na obrazovkách: scéna na PC a telefon.

const Logic := preload("res://minihry/stehovani/logic.gd")
const DT := 1.0 / 60.0

var g: Minigame


func _start(mirror: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	g = Logic.new()
	g.setup({rng = rng, data = {last_front = 0}})
	g.mirror = mirror
	while g.phase != "nesou":
		g.tick(DT)


func _put(row: int, x: float) -> void:
	g.couch.pos = Vector2(x, StehovaniStairs.row_y(row))
	g.couch.angle = 0.0


func _open_scene() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("stehovani")
	tree.root.add_child(s)
	s.show_view(g.view_for(Minigame.PC))
	s._process(DT)
	return s


## Kde je bod na televizi 16 : 9, od 0 do 1. Okno ve zkoušce je čtvercové, výška ale sedí.
func _on_tv(s: SceneScreen, point: Vector3) -> Vector2:
	var screen: Vector2 = s.camera.get_viewport().get_visible_rect().size
	var at := s.camera.unproject_position(point)
	return Vector2(0.5 + (at.x - screen.x / 2.0) / screen.y * 9.0 / 16.0, at.y / screen.y)


func _pops(s: SceneScreen) -> int:
	return s.world.get_children().filter(func(n: Node) -> bool: return n is Label3D).size()


func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	for mirror: float in [1.0, -1.0]:
		_start(mirror)
		_put(1, 1.0)
		g.hits = 3
		g._last_hit = {at = Vector2(0, 1), kind = "zed"}
		var s := _open_scene()
		eq(s._shake, 0.0, "staré rány se nepřehrávají")
		eq(_pops(s), 0)
		var middle: Vector3 = (s.pawns[0].global_position + s.pawns[1].global_position) / 2.0
		ok(Vector2(middle.x, middle.z).distance_to(Vector2(mirror, 0.0)) < 0.05, "gauč je jinde: %s" % middle)
		for p in 2:
			var at: Vector2 = g.couch.end(p)
			ok(absf(s.pawns[p].global_position.y - StehovaniStairs.height(at)) < 0.08, "hráč %d stojí na schodech" % p)
		s.queue_free()
		await tree.process_frame


func test_crash_is_shown_once() -> void:
	_start(1.0)
	var s := _open_scene()
	g._crash({at = Vector2(0, 1), what = null, power = 1.0})
	for i in 2:
		s.show_view(g.view_for(Minigame.PC))
		eq(_pops(s), 1)
	ok(s._shake > 0.0)
	s.queue_free()
	await tree.process_frame


func test_players_are_seen_under_the_verdict() -> void:
	for spec: Array in [[2, 5.0, "doma"], [0, -3.0, "rozbity"], [1, 0.0, "pozde"], [2, -3.0, "rozbity"]]:
		_start(1.0)
		_put(spec[0], spec[1])
		g._finish(spec[2])
		var s := _open_scene()
		await tree.create_timer(1.7).timeout
		for p in 2:
			var feet := _on_tv(s, s.pawns[p].global_position)
			var head := _on_tv(s, s.pawns[p].global_position + Vector3(0, 1.2, 0))
			ok(head.y > 0.38 and feet.y < 0.97, "%s, hráč %d: %.2f až %.2f" % [spec, p, head.y, feet.y])
			ok(feet.x > 0.1 and feet.x < 0.9, "%s, hráč %d vodorovně %.2f" % [spec, p, feet.x])
			ok(not s.pawns[p].down)
		s.queue_free()
		await tree.process_frame


func _phone(sent: Array) -> PhoneGame:
	var phone := MinigameRegistry.phone_screen("stehovani")
	tree.root.add_child(phone)
	phone.input.connect(func(data: Dictionary) -> void: sent.append(data))
	phone.show_view(g.view_for(0).merged({me = 0}))
	return phone


func test_phone_sends_the_stick_and_buzzes_only_on_a_new_hit() -> void:
	_start(1.0)
	g.hits = 2
	var sent := []
	var phone := _phone(sent)
	phone.stick.moved.emit(Vector2(0.5, -0.25))
	eq(sent[-1], {x = 0.5, y = -0.25, live = true})
	for data: Dictionary in sent:
		g.handle_input(0, data)
	eq(g._way[0], Vector2(0.5, -0.25))
	eq(phone._seen.hits, 2, "po návratu telefonu je první pohled beze změny")
	phone.queue_free()
	await tree.process_frame


func test_shout_fits_the_screen_even_at_the_wall() -> void:
	for x: float in [-StehovaniStairs.HALF, StehovaniStairs.HALF]:
		_start(1.0)
		var s := _open_scene()
		g._crash({at = Vector2(x, 2.4), what = {who = 1}, power = 1.0})
		s.show_view(g.view_for(Minigame.PC))
		var shout: Label3D = s.world.get_children().filter(func(n: Node) -> bool: return n is Label3D)[0]
		# Čerstvý Label3D ještě rozměr nezná, šířku řekne písmo.
		var half := shout.font.get_string_size(shout.text, HORIZONTAL_ALIGNMENT_LEFT, -1, shout.font_size).x * shout.pixel_size / 2.0
		ok(half > 0.5, "nápis má šířku")
		for side: float in [-half, half]:
			var edge := _on_tv(s, shout.position + Vector3(side, 0, 0)).x
			ok(edge > 0.01 and edge < 0.99, "nápis „%s“ má okraj na %.2f" % [shout.text, edge])
		s.queue_free()
		await tree.process_frame


func test_things_on_the_stairs_are_seen_and_as_big_as_they_feel() -> void:
	for kind in StehovaniStairs.KINDS:
		var spec: Array = StehovaniHouse.CLUTTER[kind]
		var node := Look.model(spec[0])
		var box := AABB()
		for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(m.mesh.get_aabb())
		node.free()
		ok(box.size.y * spec[1] > 0.65, "%s se schová za zábradlí" % kind)
		ok(maxf(box.size.x, box.size.z) * spec[1] < 0.8, "%s je větší než překážka, do které se vráží" % kind)


func test_phone_map_is_mirrored_like_the_stairs() -> void:
	for mirror: float in [1.0, -1.0]:
		_start(mirror)
		var phone := _phone([])
		eq(phone._meter._mirror, mirror)
		phone.queue_free()
	await tree.process_frame


func test_house_turns_with_the_first_view() -> void:
	for mirror: float in [1.0, -1.0]:
		_start(mirror)
		var s := _open_scene()
		eq(s._house._stairs.scale.x, mirror)
		for i in 2:
			eq(signf(s._house._leaves[i].position.x), signf(StehovaniPeople.DOORS[i].x) * mirror, "dveře %d" % i)
		eq(s._house._lamps.map(func(l: OmniLight3D) -> float: return signf(l.position.x)), [mirror, -mirror, mirror, -mirror])
		s.queue_free()
		await tree.process_frame
