extends TestCase

const Logic := preload("res://minihry/babka_okno/logic.gd")
const DT := 1.0 / 60.0

var g: Minigame
## Kdo právě drží prst na tlačítku a kdy naposled telefon připomněl, že drží.
var _fingers := [false, false]
var _beat := [0.0, 0.0]


func _new(seed := 4, handicap: Array[float] = [0.0, 0.0]) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, handicap = handicap})
	_fingers = [false, false]


func _start(seed := 4, handicap: Array[float] = [0.0, 0.0]) -> void:
	_new(seed, handicap)
	_run(Logic.READY + 0.05)


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _press(p: int) -> void:
	_fingers[p] = true
	_beat[p] = 0.0
	g.handle_input(p, {hold = true, t = _pc().time})


func _release(p: int) -> void:
	_fingers[p] = false
	g.handle_input(p, {hold = false, t = _pc().time})


func _step() -> void:
	g.tick(DT)
	for p in 2:
		_beat[p] += DT
		if _fingers[p] and _beat[p] >= 0.1:
			_beat[p] = 0.0
			g.handle_input(p, {hold = true, beat = true, t = _pc().time, live = true})


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		_step()


func _wait_for(phase: String) -> void:
	for i in 60 * 60:
		if _pc().phase == phase:
			return
		_step()
	ok(false, "nepřišla fáze " + phase)


# --- Plížení ---

func test_holding_sneaks_forward_and_speeds_up() -> void:
	_start()
	_press(0)
	_run(0.5)
	var first: float = _pc().pos[0]
	ok(first > 0.0)
	eq(_pc().pos[1], 0.0)
	_run(0.5)
	ok(_pc().pos[0] - first > first, "delší držení zrychluje")
	_release(0)
	var at: float = _pc().pos[0]
	_run(0.5)
	eq(_pc().pos[0], at)


func test_moving_under_the_look_sends_back() -> void:
	_start()
	g._pos.assign([50.0, 50.0])
	_press(0)
	_wait_for("kouka")
	var at: float = _pc().pos[0]
	_run(Logic.GRACE + 0.15)
	ok(_pc().caught[0] > 0.0)
	ok(absf(_pc().pos[0] - (at - Logic.BACK)) < 0.5, "zpátky do křoví")
	eq(_pc().catches, [1, 0])
	eq(_pc().pos[1], 50.0, "kdo stojí, toho nevidí")


func test_stepping_out_under_the_look_is_caught() -> void:
	_start()
	g._pos.assign([50.0, 50.0])
	_wait_for("kouka")
	_run(Logic.GRACE + 0.05)
	eq(_pc().catches, [0, 0])
	_press(1)
	eq(_pc().catches, [0, 1])


func test_look_is_always_announced() -> void:
	for seed in 20:
		_new(seed)
		var warned := 0.0
		for i in 60 * 40:
			var before: String = _pc().phase
			g.tick(DT)
			warned = warned + DT if _pc().phase == "varovani" else warned
			if before != "kouka" and _pc().phase == "kouka":
				ok(before == "varovani" and warned >= Logic.WARN_MIN - 0.04, "varování %f" % warned)
			if _pc().phase == "klid":
				warned = 0.0


func test_after_being_caught_the_button_must_be_released() -> void:
	_start()
	g._pos.assign([50.0, 0.0])
	_press(0)
	_wait_for("kouka")
	_run(0.5)
	var at: float = _pc().pos[0]
	_run(3.0)
	eq(_pc().pos[0], at, "musí se pustit a chytit znovu")
	eq(_pc().catches, [1, 0], "a jednou chycený se nechytá pořád dokola")
	_wait_for("klid")
	_release(0)
	_press(0)
	_run(0.5)
	ok(_pc().pos[0] > at)


func test_handicap_helps_the_one_behind() -> void:
	_start(4, [0.1, 0.0] as Array[float])
	_press(0)
	_press(1)
	_run(1.0)
	ok(absf(_pc().pos[0] / _pc().pos[1] - 1.1) < 0.001)


# --- Zpoždění sítě ---

## Oba pustí ve stejnou chvíli, zprávy ale letí různě dlouho.
func _released_after_look(seconds: float, delay: float) -> bool:
	_start()
	g._pos.assign([50.0, 50.0])
	_press(0)
	_wait_for("kouka")
	var look: float = _pc().time
	var let_go := look + seconds
	var beats := []
	for k in 8:
		var at := look - 0.03 + k * 0.1
		if at < let_go:
			beats.append(at)
	_fingers[0] = false
	var released := false
	for i in 60:
		g.tick(DT)
		var now: float = _pc().time
		while not beats.is_empty() and now >= beats[0] + delay:
			g.handle_input(0, {hold = true, beat = true, t = beats.pop_front() - delay, live = true})
		if not released and now >= let_go + delay:
			released = true
			g.handle_input(0, {hold = false, t = let_go - delay})
	return _pc().catches[0] == 1


func test_wifi_does_not_decide_who_is_caught() -> void:
	for delay: float in [0.0, 0.02, 0.06, 0.1]:
		ok(not _released_after_look(Logic.GRACE - 0.04, delay), "včas puštěno, zpoždění %.2f" % delay)
		ok(_released_after_look(Logic.GRACE + 0.05, delay), "pozdě puštěno, zpoždění %.2f" % delay)


## Stejně dlouhé držení ujde stejně daleko, i když zprávy letí různě dlouho.
func test_wifi_does_not_change_the_distance() -> void:
	var gone: Array[float] = []
	for delay: float in [0.0, 0.03, 0.09]:
		_start()
		g._next = 9.0
		var began: float = _pc().time
		var mail := [[0.2, {hold = true}], [0.5, {hold = true, beat = true}], [0.8, {hold = true, beat = true}], [1.1, {hold = false}]]
		for i in 90:
			g.tick(DT)
			while not mail.is_empty() and _pc().time - began >= mail[0][0] + delay:
				var event: Array = mail.pop_front()
				g.handle_input(0, event[1].merged({t = began + event[0] - delay}))
		eq(mail.size(), 0, "všechny zprávy dorazily")
		gone.append(_pc().pos[0])
	ok(gone.min() > 3.0 and gone.max() - gone.min() < 0.25, "ušli %s" % [gone])


func test_phone_cannot_claim_an_old_release() -> void:
	_start()
	g._pos.assign([50.0, 50.0])
	_press(0)
	_wait_for("kouka")
	g.handle_input(0, {hold = true, beat = true, t = _pc().time})
	for i in roundi((Logic.GRACE + Logic.LATE + 0.01) / DT):
		g.tick(DT)
	g.handle_input(0, {hold = false, t = 0.0})
	eq(_pc().catches, [1, 0])


## Telefon zmlkl uprostřed držení: figurka se zastaví, a když o něm PC nic neví, nic mu nepřišije.
func test_silent_phone_neither_moves_nor_gets_caught() -> void:
	_start()
	g._pos.assign([50.0, 50.0])
	g._next = 1.0
	g._phase = "klid"
	_press(0)
	_run(0.4)
	_fingers[0] = false
	var at: float = _pc().pos[0]
	_run(5.0)
	eq(_pc().catches, [0, 0])
	ok(absf(_pc().pos[0] - at) < 1.0, "ujel o %.1f" % (_pc().pos[0] - at))
	eq(_pc().moving, [false, false])


func test_silence_ends_with_the_next_sign_of_life() -> void:
	_start()
	g._next = 9.0
	_press(0)
	_run(0.3)
	_fingers[0] = false
	_run(0.8)
	eq(_pc().moving[0], false)
	_fingers[0] = true
	_run(0.3)
	eq(_pc().moving[0], true, "po zaškobrtnutí sítě se jede dál")
	_fingers[0] = false
	_run(0.8)
	g._phase = "kouka"
	g._looking = 0.5
	g._next = 1.0
	_fingers[0] = true
	_run(0.3)
	eq(_pc().catches, [0, 0], "ale ne přímo babce před oči")


## Pauza uprostřed pohledu: hra stála, prst je dávno pryč a nová obrazovka hlásí klid bez času.
func test_pause_in_the_middle_of_a_hold_is_forgiven() -> void:
	_start()
	g._pos.assign([50.0, 50.0])
	_press(0)
	_wait_for("kouka")
	_fingers[0] = false
	var at: float = _pc().pos[0]
	for i in 25:
		g.tick(DT)
	g.handle_input(0, {hold = false})
	_run(0.5)
	eq(_pc().catches, [0, 0])
	ok(absf(_pc().pos[0] - at) < 1.0, "ujel o %.1f" % (_pc().pos[0] - at))


# --- Konec ---

func test_first_at_the_door_wins() -> void:
	for p in 2:
		_start()
		g._pos[p] = 99.9
		_press(p)
		_run(0.3)
		eq(_pc().phase, "konec")
		eq(g.result(), {}, "napřed ukázka")
		_run(Logic.SHOW_SECONDS)
		eq(g.result(), {winner = p})


func test_further_in_time_wins_and_the_same_is_a_draw() -> void:
	for spec: Array in [[[30.0, 20.0], 0], [[20.0, 30.0], 1], [[30.0, 30.0], -1], [[100.0, 100.0], -1]]:
		_start()
		g._pos.assign(spec[0])
		_run(Logic.SECONDS + Logic.SHOW_SECONDS + 0.2)
		eq(g.result(), {winner = spec[1]})


func test_both_at_the_door_together_is_a_draw() -> void:
	_start()
	g._pos.assign([99.95, 99.95])
	_press(0)
	_press(1)
	_run(Logic.SHOW_SECONDS + 0.5)
	eq(g.result(), {winner = -1})


func test_untouched_game_ends_as_draw() -> void:
	for step: float in [DT, 0.6, 5.0]:
		_new()
		var time := 0.0
		while g.result().is_empty() and time < 100.0:
			g.tick(step)
			time += step
		eq(g.result(), {winner = -1})
		ok(time <= 60.0, "trvalo %.1f s" % time)


func test_nonsense_and_early_input() -> void:
	_new()
	g.handle_input(0, {hold = true, t = 0.0})
	_run(1.0)
	eq(_pc().pos, [0.0, 0.0], "před startem se neplíží")
	_run(Logic.READY)
	for data: Dictionary in [{hold = 1}, {hold = "ano"}, {hold = null, t = NAN}, {hold = [], beat = true}, {t = 5.0}, {}]:
		g.handle_input(0, data)
	_run(0.3)
	eq(_pc().pos, [0.0, 0.0])
	for data: Dictionary in [{hold = true, t = NAN}, {hold = true, t = INF, beat = 5}, {hold = true, t = "x", beat = true}, {hold = true, t = -1e300}]:
		g.handle_input(0, data)
		_run(0.1)
	ok(is_finite(_pc().pos[0]))


func test_finger_held_during_the_countdown_starts_with_the_game() -> void:
	_new()
	_press(0)
	_run(Logic.READY + 0.4)
	ok(_pc().pos[0] > 0.0)


## Telefon pohled babky neukazuje. Dorazil by později než obraz na PC a mátl by.
func test_phone_gets_only_what_it_shows() -> void:
	_start()
	for seconds in 20:
		_run(0.5)
		var v := g.view_for(0)
		ok(v.phase in ["priprava", "hra", "konec"], v.phase)
		for key in ["looking", "next"]:
			ok(not v.has(key) and not _pc().has(key), "%s se nesmí prozradit" % key)


# --- Vyváženost ---

func _match(skills: Array, seed: int, delays := [0.04, 0.04]) -> Dictionary:
	_new(seed)
	var bots := [BabkaOknoBot.new(0, skills[0], seed, delays[0]), BabkaOknoBot.new(1, skills[1], seed, delays[1])]
	while g.result().is_empty():
		var v := _pc()
		for i in 2:
			var b: BabkaOknoBot = bots[(i + seed) % 2]
			for data in b.play(v, 1.0 / 30.0):
				g.handle_input(b.me, data)
		g.tick(1.0 / 30.0)
	return {winner = g.result().winner, catches = _pc().catches, left = _pc().left, pos = _pc().pos}


func _matches(skills: Array, count: int, delays := [0.04, 0.04]) -> Dictionary:
	var out := {wins = [0, 0, 0], catches = 0.0, seconds = 0.0, door = 0}
	for seed in count:
		var m := _match(skills, seed, delays)
		out.wins[m.winner if m.winner >= 0 else 2] += 1
		out.catches += (m.catches[0] + m.catches[1]) / float(count)
		out.seconds += (Logic.SECONDS - m.left) / count
		out.door += int(m.pos.max() >= Logic.DOOR)
	return out


func test_better_player_usually_wins_and_sides_are_equal() -> void:
	var same := _matches([0.6, 0.6], 60)
	var left := _matches([0.8, 0.45], 40)
	var right := _matches([0.45, 0.8], 40)
	var wifi := _matches([0.6, 0.6], 60, [0.02, 0.1])
	print("     babka stejní: ", same)
	print("     lepší vlevo: ", left)
	print("     lepší vpravo: ", right)
	print("     pomalejší Wi-Fi vpravo: ", wifi)
	ok(mini(same.wins[0], same.wins[1]) >= 18, "strany jsou rovné: %s" % [same.wins])
	ok(left.wins[0] >= 26 and right.wins[1] >= 26, "lepší hráč většinou vyhraje")
	ok(left.wins[1] + right.wins[0] >= 4, "ale ne vždycky")
	ok(wifi.wins[1] >= 18, "pomalejší Wi-Fi nevadí: %s" % [wifi.wins])
	ok(same.catches > 0.6, "babka někoho občas chytí: %.1f" % same.catches)


# --- Telefon ---

func test_phone_clock_follows_the_fastest_view() -> void:
	var clock := BabkaOknoClock.new()
	eq(clock.known(), false)
	# Pohledy letí 30 až 90 ms, hodiny se drží toho nejrychlejšího.
	for i in 20:
		var sent := i * 0.066
		clock.heard(sent, 100.0 + sent + [0.09, 0.03, 0.06][i % 3])
	ok(clock.known())
	ok(absf(clock.now(102.0) - (2.0 - 0.03)) < 0.001, "je %.3f" % clock.now(102.0))
	# PC se na půl vteřiny zadrhlo, hodiny ho po chvíli doženou.
	for i in 20:
		var sent := 1.32 + i * 0.066
		clock.heard(sent, 100.5 + sent + 0.04)
	ok(absf(clock.now(103.0) - (2.5 - 0.04)) < 0.001, "je %.3f" % clock.now(103.0))


func test_phone_reports_hold_beats_and_release() -> void:
	_start()
	var s: PhoneGame = MinigameRegistry.phone_screen("babka_okno")
	var sent := []
	s.input.connect(func(d: Dictionary) -> void: sent.append(d))
	tree.root.add_child(s)
	ok(not sent.is_empty() and sent.all(func(d: Dictionary) -> bool: return d.hold == false and not d.has("t")),
			"nová obrazovka hlásí jen klid bez času: %s" % [sent])
	s.show_view(g.view_for(0).merged({me = 0}))
	sent.clear()
	s._button._press_at(0, s._button.get_global_rect().get_center())
	ok(sent.size() == 1 and sent[0].hold and sent[0].has("t") and not sent[0].has("beat"), "stisk: %s" % [sent])
	for i in 4:
		s._process(0.06)
	ok(sent.size() >= 3 and sent[-1].hold and sent[-1].beat and sent[-1].live, "drží a ozývá se: %s" % [sent])
	s._button._release(0, Vector2.ZERO, false)
	ok(sent[-1].hold == false and sent[-1].has("t"), "puštění s časem")
	var count := sent.size()
	s._process(0.5)
	eq(sent.size(), count, "potom ticho")
	s.queue_free()
	await tree.process_frame


# --- Scéna ---

func _open_scene() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("babka_okno")
	tree.root.add_child(s)
	s.show_view(_pc())
	s._process(DT)
	return s


func _pops(s: SceneScreen) -> int:
	return s.world.get_children().filter(func(n: Node) -> bool: return n is Label3D).size()


func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_start()
	_wait_for("kouka")
	g._pos.assign([40.0, 75.0])
	g._catches.assign([3, 1])
	var s := _open_scene()
	eq(s._shake, 0.0, "staré rány se nepřehrávají")
	eq(_pops(s), 0, "ani staré nápisy")
	for p in 2:
		ok(s.pawns[p].global_position.distance_to(BabkaOknoYard.way(p, [0.4, 0.75][p])) < 0.1, "hráč %d stojí jinde: %s" % [p, s.pawns[p].global_position])
	ok(absf(s._granny.turned()) < 0.05, "babka rovnou kouká")
	s.queue_free()
	await tree.process_frame
	_wait_for("klid")
	s = _open_scene()
	ok(absf(s._granny.turned()) > 2.0, "babka rovnou nekouká")
	s.queue_free()
	await tree.process_frame


func test_catch_is_shown_once() -> void:
	_start()
	_wait_for("kouka")
	g._pos.assign([40.0, 75.0])
	var s := _open_scene()
	g._catch(1)
	s.show_view(_pc())
	eq(_pops(s), 1)
	ok(s._shake > 0.0)
	s.show_view(_pc())
	eq(_pops(s), 1)
	s.queue_free()
	await tree.process_frame


func test_winner_celebrates_standing_and_below_the_verdict() -> void:
	for spec: Array in [[[100.0, 60.0], 0], [[30.0, 55.0], 1], [[2.0, 1.0], 0]]:
		_start()
		g._pos.assign(spec[0])
		g._time = Logic.SECONDS
		_run(1.0)
		var s := _open_scene()
		await tree.create_timer(1.6).timeout
		var pawn: Pawn = s.pawns[spec[1]]
		ok(not pawn.down and pawn.scale.y > 1.2, "vítěz stojí")
		var head := s.camera.unproject_position(pawn.global_position + Vector3(0, 1.75, 0))
		var feet := s.camera.unproject_position(pawn.global_position)
		var screen: Vector2 = s.camera.get_viewport().get_visible_rect().size
		ok(head.y / screen.y > 0.38 and feet.y / screen.y < 0.95, "vítěz je pod nápisem: %.2f až %.2f" % [head.y / screen.y, feet.y / screen.y])
		ok(feet.x / screen.x > 0.2 and feet.x / screen.x < 0.8, "a uprostřed")
		s.queue_free()
		await tree.process_frame


func test_two_scolds_do_not_cover_each_other() -> void:
	_start()
	_wait_for("kouka")
	g._pos.assign([30.0, 30.0])
	var s := _open_scene()
	for p in 2:
		g._catch(p)
	s.show_view(_pc())
	var heights: Array = s.world.get_children().filter(func(n: Node) -> bool: return n is Label3D).map(
			func(n: Label3D) -> float: return s.camera.unproject_position(n.global_position).y)
	eq(heights.size(), 2)
	var screen: float = s.camera.get_viewport().get_visible_rect().size.y
	ok(absf(heights[0] - heights[1]) / screen > 0.07, "nápisy přes sebe: %s z %.0f" % [heights, screen])
	s.queue_free()
	await tree.process_frame


func test_scold_fits_the_screen_even_at_the_start() -> void:
	# Nejdelší výčitka je třetí v pořadí, s dalším chycením se točí dokola.
	for spec: Array in [[0, 3.0], [1, 3.0], [1, 98.0]]:
		_start()
		_wait_for("kouka")
		g._pos[spec[0]] = spec[1]
		g._catches[spec[0]] = 2
		var s := _open_scene()
		g._catch(spec[0])
		s.show_view(_pc())
		var shout: Label3D = s.world.get_children().filter(func(n: Node) -> bool: return n is Label3D)[0]
		var half := shout.font.get_string_size(shout.text, HORIZONTAL_ALIGNMENT_LEFT, -1, shout.font_size).x * shout.pixel_size / 2.0
		var screen: Vector2 = s.camera.get_viewport().get_visible_rect().size
		for side: float in [-half, half]:
			# Přepočet na televizi 16 : 9, okno ve zkoušce je čtvercové.
			var edge := 0.5 + (s.camera.unproject_position(shout.position + Vector3(side, 0, 0)).x - screen.x / 2.0) / screen.y * 9.0 / 16.0
			ok(edge > 0.01 and edge < 0.99, "„%s“ má okraj na %.2f" % [shout.text, edge])
		s.queue_free()
		await tree.process_frame
