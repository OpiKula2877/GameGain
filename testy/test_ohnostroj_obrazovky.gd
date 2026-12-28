extends OhnostrojCase
## Telefon a scéna ohňostroje.

var _sent := []


func _phone(player: int) -> PhoneGame:
	var s: PhoneGame = MinigameRegistry.phone_screen("ohnostroj")
	_sent = []
	s.input.connect(func(d: Dictionary) -> void: _sent.append(d))
	tree.root.add_child(s)
	s.size = Vector2(373, 640)
	_show(s, player)
	return s


func _show(s: PhoneGame, player: int) -> void:
	s.show_view(g.view_for(player).merged({me = player}))


func _texts(root: Node) -> String:
	return " ".join(root.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))


func _finger(s: PhoneGame, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 3
	e.pressed = down
	e.position = s._fuse.get_global_transform_with_canvas() * (s._fuse.size / 2.0)
	s._fuse._input(e)


## Skutečný čas. Časovač stromu po dlouhém snímku přeskočí.
func _real(ms: int) -> void:
	var until := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < until:
		await tree.process_frame


func test_phone_measures_its_own_hold() -> void:
	_new()
	var s := _phone(0)
	await tree.process_frame
	eq(_sent, [{hold = false}], "po postavení ohlásí klid")
	_finger(s, true)
	eq(_sent[-1], {hold = true, press = 1})
	await _real(100)
	g.handle_input(0, _sent[-1])
	_show(s, 0)
	await _real(300)
	_show(s, 0)
	_finger(s, false)
	var last: Dictionary = _sent[-1]
	ok(not last.hold and absi(last.ms - 400) < 80, "od stisku po puštění: %s" % [last])
	ok(absi(last.echo - 100) < 50, "odpověď na stisk přišla za %s" % [last])
	s.queue_free()


func test_screen_taken_away_in_the_middle_of_a_hold_is_not_a_release() -> void:
	_new()
	var s := _phone(0)
	await tree.process_frame
	_finger(s, true)
	g.handle_input(0, _sent[-1])
	g.handle_input(1, {hold = true, press = 1})
	_run(3.0)
	_show(s, 0)
	# Pauza obrazovku zahodí i s prstem na ní.
	s.free()
	eq(_sent[-1], {hold = false}, "bez délky stisku")
	g.handle_input(0, _sent[-1])
	eq([_pc().phase, _pc().history, _pc().relit], ["drzeni", [], 1])


func test_release_is_silent_and_other_phone_knows_nothing() -> void:
	_new()
	_burning(3.0)
	var s := _phone(1)
	var before := _texts(s)
	g.handle_input(0, {hold = false, ms = 3000, echo = 0})
	_show(s, 1)
	eq(_texts(s), before)
	s.queue_free()


# --- Scéna ---

func _screen() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("ohnostroj")
	tree.root.add_child(s)
	for i in 3:
		s.show_view(_pc())
		await tree.process_frame
	return s


func test_scene_keeps_the_secret_while_burning() -> void:
	var seen := []
	for early: bool in [false, true]:
		_new()
		_burning(3.0)
		if early:
			g.handle_input(0, {hold = false, ms = 3000, echo = 0})
		var s := await _screen()
		ok(not s._pit.hand_shown(), "hodiny jsou zhasnuté")
		seen.append([s._stands[0].pressed(), s._stands[1].pressed(), s._stands[0].rocket.position, _texts(s.hud)])
		s.queue_free()
	eq(seen[0], seen[1])
	eq([seen[0][0], seen[0][1]], [true, true])


func test_scene_opened_mid_burn_puts_the_spark_where_it_is() -> void:
	_new()
	_burning(1.0)
	var s := await _screen()
	ok(s._pit.hand_shown())
	ok(absf(s._pit.hand_time() - _pc().clock) < 0.05)
	ok(absf(s._stands[0].burned() - _pc().clock / Logic.CLOCK_SECONDS) < 0.05, "doutnák je v půlce")
	s.queue_free()


func test_scene_opened_after_the_flight_does_not_repeat_it() -> void:
	for spread: float in [0.1, 0.9]:
		_new()
		_light(0.0, spread)
		_run(2.4)
		var s := await _screen()
		for stand in s._stands:
			ok(not stand.rocket.visible, "rakety už jsou pryč")
		eq(s.world.find_children("*", "GPUParticles3D", false, false).size(), 0)
		eq(s._pit.lamps()[0], 1 if spread < 0.4 else -1)
		s.queue_free()


func test_both_celebrate_or_both_sulk() -> void:
	for good: bool in [true, false]:
		_new()
		for i in 3:
			_light(0.0, 0.1 if good else 0.9)
		_wait_for("konec")
		var s := await _screen()
		for pawn in s.pawns:
			eq(pawn._pose, "nahoru" if good else "dolu")
		s.queue_free()
