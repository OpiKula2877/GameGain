extends TestCase

const Logic := preload("res://minihry/telepatie/logic.gd")

var g: Minigame


func _new() -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	g.setup({rng = rng})


func _answer(a: int, b: int) -> void:
	if a >= 0:
		g.handle_input(0, {choice = a})
	if b >= 0:
		g.handle_input(1, {choice = b})
	if a < 0 or b < 0:
		g.tick(12.1)


func test_choice_hidden() -> void:
	_new()
	g.handle_input(0, {choice = 2})
	ok(not g.view_for(1).has("choices"))
	ok(not g.view_for(Minigame.PC).has("choices"))
	ok(not g.view_for(1).has("mine"))
	eq(g.view_for(0).mine, 2)
	eq(g.view_for(Minigame.PC).answered, [true, false])


func test_answer_locked() -> void:
	_new()
	g.handle_input(0, {choice = 2})
	g.handle_input(0, {choice = 3})
	g.handle_input(1, {choice = 9})
	eq(g.view_for(0).answered, [true, false])
	g.handle_input(1, {choice = 2})
	eq(g.view_for(1).choices, [2, 2])
	eq(g.view_for(1).matches, 1)


func test_three_matches_succeed() -> void:
	_new()
	for i in 3:
		eq(g.result(), {})
		_answer(1, 1)
		g.tick(3.1)
	eq(g.result(), {success = true})


func test_three_misses_fail_early() -> void:
	_new()
	for i in 3:
		_answer(0, 1)
		g.tick(3.1)
	eq(g.result(), {success = false})


func test_no_answer_is_miss() -> void:
	_new()
	_answer(-1, 1)
	eq(g.view_for(0).phase, "odhaleni")
	eq(g.view_for(0).matches, 0)
	g.tick(3.1)
	_answer(-1, -1)
	eq(g.view_for(0).matches, 0, "dvě chybějící odpovědi nejsou shoda")


func test_questions_do_not_repeat_across_games() -> void:
	var memory := {}
	var seen := []
	for game in 4:
		g = Logic.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = game
		g.setup({rng = rng, data = memory})
		for i in 5:
			var q: String = g.view_for(0).q
			ok(not seen.has(q), q)
			seen.append(q)
			_answer(0, 0 if i in [0, 4] else 1)
			g.tick(3.1)
			if not g.result().is_empty():
				break


func test_data() -> void:
	var all: Array = Data.read("telepatie")
	ok(all.size() >= 40, "aspoň 40 otázek")
	for q: Dictionary in all:
		eq(q.a.size(), 4, q.q)
