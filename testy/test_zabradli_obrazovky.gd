extends TestCase
## Zábradlí na PC a na telefonu.

const Logic := preload("res://minihry/zabradli/logic.gd")

var log: Array[Dictionary] = []


func _view(more := {}) -> Dictionary:
	return {ready_in = 0.0, time = 12.0, wind = 0.4, force = 0.3, angle = [0.0, 0.0], swing = [0.0, 0.0],
			fallen = [-1.0, -1.0], over = false}.merged(more, true)


func _scene() -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("zabradli")
	s.set_cast(["zdenda", "kapr"] as Array[String], ["Zdenda", "Karel"] as Array[String])
	tree.root.add_child(s)
	return s


func _frames(s: SceneScreen, view: Dictionary, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		s.show_view(view)
		await tree.process_frame


func _phone(sensor: Callable) -> PhoneGame:
	var phone: PhoneGame = load("res://minihry/zabradli/phone.gd").new()
	phone.input.connect(func(data: Dictionary) -> void: log.append(data))
	phone.tilt.sensor = sensor
	phone.size = Vector2(365, 640)
	tree.root.add_child(phone)
	return phone


func _tilts() -> Array:
	return log.filter(func(d: Dictionary) -> bool: return d.has("tilt")).map(func(d: Dictionary) -> float: return d.tilt)


func _wait_tilt(phone: PhoneGame, seconds: float) -> void:
	for i in roundi(seconds * 50.0):
		phone.tilt._process(0.02)


# --- Telefon ---

func test_new_phone_asks_for_calm() -> void:
	var phone := _phone(func() -> Vector3: return Vector3(0, -9.8, 0))
	eq(log.filter(func(d: Dictionary) -> bool: return d.has("rest")), [{rest = true}], "PC se dozví, že je telefon nový")
	eq(_tilts(), [0.0], "a že se nikam nenaklání")
	phone.queue_free()


func test_level_is_taken_at_the_end_of_the_countdown() -> void:
	# Na začátku odpočtu hráč telefon ještě zvedá ze stolu.
	var hand := {at = Vector3(0, 0, -9.8)}
	var phone := _phone(func() -> Vector3: return hand.at)
	phone.show_view(_view({ready_in = 1.4, me = 0}))
	_wait_tilt(phone, 0.6)
	hand.at = Vector3(3.0, -8.0, -4.0)
	phone.show_view(_view({ready_in = 1.0, me = 0}))
	_wait_tilt(phone, 0.4)
	phone.show_view(_view({ready_in = 0.4, me = 0}))
	_wait_tilt(phone, 0.5)
	phone.show_view(_view({me = 0}))
	_wait_tilt(phone, 0.5)
	ok(absf(phone.tilt.value) < 0.03, "držení na startu je rovina: %s" % phone.tilt.value)
	ok(absf(_tilts().back()) < 0.03)
	hand.at = Vector3(9.0, -3.0, -2.0)
	_wait_tilt(phone, 1.0)
	ok(_tilts().back() > 0.9, "a náklon pak funguje")
	phone.queue_free()


func test_slider_is_as_strong_as_the_sensor() -> void:
	var top: Array[float] = []
	var hand := {at = Vector3(0, -9.8, 0)}
	var phone := _phone(func() -> Vector3: return hand.at)
	_wait_tilt(phone, 0.5)
	hand.at = Vector3(9.8, 0, 0)
	_wait_tilt(phone, 1.0)
	top.append(_tilts().back())
	phone.queue_free()
	log.clear()
	phone = _phone(func() -> Vector3: return Vector3.ZERO)
	_wait_tilt(phone, 0.5)
	ok(phone.tilt.uses_slider())
	phone.tilt.slider._began(Vector2(9000, 10))
	phone.tilt.slider._process(1.0)
	top.append(_tilts().back())
	phone.tilt.slider._ended(Vector2.ZERO, false)
	eq(_tilts().back(), 0.0, "puštěný posuvník je zase rovně")
	eq(top, [1.0, 1.0] as Array[float])
	phone.queue_free()


# --- Scéna ---

func test_scene_opened_midgame_shows_the_lean_at_once() -> void:
	var s := _scene()
	s.show_view(_view({angle = [0.6, -0.5]}))
	var a: float = s._balancers[0].lean_angle()
	var b: float = s._balancers[1].lean_angle()
	ok(a > 0.2 and b < -0.2, "%s %s" % [a, b])
	s.queue_free()


func test_scene_opened_after_a_fall_has_the_loser_on_the_mattresses() -> void:
	var s := _scene()
	s.show_view(_view({angle = [1.0, 0.1], fallen = [11.5, -1.0]}))
	ok(s.pawns[0].global_position.y < -1.2, "leží dole: %s" % s.pawns[0].global_position)
	ok(s.pawns[0].down)
	ok(s.pawns[1].global_position.y > -0.3)
	eq(s.world.find_children("*", "GPUParticles3D", false, false).filter(
			func(n: GPUParticles3D) -> bool: return n.one_shot).size(), 0, "peří létá jen při skutečném pádu")
	s.queue_free()


func test_fall_ends_on_the_mattresses() -> void:
	var s := _scene()
	s.show_view(_view({angle = [0.9, 0.0]}))
	await _frames(s, _view({angle = [1.0, 0.0], fallen = [12.0, -1.0]}), 0.15)
	ok(s.pawns[0].global_position.y > -1.5, "nejdřív letí")
	await _frames(s, _view({angle = [1.0, 0.0], fallen = [12.0, -1.0]}), 1.3)
	ok(s.pawns[0].global_position.y < -1.2 and s.pawns[0].down)
	s.queue_free()


func test_winner_celebrates_standing() -> void:
	# I ten, kdo spadl jako druhý, se postaví.
	for spec: Array in [[[11.0, -1.0], 1], [[12.0, 11.3], 0]]:
		var s := _scene()
		var v := _view({angle = [1.0, -1.0 if spec[1] == 0 else 0.5], fallen = spec[0], over = true})
		await _frames(s, v, 1.9)
		ok(not s.pawns[spec[1]].down, "vítěz stojí")
		ok(s.pawns[1 - spec[1]].down, "poražený leží")
		eq(s.pawns[spec[1]]._pose, "nahoru")
		ok(absf(s._balancers[spec[1]].lean_angle()) < 0.1, "a stojí rovně")
		s.queue_free()
