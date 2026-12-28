extends TestCase

const Logic := preload("res://minihry/koulovacka/logic.gd")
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
	for i in 9000:
		if _pc().phase == phase:
			return
		g.tick(DT)
	ok(false, "nepřišla fáze " + phase)


func _put(a: Vector2, b: Vector2) -> void:
	g._pos = [a, b] as Array[Vector2]
	g._vel = [Vector2.ZERO, Vector2.ZERO] as Array[Vector2]
	g._safe = [0.0, 0.0] as Array[float]


## Dvůr bez barikád.
func _open_yard() -> void:
	_start()
	for i in g._blocks.size():
		g._blocks[i] = 0


## Podrží tlačítko právě na danou vzdálenost a pustí ho.
func _throw(p: int, distance: float) -> void:
	g.handle_input(p, {hold = true})
	_run((distance - Logic.NEAR) / (Logic.FAR - Logic.NEAR) * Logic.CHARGE_SECONDS)
	g.handle_input(p, {hold = false})


# --- Hod ---

func test_hold_sets_the_distance() -> void:
	for d: float in [4.0, 7.0, 11.0]:
		_open_yard()
		_put(Vector2(-6, 0), Vector2(6.5, 3))
		g._pos[1] = Vector2(6.5, 0)
		_throw(0, d)
		var ball: Dictionary = _pc().balls[0]
		ok(absf(ball.target.distance_to(Vector2(-6, 0)) - d) < 0.35, "chtěl %.1f, je %.2f" % [d, ball.target.distance_to(Vector2(-6, 0))])


func test_landing_mark_is_visible_before_and_after_the_throw() -> void:
	_open_yard()
	_put(Vector2(-6, 0), Vector2(6, 0))
	eq(_pc().aim[0], null)
	g.handle_input(0, {hold = true})
	_run(0.3)
	var near: Vector2 = _pc().aim[0]
	_run(0.3)
	var far: Vector2 = _pc().aim[0]
	ok(far.x > near.x + 1.5, "značka utíká od házejícího")
	g.handle_input(0, {hold = false})
	eq(_pc().aim[0], null)
	ok(_pc().balls[0].target.distance_to(far) < 0.4, "a kam ukazovala, tam to letí")


func test_right_distance_hits_and_a_wrong_one_does_not() -> void:
	for d: float in [10.0, 6.0]:
		_open_yard()
		_put(Vector2(-5, 1), Vector2(5, 1))
		_throw(0, d)
		_run(1.2)
		eq(_pc().scores, [1, 0] if d == 10.0 else [0, 0], "hod na %.0f" % d)
		eq(_pc().balls.size(), 0)


func test_running_away_dodges_the_ball() -> void:
	_open_yard()
	_put(Vector2(-5, 0), Vector2(5, 0))
	_throw(0, 10.0)
	g.handle_input(1, {x = 0.0, y = 1.0})
	_run(1.2)
	eq(_pc().scores, [0, 0])


func test_stick_bends_the_aim() -> void:
	_open_yard()
	_put(Vector2(-5, 0), Vector2(5, 0))
	g.handle_input(0, {x = 0.0, y = 1.0, hold = true})
	_run(0.6)
	var v := _pc()
	ok((v.aim[0] - v.pos[0]).angle() > 0.25, "páka dolů stočí hod dolů")
	ok(v.vel[0].length() < Logic.RUN * 0.6, "při nápřahu se jde pomalu")


func test_hit_player_is_dazed_and_safe_for_a_while() -> void:
	_open_yard()
	_put(Vector2(-5, 1), Vector2(5, 1))
	_throw(0, 10.0)
	_run(1.0)
	var v := _pc()
	eq(v.hits, [0, 1])
	ok(v.safe[1])
	g._hit(1, Vector2.RIGHT)
	eq(_pc().scores, [1, 0], "druhá rána hned po první neplatí")
	_run(Logic.SAFE_SECONDS)
	g._hit(1, Vector2.RIGHT)
	eq(_pc().scores, [2, 0])


# --- Barikády ---

func test_barricade_protects_and_crumbles() -> void:
	_start()
	var i := KoulovackaYard.BLOCKS.find(Vector2(4.6, 0.0))
	ok(i >= 0)
	var behind := KoulovackaYard.BLOCKS[i] + Vector2(0.85, 0.0)
	for n in Logic.BLOCK_HP:
		eq(_pc().blocks[i], Logic.BLOCK_HP - n)
		_put(Vector2(-5, 0), behind)
		_throw(0, behind.x + 5.0)
		_run(1.2)
		eq(_pc().scores, [0, 0], "za barikádou se nic nestane")
	eq(_pc().blocks[i], 0, "ale barikáda je pryč")
	_put(Vector2(-5, 0), behind)
	g._snow[0] = 1
	_throw(0, behind.x + 5.0)
	_run(1.2)
	eq(_pc().scores, [1, 0])


func test_landing_next_to_a_barricade_damages_it() -> void:
	_start()
	var i := KoulovackaYard.BLOCKS.find(Vector2(2.9, 1.35))
	_put(Vector2(-5, 0.75), Vector2(6.4, 0.75))
	g._throw_to(0, Vector2(2.9, 0.75))
	_run(1.0)
	eq(_pc().blocks[i], Logic.BLOCK_HP - 1)


func test_own_barricade_does_not_stop_the_throw() -> void:
	_start()
	_put(Vector2(-3.55, 2.05), Vector2(6, 2.05))
	_throw(0, 9.0)
	_run(0.35)
	eq(_pc().balls.size(), 1, "koule přeletěla vlastní barikádu")


func test_players_stay_on_their_half_and_out_of_barricades() -> void:
	for seed in 6:
		_start(seed)
		for i in 700:
			if i % 12 == 0:
				for p in 2:
					var way := Vector2.from_angle(rng.randf() * TAU)
					g.handle_input(p, {x = way.x, y = way.y, live = true})
			g.tick(0.15 if i % 40 == 0 else DT * 2.0)
			for p in 2:
				var at: Vector2 = _pc().pos[p]
				ok(at.x * (-1.0 if p == 0 else 1.0) >= KoulovackaYard.GAP + Logic.RADIUS - 0.01, "hráč %d přešel příkop" % p)
				ok(absf(at.x) <= KoulovackaYard.HALF.x and absf(at.y) <= KoulovackaYard.HALF.y, "utekl")
				ok(KoulovackaYard.push_out(at, Logic.RADIUS, _pc().blocks).distance_to(at) < 0.06, "stojí v barikádě")
		if failures.size() > 3:
			return


func test_yard_is_the_same_for_both() -> void:
	for spot: Vector2 in KoulovackaYard.BLOCKS:
		ok(KoulovackaYard.BLOCKS.has(Vector2(-spot.x, spot.y)))
	for spot: Vector2 in KoulovackaYard.PILES:
		ok(KoulovackaYard.PILES.has(Vector2(-spot.x, spot.y)))


# --- Sníh ---

func test_snow_runs_out_and_is_picked_up() -> void:
	_open_yard()
	_put(Vector2(-4, 3), Vector2(6, -3))
	for i in Logic.CARRY:
		_throw(0, 3.0)
	eq(_pc().snow[0], 0)
	g.handle_input(0, {hold = true})
	_run(0.2)
	eq(_pc().aim[0], null, "bez sněhu se nehází")
	g.handle_input(0, {hold = false})
	eq(_pc().thrown, [Logic.CARRY, 0])
	var pile := 0
	while KoulovackaYard.PILES[pile].x > 0.0:
		pile += 1
	var before: int = _pc().piles[pile]
	_put(KoulovackaYard.PILES[pile], Vector2(6, -3))
	_run(Logic.GATHER * 0.6)
	eq(_pc().snow[0], 0, "nabírání chvíli trvá")
	ok(g.view_for(0).gather > 0.4)
	_run(Logic.GATHER * 0.6)
	eq(_pc().snow[0], 1)
	eq(_pc().piles[pile], before - 1)
	_run(Logic.GATHER * 6.0)
	ok(_pc().snow[0] <= Logic.CARRY, "víc se neunese")


func test_empty_pile_gives_nothing_until_it_snows() -> void:
	_open_yard()
	g._piles[0] = 0
	g._snow = [0, 0] as Array[int]
	var p := int(KoulovackaYard.PILES[0].x > 0.0)
	var at := [Vector2(-4, 3), Vector2(4, 3)] as Array[Vector2]
	at[p] = KoulovackaYard.PILES[0]
	_put(at[0], at[1])
	_run(Logic.GATHER * 1.5)
	eq(_pc().snow[p], 0)
	_run(Logic.SNOWING + Logic.GATHER)
	eq(_pc().snow[p], 1, "hromada pomalu přibývá")


# --- Výsledek ---

func test_first_to_five_wins() -> void:
	for p in 2:
		_start()
		for i in Logic.NEED:
			eq(g.result(), {})
			g._hit(1 - p, Vector2.RIGHT)
			_run(Logic.SAFE_SECONDS + 0.1)
		_wait_for("konec")
		eq(g.result(), {winner = p})


func test_more_hits_win_on_time_and_draw() -> void:
	_start()
	g._hit(0, Vector2.LEFT)
	_wait_for("konec")
	eq(g.result(), {winner = 1})
	for step: float in [DT, 0.6, 6.0]:
		_new(3)
		var time := 0.0
		while g.result().is_empty() and time < 200.0:
			g.tick(step)
			time += step
		eq(g.result(), {winner = -1})
		ok(time < 70.0, "trvalo %.1f s" % time)


func test_nonsense_early_input_and_pause() -> void:
	_new()
	g.handle_input(0, {hold = true})
	_run(0.5)
	eq(_pc().aim[0], null, "před startem se nenapřahuje")
	for data: Dictionary in [{x = NAN, y = INF}, {hold = 3}, {hold = "ano", x = []}, {calm = null}, {x = 900.0}]:
		g.handle_input(1, data)
	_wait_for("hra")
	g.handle_input(0, {hold = false})
	eq(_pc().thrown, [0, 0])
	g.handle_input(0, {hold = true})
	_run(0.4)
	g.handle_input(0, {calm = true})
	_run(0.1)
	eq(_pc().thrown, [0, 0], "návrat z pauzy nehází")
	eq(_pc().aim[0], null)
	ok(_pc().pos[1].is_finite())


func test_handicap_makes_faster() -> void:
	var walk := func(help: float) -> float:
		_start(1, [help, 0.0] as Array[float])
		_put(Vector2(-6, -0.9), Vector2(6, 3))
		g.handle_input(0, {x = 0.0, y = 1.0})
		_run(0.5)
		return _pc().pos[0].y
	ok(walk.call(0.1) + 0.9 > (walk.call(0.0) + 0.9) * 1.05)


func test_phone_gets_only_what_it_shows() -> void:
	_start()
	var v := g.view_for(0)
	for key in ["phase", "scores", "snow", "charge", "gather", "hits"]:
		ok(v.has(key), key)
	for key in ["pos", "balls", "blocks", "aim"]:
		ok(not v.has(key), "%s telefon nepotřebuje" % key)


# --- Vyváženost ---

func _match(skills: Array, seed: int) -> Dictionary:
	_new(seed)
	var bots := [KoulovackaBot.new(0, skills[0], seed), KoulovackaBot.new(1, skills[1], seed + 1000)]
	var time := 0.0
	var step := 0
	while g.result().is_empty():
		step += 1
		if step % 3 == 0:
			var v := _pc()
			for i in 2:
				var b: KoulovackaBot = bots[(i + seed) % 2]
				for data: Dictionary in b.play(v):
					g.handle_input(b.me, data)
		g.tick(1.0 / 30.0)
		time += 1.0 / 30.0
	var v := _pc()
	return {winner = g.result().winner, time = time, scores = v.scores, thrown = v.thrown[0] + v.thrown[1], left = v.blocks.count(0)}


func _matches(skills: Array, count: int) -> Dictionary:
	var out := {wins = [0, 0, 0], times = [], hits = 0.0, thrown = 0.0, broken = 0.0}
	for seed in count:
		var m := _match(skills, seed)
		out.wins[m.winner if m.winner >= 0 else 2] += 1
		out.times.append(snappedf(m.time, 0.1))
		out.hits += (m.scores[0] + m.scores[1]) / float(count)
		out.thrown += m.thrown / float(count)
		out.broken += m.left / float(count)
	out.times.sort()
	out.times = [out.times[count / 10], out.times[count / 2], out.times[count * 9 / 10]]
	return out


func test_better_player_usually_wins_and_sides_are_equal() -> void:
	var same := _matches([0.6, 0.6], 50)
	var left := _matches([0.85, 0.35], 30)
	var right := _matches([0.35, 0.85], 30)
	print("     koulovačka stejní: ", same)
	print("     lepší vlevo: ", left)
	print("     lepší vpravo: ", right)
	ok(mini(same.wins[0], same.wins[1]) >= 13, "strany jsou rovné: %s" % [same.wins])
	ok(left.wins[0] >= 20 and right.wins[1] >= 20, "lepší hráč většinou vyhraje")
	ok(same.wins[2] <= 13, "remíz není moc: %d" % same.wins[2])
	ok(same.times[1] > 28.0 and same.times[1] < 60.0, "zápas trvá %.0f s" % same.times[1])
	ok(same.hits > 4.0, "zásahů %.1f" % same.hits)
	ok(same.broken > 2.0, "barikády se rozpadají: %.1f" % same.broken)


# --- Scéna a telefon ---

func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_start()
	_put(Vector2(-5, 1), Vector2(5, -1))
	g._blocks[0] = 0
	g._blocks[1] = 1
	g._snow[0] = 1
	g._hits[1] = 2
	g.handle_input(1, {hold = true})
	_run(0.4)
	_put(Vector2(-5, 1), Vector2(5, -1))
	g._throw_to(0, Vector2(6, 3))
	var s: SceneScreen = MinigameRegistry.pc_screen("koulovacka")
	tree.root.add_child(s)
	var before := s.world.get_child_count()
	s.show_view(_pc())
	s._process(DT)
	eq(s._shake, 0.0, "staré zásahy se nepřehrávají")
	eq(range(3).map(func(i: int) -> int: return s._walls[i].nodes.find_custom(func(n: Node3D) -> bool: return n.visible)), [0, 1, 2])
	ok(s.pawns[0].position.distance_to(Vector3(-5, 0, 1)) < 0.05)
	eq(s._balls.size(), 1)
	ok(s._marks[1].visible and not s._marks[0].visible, "terč má jen ten, kdo napřahuje")
	_run(1.5)
	s.show_view(_pc())
	eq(s._balls.size(), 0, "koule dopadla a zmizela")
	ok(s.world.get_child_count() >= before)
	s.queue_free()
	await tree.process_frame


func test_phone_holds_and_releases() -> void:
	_start()
	var s: PadGame = MinigameRegistry.phone_screen("koulovacka")
	var sent := []
	s.input.connect(func(d: Dictionary) -> void: sent.append(d))
	tree.root.add_child(s)
	s.show_view(g.view_for(0).merged({me = 0}))
	eq(s.button.text, "HOD")
	s.button.pressed_down.emit()
	eq(sent[-1], {hold = true})
	s.button.released.emit(0.4)
	eq(sent[-1], {hold = false})
	s.button.released.emit(0.0)
	eq(sent[-1], {calm = true}, "nová obrazovka nehází")
	g._snow[0] = 0
	s.show_view(g.view_for(0).merged({me = 0}))
	eq(s.button.text, "SNÍH!")
	s.queue_free()
	await tree.process_frame
