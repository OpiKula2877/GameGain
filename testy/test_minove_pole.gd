extends TestCase

const Logic := preload("res://minihry/minove_pole/logic.gd")

var g: Minigame


func _new() -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	g.setup({rng = rng})


## Hráč 0 má miny 0, 1, 2 a hráč 1 má miny 13, 14, 15.
func _placed() -> void:
	_new()
	for c in 3:
		g.handle_input(0, {mine = c})
		g.handle_input(1, {mine = 13 + c})


func test_placing() -> void:
	_new()
	g.handle_input(0, {mine = 5})
	g.handle_input(0, {mine = 5})
	eq(g.view_for(0).mines_0, [], "druhé klepnutí minu sebere")
	for c in 5:
		g.handle_input(0, {mine = c})
	eq(g.view_for(0).mines_0, [0, 1, 2], "víc než tři nejdou")
	eq(g.view_for(0).phase, "kladeni")


func test_no_secret_leak() -> void:
	_placed()
	eq(g.view_for(0).phase, "hledani")
	ok(not JSON.stringify(g.view_for(0)).contains("mines_1"))
	ok(g.view_for(1).has("mines_1"))
	ok(not g.view_for(Minigame.PC).has("mines_0"))
	ok(not g.view_for(Minigame.PC).has("mines_1"))


func test_mine_zeroes_score() -> void:
	_placed()
	g.handle_input(0, {cell = 0})
	g.handle_input(0, {cell = 1})
	eq(g.view_for(0).scores, [2, 0])
	g.handle_input(0, {cell = 13})
	eq(g.view_for(0).scores, [0, 0])
	eq(g.view_for(0).done, [true, false])
	g.handle_input(0, {cell = 3})
	eq(g.view_for(0).scores, [0, 0])


func test_stop_locks_score() -> void:
	_placed()
	g.handle_input(0, {cell = 5})
	g.handle_input(0, {stop = true})
	g.handle_input(0, {cell = 13})
	eq(g.view_for(0).scores, [1, 0])
	g.handle_input(1, {stop = true})
	ok(g.view_for(Minigame.PC).has("mines_0"), "po konci se miny ukážou")
	g.tick(5.0)
	eq(g.result(), {winner = 0})


func test_repeat_cell_ignored() -> void:
	_placed()
	g.handle_input(0, {cell = 5})
	g.handle_input(0, {cell = 5})
	g.handle_input(0, {cell = 99})
	g.handle_input(0, {cell = -1})
	eq(g.view_for(0).scores, [1, 0])


func test_missing_mines_filled() -> void:
	_new()
	g.handle_input(0, {mine = 7})
	g.tick(30.1)
	eq(g.view_for(0).phase, "hledani")
	eq(g.view_for(0).mines_0.size(), 3)
	ok(g.view_for(0).mines_0.has(7))
	eq(g.view_for(1).mines_1.size(), 3)


func test_all_safe_finishes() -> void:
	_placed()
	for c in 13:
		g.handle_input(0, {cell = c})
	eq(g.view_for(0).scores[0], 13)
	eq(g.view_for(0).done[0], true)


func test_timeout_keeps_scores_and_tie_is_draw() -> void:
	_placed()
	g.handle_input(0, {cell = 5})
	g.handle_input(1, {cell = 5})
	g.tick(45.1)
	g.tick(5.0)
	eq(g.result(), {winner = -1})
