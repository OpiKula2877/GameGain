extends TestCase

const Logic := preload("res://minihry/drakkar/logic.gd")
const DT := 1.0 / 60.0

var g: Minigame


func _new(seed := 1, clear := true) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})
	if clear:
		g.floes.clear()
		g.snakes.clear()


func _run(seconds: float, rowers: Array = []) -> void:
	for i in roundi(seconds / DT):
		for p: int in rowers:
			g.handle_input(p, {row = true})
		g.tick(DT)


func test_both_go_straight_and_one_turns() -> void:
	for rowers: Array in [[0, 1], [0], [1]]:
		_new()
		_run(3.1)
		_run(2.0, rowers)
		var v := g.view_for(Minigame.PC)
		ok(v.s > 0.5, "loď jede")
		var way := 0 if rowers.size() == 2 else (1 if rowers[0] == 0 else -1)
		eq(0 if absf(v.heading) < 0.05 else int(signf(v.heading)), way, str(rowers))


func test_clear_river_ends_at_the_dock() -> void:
	_new()
	_run(3.1)
	_run(50.0, [0, 1])
	eq(g.result(), {success = true})


func test_nobody_rows_and_time_runs_out() -> void:
	_new(2, false)
	_run(68.0)
	eq(g.result(), {success = false})
	eq(g.view_for(0).why, "pozde")


func test_fifth_hole_sinks_the_boat() -> void:
	_new()
	_run(3.1)
	for i in 5:
		eq(g.phase, "plavba")
		g.floes.append({x = g.x, s = g.s, r = 1.0, hit = false})
		_run(1.8)
	eq(g.view_for(0).why, "potopa")
	_run(4.0)
	eq(g.result(), {success = false})


func test_course_always_has_a_gap() -> void:
	for seed in 30:
		_new(seed, false)
		for floe in g.floes:
			ok(absf(floe.x) < Logic.HALF, "kra v řece")
		for a in g.floes:
			for b in g.floes:
				if a.x < b.x and absf(a.s - b.s) < 2.1:
					ok(b.x - b.r - a.x - a.r > 1.8, "mezera %.2f" % (b.x - b.r - a.x - a.r))


func test_phone_gets_only_what_it_shows() -> void:
	_new()
	ok(not g.view_for(0).has("floes") and not g.view_for(0).has("x"))


func test_bots() -> void:
	for skill in [0.4, 0.8, 1.0]:
		var good := 0
		var time := 0.0
		for seed in 10:
			var m := BotMatch.play("drakkar", [skill, skill], seed)
			good += int(m.result.get("success", false))
			time += m.time / 10.0
		print("drakkar: boti %.1f uspěli %d z 10, hra trvá %.0f s" % [skill, good, time])
