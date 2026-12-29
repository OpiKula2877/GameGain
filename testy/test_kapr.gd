extends TestCase

const Logic := preload("res://minihry/kapr/logic.gd")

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


func _wait_state(player: int, state: String) -> void:
	for i in 60 * 12:
		if _pc().state[player] == state:
			return
		g.tick(1.0 / 60.0)
	ok(false, "nikdy: " + state)


## Drží napětí v zelené zóně.
func _fish(player: int, low := 0.5, high := 0.6) -> void:
	var v := _pc()
	if v.state[player] == "zabral":
		g.handle_input(player, {hold = false})
		g.handle_input(player, {hold = true})
	elif v.state[player] == "boj":
		if v.tension[player] < low:
			g.handle_input(player, {hold = true})
		elif v.tension[player] > high:
			g.handle_input(player, {hold = false})


func test_bite_needs_a_tap() -> void:
	_new()
	_run(1.6)
	g.handle_input(0, {hold = true})
	_wait_state(0, "zabral")
	_run(0.1)
	eq(_pc().state[0], "zabral", "držet předem nestačí")
	g.handle_input(0, {hold = false})
	g.handle_input(0, {hold = true})
	eq(_pc().state[0], "boj")


func test_missed_bite_comes_again() -> void:
	_new()
	_wait_state(0, "zabral")
	_run(Logic.BITE + 0.1)
	eq(_pc().state[0], "ceka")
	_wait_state(0, "zabral")


func test_holding_all_the_time_snaps_the_line() -> void:
	_new()
	_wait_state(0, "zabral")
	g.handle_input(0, {hold = true})
	_wait_state(0, "prasklo")
	ok(_pc().pulled[0] < 0.5)


func test_green_zone_pulls_the_carp_out() -> void:
	for seed in 10:
		_new(seed)
		var t := 0.0
		while g.result().is_empty() and t < 60.0:
			_fish(0)
			g.tick(1.0 / 60.0)
			t += 1.0 / 60.0
		eq(g.result(), {winner = 0})
		ok(t > 14.0 and t < 40.0, "trvalo %f" % t)


func test_same_bite_for_both() -> void:
	_new()
	_wait_state(0, "zabral")
	eq(_pc().state[1], "zabral")


func test_untouched_game_ends_as_draw() -> void:
	_new()
	_run(46.0)
	eq(g.result(), {winner = -1})


func test_quick_strike_measured_on_the_phone_gives_a_head_start() -> void:
	_new()
	_wait_state(0, "zabral")
	g.handle_input(0, {hold = true, bite = _pc().bite[0], ms = 120})
	g.handle_input(1, {hold = true, bite = _pc().bite[1], ms = 900})
	ok(_pc().pulled[0] > _pc().pulled[1] and _pc().pulled[1] > 0.0)


func test_strike_delayed_by_the_network_still_counts() -> void:
	_new()
	_wait_state(0, "zabral")
	var bite: int = _pc().bite[0]
	_run(Logic.BITE + 0.1)
	g.handle_input(0, {hold = true, bite = bite, ms = 800})
	eq(_pc().state[0], "boj")


func test_blind_tapping_scares_the_carp() -> void:
	_new()
	for i in 200:
		g.handle_input(0, {hold = i % 2 == 0})
		_run(0.05)
	eq(_pc().state[0], "ceka")
	ok(_pc().scares[0] > 0)


func test_nonsense_input_changes_nothing() -> void:
	_new()
	_wait_state(0, "zabral")
	for data: Dictionary in [{}, {hold = 1}, {hold = "ano"}, {hold = null}, {bite = 1, ms = 5}]:
		g.handle_input(0, data)
	eq(_pc().state[0], "zabral")
	g.handle_input(0, {hold = true, bite = [], ms = NAN})
	ok(_pc().pulled[0] >= 0.0 and _pc().pulled[0] <= 1.0)


# --- Scéna a telefon ---

func test_scene_opened_in_a_fight_shows_the_truth_at_once() -> void:
	_new()
	_wait_state(0, "zabral")
	while _pc().pulled[0] < 0.6:
		_fish(0)
		g.tick(1.0 / 60.0)
	var s: SceneScreen = MinigameRegistry.pc_screen("kapr")
	tree.root.add_child(s)
	s.show_view(_pc())
	ok(absf(s._tubs[0].carp.position.x) > absf(s._tubs[1].carp.position.x) + 0.3, "vytahovaný kapr je u hráče")
	ok(not s.world.find_children("*", "GPUParticles3D", false, false).any(
			func(p: GPUParticles3D) -> bool: return p.one_shot), "starý zásek se nepřehraje")
	s.free()


func test_phone_measures_the_strike_and_rest_does_not_fire() -> void:
	_new()
	_wait_state(0, "zabral")
	var phone := MinigameRegistry.phone_screen("kapr")
	var sent := []
	phone.input.connect(func(data: Dictionary) -> void: sent.append(data))
	tree.root.add_child(phone)
	phone.show_view(g.view_for(0))
	await tree.process_frame
	await tree.process_frame
	eq(sent, [{hold = false}], "po postavení jen klid")
	phone._button.pressed_down.emit()
	eq(sent[1].bite, _pc().bite[0])
	ok(sent[1].ms >= 0 and sent[1].ms < 500)
	phone.free()
