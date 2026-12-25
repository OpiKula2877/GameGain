extends TestCase

const Logic := preload("res://minihry/pretahovana/logic.gd")

var g: Minigame


func _new(handicap: Array[float] = [0.0, 0.0]) -> void:
	g = Logic.new()
	g.setup({rng = RandomNumberGenerator.new(), handicap = handicap})
	g.tick(Logic.READY)


func _tap(player: int, sides: String) -> void:
	for s in sides:
		g.handle_input(player, {side = s})


func test_alternation_required() -> void:
	_new()
	_tap(0, "LLL")
	eq(g.view_for(0).pos, -2.0)
	_tap(0, "PL")
	eq(g.view_for(0).pos, -6.0)
	_tap(1, "LP")
	eq(g.view_for(0).pos, -2.0)


func test_ignores_taps_before_start() -> void:
	g = Logic.new()
	g.setup({rng = RandomNumberGenerator.new()})
	_tap(0, "LPLP")
	eq(g.view_for(0).pos, 0.0)


func test_edge_wins() -> void:
	_new()
	_tap(1, "LP".repeat(25))
	g.tick(2.5)
	eq(g.result(), {winner = 1})


func test_timeout_sign() -> void:
	_new()
	_tap(0, "L")
	g.tick(20.0)
	g.tick(2.5)
	eq(g.result(), {winner = 0})


func test_zero_is_draw() -> void:
	_new()
	g.tick(20.0)
	g.tick(2.5)
	eq(g.result(), {winner = -1})


func test_handicap() -> void:
	_new([0.1, 0.0])
	_tap(0, "L")
	ok(is_equal_approx(g.view_for(0).pos, -2.2))
