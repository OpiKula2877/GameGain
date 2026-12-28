extends TestCase

const Logic := preload("res://minihry/voziky/logic.gd")
const DT := 1.0 / 60.0

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1, handicap: Array[float] = [0.0, 0.0]) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng, handicap = handicap})


## Rozehraná hra na prázdném parkovišti: bez mincí, prasátka i auta.
func _start(seed := 1, handicap: Array[float] = [0.0, 0.0]) -> void:
	_new(seed, handicap)
	_wait_for("hra")
	g.coins.lying.clear()
	g.coins.closed = true
	g.car.wait = 999.0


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
	for p in 2:
		g._carts[p].pos = [a, b][p]
		g._carts[p].vel = Vector2.ZERO
		g._safe[p] = 0.0


func _run_until_hit() -> void:
	for i in 180:
		if _pc().hits != [0, 0]:
			return
		g.tick(DT)


func _worth() -> int:
	var sum := 0
	for c: Dictionary in _pc().coins.values():
		sum += c.worth
	return sum


# --- Jízda ---

func test_cart_turns_gradually_and_drifts() -> void:
	_start()
	_put(Vector2(-5, 0), Vector2(5, 3))
	g._heading[0] = 0.0
	g.handle_input(0, {x = 1.0, y = 0.0})
	_run(1.0)
	ok(_pc().vel[0].x > 3.5, "rozjede se")
	g.handle_input(0, {x = 0.0, y = 1.0})
	_run(0.12)
	var v: Vector2 = _pc().vel[0]
	ok(v.x > 1.5, "vozík se smýká dál: %s" % v)
	_run(0.9)
	ok(_pc().vel[0].y > 2.5 and absf(_pc().vel[0].x) < 1.0, "a pak se srovná")


func test_released_stick_stops() -> void:
	_start()
	g.handle_input(0, {x = 1.0, y = 0.0})
	_run(0.6)
	g.handle_input(0, {x = 0.0, y = 0.0, live = true})
	_run(2.0)
	ok(_pc().vel[0].length() < 0.2)


func test_burst_has_a_cooldown() -> void:
	_start()
	_put(Vector2(-5, 0), Vector2(5, 3))
	g._heading[0] = 0.0
	g.handle_input(0, {push = true})
	_run(0.05)
	ok(_pc().vel[0].x > 4.0, "nápor vystřelí dopředu")
	ok(g.view_for(0).charge < 0.2)
	g.handle_input(0, {push = true})
	eq(_pc().bursts, [1, 0])
	_run(Logic.BURST_REST)
	ok(g.view_for(0).charge >= 1.0)
	g.handle_input(0, {push = true})
	eq(_pc().bursts, [2, 0])


# --- Mince ---

func test_driving_over_a_coin_takes_it() -> void:
	_start()
	_put(Vector2(-5, 0), Vector2(5, 3))
	g.coins.add(Vector2(-3.5, 0), 1)
	g.coins.add(Vector2(-2.5, 0), 5)
	g.handle_input(0, {x = 1.0, y = 0.0})
	_run(1.0)
	eq(_pc().scores, [6, 0])
	eq(_pc().coins.size(), 0)


func test_both_on_one_coin_is_decided_fairly() -> void:
	var got := [0, 0]
	for seed in 40:
		_start(seed)
		_put(Vector2(-0.8, 2), Vector2(0.8, 2))
		g.coins.add(Vector2(0, 2), 1)
		g.tick(DT * 1.01)
		for p in 2:
			got[p] += _pc().scores[p]
	eq(got[0] + got[1], 40)
	ok(mini(got[0], got[1]) >= 8, "nikdo nemá přednost: %s" % [got])


func test_coins_come_in_mirrored_pairs_and_never_in_a_post() -> void:
	for seed in 12:
		_new(seed)
		_wait_for("hra")
		_put(Vector2(-7, 3.4), Vector2(7, 3.4))
		_run(6.0)
		var spots: Array = _pc().coins.values().filter(func(c: Dictionary) -> bool: return c.worth == 1).map(func(c: Dictionary) -> Vector2: return c.pos)
		ok(spots.size() >= 8)
		for at: Vector2 in spots:
			ok(spots.any(func(o: Vector2) -> bool: return o.distance_to(Vector2(-at.x, at.y)) < 0.01), "každá mince má dvojče na druhé půlce")
			for post in Logic.POSTS:
				ok(at.distance_to(post) > Logic.POST_RADIUS + 0.3)
		if failures.size() > 3:
			return


func test_piggy_bank_comes_to_the_middle_line() -> void:
	_new(2)
	_wait_for("hra")
	g.car.wait = 999.0
	_put(Vector2(-7, 3.4), Vector2(7, 3.4))
	_run(VozikyCoins.PIG_FIRST + 0.3)
	var pigs: Array = _pc().coins.values().filter(func(c: Dictionary) -> bool: return c.worth == VozikyCoins.PIG)
	eq(pigs.size(), 1)
	eq(pigs[0].pos.x, 0.0, "oba k němu mají stejně daleko")


# --- Srážky ---

func test_ramming_knocks_coins_out_and_nothing_gets_lost() -> void:
	for burst in [false, true]:
		_start()
		_put(Vector2(-3, 0), Vector2(0.5, 0))
		g._heading[0] = 0.0
		g._rounds.scores = [3, 10] as Array[int]
		g.handle_input(0, {x = 1.0, y = 0.0})
		_run(0.25)
		if burst:
			g.handle_input(0, {push = true})
		_run_until_hit()
		var v := _pc()
		eq(v.scores[0], 3, "kdo narazil, ten nic neztratí")
		eq(v.scores[1], 10 - (Logic.SPILL_BURST if burst else Logic.SPILL), "nápor vyklepne víc" if burst else "")
		eq(v.hits, [0, 1])
		eq(_worth(), 10 - v.scores[1], "co vypadlo, leží na zemi")


func test_head_on_costs_both() -> void:
	_start()
	_put(Vector2(-2.5, 0), Vector2(2.5, 0))
	g._heading = [0.0, PI] as Array[float]
	g._rounds.scores = [8, 8] as Array[int]
	for p in 2:
		g.handle_input(p, {x = 1.0 - 2.0 * p, y = 0.0, push = true})
	_run(0.7)
	eq(_pc().hits, [1, 1])
	ok(_pc().scores[0] < 8 and _pc().scores[0] == _pc().scores[1], "čelní srážka je spravedlivá: %s" % [_pc().scores])


func test_empty_cart_has_nothing_to_lose_and_there_is_a_break() -> void:
	_start()
	_put(Vector2(0, 0), Vector2(3, 0))
	g._spill(0, 4, Vector2.RIGHT)
	eq(_pc().scores, [0, 0])
	eq(_worth(), 0)
	g._rounds.scores = [9, 0] as Array[int]
	g._safe[0] = 0.0
	g._spill(0, 4, Vector2.RIGHT)
	g._spill(0, 4, Vector2.RIGHT)
	eq(_pc().scores[0], 5, "hned po ráně se podruhé nesype")


func test_burst_into_a_wall_costs_a_coin() -> void:
	for burst in [true, false]:
		_start()
		_put(Vector2(2.0, 0), Vector2(-5, 0))
		g._heading[0] = 0.0
		g._rounds.scores = [4, 0] as Array[int]
		g.handle_input(0, {x = 1.0, y = 0.0})
		_run(0.7)
		g.handle_input(0, {push = burst})
		_run(0.8)
		eq(_pc().scores[0], 3 if burst else 4, "do zdi: nápor %s" % burst)


func test_spilled_coins_stay_on_the_parking_lot() -> void:
	for seed in 10:
		_start(seed)
		_put(Vector2(7.0, 3.6), Vector2(-5, 0))
		g._rounds.scores = [20, 0] as Array[int]
		g._spill(0, 20, Vector2.RIGHT)
		_run(0.1)
		eq(_worth(), 20)
		for c: Dictionary in _pc().coins.values():
			ok(absf(c.pos.x) <= Logic.FIELD.x / 2.0 - 0.3 and absf(c.pos.y) <= Logic.FIELD.y / 2.0 - 0.3, "mince vyletěla ven: %s" % c.pos)


# --- Auto ---

func test_car_warns_first_and_then_scatters_coins() -> void:
	_start()
	_put(Vector2(0, 0), Vector2(4, 0))
	g._rounds.scores = [10, 10] as Array[int]
	g.car.wait = VozikyCar.WARNING + 0.1
	_run(0.2)
	ok(_pc().car.warning > 0.0, "napřed varuje")
	eq(_pc().hits, [0, 0])
	_run_until_hit()
	eq(_pc().hits, [1, 0], "kdo stál v pruhu, dostal")
	eq(_pc().scores, [10 - Logic.SPILL_CAR, 10])
	_run(2.0)
	ok(not _pc().car.driving, "a odjede")


# --- Výsledek ---

func test_more_coins_win_and_draw() -> void:
	for spec: Array in [[[5, 3], 0], [[3, 5], 1], [[4, 4], -1]]:
		_start()
		g._rounds.scores.assign(spec[0])
		_wait_for("ukaz")
		eq(g.result(), {}, "napřed ukázka")
		_wait_for("konec")
		eq(g.result(), {winner = spec[1]})


func test_ends_without_a_touch() -> void:
	for step: float in [DT, 0.6, 6.0]:
		_new(3)
		var time := 0.0
		while g.result().is_empty() and time < 200.0:
			g.tick(step)
			time += step
		eq(g.result(), {winner = -1})
		ok(time < 60.0, "trvalo %.1f s" % time)


func test_nonsense_and_early_input() -> void:
	_new()
	for p in 2:
		g.handle_input(p, {push = true, x = 1.0, y = 0.0})
	_run(1.0)
	eq(_pc().bursts, [0, 0], "před startem se nestrká")
	var at: Vector2 = _pc().pos[0]
	for data: Dictionary in [{x = NAN, y = INF}, {push = 3}, {push = "ano", x = []}, {x = 900.0, y = null}, {}]:
		g.handle_input(0, data)
	_run(0.5)
	eq(_pc().pos[0], at)
	_wait_for("hra")
	_run(1.0)
	ok(_pc().pos[0].is_finite())
	ok(_pc().vel[0].length() < 9.0)


func test_carts_stay_inside_and_out_of_posts() -> void:
	for seed in 6:
		_new(seed)
		for i in 900:
			if i % 12 == 0:
				for p in 2:
					var way := Vector2.from_angle(rng.randf() * TAU)
					g.handle_input(p, {x = way.x, y = way.y, push = rng.randf() < 0.2, live = true})
			g.tick(0.15 if i % 40 == 0 else DT * 2.0)
			for p in 2:
				var at: Vector2 = _pc().pos[p]
				ok(absf(at.x) <= Logic.FIELD.x / 2.0 and absf(at.y) <= Logic.FIELD.y / 2.0, "utekl")
				for post in Logic.POSTS:
					ok(at.distance_to(post) > Logic.POST_RADIUS + Logic.RADIUS - 0.35, "stojí ve sloupku")
		if failures.size() > 3:
			return


func test_handicap_makes_faster() -> void:
	var drive := func(help: float) -> float:
		_start(1, [help, 0.0] as Array[float])
		_put(Vector2(-6, 0), Vector2(6, 3))
		g._heading[0] = 0.0
		g.handle_input(0, {x = 1.0, y = 0.0})
		_run(1.2)
		return _pc().pos[0].x + 6.0
	ok(drive.call(0.1) > drive.call(0.0) * 1.05)


func test_phone_gets_only_what_it_shows() -> void:
	_start()
	var v := g.view_for(0)
	for key in ["phase", "scores", "charge", "hits"]:
		ok(v.has(key), key)
	for key in ["pos", "coins", "car", "vel"]:
		ok(not v.has(key), "%s telefon nepotřebuje" % key)


# --- Vyváženost ---

func _match(skills: Array, seed: int) -> Dictionary:
	_new(seed)
	var bots := [VozikyBot.new(0, skills[0], seed), VozikyBot.new(1, skills[1], seed + 1000)]
	while g.result().is_empty():
		var v := _pc()
		for i in 2:
			var b: VozikyBot = bots[(i + seed) % 2]
			var data := b.play(v, 1.0 / 30.0)
			if not data.is_empty():
				g.handle_input(b.me, data)
		g.tick(1.0 / 30.0)
	var v := _pc()
	return {winner = g.result().winner, scores = v.scores, hits = v.hits}


func _matches(skills: Array, count: int) -> Dictionary:
	var out := {wins = [0, 0, 0], coins = [0.0, 0.0], hits = 0.0}
	for seed in count:
		var m := _match(skills, seed)
		out.wins[m.winner if m.winner >= 0 else 2] += 1
		out.hits += (m.hits[0] + m.hits[1]) / float(count)
		for p in 2:
			out.coins[p] += m.scores[p] / float(count)
	return out


func test_better_player_usually_wins_and_sides_are_equal() -> void:
	var same := _matches([0.6, 0.6], 60)
	var left := _matches([0.85, 0.4], 30)
	var right := _matches([0.4, 0.85], 30)
	print("     vozíky stejní: ", same)
	print("     lepší vlevo: ", left)
	print("     lepší vpravo: ", right)
	ok(mini(same.wins[0], same.wins[1]) >= 18, "strany jsou rovné: %s" % [same.wins])
	ok(left.wins[0] >= 21 and right.wins[1] >= 21, "lepší hráč většinou vyhraje")
	ok(same.wins[2] <= 10, "remíz není moc: %d" % same.wins[2])
	ok(same.coins[0] > 7.0, "mincí je dost: %.1f" % same.coins[0])
	ok(same.hits > 2.5, "vozíky do sebe narážejí: %.1f" % same.hits)


# --- Scéna a telefon ---

func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_start()
	_put(Vector2(-5, 1), Vector2(5, -1))
	g._rounds.scores = [7, 0] as Array[int]
	g._hits = [2, 1] as Array[int]
	g._bursts = [3, 3] as Array[int]
	g.coins.add(Vector2(1, 1), 1)
	g.coins.add(Vector2(0, -2), 5)
	var s: SceneScreen = MinigameRegistry.pc_screen("voziky")
	tree.root.add_child(s)
	s.show_view(_pc())
	s._process(DT)
	eq(s._shake, 0.0, "staré rány se nepřehrávají")
	ok(s._carts[0].position.distance_to(Vector3(-5, 0, 1)) < 0.1)
	eq(s._carts[0].shown_coins(), 7, "v košíku je tolik mincí, kolik má hráč bodů")
	eq(s._carts[1].shown_coins(), 0)
	eq(s._coins.size(), 2)
	g.coins.lying.clear()
	s.show_view(_pc())
	eq(s._coins.size(), 0, "sebrané mince zmizí")
	s.queue_free()
	await tree.process_frame


func test_phone_pushes_only_on_a_real_press() -> void:
	_start()
	var s: PadGame = MinigameRegistry.phone_screen("voziky")
	var sent := []
	s.input.connect(func(d: Dictionary) -> void: sent.append(d))
	tree.root.add_child(s)
	s.show_view(g.view_for(0).merged({me = 0}))
	ok(sent.all(func(d: Dictionary) -> bool: return not d.has("push")), "nová obrazovka nestrká: %s" % [sent])
	s.button.pressed_down.emit()
	eq(sent[-1], {push = true})
	s.queue_free()
	await tree.process_frame
