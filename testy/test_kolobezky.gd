extends TestCase

const Logic := preload("res://minihry/kolobezky/logic.gd")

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


## Chytrý jezdec: před překážkou přejede do pruhu, kde se dá projet, nebo skočí.
func _drive(player: int, look := 7.0) -> void:
	var v := _pc()
	for row: Dictionary in v.rows:
		var ahead: float = row.at - v.pos[player]
		if ahead <= 0.0 or ahead > look:
			continue
		var lane: int = v.lane[player]
		var what: String = row.lanes[lane]
		if what == "" or what == "plechovka":
			return
		if what in Logic.JUMPABLE:
			if ahead < 4.0 and v.air[player] <= 0.0:
				g.handle_input(player, {move = "nahoru"})
			return
		var best := -1
		for l in 3:
			if row.lanes[l] != "popelnice" and (best < 0 or absi(l - lane) < absi(best - lane)):
				best = l
		g.handle_input(player, {move = "vlevo" if best < lane else "vpravo"})
		return


func test_every_row_can_be_passed() -> void:
	for seed in 40:
		_new(seed)
		var before := [true, true, true]
		for row: Dictionary in _pc().rows:
			var free := [false, false, false]
			for l in 3:
				var reachable := false
				for k in range(maxi(0, l - 1), mini(2, l + 1) + 1):
					reachable = reachable or before[k]
				free[l] = reachable and row.lanes[l] != "popelnice"
			ok(free.has(true), "řada v %f nejde projet" % row.at)
			before = free


func test_same_street_for_both() -> void:
	_new()
	_run(12.0)
	eq(_pc().pos[0], _pc().pos[1], "bez zásahu jedou oba stejně")


func test_lanes_have_edges() -> void:
	_new()
	_run(Logic.READY + 0.1)
	for i in 4:
		g.handle_input(0, {move = "vlevo"})
	eq(_pc().lane[0], 0)
	for i in 5:
		g.handle_input(0, {move = "vpravo"})
	eq(_pc().lane[0], 2)


func test_crash_costs_distance() -> void:
	_new()
	var hits := 0
	for i in roundi((Logic.READY + Logic.SECONDS) * 60.0):
		_drive(0)
		g.tick(1.0 / 60.0)
		hits += 1 if _pc().crash[1] > 0.0 else 0
	ok(hits > 0, "bez řízení se naráží")
	ok(_pc().pos[0] > _pc().pos[1] * 1.2, "řízení se vyplatí: %s" % [_pc().pos])
	_run(Logic.SHOW_SECONDS + 0.1)
	eq(g.result(), {winner = 0})


func test_careful_rider_never_crashes() -> void:
	for seed in 12:
		_new(seed)
		for i in roundi((Logic.READY + Logic.SECONDS) * 60.0):
			_drive(0)
			g.tick(1.0 / 60.0)
			if _pc().crash[0] > 0.0:
				ok(false, "náraz v %f, semínko %d" % [_pc().pos[0], seed])
				break


func test_can_speeds_up() -> void:
	_new()
	var row := -1
	for i in _pc().rows.size():
		if row < 0 and _pc().rows[i].lanes.has("plechovka"):
			row = i
	g._lane[1] = _pc().rows[row].lanes.find("plechovka")
	g._meet(1, row)
	ok(_pc().boost[1] > 0.0)
	ok(_pc().taken[1].has(row) and not _pc().taken[0].has(row), "plechovka zmizí jen tomu, kdo ji sebral")
	ok(g._speed_limit(1) > g._speed_limit(0))
	eq(_pc().cans, [0, 1])


func test_street_does_not_start_early_and_ignores_nonsense() -> void:
	_new()
	_run(Logic.READY - 0.5)
	g.handle_input(0, {move = "vlevo"})
	eq(_pc().lane[0], 1, "před startem se nejede")
	_run(1.0)
	for x: Variant in ["dolu", 3, null, NAN, [], {a = 1}]:
		g.handle_input(0, {move = x})
	g.handle_input(0, {})
	eq([_pc().lane[0], _pc().air[0]], [1, 0.0])


func test_jump_clears_the_dog_but_not_the_bin() -> void:
	_new()
	_run(Logic.READY + 0.1)
	for what: String in ["pes", "kanal", "popelnice"]:
		g._rows[0] = {at = 1000.0, lanes = [what, what, what] as Array[String]}
		g._air[0] = 0.3
		g._crash[0] = 0.0
		g._meet(0, 0)
		eq(_pc().crash[0] > 0.0, what == "popelnice", what)
	eq([_pc().falls, _pc().hit], [[1, 0], ["popelnice", ""]])


func test_handicap_shortens_the_fall() -> void:
	_new(4, [0.1, 0.0] as Array[float])
	g._rows[0] = {at = 1000.0, lanes = ["popelnice", "popelnice", "popelnice"] as Array[String]}
	g._meet(0, 0)
	g._meet(1, 0)
	ok(is_equal_approx(_pc().crash[0], _pc().crash[1] * 0.8))


func test_phone_does_not_get_the_whole_street() -> void:
	_new()
	ok(not g.view_for(0).has("rows") and not g.view_for(0).has("taken"))


## Jezdec, který občas zaspí. skill 1 vidí všechno, 0.5 přehlédne každou druhou řadu.
func _clumsy(player: int, skill: float, random: RandomNumberGenerator, seen: Dictionary) -> void:
	var v := _pc()
	for i in v.rows.size():
		var ahead: float = v.rows[i].at - v.pos[player]
		if ahead > 0.0:
			if not seen.has(i):
				seen[i] = random.randf() < skill
			if seen[i]:
				_drive(player)
			return


func test_better_rider_wins_and_nobody_is_stuck() -> void:
	var better := 0
	var even := [0, 0, 0]
	var falls := 0
	for seed in 40:
		for pair: Array in [[0.95, 0.75], [0.85, 0.85]]:
			_new(seed)
			var random := RandomNumberGenerator.new()
			random.seed = seed
			var seen := [{}, {}]
			var good := seed % 2
			for i in roundi((Logic.READY + Logic.SECONDS + Logic.SHOW_SECONDS + 0.1) * 30.0):
				if i % 3 == 0:
					for p in 2:
						_clumsy(p, pair[0] if p == good else pair[1], random, seen[p])
				g.tick(1.0 / 30.0)
			if pair[0] == pair[1]:
				even[g.result().winner] += 1
				falls += _pc().falls[0] + _pc().falls[1]
			else:
				better += int(g.result().winner == good)
	print("     kolobezky: vyrovnaní %s (0, 1, remíza), pádů na hráče %.1f, lepší vyhrál %d ze 40" % [even, falls / 80.0, better])
	ok(better >= 30, "lepší vyhrál jen %d" % better)
	ok(mini(even[0], even[1]) >= 11, "strany jsou rovné: %s" % [even])
	ok(falls / 80.0 > 1.0 and falls / 80.0 < 9.0)


func test_untouched_game_ends_as_draw() -> void:
	_new()
	_run(41.0)
	eq(g.result(), {winner = -1})


# --- Scéna a telefon ---

func _screen() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("kolobezky")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	return s


func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_new()
	_run(Logic.READY + 6.0)
	g._crash[1] = 0.8
	g._falls.assign([2, 3])
	g._cans.assign([4, 0])
	var s := await _screen()
	eq([s.pawns[0].down, s.pawns[1].down], [false, true], "kdo leží, leží i po návratu")
	eq(s._shake, 0.0, "staré pády obrazovkou netřesou")
	eq(s._streets[0]._items.size() > 0, true, "překážky jsou na ulici")
	g._crash[1] = 0.0
	s.show_view(_pc())
	ok(not s.pawns[1].down)
	s.queue_free()


func test_obstacles_stand_where_the_rules_have_them() -> void:
	_new()
	_run(Logic.READY + 4.0)
	var s := await _screen()
	var v := _pc()
	for p in 2:
		for key: int in s._streets[p]._items:
			var row: Dictionary = v.rows[key / 3]
			ok(row.lanes[key % 3] != "")
			var at: Vector3 = s._streets[p]._items[key].position
			ok(absf(at.z - (v.pos[p] - row.at)) < 0.01, "vzdálenost před jezdcem")
			ok(absf(at.x - KolobezkyStreet.lane_x(key % 3)) < 0.01)
	s.queue_free()


func test_winner_celebrates_standing() -> void:
	_new()
	_run(Logic.READY + 5.0)
	g._time = Logic.SECONDS
	g._over = 0.1
	g._pos.assign([50.0, 80.0])
	g._crash[1] = 0.9
	var s := await _screen()
	ok(not s.pawns[1].down)
	eq(s.pawns[1]._pose, "nahoru")
	s.queue_free()


func test_phone_sends_swipes() -> void:
	_new()
	_run(Logic.READY + 0.5)
	var s: PhoneGame = MinigameRegistry.phone_screen("kolobezky")
	var sent := []
	s.input.connect(func(d: Dictionary) -> void: sent.append(d))
	tree.root.add_child(s)
	s.show_view(g.view_for(1).merged({me = 1}))
	await tree.process_frame
	eq(sent, [], "postavený telefon sám nic nedělá")
	for way in ["vlevo", "dolu", "nahoru"]:
		s._area.swiped.emit(way, 1.0)
	eq(sent, [{move = "vlevo"}, {move = "nahoru"}])
	s.queue_free()
