extends TestCase

const Logic := preload("res://minihry/tanecek/logic.gd")

var g: Minigame


func _new(seed := 4) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _run(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		g.tick(1.0 / 60.0)


func _wait_for(phase: String) -> void:
	for i in 60 * 30:
		if _pc().phase == phase:
			return
		g.tick(1.0 / 60.0)
	ok(false, "nikdy: " + phase)


func _allowed(player: int) -> Array:
	return g.view_for(player).allowed


func _common() -> Array:
	var other := _allowed(1)
	return _allowed(0).filter(func(m: String) -> bool: return other.has(m))


## Švih, který telefon poslal po ms od začátku doby, jak ji viděl on.
func _step(player: int, move: String, ms := 800) -> void:
	g.handle_input(player, {move = move, beat = _pc().beat, ms = ms})


## Odehraje celou dobu i s ukázkou. Kroky "" znamenají, že se nikdo nehnul.
func _beat(a: String, b: String) -> void:
	_wait_for("doba")
	for spec: Array in [[0, a], [1, b]]:
		if spec[1] != "":
			_step(spec[0], spec[1])
	_wait_for("ukazka")


# --- Pravidla ---

func test_there_is_always_a_common_move() -> void:
	for seed in 60:
		_new(seed)
		for i in Logic.BEATS:
			_wait_for("doba")
			ok(_common().size() >= 1, "%s %s" % [_allowed(0), _allowed(1)])
			for p in 2:
				ok(not _allowed(p).has(_pc().ban), "zákaz platí pro oba")
			_beat(_allowed(0)[i % _allowed(0).size()], _allowed(1)[-1])
			if g._left <= 0.0 or not g.result().is_empty():
				break
			_run(Logic.SHOW)
			if _pc().phase == "konec":
				break


func test_match_and_secret() -> void:
	_new()
	_wait_for("doba")
	var move: String = _common()[0]
	_step(0, move)
	for who in [Minigame.PC, 1]:
		ok(not g.view_for(who).has("moves") and not g.view_for(who).has("cramps") and not g.view_for(who).has("mine"))
	eq(g.view_for(0).mine, move)
	eq(_pc().answered, [true, false], "že je vybráno, to se ví")
	_step(1, move)
	ok(not _pc().has("moves"), "čeká se na dobu, i když mají vybráno oba")
	_wait_for("ukazka")
	eq(_pc().moves, [move, move])
	eq(_pc().matches, 1)


## Dvě hry se stejným losem se liší jen krokem hráče 0. Ostatní to nesmějí poznat.
func test_views_do_not_depend_on_the_other_choice() -> void:
	var seen := []
	for i in 2:
		_new(11)
		_wait_for("doba")
		_step(0, _allowed(0)[i])
		_run(0.4)
		seen.append([_pc(), g.view_for(1)])
	eq(seen[0], seen[1])


func test_a_cramp_is_known_only_to_its_owner() -> void:
	var found := 0
	for seed in 30:
		_new(seed)
		_wait_for("doba")
		var cramp: String = g.view_for(0).cramp
		if cramp == "":
			continue
		found += 1
		ok(not _allowed(0).has(cramp))
		ok(not _pc().has("cramp") and not _pc().has("allowed"))
		_step(0, cramp)
		eq(_pc().answered, [false, false])
		_wait_for("ukazka")
		eq(_pc().cramps[0], cramp, "po kroku už to vidí všichni")
	ok(found > 5 and found < 25, "křečí %d ze 30" % found)


func test_banned_and_repeated_moves_are_refused() -> void:
	_new()
	_wait_for("doba")
	_step(0, _pc().ban)
	eq(_pc().answered, [false, false])
	var move: String = _allowed(0)[0]
	_step(0, move)
	_step(0, _allowed(0)[1])
	eq(g.view_for(0).mine, move, "první krok platí")
	_wait_for("ukazka")
	_wait_for("doba")
	eq(_pc().last[0], move)
	ok(not _allowed(0).has(move), "stejný pohyb dvakrát nejde")


func test_nonsense_is_ignored() -> void:
	_new()
	g.handle_input(0, {move = "nahoru", beat = 0, ms = 1})
	_wait_for("doba")
	for data: Dictionary in [{}, {move = 3, beat = 0}, {move = "sem", beat = 0}, {move = _allowed(0)[0]}, {move = _allowed(0)[0], beat = "x"},
			{move = _allowed(0)[0], beat = 5, ms = 10}]:
		g.handle_input(0, data)
	eq(_pc().answered, [false, false])


func test_game_ends_as_soon_as_it_is_decided() -> void:
	_new()
	for i in Logic.NEED:
		_wait_for("doba")
		var move: String = _common()[0]
		eq(g.result(), {})
		_beat(move, move)
	_wait_for("konec")
	eq(_pc().matches, Logic.NEED)
	eq(g.result(), {}, "nejdřív se slaví")
	_run(Logic.END + 0.1)
	eq(g.result(), {success = true})
	_new()
	for i in Logic.BEATS - Logic.NEED + 1:
		_beat("", "")
	_wait_for("konec")
	_run(Logic.END + 0.1)
	eq(g.result(), {success = false})


func test_two_empty_steps_are_not_a_match() -> void:
	_new()
	_beat("", "")
	eq(_pc().matches, 0)


func test_untouched_game_fails_in_time() -> void:
	_new()
	_run(35.0)
	eq(g.result(), {success = false})


func test_longest_game_fits_a_minute() -> void:
	ok(Logic.READY + Logic.BEATS * (Logic.BEAT + Logic.GRACE + Logic.SHOW) + Logic.END < 60.0)


# --- Síť ---

func test_step_made_in_time_counts_even_when_it_travels_slowly() -> void:
	_new()
	_wait_for("doba")
	var move: String = _common()[0]
	_step(0, move)
	# Telefon stihl švihnout na poslední chvíli, zpráva dorazila až po době.
	_run(Logic.BEAT + 0.2)
	eq(_pc().phase, "doba", "na zprávu se chvilku čeká")
	eq(_pc().left, 0.0)
	_step(1, move, roundi(Logic.BEAT * 1000.0) - 40)
	_wait_for("ukazka")
	eq(_pc().matches, 1)


func test_step_made_late_does_not_count_whatever_the_network() -> void:
	_new()
	_wait_for("doba")
	_step(0, _allowed(0)[0], roundi(Logic.BEAT * 1000.0) + 40)
	eq(_pc().answered, [false, false])


func test_step_from_the_last_beat_does_not_leak_into_the_next() -> void:
	_new()
	_beat("", "")
	_wait_for("doba")
	eq(_pc().beat, 1)
	g.handle_input(0, {move = _allowed(0)[0], beat = 0, ms = 1500})
	eq(_pc().answered, [false, false])


# --- Obtížnost ---

## Hráč: watch = jak často si všimne, co udělal druhý, taste = jak často sáhne po nejnápadnějším směru.
func _choose(p: int, watch: float, taste: float, random: RandomNumberGenerator) -> String:
	var ways: Array = _allowed(p)
	if random.randf() < watch:
		var seen: Array = ways.filter(func(m: String) -> bool: return m != _pc().last[1 - p])
		ways = seen if not seen.is_empty() else ways
	return ways[0] if random.randf() < taste else ways[random.randi() % ways.size()]


func _success(watch: float, taste: float) -> int:
	var won := 0
	for seed in 400:
		_new(seed)
		var random := RandomNumberGenerator.new()
		random.seed = seed + 5000
		while g.result().is_empty():
			if _pc().phase == "doba" and not _pc().answered[0]:
				for p in 2:
					_step(p, _choose(p, watch, taste, random))
			g.tick(0.1)
		won += 1 if g.result().success else 0
	return won / 4


func test_difficulty() -> void:
	var decent := _success(0.7, 0.55)
	var blind := _success(0.0, 0.0)
	var agreed := _success(0.0, 1.0)
	print("     tanecek: slušná dvojice %d %%, naslepo %d %%, dohoda na pořadí směrů %d %%" % [decent, blind, agreed])
	ok(decent >= 50 and decent <= 68, "slušná dvojice %d" % decent)
	ok(blind <= 25, "naslepo %d" % blind)
	ok(agreed <= 80, "dohoda „vždycky první dovolený“ %d" % agreed)


# --- Telefon ---

var _sent := []


func _phone(player: int) -> PhoneGame:
	var s: PhoneGame = MinigameRegistry.phone_screen("tanecek")
	_sent = []
	s.input.connect(func(d: Dictionary) -> void: _sent.append(d))
	tree.root.add_child(s)
	s.show_view(g.view_for(player).merged({me = player}))
	return s


func test_phone_sends_the_step_with_its_own_time() -> void:
	_new()
	_wait_for("doba")
	var s := _phone(0)
	await tree.process_frame
	eq(_sent, [], "postavený telefon sám nic neposílá")
	s._process(0.9)
	var move: String = _allowed(0)[0]
	s._pad.swiped.emit(move, 1.0)
	eq(_sent.size(), 1)
	eq([_sent[0].move, _sent[0].beat], [move, 0])
	ok(absi(_sent[0].ms - 900) < 60, "od začátku doby na telefonu, ne po síti: %d" % _sent[0].ms)
	s._pad.swiped.emit(_allowed(0)[1], 1.0)
	eq(_sent.size(), 1, "krok je jen jeden")
	g.handle_input(0, _sent[0])
	eq(g.view_for(0).mine, move)
	s.queue_free()


func test_phone_refuses_forbidden_and_late_steps() -> void:
	_new()
	_wait_for("doba")
	var s := _phone(0)
	s._pad.swiped.emit(_pc().ban, 1.0)
	eq(_sent, [])
	s._process(Logic.BEAT + 0.01)
	s._pad.swiped.emit(_allowed(0)[0], 1.0)
	eq(_sent, [], "doba na telefonu skončila, na síti nezáleží")
	s.queue_free()


func test_phone_built_in_the_middle_of_a_beat_goes_on_from_there() -> void:
	_new()
	_wait_for("doba")
	_run(1.5)
	var s := _phone(1)
	s._pad.swiped.emit(_allowed(1)[0], 1.0)
	ok(absi(_sent[0].ms - 1500) < 60, "%s" % [_sent])
	g.handle_input(1, _sent[0])
	s.queue_free()
	s = _phone(1)
	eq(s._pad.chosen, _pc_choice(1), "po návratu je vidět vlastní krok")
	s._pad.swiped.emit(_allowed(1)[-1], 1.0)
	eq(_sent, [], "a změnit nejde")
	s.queue_free()


func _pc_choice(player: int) -> String:
	return g.view_for(player).mine


# --- Scéna ---

func _screen() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("tanecek")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	return s


## Dvě scény po stejně dlouhé době, liší se jen tajným krokem hráče 0.
func test_scene_does_not_show_a_step_before_the_reveal() -> void:
	_new()
	_wait_for("doba")
	_step(0, _allowed(0)[0])
	_run(1.0)
	var s := await _screen()
	for d in s._dancers:
		ok(not d.sign_shown(), "šipka nad hlavou čeká na odhalení")
		eq(d.lit(), "")
	ok(absf(s.pawns[0].position.x + s.pawns[1].position.x) < 0.01, "oba stojí uprostřed svého místa")
	s.queue_free()


func test_scene_opened_during_the_reveal_shows_both_steps_at_once() -> void:
	_new()
	_wait_for("doba")
	for p in 2:
		_step(p, _allowed(p)[-1 if p == 0 else 0])
	_wait_for("ukazka")
	_run(0.5)
	var s := await _screen()
	for p in 2:
		ok(s._dancers[p].sign_shown())
		eq(s._dancers[p].lit(), _pc().moves[p])
		ok(s.pawns[p].position.distance_to(s._dancers[p].pose_at(_pc())) < 0.05, "figurka je rovnou v kroku")
	eq(s.world.find_children("*", "GPUParticles3D", false, false).size(), 0, "oslava se po výpadku neopakuje")
	s.queue_free()


func test_scene_lamps_remember_the_past() -> void:
	_new()
	_wait_for("doba")
	var move: String = _common()[0]
	_beat(move, move)
	_beat("", "")
	_wait_for("doba")
	var s := await _screen()
	eq(s._yard.lamps(), [1, -1, 0, 0, 0, 0, 0, 0, 0, 0])
	for p in 2:
		eq(s._dancers[p].used(), _pc().last[p])
	s.queue_free()


func test_both_celebrate_or_both_sulk() -> void:
	for good: bool in [true, false]:
		_new()
		while _pc().phase != "konec":
			_wait_for("doba")
			var move: String = _common()[0] if good else ""
			_beat(move, move)
			_run(Logic.SHOW + 0.05)
		var s := await _screen()
		for pawn in s.pawns:
			eq(pawn._pose, "nahoru" if good else "dolu")
		s.queue_free()
