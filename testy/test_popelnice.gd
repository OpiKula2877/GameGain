extends TestCase

const Logic := preload("res://minihry/popelnice/logic.gd")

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


## Hod přesně tam, kde bude kontejner, až pytel dopadne.
func _aim(player: int, miss := Vector2.ZERO) -> Dictionary:
	var to: Vector2 = g._bin_at(g._time + Logic.FLIGHT) + miss
	return {x = (to.x - Logic.BALCONY[player]) / Logic.REACH, y = -to.y / Logic.REACH}


func test_hit_scores_after_the_flight() -> void:
	_new()
	_run(Logic.READY + 0.1)
	g.handle_input(0, _aim(0))
	eq(_pc().bags.size(), 1)
	_run(0.4)
	eq(_pc().scores, [0, 0], "pytel ještě letí")
	_run(Logic.FLIGHT)
	eq(_pc().scores, [1, 0])
	ok(_pc().bags[0].hit)


func test_miss_stays_on_the_grass() -> void:
	_new()
	_run(Logic.READY + 0.1)
	g.handle_input(1, _aim(1, Vector2(2.5, 0)))
	_run(1.3)
	eq(_pc().scores, [0, 0])
	ok(not _pc().bags[0].hit)


func test_throws_have_a_pause_between() -> void:
	_new()
	_run(Logic.READY + 0.1)
	for i in 5:
		g.handle_input(0, _aim(0))
	eq(_pc().bags.size(), 1)
	_run(Logic.RELOAD + 0.05)
	g.handle_input(0, _aim(0))
	eq(_pc().bags.size(), 2)


func test_flick_down_is_not_a_throw() -> void:
	_new()
	_run(Logic.READY + 0.1)
	g.handle_input(0, {x = 0.0, y = 2.0})
	g.handle_input(0, {})
	g.handle_input(0, {x = INF, y = NAN})
	eq(_pc().bags.size(), 0)


func test_no_throwing_before_the_start() -> void:
	_new()
	_run(1.0)
	g.handle_input(0, {x = 0.0, y = -2.0})
	eq(_pc().bags.size(), 0)


func test_throws_and_hits_are_counted() -> void:
	_new()
	_run(Logic.READY + 0.1)
	g.handle_input(1, _aim(1))
	ok(g.view_for(1).reload[1] > 0.4 and g.view_for(1).reload[0] == 0.0)
	_run(1.2)
	g.handle_input(1, _aim(1, Vector2(0, 4)))
	_run(1.2)
	eq([_pc().throws, _pc().hits], [[0, 2], [0, 1]])


func test_bag_in_the_air_at_the_end_does_not_count() -> void:
	_new()
	_run(Logic.READY + Logic.SECONDS - 0.4)
	g.handle_input(0, _aim(0))
	_run(4.0)
	eq(g.result(), {winner = -1})


func test_handicap_widens_the_bin() -> void:
	_new(4, [0.1, 0.0] as Array[float])
	_run(Logic.READY + 0.1)
	var edge := Vector2(Logic.RADIUS * 1.05, 0)
	g.handle_input(0, _aim(0, edge))
	g.handle_input(1, _aim(1, edge))
	_run(1.2)
	eq(_pc().scores, [1, 0])


func test_phone_does_not_know_where_the_bin_is() -> void:
	_new()
	ok(not g.view_for(0).has("bin") and not g.view_for(0).has("bags"))


# --- Vyvážení ---

## Hod člověka: sílu a směr trefí jen přibližně a jízdu kontejneru odhaduje podle oka.
func _human(player: int, blur: float, random: RandomNumberGenerator) -> void:
	var now: Vector2 = g._bin_at(g._time)
	var way: Vector2 = (now - g._bin_at(g._time - 0.2)) / 0.2
	var guess := now + way * Logic.FLIGHT * random.randfn(0.9, 0.3)
	var flick := Vector2(guess.x - Logic.BALCONY[player], guess.y) / Logic.REACH
	flick = flick.rotated(random.randfn(0.0, blur * 0.7)) * random.randfn(1.0, blur)
	g.handle_input(player, {x = flick.x, y = -flick.y})


func _match(seed: int, blurs: Array) -> void:
	_new(seed)
	var random := RandomNumberGenerator.new()
	random.seed = seed + 300
	var wait := [0.5, 0.5]
	while g.result().is_empty():
		g.tick(1.0 / 30.0)
		for p in 2:
			wait[p] -= 1.0 / 30.0
			if g._time > 0.0 and wait[p] <= 0.0:
				_human(p, blurs[p], random)
				wait[p] = random.randf_range(0.9, 1.6)


func test_better_player_wins() -> void:
	var even := [0, 0, 0]
	var better := 0
	var hits := 0.0
	var throws := 0.0
	for seed in 60:
		_match(seed, [0.13, 0.13])
		even[g.result().winner] += 1
		hits += _pc().hits[0] + _pc().hits[1]
		throws += _pc().throws[0] + _pc().throws[1]
		var good := seed % 2
		_match(seed + 100, [0.08, 0.2] if good == 0 else [0.2, 0.08])
		better += int(g.result().winner == good)
	print("     popelnice: vyrovnaní %s (0, 1, remíza), hodů na hráče %.1f, trefených %d %%, lepší vyhrál %d ze 60"
			% [even, throws / 120.0, 100.0 * hits / throws, better])
	ok(mini(even[0], even[1]) >= 17, "strany jsou rovné: %s" % [even])
	ok(even[2] <= 14)
	ok(better >= 42)
	ok(hits / throws > 0.28 and hits / throws < 0.55, "trefí se tak každý třetí hod")


func test_reasonable_flicks_reach_the_whole_yard() -> void:
	for seed in 20:
		_new(seed)
		for i in 80:
			var at: Vector2 = g._bin_at(i * 0.4)
			for p in 2:
				var flick := Vector2((at.x - Logic.BALCONY[p]) / Logic.REACH, at.y / Logic.REACH)
				ok(flick.length() > 0.8 and flick.length() < 4.5, "švih %f" % flick.length())


func test_last_seconds_count_double() -> void:
	_new()
	_run(Logic.READY + Logic.SECONDS - 6.0)
	ok(_pc().double)
	g.handle_input(0, _aim(0))
	_run(1.3)
	eq(_pc().scores, [2, 0])


func test_result() -> void:
	_new()
	_run(Logic.READY + 0.1)
	g._scores.assign([4, 3])
	_run(Logic.READY + Logic.SECONDS + Logic.SHOW_SECONDS + 0.2)
	eq(g.result(), {winner = 0})
	_new()
	_run(Logic.READY + Logic.SECONDS + Logic.SHOW_SECONDS + 0.2)
	eq(g.result(), {winner = -1})


# --- Scéna a telefon ---

func _screen() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("popelnice")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	return s


func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_new()
	_run(Logic.READY + 5.0)
	g.handle_input(0, _aim(0, Vector2(4, 0)))
	_run(1.2)
	g._hits.assign([3, 1])
	g._scores.assign([3, 1])
	var s := await _screen()
	eq(s._cart.pile_size(), 4, "trefené pytle leží v kontejneru")
	eq(s._bags.size(), 1)
	eq(s._shake, 0.0)
	eq(s.world.find_children("*", "GPUParticles3D", false, false).size(), 0, "starý dopad se neopakuje")
	ok(s._eye_from.distance_to(s.EYE) < 0.01, "kamera je rovnou nad dvorem")
	s.queue_free()


func test_scene_puts_the_bin_and_bags_where_the_rules_have_them() -> void:
	_new()
	_run(Logic.READY + 2.0)
	var s := await _screen()
	g.handle_input(1, _aim(1))
	_run(0.5)
	s.show_view(_pc())
	await tree.process_frame
	var bin: Vector2 = _pc().bin
	ok(s._cart.position.distance_to(Vector3(bin.x, 0, -bin.y)) < 0.01)
	eq(s._bags.size(), 1)
	ok(s._bags.values()[0].node.position.y > 2.0, "pytel letí")
	_run(0.5)
	s.show_view(_pc())
	eq([s._cart.pile_size(), s._bags.values()[0].node.visible], [1, false], "zásah zmizí v kontejneru")
	_run(2.0)
	s.show_view(_pc())
	eq(s._bags.size(), 0)
	s.queue_free()


func test_winner_celebrates_standing() -> void:
	_new()
	_run(Logic.READY + 5.0)
	g._time = Logic.SECONDS
	g._over = 0.1
	g._scores.assign([2, 6])
	var s := await _screen()
	ok(not s.pawns[1].down)
	eq(s.pawns[1]._pose, "nahoru")
	s.queue_free()


func test_phone_throws_only_with_a_bag_ready() -> void:
	_new()
	_run(Logic.READY + 0.5)
	var s: PhoneGame = MinigameRegistry.phone_screen("popelnice")
	var sent := []
	s.input.connect(func(d: Dictionary) -> void: sent.append(d))
	tree.root.add_child(s)
	s.show_view(g.view_for(1).merged({me = 1}))
	await tree.process_frame
	eq(sent, [], "postavený telefon sám nic nehází")
	s._area.flung.emit(Vector2(0.2, 1.5))
	s._area.flung.emit(Vector2(0.3, -0.1))
	eq(sent, [], "dolů ani slabě se nehází")
	s._area.flung.emit(Vector2(0.5, -2.0))
	eq(sent, [{x = 0.5, y = -2.0}])
	g.handle_input(1, sent[0])
	s.show_view(g.view_for(1).merged({me = 1}))
	s._area._flight = 1.0
	s._area.flung.emit(Vector2(0.5, -2.0))
	eq(sent.size(), 1, "další pytel ještě není")
	s.queue_free()
