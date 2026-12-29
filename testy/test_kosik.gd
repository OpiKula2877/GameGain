extends TestCase

const Logic := preload("res://minihry/kosik/logic.gd")
const Bot := preload("res://minihry/kosik/bot.gd")

var g: Minigame


func _new(seed := 4) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng})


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


func _type(player: int, count := 99, wrong_at := -1, ms := -1) -> void:
	var row: Array = _pc().row
	for i in mini(count, row.size()):
		var item: String = row[i]
		if i == wrong_at:
			item = Logic.ITEMS[(Logic.ITEMS.find(item) + 1) % Logic.ITEMS.size()]
		g.handle_input(player, {item = item} if ms < 0 else {item = item, ms = ms})


func test_row_is_secret_for_phones() -> void:
	# Dvě hry s jinou řadou, telefon v nich musí celou dobu vidět úplně totéž.
	var seen := []
	var rows := []
	for seed in [4, 5]:
		_new(seed)
		rows.append(_pc().row)
		var views := []
		for i in 700:
			g.tick(1.0 / 60.0)
			views.append([g.view_for(0), g.view_for(1)])
		seen.append(views)
	ok(rows[0] != rows[1])
	eq(seen[0], seen[1])


func test_phone_sees_only_its_own_progress() -> void:
	_new()
	_wait_for("vstup")
	var before := g.view_for(1)
	_type(0, 2)
	eq(g.view_for(1), before)
	eq(g.view_for(0).right, 2)
	_type(0, 1, 0)
	eq(g.view_for(1), before)


func test_every_item_passes_the_scanner_once() -> void:
	_new()
	var seen := []
	var was := ""
	while _pc().phase == "ukazka":
		var now: String = _pc().shown
		if now != was and now != "":
			seen.append(now)
		was = now
		g.tick(1.0 / 60.0)
	eq(seen, _pc().row, "i dvě stejné za sebou dělí mezera")
	eq([_pc().shown, _pc().index], ["", -1])


func test_mistake_loses() -> void:
	for loser in 2:
		_new()
		_wait_for("vstup")
		_type(1 - loser)
		_type(loser, 99, 2)
		eq(_pc().phase, "vysledek", "když mají oba dopsáno, nečeká se")
		eq(_pc().state[loser], "chyba")
		eq(_pc().right[loser], 2)
		_run(Logic.SHOW_SECONDS + 0.1)
		eq([_pc().phase, _pc().winner, g.view_for(0).winner], ["konec", 1 - loser, 1 - loser])
		eq(g.result(), {}, "vítěz je chvíli vidět")
		_run(Logic.END_SECONDS)
		eq(g.result(), {winner = 1 - loser})


func test_both_right_get_a_longer_row() -> void:
	_new()
	var lengths := []
	while g.result().is_empty():
		_run(0.1)
		if _pc().phase == "vstup":
			lengths.append(_pc().row.size())
			_type(1)
			_run(0.5)
			_type(0)
	eq(lengths, [4, 5, 6, 8])
	eq(g.result(), {winner = 1}, "oba bez chyby, rozhoduje čas")


func test_same_times_are_a_draw() -> void:
	_new()
	while g.result().is_empty():
		_run(0.1)
		if _pc().phase == "vstup":
			_run(1.0)
			_type(1)
			_type(0)
	eq(g.result(), {winner = -1})


func test_both_wrong_the_longer_part_wins() -> void:
	_new()
	_wait_for("vstup")
	_type(0, 99, 1)
	_type(1, 99, 3)
	_run(7.0)
	eq(g.result(), {winner = 1})


func test_time_limit_counts_as_mistake() -> void:
	_new()
	_wait_for("vstup")
	_type(0, 2)
	_wait_for("vysledek")
	eq(_pc().state, ["chyba", "chyba"])
	eq(_pc().spent, [Logic.limit(4), Logic.limit(4)])
	_run(7.0)
	eq(g.result(), {winner = 0})


func test_time_is_taken_from_the_phone() -> void:
	# Oba naťukali za sekundu, jedna zpráva šla po síti o 0,3 s déle.
	_new()
	_wait_for("vstup")
	_run(1.1)
	_type(0, 99, -1, 1000)
	_run(0.2)
	_type(1, 99, -1, 1000)
	eq(_pc().spent, [1.0, 1.0])


func test_phone_cannot_claim_an_impossible_time() -> void:
	for ms: Variant in [0, -5000, NAN, INF, "rychle", null, 99999999]:
		_new()
		_wait_for("vstup")
		_run(2.0)
		for item: String in _pc().row:
			g.handle_input(0, {item = item, ms = ms})
		ok(_pc().spent[0] >= 2.0 - Logic.LATE - 0.02 and _pc().spent[0] <= 2.02, "%s: %s" % [ms, _pc().spent])


func test_tap_in_the_last_moment_still_counts() -> void:
	_new()
	_wait_for("vstup")
	_type(0, 3)
	while _pc().left > 0.0:
		g.tick(1.0 / 60.0)
	_run(0.1)
	eq(_pc().phase, "vstup")
	g.handle_input(1, {item = _pc().row[0]})
	eq(_pc().right[1], 0, "klepnuto až po konci")
	g.handle_input(0, {item = _pc().row[3], ms = int(Logic.limit(4) * 1000) - 20})
	eq(_pc().state[0], "hotovo")


func test_untouched_game_ends_as_draw() -> void:
	_new()
	_run(20.0)
	eq(g.result(), {winner = -1})


func test_nonsense_is_not_a_mistake() -> void:
	_new()
	g.handle_input(0, {item = _pc().row[0]})
	eq(_pc().right[0], 0, "během ukázky se neťuká")
	_wait_for("vstup")
	for x: Variant in [5, "tank", null, [], {}, NAN, true]:
		g.handle_input(0, {item = x})
	eq(_pc().state[0], "pise")


func test_better_player_usually_wins_and_sides_are_even() -> void:
	var better := Bot.series(Logic, [0.8, 0.4], 40)
	var share: float = better.wins[0] / 40.0
	ok(share >= 0.58 and share <= 0.97, "lepší vyhrává: %s" % better)
	ok(better.longest <= 66.0, "%s" % better)
	var same := Bot.series(Logic, [0.6, 0.6], 60)
	ok(absi(same.wins[0] - same.wins[1]) <= 24, "strany: %s" % same)
	ok(same.wins[2] <= 6, "remízy: %s" % same)


# --- Telefon ---

var _sent := []


func _phone(me := 0) -> PhoneGame:
	var s: PhoneGame = MinigameRegistry.phone_screen("kosik")
	tree.root.add_child(s)
	s.size = Vector2(365, 638)
	s.input.connect(func(d: Dictionary) -> void: _sent.append(d))
	await _show(s, me)
	return s


func _show(s: PhoneGame, me := 0) -> void:
	s.show_view(g.view_for(me).merged({me = me}))
	for i in 2:
		await tree.process_frame


func _tap(s: PhoneGame, item: String, finger := 0, pressed := true) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = s._pads[item].get_global_rect().get_center()
	e.pressed = pressed
	tree.root.push_input(e, true)


func test_phone_is_locked_until_the_belt_stops() -> void:
	_new()
	var s := await _phone()
	_tap(s, "mleko")
	_tap(s, "mleko", 0, false)
	eq(_sent, [])
	_wait_for("vstup")
	await _show(s)
	eq(_sent, [], "po odemčení se nic nepošle samo")
	_tap(s, "mleko")
	eq(_sent.size(), 1)
	eq(_sent[0].item, "mleko")
	ok(_sent[0].ms >= 0 and _sent[0].ms < 400, "%s" % _sent[0].ms)
	s.queue_free()
	await tree.process_frame


func test_two_thumbs_do_not_lose_a_tap() -> void:
	_new()
	_wait_for("vstup")
	var s := await _phone()
	_tap(s, "rohlik", 0)
	_tap(s, "banan", 1)
	_tap(s, "rohlik", 0, false)
	_tap(s, "rohlik", 0)
	eq(_sent.map(func(d: Dictionary) -> String: return d.item), ["rohlik", "banan", "rohlik"])
	s.queue_free()
	await tree.process_frame


func test_phone_built_mid_game_continues_with_the_right_clock() -> void:
	_new()
	_wait_for("vstup")
	_type(0, 3)
	_run(2.0)
	var s := await _phone()
	eq([s._strip.done, s._strip.length, s._strip.failed], [3, 4, false])
	_tap(s, _pc().row[3])
	ok(absi(_sent[0].ms - 2000) < 300, "hodiny navazují na PC: %s" % _sent[0].ms)
	g.handle_input(0, _sent[0])
	await _show(s)
	eq(s._strip.done, 4)
	_tap(s, "banan")
	eq(_sent.size(), 1, "hotovo už se nemění")
	s.queue_free()
	await tree.process_frame


func test_phone_locks_after_a_mistake() -> void:
	_new()
	_wait_for("vstup")
	_type(0, 99, 1)
	var s := await _phone()
	eq([s._strip.done, s._strip.failed], [1, true])
	_tap(s, "banan")
	eq(_sent, [])
	s.queue_free()
	await tree.process_frame


# --- Scéna ---

func _screen() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("kosik")
	tree.root.add_child(s)
	await _show_pc(s)
	return s


func _show_pc(s: SceneScreen) -> void:
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame


func test_scene_hides_the_row_while_typing() -> void:
	_new()
	_run(Logic.FIRST_LEAD + Logic.ITEM_SECONDS * 2.5)
	var s := await _screen()
	eq(s._belt.kinds(), _pc().row)
	ok(s._belt.seen().size() >= 1 and s._belt.seen().size() <= 4, "%s" % [s._belt.seen()])
	_wait_for("vstup")
	await _show_pc(s)
	eq(s._belt.seen(), [])
	_type(0, 2)
	await _show_pc(s)
	eq(s._belt.seen(), [], "ani naťukané zboží nesmí nic prozradit")
	eq([s._receipts[0].done, s._receipts[1].done], [2, 0])
	s.queue_free()
	await tree.process_frame


func test_scene_built_in_the_result_shows_the_row_and_the_mistake() -> void:
	_new()
	_wait_for("vstup")
	_type(0)
	_type(1, 99, 2)
	_run(1.5)
	var s := await _screen()
	eq(s._belt.seen().size(), 4)
	eq([s._receipts[0].done, s._receipts[0].failed], [4, false])
	eq([s._receipts[1].done, s._receipts[1].failed], [2, true])
	eq(s._shake, 0.0)
	eq(s.world.find_children("*", "GPUParticles3D", false, false).size(), 0)
	s.queue_free()
	await tree.process_frame


func test_scene_winner_celebrates_standing() -> void:
	for winner in [0, 1, -1]:
		_new()
		_wait_for("vstup")
		if winner >= 0:
			_type(winner, 2)
		_wait_for("konec")
		var s := await _screen()
		for p in 2:
			ok(not s.pawns[p].down)
			eq(s.pawns[p]._pose == "nahoru", winner == p)
		s.queue_free()
		await tree.process_frame
