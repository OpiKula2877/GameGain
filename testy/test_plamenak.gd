extends TestCase

const Logic := preload("res://minihry/plamenak/logic.gd")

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


## Příprava prvního kola je delší než dalších, proto se čeká na fázi, ne na čas.
func _start() -> void:
	for i in 600:
		if _pc().phase == "foukani":
			return
		g.tick(1.0 / 60.0)


func _blow(seconds_0: float, seconds_1: float) -> void:
	_start()
	g.handle_input(0, {hold = true})
	g.handle_input(1, {hold = true})
	var t := 0.0
	while _pc().phase == "foukani" and t < 12.0:
		_run(0.05)
		t += 0.05
		if t >= seconds_0:
			g.handle_input(0, {hold = false})
		if t >= seconds_1:
			g.handle_input(1, {hold = false})


func test_bigger_one_wins_the_round() -> void:
	_new()
	_blow(0.8, 1.4)
	var v := _pc()
	eq(v.phase, "vysledek")
	ok(v.size[1] > v.size[0], "delší foukání je větší plameňák")
	eq(v.wins, [0, 1])


func test_burst_loses_even_when_bigger() -> void:
	_new()
	_blow(99.0, 0.5)
	eq(_pc().burst, [true, false])
	eq(_pc().wins, [0, 1])


func test_both_burst_nobody_scores() -> void:
	_new()
	_blow(99.0, 99.0)
	eq(_pc().burst, [true, true])
	eq(_pc().wins, [0, 0])


func test_release_is_final() -> void:
	_new()
	_start()
	g.handle_input(0, {hold = true})
	_run(0.5)
	g.handle_input(0, {hold = false})
	var size: float = _pc().size[0]
	g.handle_input(0, {hold = true})
	_run(0.5)
	eq(_pc().size[0], size, "podruhé už nafouknout nejde")


func test_limit_is_secret_and_changes() -> void:
	var limits := {}
	for seed in 30:
		_new(seed)
		ok(not str(g.view_for(0)).contains("limit") and not str(_pc()).contains("limit"))
		_blow(99.0, 0.3)
		limits[snappedf(_pc().size[0], 0.01)] = true
	ok(limits.size() > 15, "mez je pokaždé jiná")


func test_warning_comes_before_the_burst() -> void:
	for seed in 20:
		_new(seed)
		_start()
		g.handle_input(0, {hold = true})
		var warned := 0.0
		while not _pc().burst[0]:
			_run(0.02)
			if _pc().strain[0] and not _pc().burst[0]:
				warned += 0.02
		ok(warned > 0.05, "guma nejdřív vrže (%f)" % warned)


func test_two_wins_end_the_game() -> void:
	_new()
	for i in 2:
		eq(g.result(), {})
		_blow(0.4, 1.2)
		_run(3.1)
	eq(g.result(), {winner = 1})


func test_untouched_game_ends_as_draw() -> void:
	_new()
	_run(60.0)
	eq(g.result(), {winner = -1})


func test_nobody_misses_the_start_by_pressing_early() -> void:
	_new()
	_run(0.3)
	g.handle_input(0, {hold = true})
	eq(_pc().size, [0.0, 0.0], "v přípravě se ještě nefouká")
	ok(_pc().holding[0])
	_start()
	_run(1.0)
	ok(_pc().size[0] > 0.0, "kdo držel předem, fouká od začátku")
	eq(_pc().size[1], 0.0)


func test_release_before_the_start_costs_nothing() -> void:
	_new()
	g.handle_input(0, {hold = true})
	g.handle_input(0, {hold = false})
	_start()
	eq(_pc().done, [false, false])
	g.handle_input(0, {hold = true})
	_run(0.5)
	ok(_pc().size[0] > 0.0)


## Kdo by začal později, viděl by soupeřovo vrzání dřív, než ho to samotného ohrozí.
func test_waiting_for_the_opponent_does_not_pay() -> void:
	_new()
	_start()
	g.handle_input(0, {hold = true})
	_run(1.7)
	g.handle_input(1, {hold = true})
	_run(0.5)
	eq(_pc().done, [false, true])
	eq(_pc().size[1], 0.0, "kdo zaspal, má splasklého")


func test_round_ends_when_everybody_is_done() -> void:
	_new()
	_blow(0.5, 0.9)
	eq(_pc().phase, "vysledek")
	eq(_pc().done, [true, true])
	eq(_pc().holding, [false, false])


func test_same_size_gives_no_point() -> void:
	_new()
	_blow(0.8, 0.8)
	eq(_pc().wins, [0, 0])


func test_first_player_can_win_too() -> void:
	_new()
	for i in 2:
		ok(not _pc().over)
		_blow(1.2, 0.4)
		eq(_pc().over, i == 1, "poslední kolo se pozná, dokud je co slavit")
		_run(3.1)
	eq(g.result(), {winner = 0})


func test_nonsense_is_ignored() -> void:
	_new()
	_start()
	for junk: Variant in [null, 1, "ano", [], {}, NAN]:
		g.handle_input(0, {hold = junk})
	g.handle_input(0, {})
	g.handle_input(1, {hold = false})
	eq(_pc().holding, [false, false])
	eq(_pc().done, [false, false], "puštění bez držení nic neznamená")


func test_handicap_gives_a_stronger_rubber() -> void:
	var limits: Array[float] = []
	for help: float in [0.0, 0.1]:
		_new(4, [help, 0.0])
		_blow(99.0, 0.3)
		limits.append(_pc().size[0])
	ok(limits[1] > limits[0] and limits[1] < limits[0] * 1.15, "%s" % [limits])


func test_never_longer_than_a_minute() -> void:
	for late: float in [0.0, 1.4]:
		_new(9)
		var time := 0.0
		while g.result().is_empty() and time < 100.0:
			var wait := time
			_start()
			_run(late)
			g.handle_input(0, {hold = true})
			g.handle_input(1, {hold = true})
			while _pc().phase in ["foukani", "vysledek"]:
				g.tick(0.05)
				time += 0.05
			time += 3.0 if wait == 0.0 else 1.5
		ok(time <= 60.0, "trvalo %.0f s" % time)


## Dvojice, která pouští chvíli po zavrzání. Odvaha se liší a po soupeřově puštění zkouší ještě kousek přidat.
func test_decent_players_finish_with_a_winner() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var draws := 0
	var rounds := 0
	var bursts := 0
	const GAMES := 200
	for n in GAMES:
		_new(n)
		while g.result().is_empty():
			_start()
			if not g.result().is_empty():
				break
			rounds += 1
			var nerve := [random.randf_range(0.25, 0.9), random.randf_range(0.25, 0.9)]
			var due := [INF, INF]
			var t := 0.0
			for p in 2:
				g.handle_input(p, {hold = true})
			while _pc().phase == "foukani":
				g.tick(0.05)
				t += 0.05
				var v := _pc()
				for p in 2:
					if due[p] == INF and (v.strain[p] or v.strain[1 - p]):
						due[p] = t + nerve[p]
					elif v.done[1 - p] and not v.done[p] and due[p] > t + 0.4:
						due[p] = t + 0.4
					if t >= due[p]:
						g.handle_input(p, {hold = false})
			bursts += _pc().burst.count(true)
			while _pc().phase == "vysledek":
				g.tick(0.05)
		draws += int(g.result().winner == -1)
	print("     plameňák: %.1f kola na hru, prasklo %.0f %%, remíz %.0f %%" % [rounds / float(GAMES),
			bursts * 50.0 / rounds, draws * 100.0 / GAMES])
	ok(draws < GAMES * 0.15)
	ok(bursts > rounds * 0.3 and bursts < rounds * 1.3, "praská tak akorát")


# --- Scéna a telefon ---

func _scene() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("plamenak")
	tree.root.add_child(s)
	s.show_view(_pc())
	return s


func test_scene_opened_after_a_burst_shows_rags_without_a_bang() -> void:
	_new()
	_blow(99.0, 0.5)
	var s := _scene()
	ok(s._birds[0].burst and not s._birds[1].burst)
	ok(s._birds[0].top() < s._birds[1].top())
	ok(s.pawns[0].down, "komu ruplo, ten leží")
	ok(not s.world.find_children("*", "GPUParticles3D", false, false).any(
			func(p: GPUParticles3D) -> bool: return p.one_shot), "stará rána se nepřehraje")
	s.free()


func test_scene_opened_while_blowing_has_the_right_size_at_once() -> void:
	_new()
	_start()
	g._limit = 1.0
	g.handle_input(0, {hold = true})
	_run(4.0)
	var s := _scene()
	ok(s._birds[0].top() > s._birds[1].top() * 1.5)
	s.free()


func test_new_round_brings_a_new_flamingo() -> void:
	_new()
	_blow(99.0, 0.5)
	var s := _scene()
	_run(2.7)
	eq(_pc().phase, "priprava")
	s.show_view(_pc())
	ok(not s._birds[0].burst and not s.pawns[0].down)
	s.free()


func test_phone_button_sends_hold_and_locks_after_release() -> void:
	_new()
	_start()
	var phone := MinigameRegistry.phone_screen("plamenak")
	tree.root.add_child(phone)
	var sent := []
	phone.input.connect(func(data: Dictionary) -> void:
		sent.append(data)
		g.handle_input(0, data))
	phone.show_view(g.view_for(0))
	phone._button.pressed_down.emit()
	_run(0.5)
	phone._button.released.emit(0.5)
	eq(sent, [{hold = true}, {hold = false}])
	phone.show_view(g.view_for(0))
	ok(not phone._button.enabled, "podruhé už foukat nejde")
	phone.free()
