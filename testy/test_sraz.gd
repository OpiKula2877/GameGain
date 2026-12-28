extends TestCase

const Logic := preload("res://minihry/sraz/logic.gd")
const ROUND_OVER := Logic.SHOW_SECONDS + 0.1

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


## Místa po obvodu náměstí, jak jdou za sebou.
func _places() -> Array:
	return g.view_for(0).places


func _pick(a: String, b: String) -> void:
	g.handle_input(0, {pick = [a]})
	g.handle_input(1, {pick = [b]})
	eq(_pc().phase, "odhaleni")


## Zvolí místa vzdálená o daný počet kroků po obvodu a dohraje kolo.
func _round(apart: int) -> void:
	_pick(_places()[1], _places()[(1 + apart) % Logic.COUNT])
	g.tick(ROUND_OVER)


func test_meeting_is_for_two_and_neighbours_for_one() -> void:
	for spec: Array in [[0, 2], [1, 1], [7, 1], [2, 0], [4, 0], [6, 0]]:
		_new()
		_pick(_places()[0], _places()[spec[0]])
		eq(_pc().gain, spec[1], "o %d míst dál" % spec[0])
		eq(_pc().points, spec[1])


func test_meeting_and_hearing_each_other_is_enough() -> void:
	_new()
	_round(0)
	eq(g.result(), {})
	_round(7)
	eq(g.result(), {success = true}, "třetí sraz už není potřeba")


func test_three_near_misses_are_enough_too() -> void:
	_new()
	for i in 3:
		eq(g.result(), {})
		_round(1)
	eq(g.result(), {success = true})


func test_ends_early_when_it_cannot_be_saved() -> void:
	_new()
	_round(3)
	eq(g.result(), {})
	_round(3)
	eq(g.result(), {success = false}, "zbylý sraz by dal nejvýš 2 body")


func test_one_meeting_alone_is_not_enough() -> void:
	_new()
	_round(3)
	_round(1)
	_round(4)
	eq(g.result(), {success = false})


func test_ends_without_a_touch() -> void:
	_new()
	var time := 0.0
	while g.result().is_empty() and time < 100.0:
		g.tick(0.1)
		time += 0.1
	eq(g.result(), {success = false})
	ok(time <= 60.0, "trvalo %.0f s" % time)


func test_longest_game_fits_the_limit() -> void:
	ok(Logic.ROUNDS * (Logic.SECONDS + Logic.SHOW_SECONDS) <= 60.0)


func test_one_sleeper_gets_nothing() -> void:
	_new()
	g.handle_input(0, {pick = [_places()[2]]})
	g.tick(Logic.SECONDS + 0.1)
	eq(_pc().phase, "odhaleni")
	eq([_pc().choices, _pc().gain], [[[_places()[2]], []], 0])


func test_nonsense_and_second_thoughts_change_nothing() -> void:
	_new()
	for data: Dictionary in [{}, {pick = null}, {pick = "lavicka"}, {pick = []}, {pick = [3]}, {pick = ["nikde"]}, {pick = [NAN]},
			{pick = [_places()[0], _places()[1]]}]:
		g.handle_input(0, data)
	eq(_pc().answered, [false, false])
	g.handle_input(0, {pick = [_places()[4]]})
	g.handle_input(0, {pick = [_places()[5]]})
	eq(g.view_for(0).mine, [_places()[4]])


# --- Tajemství a dohoda předem ---

func test_choice_is_secret() -> void:
	_new()
	var id: String = _places()[3]
	var phone := var_to_str(g.view_for(0))
	var pc := var_to_str(_pc())
	g.handle_input(1, {pick = [id]})
	for spec: Array in [[g.view_for(0), phone], [_pc(), pc]]:
		eq(spec[0].answered, [false, true])
		spec[0].answered = [false, false]
		eq(var_to_str(spec[0]), spec[1], "kromě toho, že soupeř zvolil, se nic nezmění")


func test_tv_does_not_know_the_map_before_the_reveal() -> void:
	# Kdyby ji ukázala, stačila by dohoda „to nejvíc vlevo na televizi“.
	_new()
	ok(not _pc().has("places"))
	for id: String in _places():
		ok(not var_to_str(_pc()).contains('"%s"' % id))
	_pick(_places()[0], _places()[1])
	eq(_pc().places, _places())
	g.tick(ROUND_OVER)
	ok(not _pc().has("places"), "další mapa je zase tajná")


func test_phone_does_not_know_how_the_other_one_is_turned() -> void:
	_new()
	eq(typeof(g.view_for(0).turn), TYPE_FLOAT)
	ok(g.view_for(0).turn != g.view_for(1).turn)
	ok(not g.view_for(0).has("turns") and not _pc().has("turn"))


## Které místo má telefon na dané hodině. 0 je nahoře.
func _at(player: int, hour: int) -> int:
	return posmod(roundi(hour - g.view_for(player).turn), Logic.COUNT)


func test_no_agreement_on_directions_beats_blind_luck() -> void:
	# „Ty vždycky nahoru a já o kus vedle“ nesmí pomoct při žádném posunu.
	for shift in Logic.COUNT:
		var won := 0
		for seed in 500:
			_new(seed)
			while g.result().is_empty():
				_pick(_places()[_at(0, 0)], _places()[_at(1, shift)])
				g.tick(ROUND_OVER)
			won += int(g.result().success)
		ok(won < 500 * 0.28, "posun %d vyhrává v %.0f %%" % [shift, won / 5.0])


func test_map_changes_every_round() -> void:
	_new()
	var first := _places()
	var turn: float = g.view_for(0).turn
	_pick(first[2], first[5])
	g.tick(ROUND_OVER)
	ok(_places() != first and g.view_for(0).turn != turn)
	eq(_places().size(), Logic.COUNT)
	ok(not _places().has(first[2]) and not _places().has(first[5]), "oblíbené místo nejde volit pořád dokola")


func test_every_picture_is_small_and_reaches_the_phone() -> void:
	for id: String in Logic.PLACES:
		var path := "res://ui/obrazky/vec_%s.webp" % id
		ok(ResourceLoader.exists(path), path)
		if FileAccess.file_exists(path):
			ok(FileAccess.get_file_as_bytes(path).size() <= 15 * 1024, "%s je moc velký" % path)


## Stejná slušná dvojice jako v Garážích: každý s danou šancí zvolí nejnápadnější místo, jinak cokoli.
func _success_rate(taste: float) -> float:
	var won := 0
	for seed in 1500:
		_new(seed)
		while g.result().is_empty():
			var all := _places()
			var ids: Array = [0, 1].map(func(_p: int) -> String: return all[3] if rng.randf() < taste else all[rng.randi() % all.size()])
			_pick(ids[0], ids[1])
			g.tick(ROUND_OVER)
		won += int(g.result().success)
	return won / 1500.0


func test_decent_pair_succeeds_about_every_other_time() -> void:
	var blind := _success_rate(0.0)
	var decent := _success_rate(0.55)
	print("     sraz: naslepo %.0f %%, slušná dvojice %.0f %%, sehraná %.0f %%" % [blind * 100, decent * 100, _success_rate(0.7) * 100])
	ok(blind < 0.28, "naslepo %.2f" % blind)
	ok(decent >= 0.5 and decent <= 0.65, "slušná dvojice %.2f" % decent)


# --- Telefon ---

func _phone(player: int) -> PhoneGame:
	var screen: PhoneGame = MinigameRegistry.phone_screen("sraz")
	screen.size = Vector2(365, 640)
	tree.root.add_child(screen)
	screen.show_view(g.view_for(player).merged({me = player}))
	await tree.process_frame
	await tree.process_frame
	return screen


func _map(screen: PhoneGame) -> SrazMap:
	return screen.find_children("*", "SrazMap", true, false)[0]


func _touch(map: SrazMap, at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = map.get_global_transform() * at
	e.pressed = pressed
	map._input(e)


func _slide(map: SrazMap, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = map.get_global_transform() * at
	map._input(e)


func test_finger_carries_the_pin_and_drops_it_on_release() -> void:
	_new()
	var s := await _phone(0)
	var sent := []
	s.input.connect(func(data: Dictionary) -> void: sent.append(data))
	var map := _map(s)
	_touch(map, map.place_of(_places()[2]), true)
	eq(sent, [], "dokud se drží, jde si to rozmyslet")
	_slide(map, map.place_of(_places()[3]) + Vector2(12, -9))
	_touch(map, map.place_of(_places()[3]) + Vector2(12, -9), false)
	eq(sent, [{pick = [_places()[3]] as Array[String]}])
	_touch(map, map.size / 2.0, true)
	_touch(map, map.size / 2.0, false)
	eq(sent.size(), 1, "v kašně se nescházíme")
	s.queue_free()


func test_places_on_the_map_do_not_overlap_and_fit() -> void:
	_new()
	var s := await _phone(1)
	var map := _map(s)
	for i in Logic.COUNT:
		var at := map.place_of(_places()[i])
		ok(Rect2(Vector2.ZERO, map.size).grow(-46).has_point(at))
		ok(at.distance_to(map.place_of(_places()[(i + 1) % Logic.COUNT])) > 92.0)
	s.queue_free()


func test_phone_built_again_keeps_the_pin() -> void:
	_new()
	g.handle_input(1, {pick = [_places()[6]]})
	var s := await _phone(1)
	eq(_map(s).pins(), [[_places()[6], Ui.PLAYER[1]]])
	ok(not _map(s).enabled)
	s.queue_free()
	s = await _phone(0)
	eq(_map(s).pins(), [])
	ok(_map(s).enabled)
	s.queue_free()


func test_phone_does_not_spoil_the_reveal() -> void:
	_new()
	_pick(_places()[0], _places()[0])
	var s := await _phone(0)
	eq(_map(s).pins().size(), 1, "napřed doběhnou figurky na PC")
	g.tick(Logic.ARRIVE + 0.1)
	s.show_view(g.view_for(0).merged({me = 0}))
	eq(_map(s).pins().size(), 2)
	s.queue_free()


# --- Scéna ---

func _scene() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("sraz")
	tree.root.add_child(s)
	return s


func _run_scene(s: SceneScreen, seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		g.tick(0.05)
		s.show_view(_pc())
		s._process(0.05)


func test_scene_built_during_the_reveal_shows_the_truth() -> void:
	_new()
	_pick(_places()[2], _places()[4])
	g.tick(Logic.ARRIVE + 0.5)
	var s := _scene()
	s.show_view(_pc())
	s._process(0.02)
	eq(s._square.places.keys(), _places())
	for p in 2:
		var at: Vector3 = s._square.places[_places()[2 + p * 2]].position
		ok(s._pins[p].visible and Vector2(s._pins[p].position.x - at.x, s._pins[p].position.z - at.z).length() < 0.3, "špendlík %d" % p)
		ok(s.pawns[p].position.distance_to(at) < 2.2, "hráč %d je u svého místa" % p)
	eq(s.world.find_children("*", "GPUParticles3D", false, false).size(), 0, "staré odhalení nic nespustí")
	s.queue_free()


func test_everyone_waits_below_the_verdict() -> void:
	for apart in Logic.COUNT:
		_new()
		var s := _scene()
		s.show_view(_pc())
		_pick(_places()[5], _places()[(5 + apart) % Logic.COUNT])
		_run_scene(s, Logic.ARRIVE + 1.2)
		var screen := s.camera.get_viewport().get_visible_rect().size
		for p in s.pawns:
			var head := s.camera.unproject_position(p.global_position + Vector3(0, 1.8, 0)) / screen
			var feet := s.camera.unproject_position(p.global_position) / screen
			ok(head.y > 0.385 and feet.y < 0.97 and feet.x > 0.05 and feet.x < 0.95, "o %d vedle: hlava %.2f, nohy %s" % [apart, head.y, feet])
		s.queue_free()


func test_neighbours_on_the_map_are_neighbours_in_the_scene() -> void:
	for a in Logic.COUNT:
		for b in Logic.COUNT:
			var front := SrazSquare.front_of(a, b)
			var apart := mini(posmod(a - b, 8), posmod(b - a, 8))
			var pa := SrazSquare.at(a, front)
			var pb := SrazSquare.at(b, front)
			ok(pa.z > -0.01 and pb.z > -0.01, "obě volby jsou v přední půlce")
			ok(absf(absf(SrazSquare.angle(a, front) - SrazSquare.angle(b, front)) - apart * TAU / 8) < 0.001)
