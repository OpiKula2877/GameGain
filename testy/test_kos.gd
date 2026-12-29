extends TestCase
## Koš: tři hody, vítr a vzdálenost, robot a plocha na telefonu.

const Logic := preload("res://minihry/kos/logic.gd")


func _new(seed: int) -> Logic:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, player = 0})
	g.tick(1.3)
	return g


func _throw(g: Logic, power: float, side: float) -> void:
	g.handle_input(0, {power = power, side = side})
	for i in 30:
		g.tick(0.05)


func test_distance_and_wind_decide() -> void:
	var g := _new(1)
	_throw(g, g._need, -g._wind)
	eq(g.points, 1)
	_throw(g, g._need + 0.2, -g._wind)
	eq(g.points, 1, "moc silně")
	_throw(g, g._need, -g._wind + 0.3)
	eq([g.points, g.phase], [1, "vysledek"], "vedle a po třetím hodu je konec")


func test_no_second_ball_in_the_air() -> void:
	var g := _new(2)
	g.handle_input(0, {power = 0.5, side = 0.0})
	g.handle_input(0, {power = 0.5, side = 0.0})
	eq(g.view_for(0).shots, 1)


func test_untouched_ends_with_nothing() -> void:
	var g := _new(3)
	for i in 400:
		g.tick(0.05)
	eq(g.result(), {points = 0})


func test_bot_finishes_alone() -> void:
	var sums := [0, 0]
	for seed in 20:
		for level in 2:
			var m := BotMatch.play("kos", [[0.3, 0.9][level], 0.6], seed)
			ok(m.time < 20.0 and m.sent[0] == 3, "%s" % m)
			sums[level] += m.result.points
	ok(sums[1] > sums[0], "těžký %d, lehký %d" % [sums[1], sums[0]])


func test_flick_from_the_ball_to_the_hoop() -> void:
	var pad := ThrowPad.new()
	tree.root.add_child(pad)
	pad.size = Vector2(370, 500)
	var out := []
	pad.thrown.connect(func(power: float, side: float) -> void: out.append([power, side]))
	pad._press_at(1, Vector2(150, 460))
	pad._drag_to(1, Vector2(150, 460) + Vector2(0.2, -0.6) * pad._reach())
	pad._release(1, Vector2(150, 460) + Vector2(0.2, -0.6) * pad._reach(), false)
	eq(out.size(), 1)
	ok(absf(out[0][0] - 0.6) < 0.01 and absf(out[0][1] - 0.2) < 0.01, str(out))
	pad._press_at(1, Vector2(150, 460))
	pad._release(1, Vector2(150, 455), false)
	eq(out.size(), 1, "pouhé klepnutí není hod")
	pad.queue_free()
