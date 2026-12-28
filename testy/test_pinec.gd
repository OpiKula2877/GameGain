extends TestCase

const Logic := preload("res://minihry/pinec/logic.gd")
const DT := 1.0 / 60.0

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1, handicap: Array[float] = [0.0, 0.0]) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng, handicap = handicap})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		g.tick(DT)


func _wait_for(phase: String) -> void:
	for i in 6000:
		if _pc().phase == phase:
			return
		g.tick(DT)
	ok(false, "nepřišla fáze " + phase)


## Rozehraná výměna: míček letí od hráče from na místo to.
func _fly(from: int, to := 0.0, seed := 1, handicap: Array[float] = [0.0, 0.0]) -> void:
	_new(seed, handicap)
	_wait_for("vymena")
	g._hits.assign([0, 0])
	g._launch(from, Vector2(Logic.side(from) * Logic.LINE, 0.0), to, 0.0)


func _put(p: int, y: float) -> void:
	g._goal[p] = y
	g._paddle[p] = y


## Příchozí míček proletí kolem hráče p.
func _miss(p: int) -> void:
	_wait_for("vymena")
	_put(p, -Logic.HALF.y)
	g._launch(1 - p, Vector2(Logic.side(1 - p) * Logic.LINE, 0.0), 1.4, 0.0)
	_wait_for("bod")


# --- Zápas ---

func test_first_to_five_wins() -> void:
	for p in 2:
		_new()
		for i in Logic.NEED:
			eq(g.result(), {})
			_miss(1 - p)
			eq(_pc().last, p)
			eq(_pc().scores[p], i + 1)
		_wait_for("ukaz")
		ok(_pc().over)
		_wait_for("konec")
		eq(g.result(), {winner = p})
		eq(_pc().scores[1 - p], 0)


func test_more_points_win_when_time_runs_out() -> void:
	_new()
	_miss(0)
	g._clock = 0.1
	_wait_for("konec")
	eq(g.result(), {winner = 1})


func test_equal_score_at_the_end_gets_one_deciding_ball() -> void:
	_new()
	_miss(0)
	_miss(1)
	g._clock = 0.1
	_wait_for("podani")
	ok(_pc().deciding, "nerozhodně se hraje ještě jeden míček")
	_miss(1)
	_wait_for("konec")
	eq(g.result(), {winner = 0})


func test_draw_and_end_without_a_touch() -> void:
	for step: float in [DT, 0.6, 7.0]:
		for seed in 4:
			_new(seed)
			var time := 0.0
			while g.result().is_empty() and time < 200.0:
				g.tick(step)
				time += step
			eq(g.result(), {winner = -1})
			ok(time <= 78.0, "trvalo %.1f s" % time)


func test_who_conceded_serves() -> void:
	_new()
	_miss(1)
	_wait_for("podani")
	eq(_pc().server, 1)
	_put(1, 1.0)
	g.tick(DT)
	ok(absf(_pc().ball.at.y - 1.0) < 0.05, "míček leží na pálce")
	ok(_pc().ball.at.x > 0.0)
	_wait_for("vymena")
	eq(_pc().ball.owner, 1, "podání letí samo")


# --- Míček ---

func test_paddle_returns_the_ball_and_it_speeds_up() -> void:
	_fly(0)
	var times: Array[float] = []
	for i in 6:
		var before: Array = _pc().hits
		var time := 0.0
		while _pc().hits == before and time < 3.0:
			_put(1 - _pc().ball.owner, _pc().ball.at.y)
			g.tick(DT)
			time += DT
		times.append(time)
	eq(_pc().hits, [3, 3])
	eq(_pc().rally, 6)
	ok(times[5] < times[0] * 0.85, "první let %.2f, šestý %.2f" % [times[0], times[5]])
	eq(_pc().scores, [0, 0])


func test_ball_goes_to_the_side_where_it_was_hit() -> void:
	for d: float in [-0.5, 0.0, 0.5]:
		_fly(0)
		_put(1, -d * Logic.REACH)
		_run(1.4)
		eq(_pc().ball.owner, 1)
		eq(signf(Logic.arrival(g._ball)), signf(d), "úder okrajem %.1f" % d)


func test_every_return_lands_on_the_table() -> void:
	for i in 200:
		_fly(i % 2, rng.randf_range(-1.5, 1.5), i)
		var p := 1 - i % 2
		_put(p, Logic.arrival(g._ball) + rng.randf_range(-1, 1) * Logic.REACH)
		g.handle_input(p, {v = rng.randf_range(-9, 9)})
		_run(1.5)
		ok(absf(Logic.arrival(g._ball)) <= Logic.HALF.y, "dopad %.2f" % Logic.arrival(g._ball))


func test_moving_paddle_bends_the_flight() -> void:
	var bend := func(v: float) -> float:
		_fly(0)
		_run(Logic.START_FLIGHT - 0.1)
		g.handle_input(1, {v = v})
		_run(0.2)
		eq(_pc().ball.owner, 1)
		return g._ball.bend
	eq(bend.call(0.0), 0.0)
	ok(bend.call(3.0) > 0.5)
	ok(bend.call(-3.0) < -0.5)
	ok(bend.call(1e5) <= Logic.BEND, "víc než plná faleš není")


func test_bend_shows_only_later_in_the_flight() -> void:
	# Faleš smí po síti přijít až po úderu, na začátku letu tedy nesmí být vidět skok.
	var straight := {from = Vector2(-Logic.LINE, 0), aim = 0.0, bend = 0.0, t = 0.12, flight = 1.0, grace = 0.1}
	var bent := straight.merged({bend = Logic.BEND}, true)
	ok(absf(Logic.place(bent).y - Logic.place(straight).y) < 0.05)
	bent.t = 1.0
	straight.t = 1.0
	ok(absf(Logic.place(bent).y - Logic.place(straight).y) > 1.0)


# --- Zpoždění sítě ---

func test_swing_that_arrives_late_still_counts() -> void:
	_fly(0)
	while _pc().ball.owner == 0:
		g.tick(DT)
	_run(0.08)
	g.handle_input(1, {v = 4.0})
	g.tick(DT)
	ok(g._ball.bend > 0.5, "pohyb při úderu došel o 80 ms později")
	_run(0.2)
	var bend: float = g._ball.bend
	g.handle_input(1, {v = -4.0})
	g.tick(DT)
	eq(g._ball.bend, bend, "pohyb dlouho po úderu už let nemění")


func test_paddle_that_arrives_a_moment_late_still_hits() -> void:
	for late: float in [0.05, 0.1]:
		_fly(0, 1.4)
		_put(1, 0.0)
		g._lag[1] = late
		while g._ball.t < 1.0:
			g.tick(DT)
		_run(late - 0.03)
		g.handle_input(1, {y = Logic.to_finger(1.4)})
		_run(0.18 - late)
		eq(_pc().hits[1], 1, "prst na místě, zpráva o %.2f s později" % late)


func test_slow_wifi_gets_the_same_time_to_move() -> void:
	# Telefon opisuje čas z posledního pohledu, takže logika zná cestu tam a zpátky.
	_new()
	for i in 60:
		_run(0.05)
		g.handle_input(0, {y = 0.5, at = g.view_for(0).now - 20})
		g.handle_input(1, {y = 0.5, at = g.view_for(1).now - 200})
	ok(absf(g._grace(1) - g._grace(0) - 0.09) < 0.02, "rozdíl %.3f s" % (g._grace(1) - g._grace(0)))
	for i in 60:
		_run(0.05)
		g.handle_input(0, {y = 0.5, at = -1e9})
		g.handle_input(1, {y = 0.5, at = 1e9})
	ok(g._grace(0) <= Logic.GRACE + Logic.MOST_LAG + 0.001, "vymyšlený čas víc nevynese")
	ok(absf(g._grace(1) - Logic.GRACE) < 0.01)


func test_late_paddle_misses_in_the_end() -> void:
	_fly(0, 1.4)
	_put(1, -1.0)
	_run(Logic.START_FLIGHT + Logic.GRACE + Logic.MOST_LAG + 0.05)
	eq(_pc().phase, "bod")
	eq(_pc().scores, [1, 0])


func test_ball_never_jumps() -> void:
	# Ani když ho pálka chytí na poslední chvíli.
	for late: float in [0.0, 0.05, 0.1]:
		_fly(0, 1.2)
		_put(1, -1.0)
		var last: Vector2 = _pc().ball.at
		for i in 95:
			if g._ball.owner == 0 and g._ball.t * g._ball.flight >= g._ball.flight + late:
				_put(1, 1.2)
			g.tick(DT)
			var now: Vector2 = _pc().ball.at
			ok(now.distance_to(last) < 0.3, "skok %.2f v t %.2f" % [now.distance_to(last), g._ball.t])
			last = now
		eq(_pc().hits[1], 1)


# --- Vstupy a pohledy ---

func test_nonsense_and_early_input() -> void:
	_new()
	for data: Dictionary in [{y = NAN, v = INF}, {y = "x"}, {y = [], v = {}}, {v = null}, {y = 1e9, v = -1e9}, {}]:
		for p in 2:
			g.handle_input(p, data)
	_run(4.0)
	for p in 2:
		ok(is_finite(_pc().paddles[p]) and absf(_pc().paddles[p]) <= Logic.HALF.y)
	ok(_pc().ball.at.is_finite())


func test_finger_and_paddle_agree() -> void:
	_new()
	for y: float in [0.0, 0.25, 1.0]:
		g.handle_input(0, {y = y})
		_run(1.0)
		ok(absf(Logic.to_finger(_pc().paddles[0]) - y) < 0.01)
		ok(absf(g.view_for(0).y - y) < 0.01, "telefon po návratu ví, kde pálka je")


func test_paddle_has_a_speed_limit() -> void:
	_new()
	g.handle_input(0, {y = 0.0})
	_run(1.0)
	g.handle_input(0, {y = 1.0})
	g.tick(DT)
	ok(_pc().paddles[0] < -Logic.HALF.y + 0.3)
	_run(0.45)
	ok(_pc().paddles[0] > Logic.HALF.y - 0.1, "přes celý stůl do půl sekundy")


func test_handicap_widens_the_paddle() -> void:
	for help: float in [0.0, 0.1]:
		_fly(0, 0.0, 1, [0.0, help] as Array[float])
		_put(1, Logic.REACH * 1.05)
		_run(1.5)
		eq(_pc().hits[1], 1 if help > 0.0 else 0)


func test_phone_gets_only_what_it_shows() -> void:
	_new()
	var v := g.view_for(1)
	for key in ["phase", "scores", "need", "y", "now", "hits", "server", "last", "ready_in", "over"]:
		ok(v.has(key), key)
	ok(not v.has("ball") and not v.has("paddles"))


# --- Vyváženost ---

func test_better_player_usually_wins_and_sides_are_equal() -> void:
	# Velký vzorek je v hlášení, tady stačí hlídat, že se nic nepřevrátilo.
	var same := PinecBot.series(Logic, [0.6, 0.6], 24)
	var left := PinecBot.series(Logic, [0.7, 0.5], 12)
	var right := PinecBot.series(Logic, [0.5, 0.7], 12)
	print("     pinec stejní: ", same)
	print("     lepší vlevo: ", left)
	print("     lepší vpravo: ", right)
	ok(mini(same.wins[0], same.wins[1]) >= 5, "strany jsou rovné: %s" % [same.wins])
	ok(left.wins[0] + right.wins[1] >= 15, "lepší hráč většinou vyhraje")
	ok(same.times[1] > 30.0 and same.times[1] < 75.0, "zápas trvá %.0f s" % same.times[1])
	ok(same.rally > 3.0 and same.rally < 12.0, "výměna má %.1f úderů" % same.rally)


# --- Telefon ---

func _phone(me := 0) -> PhoneGame:
	var s: PhoneGame = MinigameRegistry.phone_screen("pinec")
	tree.root.add_child(s)
	s.size = Vector2(365, 638)
	s.show_view(g.view_for(me).merged({me = me}))
	await tree.process_frame
	await tree.process_frame
	return s


func _touch(at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = pressed
	tree.root.push_input(e, true)


func _drag(at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = at
	tree.root.push_input(e, true)


func test_phone_moves_the_paddle_without_a_jump() -> void:
	_new()
	_run(4.0)
	g.handle_input(0, {y = 0.8})
	var s := await _phone()
	var sent := []
	s.input.connect(func(d: Dictionary) -> void: sent.append(d.duplicate()))
	ok(absf(s._pad.value - 0.8) < 0.01, "pálka je tam, kde byla před výpadkem")
	var middle: Vector2 = s._pad.get_global_rect().get_center()
	_touch(middle, true)
	ok(absf(s._pad.value - 0.8) < 0.01, "dotek jinde pálku nepřehodí")
	s._pad._since = 1.0
	_drag(middle - Vector2(0, s._pad.size.y * PaddlePad.TRAVEL * 0.5))
	ok(absf(s._pad.value - 0.3) < 0.02, "půlka dráhy je půlka stolu: %.2f" % s._pad.value)
	ok(absf(sent[-1].y - 0.3) < 0.02 and sent[-1].live and sent[-1].v < 0.0)
	ok(sent[-1].at >= g.view_for(0).now)
	# Prst vyjede daleko za kraj, cesta zpátky přesto začne hned.
	_drag(middle - Vector2(0, 2000))
	eq(s._pad.value, 0.0)
	_drag(middle - Vector2(0, 2000 - s._pad.size.y * PaddlePad.TRAVEL * 0.25))
	ok(absf(s._pad.value - 0.25) < 0.02)
	_touch(Vector2(3, 3), false)
	for i in 12:
		s._pad._process(0.05)
	eq(sent[-1].v, 0.0, "zvednutý prst už nešvihá")
	s.queue_free()
	await tree.process_frame


func test_phone_built_mid_game_does_not_move_the_paddle() -> void:
	_new()
	_run(4.0)
	g.handle_input(1, {y = 0.1})
	_run(0.5)
	var s: PhoneGame = MinigameRegistry.phone_screen("pinec")
	var sent := []
	s.input.connect(func(d: Dictionary) -> void:
		sent.append(d)
		g.handle_input(1, d))
	tree.root.add_child(s)
	s.show_view(g.view_for(1).merged({me = 1}))
	for i in 4:
		await tree.process_frame
	ok(sent.all(func(d: Dictionary) -> bool: return d.v == 0.0 and not d.has("y")), "ohlásí jen klid: %s" % [sent])
	ok(absf(g.view_for(1).y - 0.1) < 0.01)
	s.queue_free()
	await tree.process_frame


# --- Scéna ---

func _screen() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("pinec")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	return s


func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_fly(0, 1.0)
	_put(0, 1.2)
	_put(1, -1.2)
	g._scores.assign([3, 2])
	_run(0.5)
	var s := await _screen()
	var v := _pc()
	ok(Vector2(s._ball.position.x, s._ball.position.z).distance_to(v.ball.at) < 0.05, "míček")
	ok(s._ball.position.y > 1.0, "míček letí nad stolem")
	ok(absf(s._players[0].position.z - 1.2) < 0.15 and absf(s._players[1].position.z + 1.2) < 0.15, "figurky")
	eq(s._shake, 0.0)
	eq(s.world.find_children("*", "GPUParticles3D", false, false).size(), s._quiet_particles, "staré body se neslaví")
	s.queue_free()
	await tree.process_frame


func test_missed_ball_ends_on_the_ground() -> void:
	_new()
	_miss(1)
	var s := await _screen()
	_run(Logic.POINT - 0.1)
	s.show_view(_pc())
	await tree.process_frame
	ok(s._ball.position.y < 0.7, "míček spadl, výška %.2f" % s._ball.position.y)
	ok(s._ball.position.x > Logic.LINE)
	s.queue_free()
	await tree.process_frame


func test_winner_celebrates_standing() -> void:
	_new()
	g._scores.assign([2, 5])
	g._finish()
	var s := await _screen()
	ok(not s.pawns[1].down)
	eq(s.pawns[1]._pose, "nahoru")
	s.queue_free()
	await tree.process_frame
