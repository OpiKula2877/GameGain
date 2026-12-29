extends TestCase
## Med: čím déle, tím víc, žihadlo bere všechno a před ním úl vždycky zabzučí.

const Logic := preload("res://minihry/med/logic.gd")


func _game(sting := 9.0) -> Logic:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	g.setup({rng = rng, player = 0})
	g._sting = sting
	g.tick(1.3)
	return g


func _wait(g: Logic, seconds: float) -> void:
	for i in roundi(seconds * 20.0):
		g.tick(0.05)


func test_points_by_time() -> void:
	for pair: Array in [[1.0, 0], [2.5, 1], [4.5, 2], [6.5, 3]]:
		var g := _game()
		g.handle_input(0, {hold = true})
		_wait(g, pair[0])
		g.handle_input(0, {hold = false})
		_wait(g, 2.5)
		eq(g.result(), {points = pair[1]}, str(pair[0]))


func test_sting_takes_everything() -> void:
	var g := _game(5.0)
	g.handle_input(0, {hold = true})
	_wait(g, 5.2)
	eq(g.view_for(0).stung, true)
	_wait(g, 2.5)
	eq(g.result(), {points = 0})


func test_hive_always_warns() -> void:
	for seed in 30:
		var g := Logic.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		g.setup({rng = rng, player = 0})
		g.tick(1.3)
		g.handle_input(0, {hold = true})
		var warned := false
		while not g.view_for(0).stung and g.phase == "hra":
			warned = g.view_for(0).buzz
			g.tick(0.05)
		ok(warned or not g.view_for(0).stung, "žihadlo bez varování, seed %d" % seed)


func test_release_before_start_is_harmless() -> void:
	var g := _game()
	g.handle_input(0, {hold = false})
	eq(g.phase, "hra", "klid po postavení telefonu hru neukončí")


func test_bot_alone() -> void:
	var weak := SoloBot.average("med", 0.3)
	var strong := SoloBot.average("med", 0.9)
	ok(strong > weak and strong >= 1.2, "%.2f a %.2f" % [weak, strong])
