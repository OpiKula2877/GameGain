extends TestCase

const Logic := preload("res://minihry/blesky/logic.gd")
const DT := 1.0 / 60.0

var g: Minigame


func _new(seed := 1) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		g.tick(DT)


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func test_tile_warns_then_disappears_and_player_falls() -> void:
	_new()
	_run(3.1)
	g._next = 99.0
	var under := BlastTiles.at(g._bodies[1].pos)
	g._tiles[under] = 0.999
	for k in BlastTiles.neighbours(under):
		g._tiles[k] = 0.0
	_run(0.8)
	eq(_pc().down, [false, false], "varování ještě drží")
	_run(0.6)
	eq(_pc().down, [false, true])
	eq(_pc().scores, [1, 0])
	eq(_pc().strikes, 1)


func test_ram_jumps_a_gap_and_walking_does_not() -> void:
	for ram in [true, false]:
		_new()
		_run(3.1)
		g._next = 99.0
		g._bodies[1].pos = Vector2(4.0, 2.3)
		g._bodies[0].pos = Vector2(-BlastTiles.STEP, 0)
		g._tiles[BlastTiles.at(Vector2.ZERO)] = 0.0
		g.handle_input(0, {x = 1.0, y = 0.0})
		if ram:
			g.handle_input(0, {ram = true})
		_run(0.6)
		eq(_pc().down[0], not ram, "ráz %s" % ram)


func test_ram_pushes_the_opponent() -> void:
	_new()
	_run(3.1)
	g._next = 99.0
	g._bodies[0].pos = Vector2(0, 0)
	g._bodies[1].pos = Vector2(1.2, 0)
	g.handle_input(0, {x = 1.0, y = 0.0, ram = true})
	_run(0.5)
	ok(_pc().pos[1].x > 2.3, "soupeř odletěl, je na %s" % _pc().pos[1])


func test_two_rounds_win() -> void:
	for p in 2:
		_new()
		for i in 2:
			_run(3.1)
			g._bodies[1 - p].pos = Vector2(20, 0)
			_run(2.7)
		_run(3.0)
		eq(g.result(), {winner = p})


func test_untouched_game_ends() -> void:
	for seed in 4:
		_new(seed)
		_run(130.0)
		ok(not g.result().is_empty())


func test_phone_gets_only_what_it_shows() -> void:
	_new()
	ok(not g.view_for(0).has("tiles") and not g.view_for(0).has("pos"))


func test_match_length_between_bots() -> void:
	var time := 0.0
	for seed in 6:
		time += BotMatch.play("blesky", [0.7, 0.7], seed).time / 6.0
	print("blesky: zápas dvou stejných botů trvá %.0f s" % time)
	ok(time > 20.0 and time < 110.0)
