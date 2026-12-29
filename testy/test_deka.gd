extends TestCase

const Logic := preload("res://minihry/deka/logic.gd")
const DT := 1.0 / 60.0

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _aim(player: int, x: float) -> void:
	g.handle_input(player, {x = Logic.to_slider(x), live = true})


## Drží deku pod nejbližší věcí. off posune cíl mimo, gap je vzdálenost hráčů.
func _follow(off: float, gap: float, until: Callable) -> void:
	var time := 0.0
	while not until.call() and g.result().is_empty() and time < 90.0:
		var falling: Array = _pc().things.filter(func(t: Dictionary) -> bool: return t.state in ["okno", "pada"])
		if not falling.is_empty():
			_aim(0, falling[0].x + off - gap / 2.0)
			_aim(1, falling[0].x + off + gap / 2.0)
		g.tick(DT)
		time += DT


func _to_end() -> bool:
	return false


func test_perfect_pair_wins_early() -> void:
	_new()
	_follow(0.0, 3.0, _to_end)
	eq(g.result(), {success = true})
	eq(_pc().saved.size(), Logic.NEED, "jakmile je rozhodnuto, dál se nehraje")
	eq(_pc().wrecks, [])


func test_sagging_blanket_catches_nothing() -> void:
	_new()
	_follow(0.0, 1.5, func() -> bool: return _pc().wrecks.size() == 1)
	eq(_pc().saved, [])
	ok(not _pc().taut)


func test_too_far_away_catches_nothing() -> void:
	_new()
	_follow(0.0, 3.0, func() -> bool: return _pc().things.any(func(t: Dictionary) -> bool: return t.state == "pada"))
	var x: float = _pc().things[0].x
	var side := -1.0 if x > 0.0 else 1.0
	for i in 240:
		_aim(0, x + side * 5.0 - 1.5)
		_aim(1, x + side * 5.0 + 1.5)
		g.tick(DT)
	eq(_pc().wrecks.size(), 1)


func test_fail_ends_early_and_without_a_touch() -> void:
	_new()
	var time := 0.0
	while g.result().is_empty() and time < 100.0:
		g.tick(DT)
		time += DT
	eq(g.result(), {success = false})
	ok(time <= 60.0, "trvalo %.0f s" % time)


func test_hands_cannot_cross_or_tear_the_blanket() -> void:
	_new()
	_aim(0, 6.0)
	_aim(1, -6.0)
	for i in 300:
		g.tick(DT)
		var p: Array = _pc().players
		ok(p[1] - p[0] >= Logic.CLOSEST - 0.001 and p[1] - p[0] <= Logic.LONGEST + 0.001)
	_aim(0, -6.0)
	_aim(1, 6.0)
	for i in 300:
		g.tick(DT)
		var p: Array = _pc().players
		ok(p[1] - p[0] <= Logic.LONGEST + 0.001, "deka drží: %.2f" % (p[1] - p[0]))


func test_running_takes_time() -> void:
	_new()
	var before: float = _pc().players[0]
	_aim(0, -6.0)
	_aim(1, -3.0)
	g.tick(0.1)
	ok(before - _pc().players[0] <= Logic.RUN * 0.1 + 0.001)
	ok(before - _pc().players[0] > 0.1)


func test_every_thing_can_be_reached() -> void:
	# Od jedné věci k druhé musí jít doběhnout i s chvilkou na rozmyšlenou.
	for seed in 60:
		_new(seed)
		var last := {}
		for d: Dictionary in g._plan:
			ok(absf(d.x) <= 5.0 - 0.4)
			if not last.is_empty():
				var time: float = d.lands - last.lands
				ok(absf(d.x - last.x) / Logic.RUN + 0.35 <= time, "skok %.1f za %.2f s" % [absf(d.x - last.x), time])
			last = d


func test_nonsense_input_does_nothing() -> void:
	_new()
	var before := var_to_str(_pc())
	for bad: Dictionary in [{}, {x = "vlevo"}, {x = NAN}, {x = [1]}, {y = 1.0}]:
		g.handle_input(0, bad)
	eq(var_to_str(_pc()), before)
	g.handle_input(0, {x = 1e9})
	for i in 60:
		g.tick(DT)
	ok(_pc().players[0] < 6.1)


func test_phone_gets_its_slider_back_after_reconnection() -> void:
	_new()
	_aim(1, 3.0)
	ok(absf(g.view_for(1).aim - Logic.to_slider(3.0)) < 0.001)


## Dvojice s reakční dobou a nepřesnou rukou.
func _success_rate(aim_error: float, delay: float, games: int) -> Array:
	var won := 0
	var length := 0.0
	var human := RandomNumberGenerator.new()
	human.seed = 5
	for seed in games:
		_new(seed)
		var seen := [-1, -1]
		var when := [0.0, 0.0]
		var time := 0.0
		while g.result().is_empty():
			var falling: Array = _pc().things.filter(func(t: Dictionary) -> bool: return t.state in ["okno", "pada"])
			for p in 2:
				if falling.is_empty() or falling[0].id == seen[p]:
					continue
				if when[p] == 0.0:
					when[p] = time + delay * human.randf_range(0.7, 1.6)
				elif time >= when[p]:
					when[p] = 0.0
					seen[p] = falling[0].id
					_aim(p, falling[0].x + (-1.45 if p == 0 else 1.45) + human.randfn(0.0, aim_error))
			g.tick(1.0 / 30.0)
			time += 1.0 / 30.0
		won += int(g.result().success)
		length += time
	return [won / float(games), length / games]


func test_decent_pair_succeeds_about_every_other_time() -> void:
	var good := _success_rate(0.3, 0.35, 60)
	var decent := _success_rate(0.65, 0.5, 160)
	var clumsy := _success_rate(1.1, 0.75, 60)
	print("     deka: sehraní %.0f %%, slušní %.0f %% (%.0f s), nešikové %.0f %%" % [good[0] * 100, decent[0] * 100, decent[1], clumsy[0] * 100])
	ok(decent[0] >= 0.5 and decent[0] <= 0.65)
	ok(good[0] > decent[0] + 0.15 and clumsy[0] < decent[0] - 0.15, "na souhře záleží")
	ok(decent[1] >= 20.0 and decent[1] <= 60.0)


# --- Scéna a telefon ---

func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_new()
	_follow(0.0, 3.0, func() -> bool: return _pc().saved.size() == 3)
	_follow(0.0, 1.4, func() -> bool: return _pc().wrecks.size() == 2)
	for i in 70:
		g.tick(DT)
	var s: SceneScreen = MinigameRegistry.pc_screen("deka")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	eq([s._saved, s._wrecks], [3, 2], "zachráněné leží v kontejneru a střepy na zemi")
	ok(absf(s.pawns[0].position.x - _pc().players[0]) < 0.5)
	s.queue_free()


func test_new_phone_screen_keeps_the_target() -> void:
	# Po pauze se posuvník nesmí tvářit, že je uprostřed, a hráče tím odvolat.
	_new()
	_aim(1, 4.0)
	var s: PhoneGame = MinigameRegistry.phone_screen("deka")
	var sent := []
	s.input.connect(func(d: Dictionary) -> void: sent.append(d))
	tree.root.add_child(s)
	s.show_view(g.view_for(1).merged({me = 1}))
	await tree.process_frame
	ok(absf(s._slider.value - Logic.to_slider(4.0)) < 0.001)
	eq(sent, [], "bez dotyku se nic neposílá")
	s.queue_free()
