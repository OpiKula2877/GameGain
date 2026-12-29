extends TestCase

const Logic := preload("res://minihry/holubi/logic.gd")

var g: Minigame


func _new(seed := 4, handicap: Array[float] = [0.0, 0.0]) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, handicap = handicap})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _run(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		g.tick(1.0 / 60.0)


func _wait_for(phase: String) -> void:
	for i in 60 * 30:
		if _pc().phase == phase:
			return
		g.tick(1.0 / 60.0)
	ok(false, "nikdy: " + phase)


func _guess(a: float, b: float) -> void:
	_wait_for("ukaz")
	var count: int = _pc().count
	_wait_for("volba")
	g.handle_input(0, {value = roundi(count * a), done = true})
	g.handle_input(1, {value = roundi(count * b), done = true})


func test_agreement_matters_not_accuracy() -> void:
	_new()
	_guess(1.28, 1.3)
	eq(_pc().phase, "odhaleni")
	eq(_pc().matches, 1)


func test_far_apart_or_absurd_is_a_miss() -> void:
	_new()
	_guess(0.8, 1.2)
	eq([_pc().matches, _pc().hit, _pc().why], [0, false, "daleko"])
	_new()
	_guess(1.8, 1.8)
	eq([_pc().matches, _pc().why], [0, "mimo"], "moc daleko od skutečnosti")
	_new()
	_wait_for("volba")
	g.handle_input(0, {value = 40})
	_wait_for("odhaleni")
	eq([_pc().matches, _pc().why, _pc().values], [0, "nic", [40, -1]])


func test_count_is_hidden_during_the_choice() -> void:
	_new()
	_wait_for("volba")
	ok(not _pc().has("count"))
	for p in 2:
		ok(not g.view_for(p).has("count"))
	g.handle_input(0, {value = 40})
	ok(not str(g.view_for(1)).contains("40") or g.view_for(1).start == 40)


func test_untouched_dial_is_no_answer() -> void:
	_new()
	var time := 0.0
	while g.result().is_empty() and time < 100.0:
		_run(0.5)
		time += 0.5
	ok(time > 20.0 and time < 60.0, "trvalo %.0f s" % time)
	eq(g.result(), {success = false})


func test_two_matches_succeed() -> void:
	_new()
	_guess(1.0, 1.0)
	_run(4.0)
	_guess(0.9, 0.95)
	eq(g.result(), {})
	_wait_for("konec")
	eq(g.result(), {}, "nejdřív se výsledek ukáže")
	_run(Logic.END + 0.1)
	eq(g.result(), {success = true})


func test_nonsense_value() -> void:
	_new()
	_wait_for("volba")
	for x: Variant in [INF, -5, 1e9, "a", null]:
		g.handle_input(0, {value = x})
		_run(0.02)
	g.handle_input(1, {value = 20, done = true})
	_wait_for("odhaleni")
	ok(_pc().values[0] <= Logic.MAX_VALUE)


# --- Obtížnost ---

## guess vrací dvojici čísel podle skutečného počtu. Výsledek je podíl vyhraných her.
func _success_rate(guess: Callable, games := 500) -> float:
	var won := 0
	for seed in games:
		_new(seed)
		while g.result().is_empty():
			if _pc().phase == "ukaz":
				var values: Array = guess.call(int(_pc().count))
				g.tick(Logic.LOOK_SECONDS + 0.01)
				for p in 2:
					g.handle_input(p, {value = values[p], done = true})
			else:
				g.tick(0.5)
		won += int(g.result().success)
	return won / float(games)


func test_decent_pair_beats_blind_play_and_every_fixed_number() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	# Oba vidí stejné hejno, takže část chyby mají společnou. Vlastní chyba odhadu je 18 %.
	var decent := _success_rate(func(count: int) -> Array:
		var shared := rng.randfn(-0.08, 0.12)
		return [0, 1].map(func(_p: int) -> float: return count * exp(shared + rng.randfn(0.0, 0.18))), 1500)
	var blind := _success_rate(func(_count: int) -> Array: return [rng.randi_range(12, 90), rng.randi_range(12, 90)])
	var fixed := 0.0
	for x in range(16, 90, 6):
		fixed = maxf(fixed, _success_rate(func(_count: int) -> Array: return [x, x], 250))
	print("     holubi: slušná dvojice %.0f %%, naslepo %.0f %%, nejlepší pevné číslo %.0f %%" % [decent * 100, blind * 100, fixed * 100])
	ok(decent > 0.5 and decent < 0.65)
	ok(blind < 0.1)
	ok(fixed < 0.4, "dohoda na jednom čísle nesmí stačit")


func test_flock_is_always_between_the_limits() -> void:
	var small := 0
	for seed in 300:
		_new(seed)
		_wait_for("ukaz")
		var count: int = _pc().count
		ok(count >= Logic.MIN_COUNT and count <= Logic.MAX_COUNT)
		small += int(count < 33)
	ok(small > 110 and small < 190, "malá hejna jsou stejně častá jako velká: %d" % small)


# --- Tajemství a vstupy ---

func test_nothing_but_readiness_changes_for_the_others() -> void:
	_new()
	_wait_for("volba")
	var before := [var_to_str(g.view_for(1)), var_to_str(_pc())]
	g.handle_input(0, {value = 37})
	eq([var_to_str(g.view_for(1)), var_to_str(_pc())], before, "rozdělaná volba se nikde neukáže")
	eq(g.view_for(0).mine, 37)
	g.handle_input(0, {done = true})
	for i in 2:
		var v := g.view_for([1, Minigame.PC][i])
		eq(v.ready, [true, false])
		(v.ready as Array).fill(false)
		eq(var_to_str(v), before[i])


func test_dials_start_apart() -> void:
	for seed in 200:
		_new(seed)
		var a: int = g.view_for(0).start
		var b: int = g.view_for(1).start
		ok(absi(a - b) > maxi(a, b) * Logic.TOGETHER, "nechat kolečko být nestačí: %d a %d" % [a, b])


func test_confirmed_number_is_final() -> void:
	_new()
	_wait_for("volba")
	g.handle_input(0, {done = true})
	eq(_pc().ready, [false, false], "bez čísla není co potvrdit")
	g.handle_input(0, {value = 30, done = true})
	g.handle_input(0, {value = 60})
	eq(g.view_for(0).mine, 30)
	for junk: Variant in [1, "true", null, [true]]:
		g.handle_input(1, {value = 30, done = junk})
	eq(_pc().ready, [true, false])


func test_two_misses_end_the_game() -> void:
	_new()
	for i in 2:
		_guess(0.7, 1.3)
		_run(Logic.SHOW_SECONDS + 0.1)
	_run(Logic.END)
	eq(g.result(), {success = false})
	eq(_pc().round, 1)
