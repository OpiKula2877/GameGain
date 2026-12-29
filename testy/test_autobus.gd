extends TestCase
## Noční autobus: správný švih ustojí, špatný i žádný je pád, telefon neví, co řidič chystá.

const Logic := preload("res://minihry/autobus/logic.gd")
const STEP := 1.0 / 60.0


func _new(seed := 1) -> Logic:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})
	return g


## play(hráč, pohled PC) vrací směr, nebo "".
func _run(g: Logic, play: Callable) -> float:
	var time := 0.0
	while g.result().is_empty() and time < 80.0:
		var v := g.view_for(Minigame.PC)
		if v.phase == "hra" and v.state == "varuje" and v.t > 0.5:
			for p in 2:
				var way: String = play.call(p, v)
				if way != "":
					g.handle_input(p, {way = way})
		g.tick(STEP)
		time += STEP
	return time


func test_who_braces_wins() -> void:
	for p in 2:
		var g := _new(p + 1)
		var time := _run(g, func(who: int, v: Dictionary) -> String: return Logic.RIGHT_WAY[v.kind] if who == p else "")
		eq(g.result(), {winner = p})
		eq([g._falls[p], g._falls[1 - p]], [0, 3])
		ok(time < 25.0, "%.1f s" % time)


func test_two_masters_reach_the_end() -> void:
	var g := _new(3)
	var time := _run(g, func(_p: int, v: Dictionary) -> String: return Logic.RIGHT_WAY[v.kind])
	eq(g.result(), {winner = -1})
	eq(g._falls, [0, 0])
	ok(time < 60.0 and g._holds[0] > 15, "%.1f s, %d výstrah" % [time, g._holds[0]])


func test_untouched_ends() -> void:
	var g := _new(4)
	ok(_run(g, func(_p: int, _v: Dictionary) -> String: return "") < 25.0)
	eq(g.result(), {winner = -1})


func test_only_the_first_swipe_counts() -> void:
	var g := _new(5)
	while g._state != "varuje":
		g.tick(STEP)
	var good: String = Logic.RIGHT_WAY[g._kind]
	g.handle_input(0, {way = "dolu" if good != "dolu" else "nahoru"})
	g.handle_input(0, {way = good})
	g.handle_input(1, {way = good})
	while not g._judged or g._state != "hodi":
		g.tick(STEP)
	eq(g._falls, [1, 0])


func test_phone_does_not_know_what_is_coming() -> void:
	var g := _new(6)
	for i in 400:
		for p in 2:
			ok(not g.view_for(p).has("kind"))
		ok(not g.view_for(Minigame.PC).has("answered"), "PC neprozradí, kam druhý švihl")
		g.tick(0.05)
