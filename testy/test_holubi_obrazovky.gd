extends TestCase
## Holubi: scéna na střeše a kolečko na telefonu.

const Logic := preload("res://minihry/holubi/logic.gd")

var _sent: Array[Dictionary] = []


func _view(more := {}) -> Dictionary:
	return {phase = "volba", left = 6.0, round = 1, matches = 1, ready = [false, false]}.merged(more, true)


func _reveal(more := {}) -> Dictionary:
	return _view({phase = "odhaleni", left = Logic.SHOW_SECONDS, ready = [true, true], count = 57, values = [60, 52], hit = true, why = ""}).merged(more, true)


# --- Scéna ---

func _scene(view: Dictionary) -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("holubi")
	tree.root.add_child(s)
	s.show_view(view)
	return s


func _play(s: SceneScreen, view: Dictionary, seconds: float) -> void:
	for i in ceili(seconds * 30.0):
		s.show_view(view)
		s._process(1.0 / 30.0)


func test_flock_has_exactly_the_right_number_of_birds() -> void:
	for count: int in [Logic.MIN_COUNT, 41, Logic.MAX_COUNT]:
		var s := _scene(_view({phase = "priprava", left = 0.3}))
		eq(s._flock.sitting(), 0)
		_play(s, _view({phase = "ukaz", left = 2.0, count = count}), 0.8)
		eq(s._flock.sitting(), count)
		eq(s._flock.flying(), 0)
		s.free()


func test_birds_sit_apart_and_nothing_stands_in_front_of_them() -> void:
	var s := _scene(_view({phase = "ukaz", left = 1.0, count = Logic.MAX_COUNT}))
	var seats: Array[Vector3] = s._flock.seats
	eq(seats.size(), Logic.MAX_COUNT)
	# Bez okna má pohled jiný poměr stran, proto se obraz 16 : 9 počítá ručně.
	var tall := tan(deg_to_rad(s.camera.fov / 2.0))
	for i in seats.size():
		for j in i:
			ok(seats[i].distance_to(seats[j]) > 0.42, "%s a %s" % [seats[i], seats[j]])
		var seen := s.camera.global_transform.affine_inverse() * seats[i]
		ok(absf(seen.x / seen.z) < tall * 16.0 / 9.0 * 0.95 and absf(seen.y / seen.z) < tall * 0.8, "mimo obraz: %s" % seats[i])
		for box: AABB in s.obstacles():
			ok(not box.intersects_segment(s.EYE, seats[i] + Vector3(0, 0.2, 0)), "za překážkou: %s" % seats[i])
	s.free()


func test_flock_leaves_before_the_choice_and_a_late_scene_never_shows_it() -> void:
	var s := _scene(_view({phase = "ukaz", left = 0.1, count = 30}))
	eq(s._flock.sitting(), 30, "scéna postavená uprostřed ukázky má hejno hned")
	_play(s, _view(), 2.0)
	eq([s._flock.sitting(), s._flock.flying()], [0, 0])
	s.free()
	s = _scene(_view())
	eq([s._flock.sitting(), s._flock.flying()], [0, 0])
	eq(s.board_text(), "")
	eq([s.sign_text(0), s.sign_text(1)], ["", ""])
	s.free()


func test_late_reveal_shows_everything_at_once() -> void:
	var s := _scene(_reveal({left = 1.0, values = [60, -1], hit = false, why = "nic"}))
	eq(s.board_text(), "57")
	eq([s.sign_text(0), s.sign_text(1)], ["60", "?"])
	eq(s._flock.sitting(), 57)
	s.free()


func test_reveal_shows_guesses_first_and_the_truth_later() -> void:
	var s := _scene(_view())
	_play(s, _reveal(), 0.4)
	eq([s.sign_text(0), s.sign_text(1)], ["60", "52"])
	eq(s.board_text(), "")
	for i in 90:
		s.show_view(_reveal({left = Logic.SHOW_SECONDS - 0.4 - i / 30.0}))
		s._process(1.0 / 30.0)
	eq(s.board_text(), "57")
	eq(s._flock.sitting(), 57)
	_play(s, _view({phase = "priprava", round = 2, left = 1.0}), 0.8)
	eq([s.board_text(), s.sign_text(0)], ["", ""], "před dalším hejnem je čisto")
	s.free()


# --- Telefon ---

func _phone(view: Dictionary) -> PhoneGame:
	_sent.clear()
	var frame := Control.new()
	frame.size = Vector2(405, 720)
	tree.root.add_child(frame)
	var p: PhoneGame = MinigameRegistry.phone_screen("holubi")
	p.input.connect(func(data: Dictionary) -> void: _sent.append(data))
	frame.add_child(Ui.fill(p))
	p.show_view(view)
	return p


## Obtočí prst kolem středu kolečka. steps událostí po gap sekundách.
func _turn(d: PigeonDial, angle: float, steps: int, gap: float) -> void:
	var at := func(a: float) -> Vector2: return d.size / 2.0 + Vector2.from_angle(a) * 120.0
	d._began(at.call(0.0))
	for i in steps:
		d.clock += gap
		d._moved(at.call(angle * (i + 1) / steps))
	d._ended(at.call(angle), false)


func test_dial_survives_a_rebuild_and_fires_nothing_by_itself() -> void:
	var p := _phone(_view({me = 0, start = 23}))
	eq(p._dial.value, 23)
	await tree.process_frame
	await tree.process_frame
	eq(_sent, [], "postavení nic neposílá")
	p.show_view(_view({me = 0, start = 23, mine = 40}))
	eq(p._dial.value, 23, "během kola má pravdu prst")
	p.get_parent().free()
	p = _phone(_view({me = 0, start = 23, mine = 63}))
	eq(p._dial.value, 63, "po výpadku platí číslo z PC")
	p.show_view(_view({me = 0, round = 2, phase = "priprava", start = 81}))
	eq(p._dial.value, 81, "nové kolo začíná jinde")
	p.get_parent().free()


func test_slow_turn_is_fine_and_fast_turn_is_coarse() -> void:
	var p := _phone(_view({me = 0, start = 20}))
	await tree.process_frame
	_turn(p._dial, PI / 2.0, 30, 0.03)
	eq(p._dial.value, 26, "čtvrt otáčky pomalu je 6")
	p._dial.set_value(20)
	_turn(p._dial, PI / 2.0, 8, 0.012)
	ok(p._dial.value > 34 and p._dial.value < 50, "čtvrt otáčky rychle: %d" % p._dial.value)
	eq(_sent[-1].value, p._dial.value, "poslední hodnota odejde vždycky")
	ok(_sent[-1].live)
	p.get_parent().free()


func test_plus_minus_and_done() -> void:
	var p := _phone(_view({me = 1, start = 20}))
	p._plus.pressed_down.emit()
	p._plus.pressed_down.emit()
	p._minus.pressed_down.emit()
	eq(p._dial.value, 21)
	eq(_sent[-1].value, 21)
	p._done.pressed_down.emit()
	eq(_sent[-1], {value = 21, done = true})
	p.show_view(_view({me = 1, start = 20, mine = 21, ready = [false, true]}))
	ok(not p._dial.enabled and not p._done.enabled and not p._plus.enabled, "potvrzené se nemění")
	p.get_parent().free()


func test_controls_sleep_outside_the_choice() -> void:
	for phase in ["priprava", "ukaz"]:
		var p := _phone(_view({me = 0, start = 20, phase = phase}))
		ok(not p._dial.enabled and not p._done.enabled)
		p.get_parent().free()


func test_phone_does_not_spoil_the_reveal() -> void:
	var p := _phone(_reveal({me = 0, start = 20, mine = 60}))
	ok(not p._head.text.contains("Shoda"))
	p.show_view(_reveal({me = 0, start = 20, mine = 60, left = 1.0}))
	eq(p._head.text, "Shoda!")
	p.get_parent().free()
