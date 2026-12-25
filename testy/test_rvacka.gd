extends TestCase

var game: FakeMinigame


func _flow(interval: int, kind := "duel") -> GameFlow:
	var s := GameState.create({interval = interval}, 5)
	for i in range(1, s.board.top()):
		s.board.fields[i] = "klid"
	for i in 2:
		s.players[i].pawn = ["bob", "kapr"][i]
		s.players[i].name = ["Bob", "Karel"][i]
		s.players[i].money = 0
	s.round = 1
	var make := func(_id: String) -> Minigame:
		game = FakeMinigame.new()
		game.kind = kind
		return game
	return GameFlow.new(s, make, ["falesna"] as Array[String])


func _round(f: GameFlow) -> void:
	for i in 2:
		f.debug_rolls = [i + 1] as Array[int]
		f.act(f.state.current, {a = "hod", step = f.step})


func _to_game(f: GameFlow) -> void:
	while f.phase == "hod":
		_round(f)
	for p in 2:
		f.act(p, {a = "pripraven", step = f.step})


func test_starts_after_interval() -> void:
	var f := _flow(2)
	_round(f)
	eq(f.phase, "hod")
	_round(f)
	eq(f.phase, "pravidla")
	eq(f.view_for(0).title, "Falešná")


func test_both_must_confirm() -> void:
	var f := _flow(1)
	_round(f)
	f.act(0, {a = "pripraven", step = f.step})
	eq(f.phase, "pravidla")
	eq(f.act(0, {a = "pripraven", step = f.step}).size(), 0)
	f.act(1, {a = "pripraven", step = f.step})
	eq(f.phase, "minihra")


func test_input_forwarded_and_result_settled() -> void:
	var f := _flow(1)
	_to_game(f)
	f.stake = "vsechno"
	f.act(1, {a = "vstup", data = {x = 1}, step = f.step})
	eq(game.inputs, [[1, {x = 1}]])
	eq(f.act(1, {a = "vstup", data = 5, step = f.step}).size(), 0, "nesmysl se zahodí")
	f.act(0, {a = "vstup", data = {win = true}, step = f.step})
	eq(f.state.players[0].money, 10)
	eq(f.phase, "huliva")
	eq(f.view_for(1).screen, "huliva")
	f.act(1, {a = "huliva_hod", step = f.step})
	f.act(1, {a = "huliva_konec", stopka = false, step = f.step})
	eq(f.phase, "hod")
	eq(f.state.round, 2)


func test_coop_fail_rolls_both() -> void:
	var f := _flow(1, "coop")
	_to_game(f)
	f.stake = "huliva"
	f.act(0, {a = "vstup", data = {fail = true}, step = f.step})
	for p in 2:
		eq(f.view_for(p).screen, "huliva")
		f.act(p, {a = "huliva_hod", step = f.step})
		f.act(p, {a = "huliva_konec", stopka = true, step = f.step})
	eq(f.phase, "hod")
	ok(f.state.players[0].puffs > 0 and f.state.players[1].puffs > 0)


func test_money_stake_skips_huliva() -> void:
	var f := _flow(1)
	_to_game(f)
	f.stake = "prachy"
	f.act(0, {a = "vstup", data = {win = true}, step = f.step})
	eq(f.phase, "hod")


func test_pause_stops_game_tick() -> void:
	var f := _flow(1)
	_to_game(f)
	f.tick(0.5)
	f.act(0, {a = "pauza"})
	f.tick(0.5)
	eq(game.time, 0.5)


func test_reconnect_mid_minigame() -> void:
	var f := _flow(1)
	_to_game(f)
	f.tick(0.5)
	var before := f.view_for(0)
	eq(before.screen, "minihra")
	eq(before.game, {time = 0.5, who = 0})
	f.set_connected(0, false)
	f.tick(3.0)
	eq(f.view_for(1).screen, "pauza")
	f.set_connected(0, true)
	eq(f.view_for(0), before)
	f.tick(0.5)
	eq(game.time, 1.0)


func test_events_are_typed() -> void:
	var f := _flow(1)
	_to_game(f)
	f.stake = "prachy"
	for data in [{x = 1}, {win = true}]:
		var events: Array = f.act(0, {a = "vstup", data = data, step = f.step})
		ok(events.is_typed(), "Herna čeká pole událostí s typem")
	ok(f.tick(0.1).is_typed())
