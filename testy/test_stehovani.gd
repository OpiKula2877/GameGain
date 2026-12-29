extends TestCase

const Logic := preload("res://minihry/stehovani/logic.gd")
const DT := 1.0 / 60.0

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1, memory := {}) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng, data = memory})


## Rozjetá hra na prázdném schodišti bez zrcadlení: hráč 0 je vlevo a jde pozpátku.
func _start(seed := 1) -> void:
	_new(seed, {last_front = 0})
	g.mirror = 1.0
	_wait_for("nesou")
	g.stairs.clutter.clear()
	g.people.gone = true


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


func _push(a: Vector2, b: Vector2) -> void:
	g.handle_input(0, {x = a.x, y = a.y, live = true})
	g.handle_input(1, {x = b.x, y = b.y, live = true})


func _put(pos: Vector2, angle := 0.0) -> void:
	g.couch.pos = pos
	g.couch.angle = angle
	g.couch.stop()


func _depth() -> float:
	return g.couch.depth(g.obstacles())


# --- Gauč ---

func test_couch_follows_both_and_waits_for_one() -> void:
	_start()
	var at: Vector2 = g.couch.pos
	_push(Vector2.RIGHT, Vector2.RIGHT)
	_run(1.0)
	var both: float = g.couch.pos.x - at.x
	ok(both > 1.2, "oba táhnou: %.2f" % both)
	_start()
	_push(Vector2.ZERO, Vector2.RIGHT)
	_run(1.0)
	var one: float = g.couch.pos.x - at.x
	ok(one > 0.3 and one < both * 0.65, "jeden utáhne jen půlku: %.2f" % one)
	_start()
	_push(Vector2.LEFT, Vector2.RIGHT)
	_run(1.0)
	ok(absf(g.couch.pos.x - at.x) < 0.05, "přetahovaná gauč neposune")


func test_couch_is_rigid_and_turns_around_the_idle_end() -> void:
	_start()
	_put(Vector2(5.1, 1.1), PI / 2.0)
	var still: Vector2 = g.couch.end(0)
	_push(Vector2.ZERO, Vector2.RIGHT)
	_run(0.55)
	ok(g.couch.end(0).distance_to(still) < 0.15, "kdo stojí, drží svůj konec na místě")
	ok(absf(g.couch.end(0).distance_to(g.couch.end(1)) - StehovaniCouch.ARM * 2.0) < 0.001, "gauč se nenatáhne")
	ok(g.couch.angle < PI / 2.0 - 0.2, "a točí se: %.2f" % g.couch.angle)


func test_released_sticks_stop_the_couch() -> void:
	_start()
	_push(Vector2.RIGHT, Vector2.RIGHT)
	_run(0.6)
	_push(Vector2.ZERO, Vector2.ZERO)
	_run(1.5)
	var at: Vector2 = g.couch.pos
	_run(1.0)
	ok(g.couch.pos.distance_to(at) < 0.02)


func test_mirrored_stairs_play_the_same() -> void:
	_start()
	_push(Vector2.RIGHT, Vector2.RIGHT)
	_run(0.8)
	var right: Vector2 = _pc().pos
	_start()
	g.mirror = -1.0
	_push(Vector2.LEFT, Vector2.LEFT)
	_run(0.8)
	var left: Vector2 = _pc().pos
	ok(right.distance_to(Vector2(-left.x, left.y)) < 0.001, "zrcadlo: %s a %s" % [right, left])


# --- Nárazy ---

func test_fast_crash_counts_once_and_a_gentle_touch_does_not() -> void:
	for power: float in [1.0, 0.25]:
		_start()
		_push(Vector2(0, power), Vector2(0, power))
		_run(1.5)
		eq(_pc().hits, 1 if power == 1.0 else 0, "síla %.1f" % power)
		ok(_depth() < 0.03)


func test_sixth_crash_ends_it() -> void:
	_start()
	g.hits = Logic.MOST
	_run(0.1)
	eq(_pc().phase, "nesou", "pět se ještě snese")
	_push(Vector2(0, 1), Vector2(0, 1))
	_run(1.0)
	eq(_pc().phase, "konec")
	eq(_pc().why, "rozbity")
	_run(Logic.SHOW_SECONDS + 0.1)
	eq(g.result(), {success = false})


func test_corner_can_be_turned() -> void:
	_start()
	_put(Vector2(4.6, 2.2), 0.0)
	# Přední konec nahoru, zadní ho následuje.
	for step: Array in [[Vector2(0.6, 0), Vector2(0, -0.6), 1.6], [Vector2(0.5, -0.3), Vector2(-0.5, -0.4), 1.4], [Vector2(0.2, -0.7), Vector2(-0.7, 0), 2.4]]:
		_push(step[0], step[1])
		_run(step[2])
	ok(g.couch.pos.y < 1.0 and g.couch.end(1).x < 4.4, "gauč je za rohem: %s, %.2f" % [g.couch.pos, g.couch.angle])


## Náhodné cukání: gauč nikdy neprojde zdí a vždycky se dá zase rozhýbat.
func test_random_pushing_never_breaks_walls_or_gets_stuck() -> void:
	for seed in 16:
		_new(seed)
		_wait_for("nesou")
		for i in 1200:
			if i % 25 == 0:
				var a := Vector2.from_angle(rng.randf() * TAU)
				# Napůl táhnou spolu, ať se dostanou do každého kouta.
				_push(a, a if rng.randf() < 0.6 else Vector2.from_angle(rng.randf() * TAU))
			g.tick(0.1 if i % 60 == 0 else DT)
			g.hits = 0
			g._left = 50.0
			if _depth() > 0.03 or not StehovaniStairs.ROOM.has_point(g.couch.pos):
				ok(false, "ve zdi, seed %d: %.3f na %s" % [seed, _depth(), g.couch.pos])
				return
		if _pc().phase != "nesou":
			continue
		ok(_moves_somehow(), "zaseklý gauč, seed %d: %s, úhel %.2f" % [seed, g.couch.pos, g.couch.angle])


func _moves_somehow() -> bool:
	var pos: Vector2 = g.couch.pos
	var angle: float = g.couch.angle
	for i in 16:
		var way := Vector2.from_angle(i * TAU / 8.0)
		_push(way, way if i < 8 else -way)
		_run(0.7)
		if g.couch.pos.distance_to(pos) > 0.3 or absf(angle_difference(g.couch.angle, angle)) > 0.3:
			return true
	return false


# --- Sousedé ---

func test_neighbour_warns_before_stepping_out_and_goes_back() -> void:
	_new(3)
	_wait_for("nesou")
	var warned := 0.0
	var seen := {}
	for i in 60 * 30:
		var before: String = _pc().doors[0].state
		g.tick(DT)
		var now: String = _pc().doors[0].state
		seen[now] = true
		if now == "cvak":
			warned += DT
		if before == "cvak" and now == "venku":
			ok(warned >= StehovaniPeople.WARNING - 0.05, "varování %.2f" % warned)
			warned = 0.0
	eq(seen.size(), 3, "zavřeno, cvak, venku: %s" % [seen.keys()])


func test_neighbours_never_push_a_standing_couch() -> void:
	# Na podestě přede dveřmi a v posledním rameni, kudy se courá pán s košem.
	for spot: Array in [[Vector2(5.55, 1.1), PI / 2.0], [Vector2(0.0, StehovaniStairs.row_y(2)), 0.0]]:
		_new(3, {last_front = 0})
		_wait_for("nesou")
		g.stairs.clutter.clear()
		_put(spot[0], spot[1])
		_run(25.0)
		ok(g.couch.pos.distance_to(spot[0]) < 0.001, "gauč odstrčili na %s" % g.couch.pos)
		eq(_pc().hits, 0, "a náraz to není")


func test_neighbour_does_not_walk_home_through_the_couch() -> void:
	_new(3, {last_front = 0})
	_wait_for("nesou")
	g.stairs.clutter.clear()
	var door: Dictionary = g.people.doors[0]
	door.state = "venku"
	door.out = 1.0
	door.wait = 0.5
	# Konec gauče strčený mezi souseda a jeho dveře.
	_put(Vector2(5.04, 1.92), 2.372)
	ok(_depth() < 0.001, "na začátku nic nepřekáží: %.3f" % _depth())
	_run(6.0)
	ok(g.couch.pos.distance_to(Vector2(5.04, 1.92)) < 0.001, "gauč odstrčili na %s" % g.couch.pos)
	eq(door.state, "venku", "soused počká")
	_put(Vector2(0.0, StehovaniStairs.row_y(0)))
	_run(1.5)
	eq(door.state, "zavreno", "a pak jde domů")


func test_clutter_and_people_leave_a_way_through() -> void:
	for seed in 60:
		_new(seed)
		for c: Dictionary in g.stairs.clutter:
			ok(StehovaniStairs.ROOM.has_point(c.at))
			var free: float = StehovaniStairs.WIDTH / 2.0 + absf(c.at.y - StehovaniStairs.row_y(StehovaniStairs.row_of(c.at))) - c.r
			ok(free > StehovaniCouch.THICK * 2.0 + 0.3, "u věci %s zbývá %.2f" % [c.kind, free])
		if failures.size() > 3:
			return


# --- Konec ---

func test_couch_at_home_is_a_success() -> void:
	_start()
	_put(Vector2(2.5, StehovaniStairs.row_y(2)))
	_push(Vector2.RIGHT, Vector2.RIGHT)
	_run(2.6)
	eq(_pc().phase, "konec")
	eq(_pc().why, "doma")
	eq(g.result(), {}, "napřed ukázka")
	_run(Logic.SHOW_SECONDS)
	eq(g.result(), {success = true})


func test_nobody_touches_it() -> void:
	for step: float in [DT, 0.6, 6.0]:
		_new(3)
		var time := 0.0
		while g.result().is_empty() and time < 200.0:
			g.tick(step)
			time += step
		eq(g.result(), {success = false})
		eq(_pc().why, "pozde")
		ok(time < 80.0, "trvalo %.1f s" % time)


func test_nonsense_and_early_input() -> void:
	_new()
	var at: Vector2 = g.couch.pos
	_push(Vector2.RIGHT, Vector2.RIGHT)
	_run(1.0)
	eq(g.couch.pos, at, "před startem se nenosí")
	_push(Vector2.ZERO, Vector2.ZERO)
	_wait_for("nesou")
	for data: Dictionary in [{x = NAN, y = INF}, {x = "vpravo"}, {y = []}, {x = null, y = true}, {}]:
		g.handle_input(0, data)
	_run(0.5)
	ok(g.couch.pos.distance_to(at) < 0.01)
	g.handle_input(0, {x = 1e9, y = 0})
	g.handle_input(1, {x = 1e9, y = 0})
	_run(0.5)
	ok(g.couch.pos.is_finite() and g.couch.pos.x - at.x < 1.6, "víc než naplno to nejde")


func test_front_end_alternates_between_games() -> void:
	var memory := {}
	_new(1, memory)
	var first: int = memory.last_front
	_new(2, memory)
	eq(memory.last_front, 1 - first)
	_new(1, {last_front = "x"})
	ok(g.couch.pos.is_finite())


func test_phone_gets_only_what_it_shows() -> void:
	_start()
	var v := g.view_for(0)
	for key in ["phase", "hits", "most", "left", "progress", "why"]:
		ok(v.has(key), key)
	for key in ["pos", "angle", "doors", "clutter"]:
		ok(not v.has(key), "%s telefon nepotřebuje" % key)


# --- Obtížnost ---

func _carry(skill: float, seed: int) -> Dictionary:
	_new(seed)
	var pair := StehovaniPair.new(skill, seed)
	for i in 30 * 90:
		if not g.result().is_empty():
			break
		pair.play(g, 1.0 / 30.0)
		g.tick(1.0 / 30.0)
	var v := _pc()
	return {success = g.result().get("success", false), why = v.why, hits = v.hits, left = v.left, progress = v.progress}


func _carries(skill: float, count: int) -> Dictionary:
	var out := {wins = 0, late = 0, broken = 0, hits = 0.0, left = 0.0, progress = 0.0}
	for seed in count:
		var r := _carry(skill, seed)
		out.wins += int(r.success)
		out.late += int(r.why == "pozde")
		out.broken += int(r.why == "rozbity")
		out.hits += r.hits / float(count)
		out.left += r.left / count
		out.progress += r.progress / count
	return out


func test_decent_pair_succeeds_a_bit_more_often_than_not() -> void:
	var good := _carries(0.9, 10)
	var decent := _carries(0.5, 40)
	var random := _carries(-1.0, 8)
	print("     stěhování skvělí: ", good)
	print("     slušní: ", decent)
	print("     náhoda: ", random)
	ok(decent.wins >= 18 and decent.wins <= 32, "slušná dvojice %d z 40" % decent.wins)
	ok(good.wins >= 9, "skvělá dvojice uspěje skoro vždy")
	eq(random.wins, 0, "náhoda nestačí")
