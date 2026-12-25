extends TestCase


func _scene(id: String) -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen(id)
	s.set_cast(["zdenda", "kapr"] as Array[String], ["Zdenda", "Karel"] as Array[String])
	tree.root.add_child(s)
	return s


func _close(s: SceneScreen) -> void:
	s.queue_free()
	await tree.process_frame


func test_cast_and_hill_rendering() -> void:
	for id in MinigameRegistry.ids():
		var s := _scene(id)
		eq(s.pawns.map(func(p: Pawn) -> String: return p.id), ["zdenda", "kapr"], id)
		ok(tree.root.disable_3d, "kopec za scénou se nekreslí")
		await _close(s)
		ok(not tree.root.disable_3d, "po minihře se kopec zase kreslí")


func test_serif() -> void:
	var s := _scene("serif")
	var view := {phase = "pravy", round = 1, cue = {id = 1, text = "TEĎ", green = true}, score = [0, 0],
			need = 3, message = ""}
	s.show_view(view)
	eq(s.sign_text(), "TEĎ", "povel hned, bez animace")
	view.merge({phase = "vyhodnoceni", cue = {}, score = [1, 0], message = "210 ms proti 300 ms"}, true)
	s.show_view(view)
	eq([s.pawns[0].down, s.pawns[1].down], [false, true])
	view.merge({phase = "cekani", round = 2, message = ""}, true)
	s.show_view(view)
	eq([s.pawns[0].down, s.pawns[1].down], [false, false])
	eq(s.sign_text(), "")
	await _close(s)


func test_serif_opened_later_keeps_everyone_up() -> void:
	# Po výpadku se scéna staví znovu uprostřed hry. Staré body nejsou nový zásah.
	var s := _scene("serif")
	s.show_view({phase = "cekani", round = 4, cue = {}, score = [2, 1], need = 3, message = ""})
	eq([s.pawns[0].down, s.pawns[1].down], [false, false])
	await _close(s)


func test_tug_of_war_loser_ends_in_puddle() -> void:
	var s := _scene("pretahovana")
	s.show_view({pos = 40.0, left = 9.0, ready_in = 0.0, over = false})
	ok(not s.pawns[0].down)
	s.show_view({pos = 100.0, left = 8.0, ready_in = 0.0, over = true})
	eq([s.pawns[0].down, s.pawns[1].down], [true, false])
	await _close(s)


func test_minefield() -> void:
	var s := _scene("minove_pole")
	var view := {phase = "hledani", left = 30.0, scores = [2, 0], done = [false, true], hit = [-1, 7],
			opened_0 = [0, 5], opened_1 = []}
	s.show_view(view)
	eq(s.count("mince", 0), 2)
	eq(s.count("mina", 1), 1, "zásah")
	eq([s.pawns[0].down, s.pawns[1].down], [false, true])
	view.merge({phase = "odhaleni", done = [true, true], mines_0 = [7, 8, 9], mines_1 = [1, 2, 3]}, true)
	s.show_view(view)
	eq(s.count("mina", 0), 3)
	eq(s.count("mina", 1), 3)
	await _close(s)


func test_telepathy() -> void:
	var s := _scene("telepatie")
	var view := {phase = "otazka", q = "Co?", options = ["a", "b", "c", "d"], index = 0, matches = 0,
			left = 9.0, answered = [true, false]}
	s.show_view(view)
	eq(s.option_texts(), ["a", "b", "c", "d"])
	ok(not s.connected())
	view.merge({phase = "odhaleni", choices = [2, 2], matches = 1}, true)
	s.show_view(view)
	ok(s.connected(), "shoda propojí cedníky")
	await _close(s)


func test_painter_sits_on_the_right_side() -> void:
	for painter in 2:
		var s := _scene("malir")
		s.show_view({phase = "kresleni", left = 9.0, twist = "", painter = painter, guesses = [],
				strokes = [PackedVector2Array([Vector2(0.2, 0.2), Vector2(0.6, 0.5)])]})
		eq(s.painter_id(), ["zdenda", "kapr"][painter])
		await _close(s)


func test_replacing_scene_keeps_hill_off() -> void:
	var a := _scene("serif")
	a.queue_free()
	var b := _scene("malir")
	await tree.process_frame
	ok(tree.root.disable_3d, "druhá scéna běží, kopec zůstává vypnutý")
	await _close(b)
	ok(not tree.root.disable_3d)


func test_each_game_gets_its_own_scene() -> void:
	# Dvě stejné minihry hned po sobě nesmí zdědit starou scénu.
	var first := MinigameRegistry.create("serif")
	var s := _scene("serif")
	s.game = first
	ok(SceneScreen.belongs(s, first))
	ok(not SceneScreen.belongs(s, MinigameRegistry.create("serif")))
	ok(not SceneScreen.belongs(null, first))
	await _close(s)


func test_things_in_hands_move_with_the_pawn() -> void:
	var s := _scene("serif")
	for p in 2:
		eq(s.pawns[p].find_children("*", "Node3D", true, false).filter(
				func(n: Node) -> bool: return n.get_meta("decor", "") == "revolver").size(), 1)
	await _close(s)


func test_points_are_in_good_czech() -> void:
	eq([0, 1, 2, 4, 5, 13].map(func(n: int) -> String: return load("res://minihry/minove_pole/pc.gd").points(n)),
			["0 bodů", "1 bod", "2 body", "4 body", "5 bodů", "13 bodů"])
