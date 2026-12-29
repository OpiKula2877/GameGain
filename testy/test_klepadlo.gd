extends TestCase
## Klepadlo: známky podle přesnosti, nálezy, trest za bušení naslepo.

const Logic := preload("res://minihry/klepadlo/logic.gd")
const STEP := 1.0 / 60.0


func _new(seed := 1, help := 0.0) -> Logic:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, handicap = [help, 0.0] as Array[float]})
	return g


## off = o kolik vedle doby klepe hráč 0, null = neklepe.
func _run(g: Logic, tap: Callable) -> void:
	for i in 60 * 60:
		if not g.result().is_empty():
			return
		tap.call(g)
		g.tick(STEP)


func _on_beat(player: int, off: float) -> Callable:
	return func(g: Logic) -> void:
		var v := g.view_for(Minigame.PC)
		for b: Dictionary in v.beats:
			if v.phase == "hra" and not v.done[player].has(b.n) and v.time >= b.at + Logic.LAG + off and v.time < b.at + Logic.LAG + off + 0.05:
				g.handle_input(player, {tap = true})


func test_rhythm_speeds_up_and_never_rests_twice() -> void:
	for seed in 10:
		var g := _new(seed)
		var last := 0.0
		for i in range(1, g._beats.size()):
			var gap: float = g._beats[i] - g._beats[i - 1]
			ok(gap > 0.4 and gap < 2.0, str(gap))
		last = g._beats[-1]
		ok(last < Logic.SECONDS and g._beats.size() > 28, str(g._beats.size()))


func test_precise_player_wins_and_finds_things() -> void:
	for p in 2:
		var g := _new(3)
		var precise := _on_beat(p, 0.0)
		var sloppy := _on_beat(1 - p, 0.12)
		_run(g, func(x: Logic) -> void:
			precise.call(x)
			sloppy.call(x))
		eq(g.result(), {winner = p})
		ok(g._finds[p] > 3 and g._finds[1 - p] == 0, str(g._finds))


func test_untouched_is_a_draw() -> void:
	var g := _new()
	_run(g, func(_g: Logic) -> void: pass)
	eq(g.result(), {winner = -1})


func test_mashing_does_not_pay() -> void:
	var g := _new(4)
	var count := [0]
	_run(g, func(x: Logic) -> void:
		count[0] += 1
		if count[0] % 7 == 0:
			x.handle_input(0, {tap = true}))
	ok(g._rounds.scores[0] < g._beats.size() / 2, "bušení dalo %d" % g._rounds.scores[0])


func test_handicap_widens_the_window() -> void:
	for help in [0.0, 0.1]:
		var g := _new(5, help)
		_run(g, _on_beat(0, 0.175))
		eq(g._rounds.scores[0] > 0, help > 0.0, str(help))
