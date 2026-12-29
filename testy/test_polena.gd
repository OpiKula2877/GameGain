extends TestCase
## Polena: tři seky, bod za zásah středu.

const Logic := preload("res://minihry/polena/logic.gd")


func _game() -> Logic:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	g.setup({rng = rng, player = 0})
	g.tick(1.3)
	return g


func _chop(g: Logic, at: float) -> void:
	g._time = at + 1.0
	g.handle_input(0, {tap = true})
	for i in 12:
		g.tick(0.1)


func test_three_hits_are_three_points() -> void:
	var g := _game()
	for i in 3:
		eq(g.view_for(0).log, i)
		_chop(g, 0.1)
	g.tick(2.1)
	eq(g.result(), {points = 3})


func test_miss_uses_the_log_up() -> void:
	var g := _game()
	_chop(g, 0.5)
	eq([g.points, g.view_for(0).log], [0, 1])
	eq(g.view_for(0).last.hit, false)


func test_no_second_blow_while_the_axe_is_stuck() -> void:
	var g := _game()
	g._time = 1.0
	g.handle_input(0, {tap = true})
	g.handle_input(0, {tap = true})
	eq(g.points, 1)


func test_nobody_chops() -> void:
	var g := _game()
	for i in 200:
		g.tick(0.1)
	eq(g.result(), {points = 0})


func test_bot_alone() -> void:
	var weak := SoloBot.average("polena", 0.3)
	var strong := SoloBot.average("polena", 0.9)
	ok(strong > weak and strong >= 1.5, "%.2f a %.2f" % [weak, strong])
