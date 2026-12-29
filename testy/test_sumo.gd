extends TestCase

const Logic := preload("res://minihry/sumo/logic.gd")
const DT := 1.0 / 30.0

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1, handicap: Array[float] = [0.0, 0.0]) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng, handicap = handicap})
	_wait_for("hra")


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _wait_for(phase: String) -> void:
	for i in 2000:
		if _pc().phase == phase:
			return
		g.tick(DT)
	ok(false, "nepřišla fáze " + phase)


## Hráč doběhne přes okraj sám.
func _jump_off(player: int) -> void:
	_wait_for("hra")
	g.handle_input(player, {x = 0.0, y = 1.0, live = true})
	_wait_for("ukaz")
	g.handle_input(player, {x = 0.0, y = 0.0, live = true})


func test_each_player_can_win() -> void:
	for p in 2:
		_new()
		for i in 2:
			eq(g.result(), {})
			_jump_off(1 - p)
			eq(_pc().last, p)
		_wait_for("konec")
		eq(g.result(), {winner = p})


func test_both_off_at_once_is_nobodys_point() -> void:
	_new()
	for i in 3:
		_wait_for("hra")
		for p in 2:
			g.handle_input(p, {x = 0.0, y = 1.0})
		_wait_for("ukaz")
		eq(_pc().out, [true, true])
		eq(_pc().last, -1)
		g.tick(1.0)
		if i < 2:
			_wait_for("pripravit")
	_wait_for("konec")
	eq(g.result(), {winner = -1})


func test_ends_without_a_touch() -> void:
	for seed in 10:
		rng.seed = seed
		g = Logic.new()
		g.setup({rng = rng})
		var time := 0.0
		while g.result().is_empty() and time < 100.0:
			g.tick(DT)
			time += DT
		ok(time <= 60.0, "trvalo %.1f s" % time)


func test_ram_throws_the_other_one() -> void:
	_new()
	var away := func(ram: bool) -> float:
		_new()
		g.handle_input(0, {x = 1.0, y = 0.0})
		var most := 0.0
		for i in 60:
			if ram and _pc().pos[1].x - _pc().pos[0].x < 1.9:
				g.handle_input(0, {ram = true})
			g.tick(DT)
			most = maxf(most, _pc().vel[1].x)
		return most
	var pushed: float = away.call(false)
	var rammed: float = away.call(true)
	ok(rammed > pushed * 1.6, "ráz %.1f, strčení %.1f" % [rammed, pushed])


func test_ram_needs_rest() -> void:
	_new()
	g.handle_input(0, {ram = true})
	eq(_pc().rams, [1, 0])
	g.handle_input(0, {ram = true})
	eq(_pc().rams, [1, 0], "hned po sobě to nejde")
	ok(g.view_for(0).charge[0] < 0.1)
	for i in 60:
		g.tick(DT)
	eq(g.view_for(0).charge[0], 1.0)
	g.handle_input(0, {ram = true})
	eq(_pc().rams, [2, 0])


func test_couch_tilts_to_the_heavier_side() -> void:
	_new()
	g.handle_input(0, {x = 1.0, y = 0.0})
	for i in 20:
		g.tick(DT)
	ok(_pc().tilt > 0.03, "oba vpravo, gauč se kloní doprava: %s" % _pc().tilt)


func test_nonsense_and_early_input() -> void:
	rng.seed = 1
	g = Logic.new()
	g.setup({rng = rng})
	g.handle_input(0, {ram = true})
	g.handle_input(0, {x = NAN, y = INF})
	g.handle_input(0, {x = "a", ram = "ne"})
	g.handle_input(1, {x = 900.0, y = 0.0})
	eq(_pc().rams, [0, 0], "před startem se nerazí")
	_wait_for("hra")
	for i in 30:
		g.tick(DT)
	ok(_pc().pos[1].is_finite() and _pc().vel[1].length() < 12.0)


func test_handicap_makes_the_ram_stronger() -> void:
	var speed := func(h: float) -> float:
		_new(1, [h, 0.0] as Array[float])
		g.handle_input(0, {x = 1.0, y = 0.0})
		var most := 0.0
		for i in 60:
			if _pc().pos[1].x - _pc().pos[0].x < 1.9:
				g.handle_input(0, {ram = true})
			g.tick(DT)
			most = maxf(most, _pc().vel[1].x)
		return most
	ok(speed.call(0.1) > speed.call(0.0) * 1.03)


func test_phone_sees_no_positions_but_its_charge() -> void:
	_new()
	var v := g.view_for(0)
	for key in ["phase", "scores", "charge", "out", "hits"]:
		ok(v.has(key), key)
	ok(not v.has("pos"), "telefon polohy nepotřebuje, zbytečně by zahltily síť")


## Slušný hráč: žene se na soupeře od středu gauče a rozjede se, když je blízko.
func _bot(p: int, skill: float) -> void:
	var v := _pc()
	var mine: Vector2 = v.pos[p]
	var other: Vector2 = v.pos[1 - p]
	var goal := other - mine
	# Kdo je blíž okraji než soupeř, se napřed vrací do středu.
	if absf(mine.x) > 2.0 or mine.y > 0.8:
		goal = goal * 0.4 + Vector2(-mine.x, -mine.y * 2.0)
	var way := (goal.normalized() + Vector2(rng.randfn(), rng.randfn()) * (1.0 - skill)).limit_length(1.0)
	g.handle_input(p, {x = way.x, y = way.y, live = true})
	if mine.distance_to(other) < 1.9 and rng.randf() < 0.25 * skill:
		g.handle_input(p, {ram = true})


func test_rounds_are_neither_instant_nor_endless() -> void:
	var lengths: Array[float] = []
	var wins := [0, 0]
	var by_time := 0
	for seed in 60:
		_new(seed)
		var time := 0.0
		var phase := "hra"
		var step := 0
		while g.result().is_empty():
			step += 1
			if step % 4 == 0:
				_bot(0, 0.55)
				_bot(1, 0.55)
			g.tick(DT)
			var now: String = _pc().phase
			if now == "hra":
				time += DT
			if phase == "hra" and now != "hra":
				lengths.append(time)
				by_time += int(_pc().out == [false, false])
				time = 0.0
			phase = now
		if g.result().winner >= 0:
			wins[g.result().winner] += 1
	lengths.sort()
	var middle := lengths[lengths.size() / 2]
	print("     sumo: kolo %.1f s, desetina pod %.1f a nad %.1f, čas vypršel %d z %d, výhry %s"
			% [middle, lengths[lengths.size() / 10], lengths[lengths.size() * 9 / 10], by_time, lengths.size(), wins])
	ok(middle > 3.0 and middle < 10.0, "kolo trvá %.1f s" % middle)
	ok(lengths[lengths.size() / 10] > 1.2, "okamžitých kol je málo")
	ok(by_time < lengths.size() / 5)
	ok(mini(wins[0], wins[1]) > 15, "obě strany gauče jsou rovné: %s" % [wins])


# --- Scéna a telefon ---

func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_new()
	_jump_off(1)
	var s: SceneScreen = MinigameRegistry.pc_screen("sumo")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	eq(s.pawns[0].get_parent(), s._couch, "kdo se udržel, je na gauči")
	eq(s.pawns[1].get_parent(), s.world, "kdo spadl, na gauči není")
	_wait_for("pripravit")
	s.show_view(_pc())
	eq(s.pawns[1].get_parent(), s._couch, "další kolo začínají oba nahoře")
	s.queue_free()


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = pressed
	tree.root.push_input(e, true)


func _phone() -> PadGame:
	var s: PadGame = MinigameRegistry.phone_screen("sumo")
	s.input.connect(func(d: Dictionary) -> void: g.handle_input(0, d))
	tree.root.add_child(s)
	s.size = Vector2(680, 320)
	s.show_view(g.view_for(0).merged({me = 0}))
	await tree.process_frame
	await tree.process_frame
	return s


func test_phone_moves_and_rams_with_two_thumbs() -> void:
	_new()
	var s := await _phone()
	var left := s.stick.get_global_rect().get_center()
	_touch(0, left, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = left + Vector2(300, 0)
	tree.root.push_input(drag, true)
	s.stick._process(1.0)
	_touch(1, s.button.get_global_rect().get_center(), true)
	eq(_pc().rams, [1, 0])
	for i in 6:
		g.tick(DT)
	ok(_pc().vel[0].x > 2.0, "joystick při rázu dál platí")
	s.queue_free()
	await tree.process_frame


func test_pause_lets_go_of_the_joystick() -> void:
	# Při pauze telefon obrazovku zahodí a hra už puštění nepřijme. Vrátí ho až nová obrazovka.
	_new()
	g.handle_input(0, {x = 1.0, y = 0.0, live = true})
	var s := await _phone()
	for i in 40:
		g.tick(DT)
	ok(absf(_pc().vel[0].x) < 0.8, "po návratu z pauzy figurka sama neběží: %s" % _pc().vel[0])
	s.queue_free()
	await tree.process_frame
