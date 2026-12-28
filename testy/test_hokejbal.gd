extends TestCase

const Logic := preload("res://minihry/hokejbal/logic.gd")
const DT := 1.0 / 60.0

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1, handicap: Array[float] = [0.0, 0.0]) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng, handicap = handicap})


func _start(seed := 1, handicap: Array[float] = [0.0, 0.0]) -> void:
	_new(seed, handicap)
	_wait_for("hra")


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


## Postaví hráče s míčkem na hokejce.
func _give_ball(p: int, at := Vector2.ZERO, facing := Vector2.RIGHT) -> void:
	var r: HokejbalRink = g._rink
	r.runners[p].pos = at
	r.runners[p].vel = Vector2.ZERO
	r.facing[p] = facing
	r.owner = p
	r.ball = at + facing * r.REACH
	r.ball_vel = Vector2.ZERO
	r.miss = [0.0, 0.0] as Array[float]


func _put(p: int, at: Vector2) -> void:
	g._rink.runners[p].pos = at
	g._rink.runners[p].vel = Vector2.ZERO


## Míček do branky, kterou brání soupeř hráče p.
func _score(p: int) -> void:
	_wait_for("hra")
	var side := 1.0 if p == 0 else -1.0
	g._rink.owner = -1
	g._rink.ball = Vector2(side * (HokejbalRink.HALF.x - 0.3), 0.0)
	g._rink.ball_vel = Vector2(side * 12.0, 0.0)
	_run(0.2)


# --- Zápas ---

func test_first_to_three_goals_wins() -> void:
	for p in 2:
		_start()
		for i in 3:
			eq(g.result(), {})
			_score(p)
			eq(_pc().last, p)
			eq(_pc().scores[p], i + 1)
		_wait_for("konec")
		eq(g.result(), {winner = p})
		eq(_pc().scores[1 - p], 0)


func test_more_goals_win_when_time_runs_out() -> void:
	_start()
	_score(1)
	_wait_for("konec")
	eq(g.result(), {winner = 1})


func test_draw_and_end_without_a_touch() -> void:
	for step: float in [DT, 0.6, 7.0]:
		_new(3)
		var time := 0.0
		while g.result().is_empty() and time < 200.0:
			g.tick(step)
			time += step
		eq(g.result(), {winner = -1})
		ok(time <= 85.0, "trvalo %.1f s" % time)


func test_clock_stops_after_a_goal() -> void:
	_start()
	_run(5.0)
	_score(0)
	eq(_pc().phase, "ukaz")
	_wait_for("hra")
	ok(_pc().left > Logic.SECONDS - 6.0, "oslava se do času nepočítá: %.1f" % _pc().left)


func test_kick_off_is_quick_and_the_ball_goes_to_who_conceded() -> void:
	_start()
	eq(_pc().ball, Vector2.ZERO, "na začátku je uprostřed")
	near(_pc().pos[0].x, -_pc().pos[1].x)
	_score(0)
	var time := 0.0
	while _pc().phase != "hra":
		g.tick(DT)
		time += DT
	ok(time < 4.0, "do vhazování %.1f s" % time)
	var v := _pc()
	eq(v.owner, -1)
	ok(v.ball.distance_to(v.pos[1]) < v.ball.distance_to(v.pos[0]) - 1.0, "míček má blíž, kdo dostal gól")
	near(v.pos[0].x, -v.pos[1].x)
	near(v.pos[0].y, v.pos[1].y)


func near(a: float, b: float, note := "") -> void:
	ok(absf(a - b) < 0.001, "%s %s a %s" % [note, a, b])


# --- Míček ---

func test_ball_sticks_to_the_stick() -> void:
	_start()
	_put(1, Vector2(6, 3))
	g.handle_input(0, {x = 1.0, y = 0.0})
	_run(1.6)
	eq(_pc().owner, 0, "kdo k míčku doběhne, ten ho má")
	g.handle_input(0, {x = 0.0, y = -1.0})
	_run(0.5)
	eq(_pc().owner, 0, "prudká zatáčka ho neztratí")
	ok(_pc().ball.distance_to(_pc().pos[0]) < 1.4)
	ok(_pc().ball.y < _pc().pos[0].y, "míček je před hráčem")


func test_longer_hold_shoots_harder() -> void:
	var speed := func(hold: float) -> float:
		_start()
		_put(1, Vector2(6, 3))
		_give_ball(0, Vector2(-4, 0))
		g.handle_input(0, {hold = true})
		_run(hold)
		g.handle_input(0, {hold = false})
		g.tick(DT * 2.0)
		eq(_pc().owner, -1)
		eq(_pc().shots, [1, 0])
		return _pc().ball_vel.x
	var weak: float = speed.call(0.05)
	var strong: float = speed.call(1.2)
	ok(weak > 6.0, "i ťuknutí je střela: %.1f" % weak)
	ok(strong > weak * 1.6, "nápřah %.1f, ťuknutí %.1f" % [strong, weak])


func test_shot_into_the_open_goal_scores() -> void:
	_start()
	_put(1, Vector2(-6, 3))
	_give_ball(0, Vector2(1, 0))
	g.handle_input(0, {hold = true})
	_run(0.6)
	g.handle_input(0, {hold = false})
	_run(1.0)
	eq(_pc().scores, [1, 0])


func test_missed_shot_bounces_off_the_boards() -> void:
	_start()
	_put(1, Vector2(-6, 3))
	_give_ball(0, Vector2(2, -1.0), Vector2(1, -0.5).normalized())
	g.handle_input(0, {hold = true})
	_run(0.9)
	g.handle_input(0, {hold = false})
	_run(1.0)
	eq(_pc().scores, [0, 0])
	ok(_pc().bounces >= 1)


func test_body_check_knocks_the_ball_loose() -> void:
	_start()
	_put(0, Vector2(-1.6, 0))
	_give_ball(1, Vector2.ZERO, Vector2.RIGHT)
	g._rink.facing[0] = Vector2.RIGHT
	g.handle_input(0, {hold = true})
	_run(0.25)
	eq(_pc().rams, [1, 0], "bez míčku je tlačítko ráz")
	eq(_pc().hits, [0, 1])
	ok(_pc().owner != 1, "míček je volný")
	_run(0.2)
	ok(_pc().pos[1].x > 0.5, "a soupeř odletěl")


func test_ram_needs_rest() -> void:
	_start()
	_put(1, Vector2(6, 3))
	_put(0, Vector2(-6, 3))
	for i in 3:
		g.handle_input(0, {hold = true})
		g.handle_input(0, {hold = false})
	eq(_pc().rams, [1, 0])
	_run(Logic.RAM_REST + 0.05)
	g.handle_input(0, {hold = true})
	eq(_pc().rams, [2, 0])


func test_losing_the_ball_cancels_the_shot() -> void:
	_start()
	_give_ball(1)
	_put(0, Vector2(-5, 0))
	g.handle_input(1, {hold = true})
	_run(0.4)
	ok(_pc().charge[1] > 0.3)
	g._rink.knock(1, Vector2(0, 4))
	_run(0.1)
	eq(_pc().charge[1], 0.0)
	g.handle_input(1, {hold = false})
	eq(_pc().shots, [0, 0])


func test_pause_does_not_fire_the_shot() -> void:
	# Nová obrazovka telefonu po pauze ohlásí klid, ne puštění.
	_start()
	_give_ball(0, Vector2(-4, 0))
	g.handle_input(0, {hold = true})
	_run(0.5)
	g.handle_input(0, {calm = true})
	_run(0.1)
	eq(_pc().shots, [0, 0])
	eq(_pc().owner, 0)
	eq(_pc().charge[0], 0.0)


func test_ball_never_leaves_nor_gets_stuck() -> void:
	# Střely do všech stran ze všech míst. Míček zůstane na hřišti a hráč si pro něj vždycky dojde.
	for i in 60:
		_start(i)
		_put(1, Vector2(0, -3.4))
		_put(0, Vector2(0, 3.0))
		var r: HokejbalRink = g._rink
		r.owner = -1
		r.miss = [9.0, 9.0] as Array[float]
		r.ball = Vector2(rng.randf_range(-6, 6), rng.randf_range(-3, 3))
		r.ball_vel = Vector2.from_angle(rng.randf() * TAU) * 24.0
		_run(2.5)
		if _pc().phase != "hra":
			continue
		var ball: Vector2 = _pc().ball
		# V ústí branky smí ležet na čáře.
		ok(absf(ball.x) <= HokejbalRink.HALF.x + HokejbalRink.BALL * float(absf(ball.y) < HokejbalRink.MOUTH) and absf(ball.y) <= HokejbalRink.HALF.y, "venku: %s" % ball)
		r.miss = [0.0, 0.0] as Array[float]
		for step in 200:
			var way: Vector2 = _pc().ball - _pc().pos[0]
			g.handle_input(0, {x = way.x, y = way.y})
			g.tick(DT)
			if _pc().owner == 0 or _pc().phase != "hra":
				break
		ok(_pc().owner == 0 or _pc().phase != "hra", "seed %d: na míček v %s se nedá dosáhnout" % [i, ball])


func test_stalling_kicks_the_ball_away() -> void:
	_start()
	_put(1, Vector2(6, 3))
	_give_ball(0, Vector2(-6.2, -2.8), Vector2(-1, -1).normalized())
	_run(Logic.STALL + 0.4)
	eq(_pc().pops, 1)
	ok(_pc().owner == -1 or _pc().ball.distance_to(Vector2(-6.8, -3.4)) > 1.0)


# --- Vstupy a pohledy ---

func test_nonsense_and_early_input() -> void:
	_new()
	g.handle_input(0, {hold = true})
	_run(0.2)
	eq(_pc().rams, [0, 0], "před vhazováním se nerazí")
	for data: Dictionary in [{x = NAN, y = INF}, {hold = 3}, {hold = "ano", x = []}, {calm = null}, {x = 900.0}]:
		g.handle_input(1, data)
	_wait_for("hra")
	_run(1.0)
	ok(_pc().pos[1].is_finite() and _pc().vel[1].length() < 9.0)


func test_handicap_helps_with_strength() -> void:
	var fly := func(help: float) -> float:
		_start(1, [help, 0.0] as Array[float])
		_put(0, Vector2(-1.6, 0))
		_put(1, Vector2.ZERO)
		g._rink.ball = Vector2(0, 3)
		g._rink.facing[0] = Vector2.RIGHT
		g.handle_input(0, {hold = true})
		_run(0.6)
		return _pc().pos[1].x
	ok(fly.call(0.1) > fly.call(0.0) * 1.03)


func test_phone_knows_what_the_button_does_and_nothing_more() -> void:
	_start()
	eq(g.view_for(0).has_ball, false)
	_give_ball(0)
	var v := g.view_for(0)
	eq(v.has_ball, true)
	for key in ["phase", "scores", "charge", "hits"]:
		ok(v.has(key), key)
	for key in ["pos", "ball", "vel"]:
		ok(not v.has(key), "%s telefon nepotřebuje" % key)


# --- Vyváženost ---

func _match(skills: Array, seed: int) -> Dictionary:
	_new(seed)
	var bots := [HokejbalBot.new(0, skills[0], seed), HokejbalBot.new(1, skills[1], seed + 1000)]
	var time := 0.0
	var step := 0
	while g.result().is_empty():
		step += 1
		if step % 3 == 0:
			var v := _pc()
			for i in 2:
				var b: HokejbalBot = bots[(i + seed) % 2]
				for data: Dictionary in b.play(v):
					g.handle_input(b.me, data)
		g.tick(1.0 / 30.0)
		time += 1.0 / 30.0
	return {winner = g.result().winner, time = time, scores = _pc().scores, hits = _pc().hits, pops = _pc().pops}


func _matches(skills: Array, count: int) -> Dictionary:
	var out := {wins = [0, 0, 0], times = [], goals = 0.0, by_goals = 0, hits = 0.0, pops = 0}
	for seed in count:
		var m := _match(skills, seed)
		out.wins[m.winner if m.winner >= 0 else 2] += 1
		out.times.append(snappedf(m.time, 0.1))
		out.goals += (m.scores[0] + m.scores[1]) / float(count)
		out.hits += (m.hits[0] + m.hits[1]) / float(count)
		out.by_goals += int(m.scores.max() >= Logic.NEED)
		out.pops += m.pops
	out.times.sort()
	out.times = [out.times[count / 10], out.times[count / 2], out.times[count * 9 / 10]]
	return out


func test_better_player_usually_wins_and_sides_are_equal() -> void:
	var same := _matches([0.6, 0.6], 50)
	var left := _matches([0.85, 0.35], 30)
	var right := _matches([0.35, 0.85], 30)
	print("     hokejbal stejní: ", same)
	print("     lepší vlevo: ", left)
	print("     lepší vpravo: ", right)
	ok(mini(same.wins[0], same.wins[1]) >= 13, "strany jsou rovné: %s" % [same.wins])
	ok(left.wins[0] >= 20 and right.wins[1] >= 20, "lepší hráč většinou vyhraje")
	ok(same.wins[2] <= 12, "remíz není moc: %d" % same.wins[2])
	ok(same.times[1] > 25.0 and same.times[1] < 75.0, "zápas trvá %.0f s" % same.times[1])
	ok(same.goals > 2.0, "gólů %.1f" % same.goals)


# --- Scéna a telefon ---

func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_start()
	_score(1)
	_wait_for("hra")
	_give_ball(0, Vector2(2, 1))
	g.handle_input(0, {hold = true})
	_run(0.3)
	var s: SceneScreen = MinigameRegistry.pc_screen("hokejbal")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	near(s.pawns[0].position.x, _pc().pos[0].x, "hráč je na svém místě hned")
	ok(s._runners[0]._arrow.visible, "je vidět nápřah")
	eq(s._goals[0]._jump, 0.0, "starý gól se neslaví")
	_score(0)
	s.show_view(_pc())
	ok(s._goals[1]._jump > 0.0, "nový ano")
	s.queue_free()
	await tree.process_frame


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = pressed
	tree.root.push_input(e, true)


func test_phone_runs_and_shoots_with_two_thumbs() -> void:
	_start()
	_give_ball(0, Vector2(-4, 0))
	var s: PadGame = MinigameRegistry.phone_screen("hokejbal")
	s.input.connect(func(d: Dictionary) -> void: g.handle_input(0, d))
	tree.root.add_child(s)
	s.size = Vector2(680, 320)
	s.show_view(g.view_for(0).merged({me = 0}))
	await tree.process_frame
	await tree.process_frame
	eq(s.button.text, "STŘELA")
	var left := s.stick.get_global_rect().get_center()
	_touch(0, left, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = left + Vector2(300, 0)
	tree.root.push_input(drag, true)
	s.stick._process(1.0)
	_touch(1, s.button.get_global_rect().get_center(), true)
	_run(0.4)
	ok(_pc().charge[0] > 0.3 and _pc().vel[0].x > 1.0, "napřahuje se i v běhu")
	_touch(1, Vector2(5, 5), false)
	eq(_pc().shots, [1, 0], "pustit se smí i mimo tlačítko")
	s.show_view(g.view_for(0).merged({me = 0}))
	eq(s.button.text, "RÁZ")
	s.queue_free()
	await tree.process_frame


func test_phone_back_from_pause_does_not_shoot() -> void:
	_start()
	_give_ball(0, Vector2(-4, 0))
	g.handle_input(0, {hold = true})
	_run(0.4)
	var s: PadGame = MinigameRegistry.phone_screen("hokejbal")
	s.input.connect(func(d: Dictionary) -> void: g.handle_input(0, d))
	tree.root.add_child(s)
	await tree.process_frame
	eq(_pc().shots, [0, 0])
	_run(0.1)
	eq(_pc().charge[0], 0.0)
	s.queue_free()
	await tree.process_frame
