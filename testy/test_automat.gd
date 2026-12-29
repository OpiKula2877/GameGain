extends TestCase
## Automat: body podle symbolů, tři klepnutí a robot, který ho sám dohraje.

const Logic := preload("res://minihry/automat/logic.gd")


func _new(seed: int, player := 0) -> Logic:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, player = player})
	return g


func test_score() -> void:
	var g := _new(1)
	for c: Array in [[[5, 5, 5], 3], [[2, 2, 2], 2], [[5, 5, 1], 1], [[0, 3, 0], 1], [[0, 1, 2], 0]]:
		g._stopped.assign(c[0])
		eq(g._score(), c[1], str(c[0]))


func test_untouched_ends_with_nothing() -> void:
	var g := _new(2)
	var time := 0.0
	while g.result().is_empty() and time < 25.0:
		g.tick(0.05)
		time += 0.05
	eq(g.result(), {points = 0})
	ok(time <= 20.0)


func test_only_the_active_player_taps() -> void:
	var g := _new(3, 1)
	g.tick(1.5)
	g.handle_input(0, {tap = true})
	eq(g.view_for(0).stopped, [-1, -1, -1])
	g.handle_input(1, {tap = true})
	ok(g.view_for(0).stopped[0] >= 0)


func test_bot_finishes_alone() -> void:
	var sums := [0, 0]
	for seed in 20:
		for level in 2:
			var m := BotMatch.play("automat", [[0.3, 0.9][level], 0.6], seed)
			ok(m.time < 20.0 and m.sent[0] == 3, "%s" % m)
			sums[level] += m.result.points
	ok(sums[1] > sums[0], "těžký %d, lehký %d" % [sums[1], sums[0]])
