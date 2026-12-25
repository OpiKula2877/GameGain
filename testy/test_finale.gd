extends TestCase


func _state(a: Dictionary, b: Dictionary, seed := 1) -> GameState:
	var s := GameState.create({}, seed)
	for i in 2:
		s.players[i].money = 0
		s.players[i].name = ["Bob", "Karel"][i]
		var d: Dictionary = [a, b][i]
		for k in d:
			s.players[i].set(k, d[k])
	return s


func test_clubs_beat_money() -> void:
	var r := Finale.compute(_state({clubs = 5}, {clubs = 1, money = 99}))
	eq(r.winner, 0)


func test_money_breaks_tie() -> void:
	var r := Finale.compute(_state({clubs = 2, money = 5}, {clubs = 2, money = 6}))
	eq(r.winner, 1)


func test_full_tie_needs_showdown() -> void:
	eq(Finale.compute(_state({clubs = 2, money = 5}, {clubs = 2, money = 5})).winner, -1)


func test_bonus_changes_winner() -> void:
	var s := _state({clubs = 2, money = 50}, {clubs = 2, puffs = 4})
	var r := Finale.compute(s)
	eq(r.bonuses[0].id, "zhulenec")
	eq(r.bonuses[0].winners, [1])
	eq(s.players[1].clubs, 3)
	eq(r.winner, 1)


func test_bonus_tie_gives_both() -> void:
	var s := _state({puffs = 3}, {puffs = 3})
	eq(Finale.compute(s).bonuses[0].winners, [0, 1])
	eq([s.players[0].clubs, s.players[1].clubs], [1, 1])


func test_zero_gives_nobody() -> void:
	var s := _state({}, {})
	for b in Finale.compute(s).bonuses:
		eq(b.winners, [])
	eq([s.players[0].clubs, s.players[1].clubs], [0, 0])


func test_three_distinct_bonuses_with_zhulenec_first() -> void:
	var seen := {}
	for seed in 60:
		var r := Finale.compute(_state({}, {}, seed))
		var ids: Array = r.bonuses.map(func(b): return b.id)
		eq(ids.size(), 3)
		eq(ids[0], "zhulenec")
		ok(ids[1] != ids[2] and not ids.slice(1).has("zhulenec"), str(ids))
		seen[ids[1]] = true
	eq(seen.size(), 3, "losuje se ze všech tří")


func test_before_and_after_tables() -> void:
	var r := Finale.compute(_state({clubs = 1, money = 7}, {clubs = 0, puffs = 2}))
	eq(r.before, [{clubs = 1, money = 7}, {clubs = 0, money = 0}])
	eq(r.after[1].clubs, 1)


func _finale_flow(a: Dictionary, b: Dictionary, games: Array) -> GameFlow:
	var s := _state(a, b)
	s.round = 9
	s.players[0].pos = 44
	s.current = 1
	s.players[0].at_top = true
	var make := func(id: String) -> Minigame:
		var g := FakeMinigame.new()
		games.append([id, g])
		return g
	var f := GameFlow.new(s, make, ["falesna"] as Array[String])
	f.debug_rolls = [1]
	s.board.fields[1] = "klid"
	f.act(1, {a = "hod", step = f.step})
	return f


func test_loser_rolls_final_huliva() -> void:
	var f := _finale_flow({clubs = 9}, {}, [])
	eq(f.phase, "finale")
	eq(f.view_for(0).screen, "finale")
	f.act(0, {a = "dalsi", step = f.step})
	eq(f.view_for(1).screen, "huliva")
	f.act(1, {a = "huliva_hod", step = f.step})
	f.act(1, {a = "huliva_konec", stopka = false, step = f.step})
	eq(f.phase, "statistiky")
	eq(f.view_for(0).won, true)
	eq(f.view_for(1).won, false)
	var step := f.step
	eq(f.act(1, {a = "odveta", step = step})[0].e, "odveta")
	eq(f.act(0, {a = "odveta", step = step}).size(), 0, "druhé klepnutí nic")


func test_showdown_repeats_until_decided() -> void:
	var games := []
	var f := _finale_flow({clubs = 1, money = 5}, {clubs = 1, money = 5}, games)
	f.act(0, {a = "dalsi", step = f.step})
	for attempt in 2:
		eq(f.phase, "pravidla")
		eq(games[-1][0], "serif")
		for p in 2:
			f.act(p, {a = "pripraven", step = f.step})
		eq(games[-1][1].memory, {rounds = 1})
		f.act(1, {a = "vstup", data = {draw = true} if attempt == 0 else {win = true}, step = f.step})
	eq(f.finale.winner, 1)
	eq(f.view_for(0).screen, "huliva", "poražený hází")
	eq(f.state.players[1].money, 5, "rozstřel není o peníze")


func test_stats_stay_when_a_phone_leaves() -> void:
	var f := _finale_flow({clubs = 3}, {}, [])
	f.phase = "statistiky"
	f.finale = {winner = 0}
	f.set_connected(1, false)
	ok(not f.is_halted(), "statistiky nezakryje pauza")
	eq(f.view_for(0).screen, "statistiky")
	eq(f.act(0, {a = "pauza"}), [] as Array[Dictionary])
	eq(f.act(0, {a = "konec", step = f.step}), [{e = "konec"}] as Array[Dictionary])
