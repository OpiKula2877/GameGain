extends TestCase

const Bot := preload("res://minihry/zabradli/bot.gd")
const Logic := preload("res://minihry/zabradli/logic.gd")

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


## Vyrovnává s opožděním a chybou, jako člověk.
func _balance(player: int, gain: float, tilts: Array) -> void:
	tilts.append(-(_pc().angle[player] * 2.2 + _pc().swing[player] * 1.1) * gain)
	g.handle_input(player, {tilt = tilts[maxi(0, tilts.size() - 10)]})


func test_untouched_falls_in_a_while() -> void:
	for seed in 20:
		_new(seed)
		_run(Logic.READY + 2.0)
		eq(_pc().fallen, [-1.0, -1.0], "pár sekund se vydrží")
		_run(12.0)
		ok(_pc().fallen[0] > 0.0, "bez vyrovnávání se spadne")


func test_same_wind_for_both() -> void:
	_new()
	_run(Logic.READY + 1.5)
	eq(_pc().angle[0], _pc().angle[1])


func test_tilt_pushes_that_way() -> void:
	_new()
	_run(Logic.READY + 0.1)
	g.handle_input(0, {tilt = 1.0})
	g.handle_input(1, {tilt = -1.0})
	_run(0.6)
	ok(_pc().angle[0] > 0.0 and _pc().angle[1] < 0.0)


func test_balancing_lasts_longer() -> void:
	var better := 0
	for seed in 20:
		_new(seed)
		var tilts := []
		while g.result().is_empty():
			_balance(0, 1.0, tilts)
			g.tick(1.0 / 60.0)
		better += 1 if g.result().winner == 0 else 0
	eq(better, 20)


## Odehraje zápas dvou robotů a vrátí jeho délku.
func _match(seed: int, skills: Array) -> float:
	_new(seed)
	var bots := [Bot.new(0, skills[0], seed), Bot.new(1, skills[1], seed + 500)]
	var t := 0.0
	while g.result().is_empty() and t < 90.0:
		var v := _pc()
		for b: Bot in bots:
			g.handle_input(b.me, b.play(v, 1.0 / 60.0))
		g.tick(1.0 / 60.0)
		t += 1.0 / 60.0
	return t


func test_excellent_players_end_in_time() -> void:
	for seed in 8:
		var t := _match(seed, [1.0, 1.0])
		ok(t > 30.0 and t < 60.0, "seed %d, konec v %f" % [seed, t])
		ok(_pc().fallen.max() >= 0.0, "rozhodl vítr, ne strop")


func test_better_player_usually_wins_on_both_sides() -> void:
	for better in 2:
		var wins := 0
		for seed in 14:
			_match(seed, [0.8, 0.4] if better == 0 else [0.4, 0.8])
			wins += 1 if g.result().winner == better else 0
		ok(wins >= 10, "strana %d: %d ze 14" % [better, wins])


func test_equal_players_are_even() -> void:
	var wins := [0, 0, 0]
	for seed in 24:
		_match(seed, [0.3, 0.3])
		wins[g.result().winner] += 1
	ok(wins[0] >= 6 and wins[1] >= 6, "%s" % [wins])


func test_falling_together_is_a_draw() -> void:
	_new()
	_run(40.0)
	ok(_pc().fallen[0] > 0.0)
	eq(_pc().fallen[0], _pc().fallen[1], "bez dotyku padají oba naráz")
	eq(g.result(), {winner = -1})


func test_both_standing_at_the_end_is_a_draw() -> void:
	_new()
	_run(Logic.READY + 0.1)
	g._time = Logic.SECONDS - 0.05
	_run(0.2)
	ok(_pc().over, "strop platí, i když oba stojí")
	eq(_pc().fallen, [-1.0, -1.0])
	_run(4.0)
	eq(g.result(), {winner = -1})


func test_winner_stays_up_after_the_end() -> void:
	for loser in 2:
		_new()
		_run(Logic.READY + 0.1)
		g._angle[loser] = 0.99
		g._swing[loser] = 2.0
		_run(2.0)
		ok(_pc().over)
		eq(g.result(), {}, "nejdřív se výsledek ukáže")
		_run(4.0)
		eq(g.result(), {winner = 1 - loser})
		ok(_pc().fallen[1 - loser] < 0.0, "po konci už vítěz nespadne")


func test_stutter_changes_nothing() -> void:
	_new()
	_run(Logic.READY + 3.0)
	var smooth := _pc()
	_new()
	for i in roundi((Logic.READY + 3.0) / 0.25):
		g.tick(0.25)
	for key: String in ["angle", "swing"]:
		ok(absf(_pc()[key][0] - smooth[key][0]) < 0.06, "%s %s %s" % [key, _pc()[key], smooth[key]])


func test_returning_phone_calms_the_wind_for_both() -> void:
	_new()
	_run(Logic.READY + 2.0)
	var before := _pc()
	eq(before.ready_in, 0.0)
	g.handle_input(1, {rest = true})
	_run(Logic.CALM - 0.1)
	eq(_pc().angle, before.angle, "než si telefon najde rovinu, nic se nehýbe")
	eq(_pc().time, before.time)
	ok(_pc().ready_in > 0.0)
	g.handle_input(0, {rest = true})
	_run(0.2)
	eq(_pc().ready_in, 0.0, "druhý telefon stejnou pauzu neprodlouží")
	ok(_pc().time > before.time)


func test_calm_cannot_be_abused() -> void:
	_new()
	var t := 0.0
	while g.result().is_empty() and t < 60.0:
		g.handle_input(0, {rest = true})
		g.tick(0.05)
		t += 0.05
	ok(t < 60.0, "opakovaným hlášením klidu hru zastavit nejde")


func test_nonsense_rest() -> void:
	_new()
	_run(Logic.READY + 1.0)
	for x: Variant in [1, "true", null, {}, [], false, NAN]:
		g.handle_input(0, {rest = x})
		eq(_pc().ready_in, 0.0)


func test_handicap_helps() -> void:
	var longer := 0
	for seed in 10:
		_new(seed, [0.0, 0.1])
		_run(30.0)
		longer += 1 if _pc().fallen[1] > _pc().fallen[0] or _pc().fallen[1] < 0.0 else 0
	ok(longer >= 8, "%d z 10" % longer)


func test_nonsense_tilt() -> void:
	_new()
	_run(Logic.READY + 0.1)
	for x: Variant in [INF, NAN, "a", null, 1e30]:
		g.handle_input(0, {tilt = x})
		_run(0.05)
		ok(is_finite(_pc().angle[0]))
