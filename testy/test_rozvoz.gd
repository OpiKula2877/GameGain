extends TestCase

const Logic := preload("res://minihry/rozvoz/logic.gd")
const DT := 1.0 / 60.0

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1, memory := {}) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng, data = memory})


## Rozjetá hra na prázdné ulici, aby se do zkoušky nic nepletlo.
func _start(seed := 1) -> void:
	_new(seed)
	_wait_for("jizda")
	g.street.cars.clear()
	g.street.holes.clear()
	g.street.walkers.clear()


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		g.tick(DT)


func _wait_for(phase: String) -> void:
	for i in 9000:
		if _pc().phase == phase:
			return
		g.tick(DT)
	ok(false, "nepřišla fáze " + phase)


func _driver() -> int:
	return _pc().driver


# --- Trasa ---

func test_route_never_crosses_itself_and_streets_have_room() -> void:
	for seed in 40:
		rng.seed = seed
		var r := RozvozRoute.make(rng)
		var spots: Array[Vector2] = []
		for i in int(r.length / 3.0):
			spots.append(r.at(i * 3.0))
		for i in spots.size():
			for j in range(i + 10, spots.size()):
				ok(spots[i].distance_to(spots[j]) > RozvozRoute.WALL * 2.0 + 2.0, "ulice se potkaly, seed %d" % seed)
		ok(absf(r.length - RozvozRoute.make(rng).length) < 40.0, "všechny trasy jsou podobně dlouhé")
		if failures.size() > 3:
			return


func test_route_is_smooth() -> void:
	rng.seed = 3
	var r := RozvozRoute.make(rng)
	var last := r.at(0.0)
	for i in range(1, int(r.length * 4.0)):
		var at := r.at(i * 0.25)
		ok(absf(at.distance_to(last) - 0.25) < 0.01, "skok v trase")
		last = at
	ok(r.at(4.0, 2.0).distance_to(r.at(4.0) + Vector2(2, 0)) < 0.01, "kladná strana je vpravo ve směru jízdy")


func test_obstacles_leave_a_way_through() -> void:
	for seed in 40:
		_new(seed)
		var all: Array = g.street.cars + g.street.holes + g.street.walkers
		ok(all.size() >= 8)
		for leg in 2:
			ok(g.street.walkers.filter(func(w: Dictionary) -> bool: return (w.s > g.route.half) == (leg == 1)).size() >= 1, "troubit má komu každý")
		for i in all.size():
			ok(absf(g.route.bend(all[i].s)) < 0.001, "překážky jsou jen na rovinkách")
			for j in range(i + 1, all.size()):
				ok(absf(all[i].s - all[j].s) >= RozvozStreet.GAP - 0.01, "mezi překážkami je místo")


# --- Jízda ---

func test_each_player_controls_only_his_part() -> void:
	_start()
	var d := _driver()
	g.handle_input(d, {gas = true, brake = true})
	_run(1.0)
	eq(_pc().speed, 0.0, "řidič nemá plyn")
	g.handle_input(1 - d, {gas = true, x = 1.0, horn = true})
	_run(1.2)
	ok(_pc().speed > 3.0)
	eq(_pc().horns, 0, "klakson má řidič")
	ok(absf(_pc().side) < 0.01, "spolujezdec netočí")
	g.handle_input(d, {x = 1.0, live = true})
	_run(0.4)
	ok(_pc().side > 0.05, "páka doprava, skútr doprava")


func test_gas_brake_and_coasting() -> void:
	_start()
	var p := 1 - _driver()
	g.handle_input(p, {gas = true})
	_run(1.3)
	var fast: float = _pc().speed
	g.handle_input(p, {gas = false})
	_run(0.5)
	var coasting: float = _pc().speed
	ok(coasting < fast and coasting > fast * 0.6, "bez plynu dojíždí")
	g.handle_input(p, {brake = true, gas = true})
	_run(0.5)
	ok(_pc().speed < coasting - 3.0, "brzda přebije plyn")
	_run(2.0)
	eq(_pc().speed, 0.0, "brzdou se necouvá")


func test_pizza_slides_only_in_a_wild_turn() -> void:
	for wild in [false, true]:
		_start()
		var s: RozvozScooter = g.scooter
		g.handle_input(_driver(), {x = 1.0})
		for i in 90:
			s.speed = RozvozScooter.FASTEST if wild else 4.0
			s.side = 0.0
			s.lean = 0.0
			s.along = 5.0
			g.tick(DT)
		if wild:
			ok(_pc().slices < Logic.SLICES, "v plné rychlosti kousek uletí")
		else:
			eq(_pc().slices, Logic.SLICES, "pomalu se nic nestane")


func test_wall_and_car_cost_a_slice_once() -> void:
	_start()
	var s: RozvozScooter = g.scooter
	s.along = 5.0
	s.side = RozvozRoute.WALL - RozvozScooter.WIDTH - 0.1
	s.speed = 10.0
	s.lean = 0.7
	_run(0.2)
	eq(_pc().slices, Logic.SLICES - 1)
	eq(_pc().crashes, 1)
	ok(s.speed < 7.0, "náraz zpomalí")
	_start()
	s = g.scooter
	g.street.cars.append({s = 12.0, side = 2.5})
	s.along = 8.0
	s.side = 2.0
	s.speed = 9.0
	_run(0.6)
	eq(_pc().slices, Logic.SLICES - 1)
	ok(s.along < 12.0, "auto se neprojede")
	g.handle_input(1 - _driver(), {gas = true})
	_run(3.0)
	ok(s.along > 14.0, "odražený skútr se dostane dál")


func test_pothole_hurts_only_at_speed() -> void:
	for fast in [true, false]:
		_start()
		g.street.holes.append({s = 9.0, side = 0.0})
		g.scooter.along = 7.0
		g.scooter.speed = 9.0 if fast else 3.0
		_run(0.9)
		eq(_pc().slices, Logic.SLICES - int(fast))


func test_horn_chases_the_drunk_away() -> void:
	for horn in [true, false]:
		_start()
		g.street.add_walker(20.0, 0.0)
		g.street.walkers[0].pause = 9.0
		g.scooter.along = 9.0
		g.scooter.speed = 9.0
		if horn:
			g.handle_input(_driver(), {horn = true})
		_run(1.6)
		eq(_pc().slices, Logic.SLICES - int(not horn))
		eq(_pc().horns, int(horn))
		eq(_pc().walkers[0].down, not horn)


func test_horn_needs_a_breath() -> void:
	_start()
	var d := _driver()
	for i in 5:
		g.handle_input(d, {horn = true})
	eq(_pc().horns, 1)
	ok(g.view_for(d).horn < 0.2)
	_run(Logic.HORN_REST)
	g.handle_input(d, {horn = true})
	eq(_pc().horns, 2)


# --- Výměna ---

func test_halfway_the_roles_swap_and_nothing_stays_pressed() -> void:
	_start()
	var first := _driver()
	g.handle_input(1 - first, {gas = true})
	g.handle_input(first, {x = 0.0})
	g.scooter.along = g.route.half - 3.0
	g.scooter.speed = 9.0
	_run(0.5)
	eq(_pc().phase, "stridani")
	eq(_driver(), 1 - first, "nové role jsou vidět hned")
	eq([g.view_for(0).driving, g.view_for(1).driving], [first == 1, first == 0])
	var left: float = _pc().left
	_run(Logic.SWAP_SECONDS * 0.5)
	eq(_pc().left, left, "při střídání čas stojí")
	eq(_pc().speed, 0.0)
	_wait_for("jizda")
	_run(1.0)
	eq(_pc().speed, 0.0, "starý plyn už neplatí")
	g.handle_input(1 - first, {gas = true})
	_run(0.5)
	eq(_pc().speed, 0.0, "a kdo ho měl, teď točí")
	g.handle_input(first, {gas = true})
	_run(0.5)
	ok(_pc().speed > 1.0)


func test_gas_held_during_the_countdown_counts() -> void:
	_new()
	g.handle_input(1 - _driver(), {gas = true})
	_run(1.0)
	eq(_pc().speed, 0.0)
	_wait_for("jizda")
	_run(0.5)
	ok(_pc().speed > 1.0, "kdo drží plyn už při odpočtu, vyrazí hned")


func test_first_driver_alternates_between_games() -> void:
	var memory := {}
	_new(1, memory)
	var first := _driver()
	_new(2, memory)
	eq(_driver(), 1 - first)
	eq(memory.last_driver, 1 - first)
	_new(1, {last_driver = "x"})
	ok(_driver() in [0, 1])


# --- Konec ---

func test_delivery_with_any_pizza_is_a_success() -> void:
	_start()
	g.scooter.along = g.route.half
	_wait_for("stridani")
	_wait_for("jizda")
	g.slices = 1
	g.scooter.along = g.route.length - 0.5
	g.handle_input(1 - _driver(), {gas = true})
	_wait_for("konec")
	eq(g.result(), {}, "napřed ukázka")
	_run(Logic.SHOW_SECONDS + 0.1)
	eq(g.result(), {success = true})


func test_empty_box_and_late_arrival_fail() -> void:
	_start()
	g.slices = 1
	g.lose_slice()
	_run(0.1)
	eq(_pc().phase, "konec")
	_run(Logic.SHOW_SECONDS + 0.1)
	eq(g.result(), {success = false})
	eq(_pc().why, "prazdno")
	for step: float in [DT, 0.6, 6.0]:
		_new(3)
		var time := 0.0
		while g.result().is_empty() and time < 200.0:
			g.tick(step)
			time += step
		eq(g.result(), {success = false})
		eq(_pc().why, "pozde")
		ok(time < 80.0, "trvalo %.1f s" % time)


func test_nonsense_early_input_and_calm() -> void:
	_new()
	for p in 2:
		g.handle_input(p, {gas = true, horn = true})
		for data: Dictionary in [{x = NAN}, {x = "vlevo", gas = 3}, {gas = "ano", brake = [], horn = 1}, {x = 900.0, brake = null}, {}]:
			g.handle_input(p, data)
	_run(1.0)
	eq(_pc().speed, 0.0, "před startem se nejede")
	eq(_pc().horns, 0)
	_wait_for("jizda")
	_run(1.0)
	ok(is_finite(_pc().speed) and _pc().pos.is_finite())
	for p in 2:
		g.handle_input(p, {x = 0.0, gas = false, brake = false, live = true})
	_run(6.0)
	eq(_pc().speed, 0.0, "klid po návratu telefonu skútr nerozjede")


func test_scooter_always_stays_in_the_street() -> void:
	for seed in 8:
		_new(seed)
		_wait_for("jizda")
		for i in 1500:
			if i % 9 == 0:
				g.handle_input(rng.randi() % 2, {x = rng.randf_range(-1, 1), gas = rng.randf() < 0.8, brake = rng.randf() < 0.1})
			g.tick(0.12 if i % 50 == 0 else DT)
			g.slices = Logic.SLICES
			ok(absf(g.scooter.side) <= RozvozRoute.WALL, "projel domem")
			ok(absf(g.scooter.lean) <= PI / 2.0, "otočil se do protisměru")
		if failures.size() > 3:
			return


func test_phone_gets_only_what_it_shows() -> void:
	_start()
	var v := g.view_for(0)
	for key in ["phase", "driving", "slices", "left", "progress", "horn", "lost"]:
		ok(v.has(key), key)
	for key in ["route", "cars", "walkers", "pos"]:
		ok(not v.has(key), "%s telefon nepotřebuje" % key)


# --- Scéna a telefon ---

func test_scene_opened_in_the_middle_shows_the_truth() -> void:
	_new(4)
	_wait_for("jizda")
	g.scooter.along = g.route.half
	_wait_for("stridani")
	_wait_for("jizda")
	g.slices = 5
	g._crashes = 3
	g._horns = 2
	g.scooter.along = g.route.half + 9.0
	g.scooter.side = 1.0
	var s: SceneScreen = MinigameRegistry.pc_screen("rozvoz")
	tree.root.add_child(s)
	s.show_view(_pc())
	s._process(DT)
	eq(s._shake, 0.0, "staré rány se nepřehrávají")
	eq(s._ride._slices.filter(func(n: Node3D) -> bool: return n.visible).size(), 5)
	var at: Vector2 = _pc().pos
	ok(s._ride.position.distance_to(Vector3(at.x, 0, at.y)) < 0.05)
	ok(s.pawns[_driver()].position.distance_to(RozvozRide.SEATS[0]) < 0.1, "na skútru sedí ten, kdo teď řídí")
	ok(s.pawns[1 - _driver()].position.distance_to(RozvozRide.SEATS[1]) < 0.1)
	g.lose_slice()
	s.show_view(_pc())
	eq(s._ride._slices.filter(func(n: Node3D) -> bool: return n.visible).size(), 4)
	s.queue_free()
	await tree.process_frame


func test_phone_swaps_controls_and_drops_the_finger() -> void:
	_start()
	var p := 1 - _driver()
	var s: PadGame = MinigameRegistry.phone_screen("rozvoz")
	var sent := []
	s.input.connect(func(d: Dictionary) -> void: sent.append(d))
	tree.root.add_child(s)
	ok(sent.all(func(d: Dictionary) -> bool: return d.get("gas") != true and d.get("brake") != true and not d.has("horn")), "nová obrazovka nic nemačká: %s" % [sent])
	s.show_view(g.view_for(p).merged({me = p}))
	ok(s._gas.visible and s._brake.visible and not s.stick.visible and not s.button.visible)
	await tree.process_frame
	s._gas._press_at(0, s._gas.get_global_rect().get_center())
	eq(sent[-1], {gas = true})
	s._brake._press_at(1, s._brake.get_global_rect().get_center())
	eq(sent[-1], {brake = true}, "brzda jde i s prstem na plynu")
	ok(s._gas.is_held())
	g.scooter.along = g.route.half
	_wait_for("stridani")
	s.show_view(g.view_for(p).merged({me = p}))
	ok(s.stick.visible and s.button.visible and not s._gas.visible and not s._brake.visible)
	ok(sent.has({gas = false}) and sent.has({brake = false}), "schovaný pedál pustí prst")
	s.button.pressed_down.emit()
	eq(sent[-1], {horn = true})
	s.queue_free()
	await tree.process_frame


# --- Obtížnost ---

func _drive(skill: float, seed: int) -> Dictionary:
	_new(seed)
	var pair := RozvozPair.new(0, skill, seed)
	var time := 0.0
	while g.result().is_empty():
		var v := _pc()
		for p in 2:
			var data := pair.play(p, v, g.route, 1.0 / 30.0)
			if not data.is_empty():
				g.handle_input(p, data)
		g.tick(1.0 / 30.0)
		time += 1.0 / 30.0
	var end := _pc()
	return {success = g.result().success, why = end.why, slices = end.slices, left = end.left, progress = end.progress}


func _drives(skill: float, count: int) -> Dictionary:
	var out := {wins = 0, late = 0, empty = 0, slices = 0.0, left = 0.0, progress = 0.0}
	for seed in count:
		var r := _drive(skill, seed)
		out.wins += int(r.success)
		out.late += int(r.why == "pozde")
		out.empty += int(r.why == "prazdno")
		out.slices += r.slices / float(count)
		out.left += r.left / float(count)
		out.progress += r.progress / float(count)
	return out


func test_decent_pair_succeeds_a_bit_more_often_than_not() -> void:
	var good := _drives(0.9, 40)
	var decent := _drives(0.5, 100)
	var weak := _drives(0.3, 40)
	var random := _drives(-1.0, 40)
	print("     rozvoz skvělí: ", good)
	print("     slušní: ", decent)
	print("     slabí: ", weak)
	print("     náhoda: ", random)
	ok(decent.wins >= 50 and decent.wins <= 65, "slušná dvojice %d %%" % decent.wins)
	ok(good.wins > 30, "skvělá dvojice uspěje skoro vždy")
	ok(weak.wins < 14 and random.wins <= 2, "náhoda nestačí")
