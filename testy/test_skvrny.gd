extends TestCase

const Logic := preload("res://minihry/skvrny/logic.gd")

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _offer() -> Array:
	return g.view_for(0).order


func _pick(a: String, b: String) -> void:
	g.handle_input(0, {pick = [a]})
	g.handle_input(1, {pick = [b]})
	eq(_pc().phase, "odhaleni")


func _next() -> void:
	g.tick(Logic.SHOW_SECONDS + 0.1)


func test_three_matches_are_enough() -> void:
	_new()
	for i in 3:
		eq(g.result(), {})
		var id: String = _offer()[i]
		_pick(id, id)
		eq(_pc().points, i + 1, "na tom, co je ve skvrně doopravdy, nezáleží")
		_next()
	eq(g.result(), {success = true})


func test_three_misses_are_the_end() -> void:
	_new()
	for i in 3:
		eq(g.result(), {})
		_pick(_offer()[0], _offer()[1])
		_next()
	eq(g.result(), {success = false})


func test_blot_is_a_cross_of_two_offered_pictures() -> void:
	for seed in 30:
		_new(seed)
		var parents := []
		while g.result().is_empty():
			var blot: Dictionary = _pc().blot
			eq(_offer().size(), 6)
			ok(blot.a != blot.b and _offer().has(blot.a) and _offer().has(blot.b))
			ok(blot.mix > 0.5 and blot.mix < 0.75, "jeden obrázek převládá, ale ne úplně")
			for id: String in [blot.a, blot.b]:
				ok(not parents.has(id), "skvrna z %s už byla" % id)
				parents.append(id)
			_pick(_offer()[0], _offer()[0] if parents.size() % 4 == 0 else _offer()[1])
			_next()


func test_stronger_picture_has_no_fixed_place() -> void:
	var places := {}
	for seed in 60:
		_new(seed)
		places[_offer().find(_pc().blot.a)] = true
	eq(places.size(), 6)


func test_no_agreement_on_places_works() -> void:
	for seed in 50:
		_new(seed)
		var a: Array = g.view_for(0).order
		var b: Array = g.view_for(1).order
		for i in a.size():
			ok(a[i] != b[i])


func test_choice_is_secret() -> void:
	_new()
	var before := [var_to_str(g.view_for(0)), var_to_str(_pc())]
	g.handle_input(1, {pick = [_offer()[3]]})
	for i in 2:
		var v := g.view_for([0, Minigame.PC][i])
		eq(v.answered, [false, true])
		v.answered = [false, false]
		eq(var_to_str(v), before[i], "kromě toho, že je vybráno, se nic nezmění")


func test_phone_does_not_know_what_the_blot_is_made_of() -> void:
	_new()
	ok(not g.view_for(0).has("blot") and not g.view_for(1).has("blot"))


func test_nonsense_is_ignored() -> void:
	_new()
	var o := _offer()
	for junk: Variant in [null, 2, o[0], [], [o[0], o[1]], ["beton"], [3], {}]:
		g.handle_input(0, {pick = junk})
	eq(_pc().answered, [false, false])


func test_ends_without_a_touch() -> void:
	_new()
	var time := 0.0
	while g.result().is_empty() and time < 100.0:
		g.tick(0.1)
		time += 0.1
	eq(g.result(), {success = false})
	ok(time >= 20.0 and time <= 60.0, "trvalo %.0f s" % time)
	ok(5 * (Logic.SECONDS + Logic.SHOW_SECONDS) <= 60.0)


func test_every_picture_is_small_and_reaches_the_phone() -> void:
	for id: String in Logic.PICTURES:
		var path := "res://ui/obrazky/vec_%s.webp" % id
		ok(ResourceLoader.exists(path), path)
		if FileAccess.file_exists(path):
			ok(FileAccess.get_file_as_bytes(path).size() <= 15 * 1024, "%s je moc velký" % path)


## sees = šance, že hráč ve skvrně najde jeden z obou obrázků, strong = že je to ten výraznější.
func _success_rate(sees: float, strong: float) -> float:
	var won := 0
	for seed in 600:
		_new(seed)
		while g.result().is_empty():
			var blot: Dictionary = _pc().blot
			var picks := [0, 1].map(func(_p: int) -> String:
				if rng.randf() < sees:
					return blot.a if rng.randf() < strong else blot.b
				return _offer()[rng.randi() % 6])
			_pick(picks[0], picks[1])
			_next()
		won += int(g.result().success)
	return won / 600.0


func test_decent_pair_succeeds_about_every_other_time() -> void:
	var blind := _success_rate(0.0, 0.0)
	var decent := _success_rate(0.9, 0.76)
	print("     skvrny: naslepo %.0f %%, slušná dvojice %.0f %%" % [blind * 100, decent * 100])
	ok(blind < 0.1)
	ok(decent > 0.5 and decent < 0.65)


# --- Scéna ---

func _scene() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("skvrny")
	tree.root.add_child(s)
	s.show_view(_pc())
	return s


func test_blot_stays_a_blot_until_both_answer() -> void:
	_new()
	var s := _scene()
	g.handle_input(0, {pick = [_offer()[0]]})
	s.show_view(_pc())
	eq(s._blot.value("turn"), 0.0)
	ok(s.pawns[0].down and s.pawns[1].down, "pacienti leží")
	g.handle_input(1, {pick = [_offer()[1]]})
	s.show_view(_pc())
	await tree.create_timer(1.6).timeout
	eq(s._blot.value("turn"), 1.0)
	eq([s._blot.value("has_left"), s._blot.value("has_right")], [1.0, 1.0])
	ok(not s.pawns[0].down, "po diagnóze se vstává")
	s.free()


func test_missing_answer_leaves_half_of_the_paper_empty() -> void:
	_new()
	var s := _scene()
	g.handle_input(1, {pick = [_offer()[0]]})
	g.tick(Logic.SECONDS + 0.1)
	s.show_view(_pc())
	eq([s._blot.value("has_left"), s._blot.value("has_right")], [0.0, 1.0])
	s.free()


func test_scene_opened_at_the_end_shows_the_last_answers() -> void:
	_new()
	for i in 3:
		_pick(_offer()[0], _offer()[0])
		_next()
	var s := _scene()
	eq(_pc().phase, "konec")
	eq(s._blot.value("turn"), 1.0)
	s.free()
