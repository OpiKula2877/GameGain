extends TestCase


func _flow(settings := {}) -> GameFlow:
	var s := GameState.create(settings, 5)
	for i in range(1, s.board.top()):
		s.board.fields[i] = "klid"
	return GameFlow.new(s)


## Vybrané figurky, pořadí 0, 1 a předepsané další hody.
func _ready_to_roll(rolls: Array[int], settings := {}) -> GameFlow:
	var f := _flow(settings)
	f.act(0, {a = "figurka", id = "bob", step = f.step})
	f.act(1, {a = "figurka", id = "kapr", step = f.step})
	f.debug_rolls = [6, 1]
	f.act(0, {a = "hod", step = f.step})
	f.act(1, {a = "hod", step = f.step})
	f.debug_rolls = rolls
	return f


func _in_huliva(player: int, puffs: int, roll: int) -> GameFlow:
	var f := _ready_to_roll([2, roll])
	f.state.players[player].puffs = puffs
	f.state.board.fields[2] = "huliva"
	f.act(player, {a = "hod", step = f.step})
	return f


func _rolled_huliva() -> GameFlow:
	var f := _in_huliva(0, 0, 3)
	f.act(0, {a = "huliva_hod", step = f.step})
	return f


func _roll(f: GameFlow) -> Array[Dictionary]:
	return f.act(f.state.current, {a = "hod", step = f.step})


func _kinds(events: Array[Dictionary]) -> Array:
	return events.map(func(e): return e.e)


func test_double_tap_rolls_once() -> void:
	var f := _ready_to_roll([3])
	var step := f.step
	ok(f.act(0, {a = "hod", step = step}).size() > 0)
	eq(f.act(0, {a = "hod", step = step}).size(), 0)
	eq(f.state.players[0].pos, 3)


func test_wrong_player_ignored() -> void:
	var f := _ready_to_roll([3])
	eq(f.act(1, {a = "hod", step = f.step}).size(), 0)
	eq(f.state.players[1].pos, 0)


func test_garbage_ignored() -> void:
	var f := _ready_to_roll([3])
	for a: Dictionary in [{}, {a = 5}, {a = "hod"}, {a = "hod", step = "x"}, {a = "nic", step = f.step},
			{a = null, step = null}]:
		eq(f.act(0, a).size(), 0, str(a))
	eq(f.act(7, {a = "hod", step = f.step}).size(), 0, "neznámý hráč")


func test_same_pawn_refused() -> void:
	var f := _flow()
	f.act(0, {a = "figurka", id = "bob", step = f.step})
	eq(f.act(1, {a = "figurka", id = "bob", step = f.step}).size(), 0)
	eq(f.act(1, {a = "figurka", id = "neznama", step = f.step}).size(), 0)
	eq(f.phase, "figurky")
	f.act(1, {a = "figurka", id = "kapr", step = f.step})
	eq(f.phase, "poradi")
	eq(f.state.players[1].name, "Kapr Karel")


func test_order_tie_rerolls() -> void:
	var f := _flow()
	f.act(0, {a = "figurka", id = "bob", step = f.step})
	f.act(1, {a = "figurka", id = "kapr", step = f.step})
	f.debug_rolls = [4, 4, 2, 5]
	f.act(0, {a = "hod", step = f.step})
	f.act(1, {a = "hod", step = f.step})
	eq(f.phase, "poradi")
	f.act(1, {a = "hod", step = f.step})
	f.act(0, {a = "hod", step = f.step})
	eq(f.phase, "hod")
	eq(f.state.starter, 0, "hráč 1 hodil 2, hráč 0 hodil 5")
	eq(f.state.round, 1)


func test_turns_alternate() -> void:
	var f := _ready_to_roll([1, 2, 3])
	_roll(f)
	eq(f.state.current, 1)
	_roll(f)
	eq(f.state.current, 0)
	eq(f.state.round, 2)


func test_fields_pay() -> void:
	var f := _ready_to_roll([2, 3])
	f.state.board.fields[2] = "vyplata"
	f.state.board.fields[3] = "pokuta"
	_roll(f)
	_roll(f)
	eq(f.state.players[0].money, 13)
	eq(f.state.players[1].money, 7)


func test_stand_interrupts_and_resumes() -> void:
	var f := _ready_to_roll([6])
	f.state.players[0].pos = 5
	f.state.players[0].money = 20
	eq(_kinds(_roll(f)), ["hod", "posun", "stanek"])
	eq(f.phase, "stanek")
	eq(f.state.players[0].pos, 9)
	f.act(0, {a = "koupit", ano = true, step = f.step})
	eq(f.state.players[0].pos, 11)
	eq(f.state.players[0].clubs, 1)
	eq(f.state.current, 1)


func test_stand_refused() -> void:
	var f := _ready_to_roll([4])
	f.state.players[0].pos = 5
	f.state.players[0].money = 20
	_roll(f)
	f.act(0, {a = "koupit", ano = false, step = f.step})
	eq(f.state.players[0].money, 20)
	eq(f.state.players[0].pos, 9)
	eq(f.state.current, 1)


func test_stand_stops_even_without_money() -> void:
	var f := _ready_to_roll([6])
	f.state.players[0].pos = 5
	eq(_kinds(_roll(f)), ["hod", "posun", "stanek"])
	eq(f.phase, "stanek")
	eq(f.state.players[0].pos, 9)
	eq(f.view_for(0).missing, 10, "chybí 10 z 20 prachů")


func test_stand_without_money_sells_nothing() -> void:
	var f := _ready_to_roll([6])
	f.state.players[0].pos = 5
	_roll(f)
	var ev := f.act(0, {a = "koupit", ano = true, step = f.step})
	eq(ev[0], {e = "bez_nakupu", player = 0, missing = 10})
	eq(f.state.players[0].clubs, 0)
	eq(f.state.players[0].pos, 11, "zbytek hodu se dojde")
	eq(f.state.current, 1)


func test_stand_with_money_misses_nothing() -> void:
	var f := _ready_to_roll([6])
	f.state.players[0].pos = 5
	f.state.players[0].money = 25
	_roll(f)
	eq(f.view_for(0).missing, 0)


func test_toll_moves_actual_amount() -> void:
	var f := _ready_to_roll([3])
	f.state.players[1].pos = 3
	f.state.players[1].money = 2
	_roll(f)
	eq(f.state.players[1].money, 0)
	eq(f.state.players[0].money, 12)


func test_cap() -> void:
	var f := _in_huliva(0, 9, 3)
	var ev := f.act(0, {a = "huliva_hod", step = f.step})
	eq(ev[0].value, 3)
	eq(ev[0].take, 1)
	eq(f.state.players[0].puffs, 12)
	var g := _in_huliva(0, 10, 3)
	var dry := g.act(0, {a = "huliva_hod", step = g.step})
	eq(dry[0].e, "suchy_trest")
	ok(dry[0].text != "")
	eq(g.state.players[0].puffs, 10)


func test_huliva_rolls_once_and_must_roll_first() -> void:
	var f := _in_huliva(0, 0, 3)
	eq(f.act(0, {a = "huliva_konec", stopka = false, step = f.step}).size(), 0)
	f.act(0, {a = "huliva_hod", step = f.step})
	eq(f.act(0, {a = "huliva_hod", step = f.step}).size(), 0)
	eq(f.state.players[0].puffs, 3)


func test_stopka_equals_done() -> void:
	var a := _rolled_huliva()
	var b := _rolled_huliva()
	eq(a.act(0, {a = "huliva_konec", stopka = true, step = a.step}),
			b.act(0, {a = "huliva_konec", stopka = false, step = b.step}))
	eq(a.state.to_dict(), b.state.to_dict())
	eq(a.phase, "hod")
	eq(a.state.current, 1)


func test_disconnect_pauses_and_restores() -> void:
	var f := _ready_to_roll([3])
	var before := f.view_for(0)
	f.set_connected(1, false)
	eq(f.view_for(0).screen, "pauza")
	eq(f.view_for(0).waiting_for, "Kapr Karel")
	eq(f.act(0, {a = "hod", step = before.step}).size(), 0)
	eq(f.act(0, {a = "pauza"}).size(), 0, "odpojení se nedá odklepnout")
	f.set_connected(1, true)
	eq(f.view_for(0), before)


func test_manual_pause() -> void:
	var f := _ready_to_roll([3])
	f.act(1, {a = "pauza"})
	eq(f.view_for(0).screen, "pauza")
	eq(_roll(f).size(), 0)
	f.act(0, {a = "pauza"})
	ok(_roll(f).size() > 0)


func test_round_finishes_after_top() -> void:
	var f := _ready_to_roll([6, 2])
	f.state.players[0].pos = 43
	_roll(f)
	eq(f.state.players[0].pos, 45)
	eq(f.phase, "hod")
	eq(f.state.current, 1)
	_roll(f)
	eq(f.phase, "finale")


## Schody do Valhaly: první na vrcholu vyhrává celou partii, i když je jinak pozadu.
func test_first_in_valhalla_wins_at_once() -> void:
	for seat in 2:
		var rolls: Array[int] = [1, 3]
		if seat == 0:
			rolls = [3]
		var f := _ready_to_roll(rolls, {map = "valhala"})
		var top := f.state.board.top()
		f.state.players[seat].pos = top - 2
		f.state.players[1 - seat].clubs = 7
		if seat == 1:
			_roll(f)
		var events := _roll(f)
		eq(_kinds(events).slice(-2), ["vrchol", "vitez"])
		eq(events[-1].player, seat)
		eq(f.state.players[seat].clubs, 1, "a k tomu jedna Palice")
		eq(f.phase, "huliva")
		eq(f.view_for(1 - seat).screen, "huliva", "poražený hází finální Hulivou")
		f.act(1 - seat, {a = "huliva_hod", step = f.step})
		f.act(1 - seat, {a = "huliva_konec", stopka = false, step = f.step})
		eq(f.view_for(seat).screen, "statistiky")
		ok(f.view_for(seat).won and not f.view_for(1 - seat).won)


func test_top_gives_one_club_only_to_first() -> void:
	var f := _ready_to_roll([6, 6])
	f.state.players[0].pos = 43
	f.state.players[1].pos = 43
	_roll(f)
	_roll(f)
	eq(f.state.players[0].clubs, 1)
	eq(f.state.players[1].clubs, 0)
	eq(f.state.players[1].money, 10, "na vrcholu se mýtné neplatí")


func test_resumes_saved_game() -> void:
	var f := _ready_to_roll([3])
	var g := GameFlow.new(GameState.from_dict(f.state.to_dict()))
	eq(g.phase, "hod")
	eq(g.view_for(0).screen, "hod")
