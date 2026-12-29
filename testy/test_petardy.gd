extends TestCase

const Logic := preload("res://minihry/petardy/logic.gd")
const Cellar := preload("res://minihry/petardy/cellar.gd")
const Walker := preload("res://minihry/petardy/walker.gd")
const Bot := preload("res://minihry/petardy/bot.gd")
const DT := 1.0 / 30.0

var g: Logic
var rng := RandomNumberGenerator.new()


func _new(seed := 1, handicap: Array[float] = [0.0, 0.0]) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng, handicap = handicap})


## Hra už běží a sklep je bez beden.
func _empty(handicap: Array[float] = [0.0, 0.0]) -> void:
	_new(1, handicap)
	for y in Cellar.SIZE.y:
		for x in Cellar.SIZE.x:
			var odd := x % 2 == 1 and y % 2 == 1
			g._cellar.set_at(Vector2i(x, y), Cellar.PILLAR if odd else Cellar.FLOOR)
	g._cellar.loot.clear()
	_wait(3.1)


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _wait(seconds: float) -> void:
	for i in roundi(seconds / DT):
		g.tick(DT)


func _stand(player: int, x: int, y: int) -> void:
	g._walkers[player].pos = Vector2(x, y)


func _steer(player: int, x: float, y: float) -> void:
	g.handle_input(player, {x = x, y = y, live = true})


# --- Sklep ---

func test_cellar_is_the_same_for_both() -> void:
	for seed in 60:
		rng.seed = seed
		var c := Cellar.new(rng)
		var crates := 0
		for y in Cellar.SIZE.y:
			for x in Cellar.SIZE.x:
				var cell := Vector2i(x, y)
				eq(c.at(cell), c.at(Cellar.mirror(cell)), "seed %d %s" % [seed, cell])
				eq(c.loot.get(cell), c.loot.get(Cellar.mirror(cell)))
				crates += int(c.at(cell) == Cellar.CRATE)
				if c.loot.has(cell):
					eq(c.at(cell), Cellar.CRATE)
		eq(crates, Cellar.CRATE_PAIRS * 2)
		eq(c.loot.size(), Cellar.LOOT.size() * 2)


func test_cellar_differs_between_games() -> void:
	rng.seed = 1
	var a := Cellar.new(rng)
	var b := Cellar.new(rng)
	ok(a.tiles() != b.tiles())


## Odkudkoli z výchozí kapsy se po položení petardy dá včas utéct.
func test_nobody_can_trap_themselves_at_the_start() -> void:
	for seed in 60:
		_new(seed)
		for player in 2:
			var room := _around(Cellar.start(player), {})
			ok(room.size() >= 5)
			for bomb: Vector2i in room:
				var flames := g._cellar.blast(bomb, 2)
				var paths := _around(bomb, {})
				var steps: Array = paths.keys().filter(func(c: Vector2i) -> bool: return not flames.has(c)) \
						.map(func(c: Vector2i) -> int: return paths[c])
				ok(not steps.is_empty() and steps.min() / Logic.SPEED < Logic.FUSE * 0.6, "seed %d petarda %s" % [seed, bomb])


func _around(from: Vector2i, _unused: Dictionary) -> Dictionary:
	var steps := {from: 0}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for way in Cellar.WAYS:
			if g._cellar.at(c + way) == Cellar.FLOOR and not steps.has(c + way):
				steps[c + way] = steps[c] + 1
				queue.append(c + way)
	return steps


# --- Chůze ---

func test_walking_early_or_late_still_turns_the_corner() -> void:
	# Hráč míří dolů a stojí kousek vedle křižovatky (2, 0), pod ním je sloup.
	for off in [-0.45, -0.3, -0.1, 0.1, 0.3, 0.45]:
		_empty()
		g._walkers[0].pos = Vector2(2.0 + off, 0)
		_steer(0, 0.0, 1.0)
		_wait(1.0)
		eq(g._walkers[0].cell().x, 2, "vybočení %s" % off)
		ok(g._walkers[0].pos.y > 1.8, "vybočení %s došlo jen na %s" % [off, g._walkers[0].pos])


func test_walking_never_enters_a_wall() -> void:
	_new(3)
	_wait(3.1)
	for i in 3000:
		if i % 7 == 0:
			var way := Vector2.from_angle(rng.randf() * TAU)
			_steer(0, way.x, way.y)
		g.tick(DT)
		var pos := g._walkers[0].pos
		ok(g._cellar.at(g._walkers[0].cell()) == Cellar.FLOOR, "stojí ve zdi: %s" % pos)
		var off := (pos - pos.round()).abs()
		ok(minf(off.x, off.y) <= Walker.SLACK + 0.01, "řeže roh: %s" % pos)
		if failures.size() > 3:
			return


func test_speed_is_the_same_everywhere() -> void:
	_empty()
	_stand(0, 0, 0)
	_steer(0, 1.0, 0.0)
	_wait(1.0)
	ok(absf(g._walkers[0].pos.x - Logic.SPEED) < 0.12, "ušel %s" % g._walkers[0].pos)


# --- Petardy ---

func test_blast_is_a_cross_and_pillars_stop_it() -> void:
	_empty()
	var flames := g._cellar.blast(Vector2i(2, 2), 2)
	eq(flames.size(), 9)
	eq(g._cellar.blast(Vector2i(2, 1), 2).size(), 4, "vedle jsou sloupy, nahoře kraj")
	g._cellar.set_at(Vector2i(3, 2), Cellar.CRATE)
	flames = g._cellar.blast(Vector2i(2, 2), 3)
	ok(flames.has(Vector2i(3, 2)) and not flames.has(Vector2i(4, 2)), "bedna plamen zastaví")


func test_bomb_goes_off_after_the_fuse_and_opens_the_crate() -> void:
	_empty()
	_stand(0, 4, 4)
	g._cellar.set_at(Vector2i(6, 4), Cellar.CRATE)
	g._cellar.loot[Vector2i(6, 4)] = "boty"
	eq(_pc().drops, {}, "obsah bedny se neprozrazuje")
	g.handle_input(0, {put = true})
	eq(_pc().bombs.size(), 1)
	ok(_pc().danger.has(Vector2i(6, 4)))
	_stand(0, 0, 0)
	_wait(Logic.FUSE - 0.15)
	eq(_pc().booms, 0)
	_wait(0.3)
	eq(_pc().booms, 1)
	eq(g._cellar.at(Vector2i(6, 4)), Cellar.FLOOR)
	eq(_pc().drops, {Vector2i(6, 4): "boty"}, "plamen, který bednu otevřel, věc nespálí")
	_wait(0.6)
	eq(_pc().fire, {})
	_stand(0, 6, 4)
	_wait(0.1)
	eq(g.view_for(0).kit[0].boty, 1)
	eq(_pc().found, [1, 0])


func test_loot_stays_secret() -> void:
	_new()
	for who in [Minigame.PC, 0, 1]:
		ok(not g.view_for(who).has("loot"))
	eq(_pc().drops, {})


func test_chain_reaction() -> void:
	_empty()
	_stand(0, 2, 2)
	g.handle_input(0, {put = true})
	_wait(1.0)
	_stand(1, 4, 2)
	g.handle_input(1, {put = true})
	var danger: Dictionary = _pc().danger
	ok(danger[Vector2i(6, 2)] < 1.2, "ohrožení počítá s řetězem: %s" % danger[Vector2i(6, 2)])
	_stand(0, 0, 8)
	_stand(1, 12, 8)
	_wait(1.2)
	eq(_pc().booms, 2, "druhou odpálila první")


func test_own_bomb_hurts_and_then_there_is_a_pause() -> void:
	_empty()
	_stand(0, 2, 2)
	g.handle_input(0, {put = true})
	_wait(2.2)
	eq(_pc().scores, [2, 3])
	eq(_pc().hits, [1, 0])
	ok(_pc().stun[0] and _pc().safe[0])
	g.handle_input(0, {put = true})
	eq(_pc().bombs.size(), 0, "omráčený nic nepoloží")
	_wait(1.0)
	g.handle_input(0, {put = true})
	eq(_pc().bombs.size(), 1)


func test_only_as_many_bombs_as_the_player_has() -> void:
	_empty()
	_stand(0, 2, 2)
	g.handle_input(0, {put = true})
	ok(g.view_for(0).charge < 0.1)
	_stand(0, 2, 4)
	g.handle_input(0, {put = true})
	eq(_pc().bombs.size(), 1)
	g._kit[0].petarda = 2
	g.handle_input(0, {put = true})
	eq(_pc().bombs.size(), 2)


func test_bomb_blocks_the_way_but_not_the_one_standing_on_it() -> void:
	_empty()
	_stand(0, 2, 2)
	_stand(1, 6, 2)
	g.handle_input(0, {put = true})
	_steer(0, 1.0, 0.0)
	_steer(1, -1.0, 0.0)
	_wait(0.6)
	ok(g._walkers[0].pos.x > 3.5, "z petardy se dá odejít")
	_steer(0, 0.0, 0.0)
	_wait(0.8)
	ok(g._walkers[1].pos.x >= 2.95, "přes petardu se neprojde: %s" % g._walkers[1].pos)


# --- Konec ---

func test_each_player_can_win() -> void:
	for p in 2:
		_empty()
		_stand(p, 0, 0)
		for i in 3:
			eq(g.result(), {})
			_stand(1 - p, 6, 4)
			g.handle_input(1 - p, {put = true})
			_wait(4.6)
		eq(_pc().scores[1 - p], 0)
		_wait(4.0)
		eq(g.result(), {winner = p})


func test_both_out_at_once_is_a_draw() -> void:
	_empty()
	g._rounds.scores = [1, 1]
	_stand(0, 6, 4)
	_stand(1, 6, 4)
	g.handle_input(0, {put = true})
	_wait(2.2)
	eq(_pc().scores, [0, 0])
	_wait(4.0)
	eq(g.result(), {winner = -1})


func test_more_lives_win_when_time_runs_out() -> void:
	_empty()
	g._rounds.scores = [2, 3]
	_wait(1.0)
	g._collapse.clear()
	_wait(80.0)
	eq(g.result(), {winner = 1})


func test_ends_without_a_touch() -> void:
	for seed in 4:
		_new(seed)
		var time := 0.0
		while g.result().is_empty() and time < 100.0:
			g.tick(DT)
			time += DT
		ok(time <= 82.0, "trvalo %.1f s" % time)
		eq(g.result(), {winner = -1}, "trubky padají na oba stejně")


func test_pipes_shrink_the_cellar_and_push_the_player_out() -> void:
	_empty()
	_stand(0, 0, 0)
	_stand(1, 6, 4)
	_wait(Logic.COLLAPSE_FROM - 0.5)
	eq(_pc().falling, {})
	_wait(1.0)
	ok(_pc().falling.has(Vector2i(0, 0)) and _pc().falling.has(Vector2i(12, 8)), "stín padá na oba rohy")
	_wait(Logic.WARNING)
	eq(g._cellar.at(Vector2i(0, 0)), Cellar.PIPE)
	eq(_pc().hits, [1, 0])
	eq(g._cellar.at(g._walkers[0].cell()), Cellar.FLOOR, "hráč není ve zdi")
	_steer(0, 0.0, 0.0)
	_wait(26.0)
	for x in Cellar.SIZE.x:
		eq(g._cellar.at(Vector2i(x, 0)), Cellar.PIPE)
	eq(g._cellar.at(Vector2i(6, 4)), Cellar.FLOOR, "střed zůstane")


func test_nonsense_and_early_input() -> void:
	_new()
	g.handle_input(0, {put = true})
	g.handle_input(0, {x = NAN, y = INF})
	g.handle_input(1, {x = "a", put = "ano"})
	eq(_pc().bombs, {}, "před startem se nepokládá")
	_wait(3.1)
	g.handle_input(1, {put = 1})
	eq(_pc().bombs, {})
	g.handle_input(1, {x = 900.0, y = 0.0})
	_wait(1.0)
	ok(g._walkers[1].pos.is_finite())


func test_handicap_speeds_up_the_weaker_one() -> void:
	_empty([0.1, 0.0])
	for p in 2:
		_stand(p, 0, p * 2)
		_steer(p, 1.0, 0.0)
	_wait(1.5)
	var gone: Array = _pc().pos.map(func(v: Vector2) -> float: return v.x)
	ok(gone[0] > gone[1] * 1.07 and gone[0] < gone[1] * 1.13, "ušli %s" % [gone])


func test_big_delta_does_not_skip_the_game() -> void:
	_empty()
	_stand(0, 0, 0)
	_steer(0, 1.0, 0.0)
	g.tick(1.0)
	ok(absf(_pc().pos[0].x - Logic.SPEED) < 0.15)


# --- Vyvážení ---

func _match(seed: int, skills: Array) -> Dictionary:
	_new(seed)
	var random := RandomNumberGenerator.new()
	random.seed = seed + 1000
	var bots := [Bot.new(0, skills[0]), Bot.new(1, skills[1])]
	for b: MinigameBot in bots:
		b._rng = random
	var time := 0.0
	var first := -1.0
	var step := 0
	while g.result().is_empty() and time < 100.0:
		step += 1
		if step % 2 == 0:
			var v := _pc()
			v.charge_of = [g._charge(0), g._charge(1)]
			for p in 2:
				for data: Dictionary in bots[p].play(v, DT * 2.0):
					g.handle_input(p, data)
		g.tick(DT)
		if g._rounds.playing():
			time += DT
		if first < 0.0 and g._hits != [0, 0]:
			first = time
	return {winner = g.result().get("winner", -2), time = time, first = first}


func test_better_player_wins_and_the_game_lasts() -> void:
	var even := [0, 0, 0]
	var lengths: Array[float] = []
	for seed in 14:
		var m := _match(seed, [0.6, 0.6])
		even[m.winner] += 1
		lengths.append(m.time)
	lengths.sort()
	var better := 0
	for seed in 14:
		var good := seed % 2
		better += int(_match(seed + 100, [0.9, 0.35] if good == 0 else [0.35, 0.9]).winner == good)
	print("     petardy: vyrovnaní %s (0, 1, remíza), hra %.0f s, nejkratší %.0f, nejdelší %.0f, lepší vyhrál %d ze 14"
			% [even, lengths[7], lengths[0], lengths[13], better])
	ok(mini(even[0], even[1]) >= 2, "strany jsou rovné: %s" % [even])
	ok(better >= 9, "lepší vyhrál jen %d ze 14" % better)
	ok(lengths[0] > 12.0, "nejkratší hra trvá %.0f s" % lengths[0])


# --- Scéna a telefon ---

func _screen() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("petardy")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	return s


func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_empty()
	g._cellar.set_at(Vector2i(4, 0), Cellar.PIPE)
	g._drops = {Vector2i(6, 0): "boty"}
	_stand(0, 2, 2)
	_stand(1, 10, 4)
	g.handle_input(0, {put = true})
	_wait(2.2)
	g.handle_input(1, {put = true})
	var s := await _screen()
	ok(s.pawns[0].down and not s.pawns[1].down, "zasažený leží")
	eq(s._cellar._bombs.keys(), [Vector2i(10, 4)])
	eq(s._cellar._drops.keys(), [Vector2i(6, 0)])
	eq(s._cellar._things[Vector2i(4, 0)].get_meta("decor"), "petardy_trubka")
	eq(s._shake, 0.0, "staré rány obrazovkou netřesou")
	ok(s.pawns[1].position.distance_to(Vector3(4, 0, 0)) < 0.05, "figurka stojí rovnou na místě, nedojíždí ze startu")
	_wait(1.0)
	s.show_view(_pc())
	ok(not s.pawns[0].down)
	s.queue_free()


func test_scene_follows_a_blast() -> void:
	_empty()
	_stand(0, 0, 0)
	_stand(1, 4, 4)
	g._cellar.set_at(Vector2i(6, 4), Cellar.CRATE)
	g.handle_input(1, {put = true})
	var s := await _screen()
	eq(s._cellar._things[Vector2i(6, 4)].get_meta("decor") in ["petardy_bedna", "petardy_krabice"], true)
	_wait(2.1)
	for i in 2:
		s.show_view(_pc())
		await tree.process_frame
	eq(s._cellar._bombs, {})
	ok(not s._cellar._things.has(Vector2i(6, 4)), "bedna zmizela")
	ok(s._shake > 0.0 and s.pawns[1].down)
	s.queue_free()


func test_phone_puts_a_bomb_while_walking() -> void:
	_empty()
	var s: PadGame = MinigameRegistry.phone_screen("petardy")
	s.input.connect(func(d: Dictionary) -> void: g.handle_input(0, d))
	tree.root.add_child(s)
	s.size = Vector2(680, 320)
	s.show_view(g.view_for(0).merged({me = 0}))
	await tree.process_frame
	s.stick.moved.emit(Vector2.RIGHT)
	s.button.pressed_down.emit()
	eq(_pc().bombs.size(), 1)
	_wait(0.3)
	ok(_pc().vel[0].x > 2.0, "joystick při pokládání dál platí")
	s.show_view(g.view_for(0).merged({me = 0}))
	ok(s.button.charge < 0.5)
	s.queue_free()
	await tree.process_frame


func test_winner_hit_by_the_last_blast_stands_up() -> void:
	_empty()
	var s := await _screen()
	var end := _pc().merged({phase = "ukaz", scores = [1, 0], stun = [true, true]}, true)
	s.show_view(end)
	ok(not s.pawns[0].down, "vítěz slaví vestoje")
	ok(s.pawns[1].down, "poražený leží")
	s.queue_free()
