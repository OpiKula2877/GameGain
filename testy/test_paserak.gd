extends TestCase

const Logic := preload("res://minihry/paserak/logic.gd")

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


func _until(phase: String) -> void:
	for i in 60 * 30:
		if _pc().phase == phase:
			return
		g.tick(1.0 / 60.0)
	ok(false, "nikdy: " + phase)


func _hide(player: int, bag: int, point: int) -> void:
	g.handle_input(player, {hide = bag})
	g.handle_input(player, {point = point})


func test_hidden_bag_stays_secret() -> void:
	# Dvě hry, které se liší jen tím, kam hráč 0 schoval. Druhý telefon ani PC nesmí poznat rozdíl.
	var seen := []
	for bag in [0, 2]:
		_new()
		var views := []
		g.handle_input(0, {hide = bag})
		views.append([g.view_for(1), _pc()])
		g.handle_input(0, {point = 1})
		views.append([g.view_for(1), _pc()])
		eq(g.view_for(0).mine, bag)
		eq(_pc().ready, [true, false])
		ok(not _pc().has("pointed"), "ani ukázaná taška se neprozradí předem")
		_hide(1, 0, 0)
		_until("hledani")
		g.handle_input(0, {search = 1})
		views.append([g.view_for(1), _pc()])
		ok(not _pc().has("hidden") and not _pc().has("searched") and not g.view_for(1).has("searched"))
		seen.append(views)
	eq(seen[0], seen[1])


func test_own_choices_are_back_after_reconnect() -> void:
	_new()
	eq([g.view_for(0).mine, g.view_for(0).my_point, g.view_for(0).my_search], [-1, -1, -1])
	_hide(0, 2, 1)
	eq([g.view_for(0).mine, g.view_for(0).my_point], [2, 1])
	_hide(1, 0, 0)
	_until("hledani")
	g.handle_input(0, {search = 2})
	eq(g.view_for(0).my_search, 2)
	eq(g.view_for(1).my_search, -1)


func test_scoring() -> void:
	# schováno, ukázáno, prohledáno, body celníka, body pašeráka. Kolem ukázané tašky jde o dva body.
	for c in [[1, 1, 1, 2, 0], [1, 1, 0, 0, 2], [1, 0, 0, 0, 2], [1, 0, 1, 1, 0], [1, 0, 2, 0, 1], [1, 0, -1, 0, 1], [1, 1, -1, 0, 2]]:
		_new()
		_hide(0, c[0], c[1])
		_hide(1, 0, 0)
		_until("hledani")
		eq(_pc().pointed, [c[1], 0])
		if c[2] >= 0:
			g.handle_input(1, {search = c[2]})
		g.handle_input(0, {search = 0})
		_until("rentgen")
		eq(_pc().hidden, [c[0], 0])
		eq(_pc().searched, [0, c[2]])
		eq(_pc().gain, [c[4] + 2, c[3]], str(c))
		eq(_pc().scores, _pc().gain)


func test_silence_is_worth_one_point() -> void:
	eq(Logic.stake(1, -1, 1), 1)
	eq(Logic.stake(1, -1, -1), 1)


func test_choice_can_change_until_pointing() -> void:
	_new()
	g.handle_input(0, {point = 1})
	eq(_pc().ready, [false, false], "nejdřív schovat, potom ukázat")
	g.handle_input(0, {hide = 1})
	g.handle_input(0, {hide = 2})
	eq(g.view_for(0).mine, 2)
	g.handle_input(0, {point = 0})
	g.handle_input(0, {hide = 1})
	g.handle_input(0, {point = 2})
	eq([g.view_for(0).mine, g.view_for(0).my_point], [2, 0], "po ukázání už je hotovo")


func test_both_ready_shortens_the_wait() -> void:
	_new()
	_hide(0, 1, 0)
	_run(1.0)
	eq(_pc().phase, "schovani")
	_hide(1, 1, 0)
	eq(_pc().phase, "schovani", "chvilka, ať je vidět, že mají oba hotovo")
	_run(Logic.BREATH + 0.1)
	eq(_pc().phase, "hledani")


func test_nothing_chosen_hides_somewhere() -> void:
	_new()
	_run(Logic.HIDE_SECONDS + 0.1)
	eq(_pc().phase, "hledani")
	eq(_pc().pointed, [-1, -1])
	_run(Logic.SEARCH_SECONDS + 0.1)
	for h: int in _pc().hidden:
		ok(h >= 0 and h <= 2)


func test_winner_is_shown_before_the_end() -> void:
	for winner in 2:
		_new()
		for i in Logic.ROUNDS:
			eq(_pc().round, i)
			_hide(winner, 1, 0)
			_hide(1 - winner, 2, 0)
			_until("hledani")
			g.handle_input(winner, {search = 2})
			g.handle_input(1 - winner, {search = 0})
			_until("rentgen")
			_run(Logic.SHOW_SECONDS - 0.1)
			eq(g.result(), {})
			_run(0.2)
		eq(_pc().phase, "konec")
		eq(_pc().round, Logic.ROUNDS - 1)
		ok(_pc().has("hidden"), "scéna postavená až na konci musí mít co ukázat")
		eq(g.result(), {})
		_run(Logic.END_SECONDS)
		eq(g.result(), {winner = winner})


func test_same_score_is_a_draw() -> void:
	_new()
	for i in Logic.ROUNDS:
		for p in 2:
			_hide(p, 1, 0)
		_until("hledani")
		for p in 2:
			g.handle_input(p, {search = 0})
		_until("rentgen")
		_run(Logic.SHOW_SECONDS + 0.1)
	_run(Logic.END_SECONDS)
	eq(g.result(), {winner = -1})


func test_nonsense() -> void:
	_new()
	for x: Variant in [-1, 3, "a", 1.5, null, NAN, INF, [], {}, true]:
		g.handle_input(0, {hide = x})
		g.handle_input(0, {point = x})
	eq(_pc().ready, [false, false])
	eq(g.view_for(0).mine, -1)
	_until("hledani")
	for x: Variant in [-1, 3, "a", 1.5, null, NAN, INF, [], {}, true]:
		g.handle_input(0, {search = x})
	eq(_pc().ready, [false, false])


func test_untouched_game_ends_as_draw_in_time() -> void:
	_new()
	_run(75.0)
	eq(g.result(), {winner = -1})


func test_absent_player_does_not_block_and_loses() -> void:
	var wins := 0
	for seed in 20:
		var m := _match(seed, _truth, Callable(), 3.0)
		ok(m.time <= 75.0, "%s s" % m.time)
		wins += int(m.winner == 0)
	ok(wins >= 18, "proti prázdné židli se vyhrává: %d z 20" % wins)


## Robot je funkce(rng, ukázaná soupeřova taška nebo −1): bez ukázané vrací [schovat, ukázat], jinak co prohledat.
func _match(seed: int, a: Callable, b: Callable, think := 1.5) -> Dictionary:
	_new(seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 31 + 5
	var bots := [a, b]
	var time := 0.0
	var spent := 0.0
	var phase := ""
	while g.result().is_empty():
		var v := _pc()
		if v.phase != phase:
			phase = v.phase
			spent = 0.0
		if spent >= think:
			for p in 2:
				if not bots[p].is_valid() or v.ready[p]:
					continue
				if phase == "schovani":
					var plan: Array = bots[p].call(rng, -1)
					_hide(p, plan[0], plan[1])
				elif phase == "hledani":
					g.handle_input(p, {search = bots[p].call(rng, v.pointed[1 - p])})
		g.tick(0.1)
		spent += 0.1
		time += 0.1
	return {winner = g.result().winner, time = time}


static func _chance(rng: RandomNumberGenerator, shown: int) -> Variant:
	return rng.randi() % 3 if shown >= 0 else [rng.randi() % 3, rng.randi() % 3]


## Vždycky ukáže pravdu a vždycky věří.
static func _truth(rng: RandomNumberGenerator, shown: int) -> Variant:
	var bag := rng.randi() % 3
	return shown if shown >= 0 else [bag, bag]


## Vždycky lže a nikdy nevěří.
static func _lie(rng: RandomNumberGenerator, shown: int) -> Variant:
	var bag := rng.randi() % 3
	return (shown + 1 + rng.randi() % 2) % 3 if shown >= 0 else [bag, (bag + 1) % 3]


static func _truth_without_trust(rng: RandomNumberGenerator, shown: int) -> Variant:
	return _lie(rng, shown) if shown >= 0 else _truth(rng, shown)


static func _stubborn(_rng: RandomNumberGenerator, shown: int) -> Variant:
	return 0 if shown >= 0 else [0, 1]


func test_no_fixed_strategy_beats_chance() -> void:
	const COUNT := 100
	for bot: Callable in [_chance, _truth, _lie, _truth_without_trust, _stubborn]:
		var wins := [0, 0, 0]
		for seed in COUNT:
			# Strany se střídají, robot hraje jednou vlevo a jednou vpravo.
			var side := seed % 2
			var m := _match(seed, _chance if side else bot, bot if side else _chance)
			ok(m.time >= 28.0 and m.time <= 75.0, "%s s" % m.time)
			wins[2 if m.winner < 0 else (0 if m.winner == side else 1)] += 1
		var share: float = wins[0] / float(maxi(1, wins[0] + wins[1]))
		ok(share > 0.36 and share < 0.62, "%s: %s" % [bot.get_method(), wins])


# --- Telefon ---

func _phone(me := 0) -> PhoneGame:
	var s: PhoneGame = MinigameRegistry.phone_screen("paserak")
	tree.root.add_child(s)
	s.size = Vector2(365, 638)
	s.input.connect(func(d: Dictionary) -> void: _sent.append(d))
	await _show(s, me)
	return s


var _sent := []


func _show(s: PhoneGame, me := 0) -> void:
	s.show_view(g.view_for(me).merged({me = me}))
	for i in 2:
		await tree.process_frame


func _tap(shelf: BagShelf, bag: int) -> void:
	for pressed in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = shelf.get_global_rect().position + shelf.cell(bag).get_center()
		e.pressed = pressed
		tree.root.push_input(e, true)


func test_phone_hides_first_and_points_second() -> void:
	_new()
	var s := await _phone()
	eq(_sent, [], "po postavení se nic neposílá")
	_tap(s._point, 1)
	eq(_sent, [], "ukazovat jde, až je schováno")
	_tap(s._hide, 2)
	eq(_sent, [{hide = 2}])
	g.handle_input(0, _sent[0])
	await _show(s)
	eq(s._hide.goods, 2)
	_tap(s._point, 1)
	eq(_sent[-1], {point = 1})
	g.handle_input(0, _sent[-1])
	await _show(s)
	eq(s._point.hand, 1)
	_tap(s._hide, 0)
	_tap(s._point, 0)
	eq(_sent.size(), 2, "potvrzené už se nemění")
	s.queue_free()
	await tree.process_frame


func test_phone_searches_the_other_players_bags() -> void:
	_new()
	_hide(0, 0, 0)
	_hide(1, 2, 1)
	_until("hledani")
	var s := await _phone()
	ok(s._search.visible and not s._point.visible)
	eq([s._hide.goods, s._hide.hand, s._hide.enabled], [0, 0, false], "vlastní tašky už jsou jen na koukání")
	eq(s._search.hand, 1, "ruka ukazuje na soupeřovu tašku")
	eq(s._search.goods, -1)
	_tap(s._search, 2)
	eq(_sent, [{search = 2}])
	g.handle_input(0, _sent[0])
	await _show(s)
	eq(s._search.picked, 2)
	_tap(s._search, 0)
	eq(_sent.size(), 1)
	s.queue_free()
	await tree.process_frame


func test_phone_built_mid_game_shows_the_truth_and_keeps_the_surprise() -> void:
	_new()
	_hide(0, 1, 2)
	var s := await _phone()
	eq([s._hide.goods, s._point.hand], [1, 2])
	s.queue_free()
	_hide(1, 0, 0)
	_until("hledani")
	g.handle_input(0, {search = 0})
	_until("rentgen")
	s = await _phone()
	eq([s._search.picked, s._search.goods], [0, -1], "co v tašce bylo, ukáže nejdřív PC")
	eq(s._score._scores, [0, 0], "ani skóre nesmí předběhnout rentgen")
	_run(Logic.REVEAL + 0.1)
	await _show(s)
	eq(s._search.goods, 0)
	eq([s._hide.goods, s._hide.picked], [1, -1], "soupeř nehledal")
	eq(s._score._scores, _pc().scores)
	eq(_sent, [])
	s.queue_free()
	await tree.process_frame


# --- Scéna ---

func _screen() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("paserak")
	tree.root.add_child(s)
	await _show_pc(s)
	return s


func _show_pc(s: SceneScreen) -> void:
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame


func test_scene_does_not_leak_the_hiding_place() -> void:
	# Stejný pohled musí dát stejnou scénu, náhoda ve scéně jde jen z _random.
	var code: String = load("res://minihry/paserak/pc.gd").source_code + load("res://minihry/paserak/table.gd").source_code
	for word in ["randi()", "randf()", "randf_range("]:
		for line in code.split("\n"):
			ok(not line.contains(word) or line.contains("_random."), line)
	_new()
	_hide(0, 2, 1)
	var s := await _screen()
	for t: PaserakTable in s._tables:
		eq([t.hand_at(), t.frame_at(), t.shown_goods()], [-1, -1, -1])
	s.queue_free()
	await tree.process_frame


func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_new()
	_hide(0, 2, 1)
	_hide(1, 0, 0)
	_until("hledani")
	var s := await _screen()
	eq([s._tables[0].hand_at(), s._tables[1].hand_at()], [1, 0])
	eq([s._tables[0].frame_at(), s._tables[0].shown_goods()], [-1, -1])
	s.queue_free()
	g.handle_input(0, {search = 0})
	g.handle_input(1, {search = 1})
	_until("rentgen")
	_run(Logic.REVEAL + 1.2)
	s = await _screen()
	# Rám stojí u tašky, kterou prohledává soupeř.
	eq([s._tables[0].frame_at(), s._tables[1].frame_at()], [1, 0])
	eq([s._tables[0].shown_goods(), s._tables[1].shown_goods()], [2, 0])
	eq(s._shake, 0.0)
	eq(s.world.find_children("*", "GPUParticles3D", false, false).size(), 0, "stará rána se nepřehrává")
	s.queue_free()
	await tree.process_frame


func test_scene_gets_ready_for_the_next_round() -> void:
	_new()
	for p in 2:
		_hide(p, 1, 1)
	_until("hledani")
	for p in 2:
		g.handle_input(p, {search = 1})
	_until("rentgen")
	_run(3.0)
	var s := await _screen()
	_until("schovani")
	await _show_pc(s)
	for t: PaserakTable in s._tables:
		eq([t.hand_at(), t.frame_at(), t.shown_goods()], [-1, -1, -1])
	s.queue_free()
	await tree.process_frame


func test_scene_winner_stands_and_loser_is_locked_up() -> void:
	for winner in [0, 1, -1]:
		_new()
		_hide(0, 0, 0)
		_hide(1, 0, 0)
		_until("rentgen")
		g._scores.assign([3, 3] if winner < 0 else ([5, 2] if winner == 0 else [2, 5]))
		g._phase = "konec"
		g._left = 2.0
		var s := await _screen()
		for p in 2:
			ok(not s.pawns[p].down)
			eq(s._cages[p].visible, winner == 1 - p)
			eq(s.pawns[p]._pose == "nahoru", winner == p)
		s.queue_free()
		await tree.process_frame
