extends TestCase

const Logic := preload("res://minihry/okna/logic.gd")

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


func _lit(kind := "") -> int:
	var windows: Array = _pc().windows
	for i in windows.size():
		if windows[i].kind != "" and (kind == "" or windows[i].kind == kind):
			return i
	return -1


func _wait_for(kind: String) -> int:
	for i in 60 * 36:
		var at := _lit(kind)
		if at >= 0:
			return at
		g.tick(1.0 / 60.0)
	return -1


## Klepnutí na to, co telefon právě ukazuje.
func _tap(player: int, at: int, ms := 300) -> void:
	g.handle_input(player, {at = at, lit = g.view_for(player).windows[at].lit, ms = ms})


func _dark() -> int:
	var windows: Array = _pc().windows
	for i in windows.size():
		if windows[i].kind == "" and g._windows[i].age > 1.0:
			return i
	return -1


func test_tap_takes_the_window() -> void:
	for p in 2:
		_new()
		var at := _wait_for("svetlo")
		_tap(p, at)
		_run(Logic.DUEL + 0.05)
		eq(_pc().scores[p], 1)
		eq(_pc().scores[1 - p], 0)
		eq(_pc().windows[at].owner, p)
		eq(_pc().windows[at].kind, "")


func test_faster_reaction_beats_the_faster_network() -> void:
	for p in 2:
		_new()
		var at := _wait_for("svetlo")
		_run(0.4)
		_tap(1 - p, at, 350)
		eq(_pc().scores, [0, 0], "na druhého se chvilku čeká")
		_run(Logic.DUEL * 0.6)
		_tap(p, at, 240)
		eq(_pc().windows[at].owner, p, "rozhoduje reakce, ne pořadí zpráv")


func test_equal_reaction_favours_nobody() -> void:
	var got := [0, 0]
	for seed in 60:
		_new(seed)
		var at := _wait_for("svetlo")
		_tap(0, at, 250)
		_tap(1, at, 250)
		got[_pc().windows[at].owner] += 1
	ok(mini(got[0], got[1]) > 15, "rozdělení %s" % [got])


func test_golden_window_counts_three() -> void:
	_new()
	_tap(1, _wait_for("zlate"))
	_run(Logic.DUEL + 0.05)
	eq(_pc().scores, [0, 3])


func test_angry_neighbour_takes_a_point() -> void:
	_new()
	g._scores.assign([2, 0])
	_tap(0, _wait_for("soused"))
	eq(_pc().scores[0], 1)
	eq(_pc().scolds, [1, 0])
	_new()
	_tap(0, _wait_for("soused"))
	eq(_pc().scores[0], 0, "pod nulu se nejde")


func test_mashing_dark_windows_does_not_pay() -> void:
	_new()
	_run(Logic.READY + 1.0)
	var at := _wait_for("svetlo")
	_tap(0, _dark())
	ok(g.view_for(0).blocked > 0.0)
	eq(g.view_for(1).blocked, 0.0)
	_tap(0, at)
	_run(0.3)
	eq(_pc().scores[0], 0, "po klepnutí do tmy se chvíli čeká")


func test_losing_a_window_by_a_hair_is_not_punished() -> void:
	_new()
	var at := _wait_for("svetlo")
	_tap(1, at)
	_run(Logic.DUEL + 0.1)
	_tap(0, at)
	eq(g.view_for(0).blocked, 0.0)


func test_tap_in_time_counts_even_when_it_travels_slowly() -> void:
	for late: bool in [false, true]:
		_new()
		var at := _wait_for("svetlo")
		var w: Dictionary = g._windows[at]
		var lit: int = w.lit
		while w.left > 0.0:
			g.tick(1.0 / 60.0)
		_run(0.1)
		eq(_pc().windows[at].kind, "", "pro oko už zhaslo")
		g.handle_input(0, {at = at, lit = lit, ms = roundi(w.life * 1000.0) + (80 if late else -60)})
		_run(Logic.DUEL + 0.05)
		eq(_pc().scores[0], 0 if late else 1)


func test_old_tap_does_not_take_the_next_light() -> void:
	_new()
	var at := _wait_for("svetlo")
	g.handle_input(0, {at = at, lit = g._windows[at].lit + 5, ms = 200})
	_run(0.3)
	eq(_pc().scores[0], 0)


func test_nonsense_is_ignored() -> void:
	_new()
	var at := _wait_for("svetlo")
	for x: Variant in [-1, 24, 1000, 1.5, "a", null, []]:
		g.handle_input(0, {at = x, lit = 1, ms = 200})
		g.handle_input(0, {at = at, lit = x if x != null else "x", ms = 200})
	g.handle_input(0, {at = at})
	_run(0.3)
	eq(_pc().scores, [0, 0])
	g.handle_input(0, {at = _wait_for("svetlo"), lit = g._windows[_lit("svetlo")].lit, ms = NAN})
	_run(0.3)
	ok(_pc().scores[0] <= 1)


func test_windows_go_dark_again() -> void:
	_new()
	var at := _wait_for("svetlo")
	var lit: int = _pc().windows[at].lit
	_run(2.4)
	ok(_pc().windows[at].lit != lit)
	eq(_pc().scores, [0, 0])


func test_enough_windows_for_a_race() -> void:
	for seed in 10:
		_new(seed)
		var taps := 0
		for i in roundi(60 * (Logic.READY + Logic.SECONDS)):
			g.tick(1.0 / 60.0)
			var at := _lit("svetlo")
			if at >= 0 and g._windows[at].wait < 0.0:
				_tap(taps % 2, at)
				taps += 1
		ok(taps >= 40 and taps <= 90, "rozsvícených oken %d" % taps)


func test_handicap_shows_windows_sooner() -> void:
	_new(4, [0.1, 0.0] as Array[float])
	var at := _wait_for("svetlo")
	eq(g.view_for(0).windows[at].kind, "svetlo")
	eq([g.view_for(1).windows[at].kind, g.view_for(1).windows[at].lit], ["", 0], "soupeř ho uvidí o chvilku později")
	_run(0.15)
	eq(g.view_for(1).windows[at].kind, "svetlo")
	_tap(1, at, 250)
	_tap(0, at, 300)
	eq(_pc().windows[at].owner, 0, "náskok platí i v souboji o jedno okno")


func test_untouched_game_ends_as_draw() -> void:
	_new()
	_run(Logic.READY + Logic.SECONDS + Logic.SHOW_SECONDS + 0.2)
	eq(g.result(), {winner = -1})


func test_result_follows_the_score() -> void:
	for scores: Array in [[5, 3], [3, 5], [4, 4]]:
		_new()
		g._scores.assign(scores)
		_run(Logic.READY + Logic.SECONDS + 0.1)
		eq(g.result(), {})
		_run(Logic.SHOW_SECONDS + 0.1)
		eq(g.result(), {winner = -1 if scores[0] == scores[1] else int(scores[1] > scores[0])})


# --- Vyvážení ---

## Hráč s danou reakcí: na každé okno zareaguje jednou, souseda občas splete.
func _match(seed: int, reaction: Array) -> Dictionary:
	_new(seed)
	var random := RandomNumberGenerator.new()
	random.seed = seed + 900
	var plans := [{}, {}]
	var busy := [0.0, 0.0]
	while g.result().is_empty():
		g.tick(1.0 / 30.0)
		for p in 2:
			busy[p] -= 1.0 / 30.0
			var windows: Array = g.view_for(p).windows
			for i in windows.size():
				var w: Dictionary = windows[i]
				if w.lit == 0:
					continue
				if not plans[p].has(w.lit):
					plans[p][w.lit] = {seen = 0.0, at = random.randfn(reaction[p], 0.09)}
				var plan: Dictionary = plans[p][w.lit]
				plan.seen += 1.0 / 30.0
				if plan.seen < plan.at or plan.has("done") or busy[p] > 0.0:
					continue
				plan.done = true
				if w.kind == "soused" and random.randf() < 0.85:
					continue
				busy[p] = 0.16
				g.handle_input(p, {at = i, lit = w.lit, ms = roundi(plan.seen * 1000.0)})
	return {winner = g.result().winner, scores = g._scores.duplicate()}


func test_better_player_wins() -> void:
	var even := [0, 0, 0]
	var better := 0
	var points := 0
	for seed in 40:
		var m := _match(seed, [0.55, 0.55])
		even[m.winner] += 1
		points += m.scores[0] + m.scores[1]
		var good := seed % 2
		better += int(_match(seed + 100, [0.5, 0.6] if good == 0 else [0.6, 0.5]).winner == good)
	print("     okna: vyrovnaní %s (0, 1, remíza), bodů za hru %.1f, rychlejší o 0,1 s vyhrál %d ze 40" % [even, points / 40.0, better])
	ok(mini(even[0], even[1]) >= 11, "strany jsou rovné: %s" % [even])
	ok(even[2] <= 9)
	ok(better >= 30)


# --- Scéna a telefon ---

func _screen() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("okna")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	return s


func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_new()
	_run(Logic.READY + 5.0)
	g._windows[3].merge({kind = "", owner = 1, left = 0.0}, true)
	g._windows[8].merge({kind = "soused", lit = 70, owner = -1, left = 1.0, life = 1.0}, true)
	g._scores.assign([4, 9])
	g._scolds.assign([3, 1])
	var s := await _screen()
	eq([s._panes[3].painter, s._panes[8].kind], [1, "soused"])
	eq(s._panes[3]._splat.scale.x > 0.5, true, "stará barva neletí znovu")
	eq(s._shake, 0.0)
	eq(s.world.find_children("*", "GPUParticles3D", false, false).size(), 0, "ani se nic nerozprskne")
	s.queue_free()


func test_scene_colours_the_taken_window() -> void:
	_new()
	var at := _wait_for("svetlo")
	var s := await _screen()
	eq(s._panes[at].kind, "svetlo")
	_tap(1, at)
	_run(Logic.DUEL + 0.05)
	s.show_view(_pc())
	eq([s._panes[at].kind, s._panes[at].painter], ["", 1])
	s.queue_free()


func test_phone_reports_what_it_showed_and_when() -> void:
	_new()
	var at := _wait_for("svetlo")
	var s: PhoneGame = MinigameRegistry.phone_screen("okna")
	var sent := []
	s.input.connect(func(d: Dictionary) -> void: sent.append(d))
	tree.root.add_child(s)
	s.show_view(g.view_for(0).merged({me = 0}))
	await tree.process_frame
	var from := Time.get_ticks_msec()
	while Time.get_ticks_msec() < from + 130:
		await tree.process_frame
	eq(sent, [])
	s._pads[at]._began(Vector2.ZERO)
	s._pads[at]._began(Vector2.ZERO)
	eq(sent.size(), 1, "jedno rozsvícení, jedno klepnutí")
	eq([sent[0].at, sent[0].lit], [at, _pc().windows[at].lit])
	ok(sent[0].ms >= 100 and sent[0].ms < 1000, "reakce %d ms" % sent[0].ms)
	g._blocked[0] = 0.4
	s.show_view(g.view_for(0).merged({me = 0}))
	s._pads[(at + 1) % Logic.COUNT]._began(Vector2.ZERO)
	eq(sent.size(), 1, "potrestaný telefon nic neposílá")
	s.queue_free()
