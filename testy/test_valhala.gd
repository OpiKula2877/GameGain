extends TestCase

const Logic := preload("res://minihry/valhala/logic.gd")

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


func _tap(player: int, right := true) -> void:
	var at: int = _pc().at[player]
	var side: String = _pc().steps[at]
	g.handle_input(player, {side = side if right else ("L" if side == "P" else "P"), at = at})


func test_right_side_climbs() -> void:
	_new()
	_run(1.6)
	for i in 5:
		_tap(0)
	eq(_pc().at, [5, 0])


func test_mistake_falls_and_stuns() -> void:
	_new()
	_run(1.6)
	for i in 6:
		_tap(0)
	_tap(0, false)
	eq(_pc().at[0], 3)
	ok(_pc().stun[0] > 0.0)
	_tap(0)
	eq(_pc().at[0], 3, "po pádu se chvíli neběží")
	_run(1.0)
	_tap(0)
	eq(_pc().at[0], 4)


func test_fall_stops_at_the_landing() -> void:
	_new()
	_run(1.6)
	for i in 9:
		_tap(0)
	_tap(0, false)
	eq(_pc().at[0], 8, "podesta je po osmi schodech")


func test_late_tap_for_another_step_is_ignored() -> void:
	_new()
	_run(1.6)
	_tap(0)
	g.handle_input(0, {side = "L", at = 0})
	g.handle_input(0, {side = "P", at = 0})
	eq(_pc().at[0], 1)
	eq(_pc().stun[0], 0.0)


func test_first_at_the_top_wins() -> void:
	_new()
	_run(1.6)
	while _pc().at[1] < 80:
		_tap(1)
	eq(g.result(), {})
	eq(_pc().gate, 1, "brány se otevírají")
	_run(3.0)
	eq(g.result(), {}, "na brány a brko je čas se podívat")
	_run(Logic.GATE_SECONDS)
	eq(g.result(), {winner = 1, clubs = [0, 1]}, "první u brány má i Palici")


func test_time_runs_out() -> void:
	_new()
	_run(1.6)
	_tap(0)
	_run(45.0)
	eq(g.result(), {winner = 0}, "vyhrává, kdo je výš, ale bez Palice")
	eq(_pc().gate, -1)
	_new()
	_run(48.0)
	eq(g.result(), {winner = -1})


func test_staircase_has_no_long_runs() -> void:
	for seed in 30:
		_new(seed)
		var s: String = _pc().steps
		eq(s.length(), 80)
		ok(not s.contains("LLLL") and not s.contains("PPPP"), s)


func test_handicap_starts_higher() -> void:
	_new(4, [0.1, 0.0] as Array[float])
	eq(_pc().at, [4, 0])


func test_phone_sees_next_steps() -> void:
	_new()
	var v := g.view_for(1)
	eq(v.next, _pc().steps.substr(0, 6))
	ok(not v.has("steps"))


# --- Telefon ---

func _phone_for(player: int) -> PhoneGame:
	var s: PhoneGame = MinigameRegistry.phone_screen("valhala")
	s.set_meta("sent", [])
	s.input.connect(func(data: Dictionary) -> void: s.get_meta("sent").append(data))
	s.size = Vector2(405, 720)
	tree.root.add_child(s)
	s.show_view(g.view_for(player).merged({me = player}))
	return s


func _wrong(side: String) -> String:
	return "L" if side == "P" else "P"


func test_phone_runs_ahead_and_pc_agrees() -> void:
	_new()
	_run(1.6)
	var s := _phone_for(1)
	var steps: String = _pc().steps
	for i in 5:
		s.tap(steps[i])
	eq(s._at, 5, "nečeká se na odpověď")
	eq(s.get_meta("sent").map(func(d: Dictionary) -> int: return d.at), [0, 1, 2, 3, 4])
	s.show_view(g.view_for(1).merged({me = 1}))
	eq(s._at, 5, "opožděný pohled telefon nevrátí")
	for data: Dictionary in s.get_meta("sent"):
		g.handle_input(1, data)
	eq(_pc().at[1], 5)
	s.show_view(g.view_for(1).merged({me = 1}))
	eq(s._at, 5)
	s.queue_free()


func test_phone_falls_the_same_as_pc() -> void:
	_new()
	_run(1.6)
	var s := _phone_for(0)
	var steps: String = _pc().steps
	for i in 5:
		s.tap(steps[i])
	s.tap(_wrong(steps[5]))
	eq(s._at, 2)
	s.tap(steps[2])
	eq(s.get_meta("sent").size(), 6, "po pádu telefon chvíli neposílá nic")
	for data: Dictionary in s.get_meta("sent"):
		g.handle_input(0, data)
	eq([_pc().at[0], _pc().falls[0]], [s._at, s._falls])
	s.queue_free()


func test_phone_gives_in_when_pc_does_not_confirm() -> void:
	_new()
	_run(1.6)
	var s := _phone_for(0)
	s.tap(_pc().steps[0])
	eq(s._at, 1)
	s._process(0.7)
	s.show_view(g.view_for(0).merged({me = 0}))
	eq(s._at, 0, "klepnutí se ztratilo, pravdu má PC")
	s.queue_free()


func test_phone_is_deaf_before_start_and_after_end() -> void:
	_new()
	var s := _phone_for(0)
	s.tap(_pc().steps[0])
	eq(s.get_meta("sent"), [])
	_run(50.0)
	s.show_view(g.view_for(0).merged({me = 0}))
	s.tap(_pc().steps[0])
	eq(s.get_meta("sent"), [])
	s.queue_free()


## Palce smí dopadnout přes sebe, každá půlka má vlastní prst.
func test_both_thumbs_at_once() -> void:
	_new()
	_run(1.6)
	var s := _phone_for(0)
	await tree.process_frame
	await tree.process_frame
	for i in 2:
		var touch := InputEventScreenTouch.new()
		touch.index = i
		touch.pressed = true
		touch.position = s._pads[i].get_global_rect().get_center()
		s._pads[0]._input(touch)
		s._pads[1]._input(touch)
	ok(s._pads[0].is_held() and s._pads[1].is_held())
	eq(s.get_meta("sent")[0].side, "L")
	s.queue_free()


# --- Scéna ---

func _scene(view: Dictionary) -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("valhala")
	s.set_cast(["zdenda", "kapr"] as Array[String], ["Zdenda", "Karel"] as Array[String])
	tree.root.add_child(s)
	s.show_view(view)
	return s


func _view(extra: Dictionary) -> Dictionary:
	_new()
	return _pc().merged({ready_in = 0.0}, true).merged(extra, true)


func _play(s: SceneScreen, view: Dictionary, seconds: float) -> void:
	for i in roundi(seconds * 30.0):
		s.show_view(view)
		s._process(1.0 / 30.0)


func test_both_stay_in_frame_far_apart() -> void:
	for pair: Array in [[0, 0], [3, 9], [30, 2], [0, 79], [79, 40], [79, 79]]:
		var v := _view({at = pair})
		var s := _scene(v)
		_play(s, v, 2.0)
		for p in 2:
			for high: float in [0.0, 1.2]:
				var spot := s.pawns[p].global_position + Vector3(0, high, 0)
				ok(s.camera.is_position_in_frustum(spot), "%s: hráč %d je v záběru" % [pair, p])
			ok(s.camera.global_position.distance_to(s.pawns[p].global_position) > 3.0, "%s: kamera není v hráči" % [pair])
		s.queue_free()
		await tree.process_frame


func test_gate_opens_only_for_the_first() -> void:
	var v := _view({at = [70, 79]})
	var s := _scene(v)
	_play(s, v, 0.5)
	ok(not s._gate.is_open())
	v = _view({at = [70, 80], over = true, gate = 1})
	s.show_view(v)
	ok(s._gate.is_open())
	_play(s, v, 1.5)
	ok(s._outcome.is_empty(), "nápis počká, až je vidět brko")
	_play(s, v, 2.5)
	eq(s._outcome, {winner = 1})
	ok(s.pawns[1].position.distance_to(SkyStairs.WINNER) < 0.1, "vítěz stojí před branou")
	s.queue_free()


func test_scene_built_after_the_end_shows_it() -> void:
	var s := _scene(_view({at = [80, 12], over = true, gate = 0}))
	await tree.process_frame
	ok(s._gate.is_open() and s._gate.joint.visible)
	var low := s.camera.unproject_position(s.pawns[0].global_position + Vector3(0, 1.1, 0)).y / s.camera.get_viewport().get_visible_rect().size.y
	ok(low > 0.4 and low < 0.9, "vítěz je pod nápisem: %.2f" % low)
	s.queue_free()
	s = _scene(_view({at = [30, 12], over = true, left = 0.0}))
	ok(not s._gate.is_open(), "po vypršení času brána nevrzne")
	eq(s._outcome, {winner = 0})
	s.queue_free()


func test_stairs_match_the_sides() -> void:
	_new()
	var steps: String = _pc().steps
	for p in 2:
		for k in range(1, 80):
			var middle := SkyStairs.LANE * (-1.0 if p == 0 else 1.0)
			ok(signf(SkyStairs.place(p, steps, k).x - middle) == (-1.0 if steps[k - 1] == "L" else 1.0), "schod %d" % k)
	ok(SkyStairs.place(0, steps, 40).x < 0.0 and SkyStairs.place(1, steps, 40).x > 0.0)


## Nápis s výsledkem je v horní třetině, vítěz musí stát pod ním, ať brána otevřela, nebo ne.
func test_winner_on_time_stands_below_the_verdict() -> void:
	for pair: Array in [[52, 47], [10, 70]]:
		var v := _view({at = pair})
		var s := _scene(v)
		_play(s, v, 1.0)
		v = v.merged({over = true, left = 0.0}, true)
		s.show_view(v)
		await tree.create_timer(1.3).timeout
		var winner := s.pawns[0 if pair[0] > pair[1] else 1]
		var screen := s.camera.get_viewport().get_visible_rect().size.y
		var head := s.camera.unproject_position(winner.global_position + Vector3(0, 1.15, 0)).y / screen
		var feet := s.camera.unproject_position(winner.global_position).y / screen
		ok(head > 0.4 and feet < 0.95, "%s: vítěz je od %.2f do %.2f výšky" % [pair, head, feet])
		s.queue_free()
