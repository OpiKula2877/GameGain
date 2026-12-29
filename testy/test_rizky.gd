extends TestCase

const Logic := preload("res://minihry/rizky/logic.gd")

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


func _wait_kind(kind: String) -> int:
	for i in 60 * 34:
		for f: Dictionary in g.view_for(0).flying:
			if f.kind == kind:
				return f.id
		g.tick(1.0 / 60.0)
	return -1


func test_cut_scores_only_once_and_only_mine() -> void:
	_new()
	var id := _wait_kind("rizek")
	g.handle_input(0, {cut = [id]})
	g.handle_input(0, {cut = [id]})
	eq(_pc().scores, [1, 0])
	ok(not g.view_for(0).flying.any(func(f: Dictionary) -> bool: return f.id == id))
	ok(g.view_for(1).flying.any(func(f: Dictionary) -> bool: return f.id == id), "soupeři letí dál")


func test_alarm_clock_hurts() -> void:
	_new()
	g._scores.assign([5, 0])
	g.handle_input(0, {cut = [_wait_kind("budik")]})
	eq(_pc().scores[0], 2)
	ok(_pc().stun[0] > 0.0)
	var id := _wait_kind("rizek")
	if _pc().stun[0] > 0.0:
		g.handle_input(0, {cut = [id]})
		eq(_pc().scores[0], 2, "zvonění chvíli ruší")


func test_three_at_once_is_a_combo() -> void:
	_new()
	for i in 60 * 34:
		var ids: Array = g.view_for(0).flying.filter(func(f: Dictionary) -> bool: return f.kind in ["rizek", "klobasa", "cibule"]) \
				.map(func(f: Dictionary) -> int: return f.id)
		if ids.size() >= 3:
			g.handle_input(0, {cut = ids.slice(0, 3)})
			eq(_pc().scores[0], 5)
			return
		g.tick(1.0 / 60.0)
	ok(false, "tři kusy naráz nikdy neletěly")


func test_food_stays_on_the_screen() -> void:
	for seed in 8:
		_new(seed)
		for i in 34 * 30:
			g.tick(1.0 / 30.0)
			for f: Dictionary in g.view_for(0).flying:
				var at := Logic.place(f)
				ok(at.x > 0.02 and at.x < 0.98 and at.y > 0.0, "%s" % at)


func test_nonsense() -> void:
	_new()
	_run(3.0)
	for x: Variant in [5, "a", null, [null], ["x"], [-1, 99999]]:
		g.handle_input(0, {cut = x})
	eq(_pc().scores, [0, 0])


func test_same_food_for_both_and_draw() -> void:
	_new()
	_run(4.0)
	eq(g.view_for(0).flying, g.view_for(1).flying)
	_run(36.0)
	eq(g.result(), {winner = -1})


# --- Zpoždění a nesmysly ---

func test_cut_that_arrives_just_after_the_fall_still_counts() -> void:
	# Telefon kus ještě viděl, zpráva letěla 150 ms.
	_new()
	var id := _wait_kind("rizek")
	while g.view_for(0).flying.any(func(f: Dictionary) -> bool: return f.id == id):
		g.tick(1.0 / 60.0)
	_run(0.12)
	g.handle_input(0, {cut = [id]})
	eq(_pc().scores, [1, 0])
	_new()
	id = _wait_kind("rizek")
	_run(4.0)
	g.handle_input(0, {cut = [id]})
	eq(_pc().scores, [0, 0], "dávno na zemi")


func test_cuts_have_a_limit() -> void:
	_new()
	var sent := 0
	for i in 60 * 20:
		g.tick(1.0 / 60.0)
		if g.view_for(0).flying.size() >= 4:
			# Skutečný telefon tolik tahů naráz neudělá.
			for f: Dictionary in g.view_for(0).flying:
				g.handle_input(0, {cut = [f.id]})
				g.handle_input(0, {cut = [-1]})
				sent += 1
			break
	ok(sent >= 4)
	ok(_pc().scores[0] <= 6 and _pc().cuts.size() < sent, "%d z %d" % [_pc().cuts.size(), sent])


func test_alarm_in_a_triple_cancels_the_bonus() -> void:
	_new()
	g._scores.assign([10, 0])
	_run(3.0)
	for kind in ["rizek", "klobasa", "budik"]:
		g._add(kind)
	g.handle_input(0, {cut = g.view_for(0).flying.slice(-3).map(func(f: Dictionary) -> int: return f.id)})
	eq(_pc().scores[0], 9)


func test_handicap_shortens_the_alarm() -> void:
	_new(4, [0.1, 0.0] as Array[float])
	_run(3.0)
	g._add("budik")
	var id: int = g._next_id
	for p in 2:
		g.handle_input(p, {cut = [id]})
	ok(_pc().stun[0] < _pc().stun[1])


func test_winner_and_length() -> void:
	for p in 2:
		_new()
		_run(5.0)
		g._scores[p] = 7
		var time := 5.0
		while g.result().is_empty() and time < 100.0:
			g.tick(0.05)
			time += 0.05
		eq(g.result(), {winner = p})
		ok(time > 30.0 and time < 40.0, "%.1f s" % time)


func test_phone_does_not_see_the_other_board() -> void:
	_new()
	_run(4.0)
	var v := g.view_for(0)
	ok(not v.has("cuts"))
	ok(v.flying.all(func(f: Variant) -> bool: return f is Dictionary), "jen svoje jídlo")


# --- Vyváženost ---

func test_better_player_usually_wins_and_sides_are_equal() -> void:
	var same := RizkyBot.series(Logic, [0.6, 0.6], 40)
	var left := RizkyBot.series(Logic, [0.8, 0.4], 20)
	var right := RizkyBot.series(Logic, [0.4, 0.8], 20)
	print("     řízky stejní: ", same)
	print("     lepší vlevo: ", left)
	print("     lepší vpravo: ", right)
	ok(mini(same.wins[0], same.wins[1]) >= 11, "strany jsou rovné: %s" % [same.wins])
	ok(left.wins[0] + right.wins[1] >= 28, "lepší hráč většinou vyhraje")
	ok(same.wins[2] <= 7, "remíz není moc: %d" % same.wins[2])


# --- Telefon ---

func _phone(me := 0) -> PhoneGame:
	var s: PhoneGame = MinigameRegistry.phone_screen("rizky")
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


## Jídlo na zadaných místech uprostřed letu, aby se dalo trefit.
func _serve(kinds: Array) -> void:
	_new()
	_run(Logic.READY + 0.2)
	for p in 2:
		g._flying[p].clear()
	g._next_in = 99.0
	for i in kinds.size():
		g._add(kinds[i])
		for p in 2:
			g._flying[p][i].merge({x = 0.25 + 0.25 * i, vx = 0.0, vy = 1.2, age = 0.9}, true)


func test_stroke_cuts_everything_it_crosses_once() -> void:
	_serve(["rizek", "klobasa", "cibule"])
	var s := await _phone()
	var sent := []
	s.input.connect(func(d: Dictionary) -> void: sent.append(d))
	var area: Rect2 = s._board.get_global_rect()
	var y: float = area.position.y + s._board.spot(s._board._food[g._next_id]).y
	_touch(Vector2(area.position.x + 5, y), true)
	for i in 12:
		_drag(Vector2(area.position.x + 5 + (area.size.x - 10) * (i + 1) / 12.0, y))
	_touch(Vector2(area.end.x - 5, y), false)
	eq(sent.size(), 1, "jeden tah je jedna zpráva")
	eq(sent[0].cut.size(), 3)
	g.handle_input(0, sent[0])
	eq(_pc().scores, [5, 0])
	# Starý pohled už rozkrojené kusy nevrátí.
	s.show_view(g.view_for(1).merged({me = 0}))
	eq(s._board._food.size(), 0)
	s.queue_free()
	await tree.process_frame


func test_resting_finger_does_not_cut() -> void:
	_serve(["rizek"])
	var s := await _phone()
	var sent := []
	s.input.connect(func(d: Dictionary) -> void: sent.append(d))
	var at: Vector2 = s._board.get_global_rect().position + s._board.spot(s._board._food[g._next_id])
	_touch(at, true)
	_drag(at + Vector2(1, 0))
	for i in 10:
		s._board._process(0.05)
	_touch(at, false)
	eq(sent, [])
	s.queue_free()
	await tree.process_frame


func test_phone_built_mid_game_shows_food_where_it_is() -> void:
	_serve(["buchta", "rizek"])
	var s := await _phone()
	eq(s._board._food.size(), 2)
	for f: Dictionary in g.view_for(0).flying:
		ok(absf(s._board._food[f.id].age - f.age) < 0.2)
	s.queue_free()
	await tree.process_frame


func test_phone_is_blocked_while_the_alarm_rings() -> void:
	_serve(["budik", "rizek"])
	g.handle_input(0, {cut = [g._next_id - 1]})
	var s := await _phone()
	ok(not s._board.enabled)
	_run(Logic.STUN + 0.1)
	s.show_view(g.view_for(0).merged({me = 0}))
	ok(s._board.enabled)
	s.queue_free()
	await tree.process_frame


# --- Scéna ---

func _screen() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("rizky")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	return s


func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_serve(["rizek", "klobasa"])
	g._scores.assign([12, 5])
	var s := await _screen()
	eq([s._towers[0].count(), s._towers[1].count()], [12, 5], "věže stojí hned celé")
	eq([s._foods[0].flying(), s._foods[1].flying()], [2, 2])
	eq(s._shake, 0.0)
	eq(s.world.find_children("*", "GPUParticles3D", false, false).size(), 0)
	g.handle_input(0, {cut = [g._next_id]})
	s.show_view(_pc())
	eq([s._foods[0].flying(), s._foods[1].flying()], [1, 2])
	eq(s._foods[0].halves(), 2, "rozkrojený kus letí na dvě půlky")
	s.queue_free()
	await tree.process_frame


func test_old_cuts_are_not_replayed() -> void:
	_serve(["rizek", "klobasa"])
	g.handle_input(0, {cut = [g._next_id]})
	var s := await _screen()
	eq(s._foods[0].halves(), 0)
	s.queue_free()
	await tree.process_frame


func test_scene_winner_celebrates_standing() -> void:
	_new()
	_run(4.0)
	g._scores.assign([2, 6])
	g._over = 0.1
	var s := await _screen()
	ok(not s.pawns[1].down)
	eq(s.pawns[1]._pose, "nahoru")
	s.queue_free()
	await tree.process_frame
