extends TestCase

const Logic := preload("res://minihry/zachod/logic.gd")
const STEP := 1.0 / 60.0

var g: Minigame


func _new(seed := 4, data := {}) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, data = data})


func _start(seed := 4) -> void:
	_new(seed)
	_run(Logic.READY + 0.05)


func _run(seconds: float) -> void:
	for i in roundi(seconds / STEP):
		g.tick(STEP)


func _walk(way: Vector2, seconds: float) -> void:
	g.handle_input(g.walker, {x = way.x, y = way.y})
	_run(seconds)


## Prázdný pokoj 8 × 6 kolem počátku, záchod daleko.
func _empty_room() -> void:
	_start()
	g.flat.walls.assign([Rect2(-4.1, -3.1, 8.2, 0.2), Rect2(-4.1, 2.9, 8.2, 0.2), Rect2(-4.1, -3.1, 0.2, 6.2), Rect2(3.9, -3.1, 0.2, 6.2)])
	g.flat.items.assign([{kind = "zachod", rect = Rect2(50, 50, 1, 1), turn = 0.0}])
	g.flat.toys.clear()
	g.cat.gone = true
	g.pos = Vector2.ZERO


static func _gap(r: Rect2, at: Vector2) -> float:
	return at.distance_to(at.clamp(r.position, r.end))


func _clear(at: Vector2) -> float:
	var least := INF
	for r: Rect2 in g.flat.solids():
		least = minf(least, _gap(r, at))
	return least


# --- Byt ---

func test_every_flat_can_be_walked() -> void:
	for seed in 40:
		_new(seed)
		var f: ZachodFlat = g.flat
		var route: PackedVector2Array = f.path(f.start, f.goal)
		ok(route.size() > 5, "seed %d má cestu" % seed)
		ok(f.length(route) >= ZachodFlat.SHORTEST and f.length(route) <= ZachodFlat.LONGEST, "seed %d, délka %.1f" % [seed, f.length(route)])
		for at in route:
			ok(_clear(at) > Logic.RADIUS + 0.04, "seed %d, na cestě je %.2f místa" % [seed, _clear(at)])
		eq(f.rooms.size(), 8)
		for room: Dictionary in f.rooms:
			ok(f.path(f.start, f.free_near(room.rect.get_center())).size() > 0, "seed %d, pokoj %s je dostupný" % [seed, room.kind])


func test_toys_never_block_the_way() -> void:
	for seed in 60:
		_new(seed)
		var f: ZachodFlat = g.flat
		ok(f.toys.size() >= 4)
		for toy: Dictionary in f.toys:
			ok(f.start.distance_to(toy.pos) > 1.5, "na startu nic neleží")
		ok(f.path_around_toys().size() > 0, "seed %d" % seed)


func test_flats_differ() -> void:
	var kinds := {}
	for seed in 20:
		_new(seed)
		kinds["%s %s" % [g.flat.start, g.flat.goal]] = true
	ok(kinds.size() > 14, "%d různých" % kinds.size())


# --- Chůze ---

func test_good_walk_gets_there() -> void:
	for seed in 12:
		_start(seed)
		g.flat.toys.clear()
		g.cat.gone = true
		var route: PackedVector2Array = g.flat.path(g.flat.start, g.flat.goal)
		var i := 0
		var t := 0.0
		while g.phase == "hra" and t < 70.0:
			while i < route.size() - 1 and g.pos.distance_to(route[i]) < 0.2:
				i += 1
			var way: Vector2 = (route[i] - g.pos).normalized() * 0.8
			g.handle_input(g.walker, {x = way.x, y = way.y})
			g.tick(STEP)
			t += STEP
		eq(g.view_for(Minigame.PC).why, "zachod", "seed %d" % seed)
		eq(g.bumps, 0)
		eq(g.result(), {}, "nejdřív se výsledek ukáže")
		_run(6.0)
		eq(g.result(), {success = true})


func test_walls_hold_and_nobody_gets_stuck() -> void:
	var rng := RandomNumberGenerator.new()
	for seed in 10:
		_start(seed)
		rng.seed = seed
		for i in 40:
			var way := Vector2.from_angle(rng.randf() * TAU) * 9.0
			g.handle_input(g.walker, {x = way.x, y = way.y})
			for k in 45:
				g.bumps = 0
				g._left = 60.0
				g.tick(STEP)
				ok(_clear(g.pos) > Logic.RADIUS - 0.02, "seed %d, zeď pustila na %.3f" % [seed, _clear(g.pos)])
			if failures.size() > 2 or g.phase != "hra":
				break
		if g.phase == "hra":
			var before: Vector2 = g.pos
			var out: PackedVector2Array = g.flat.path(g.flat.free_near(g.pos), g.flat.goal)
			ok(out.size() > 0, "seed %d, z místa %s vede cesta" % [seed, g.pos])
			var free := false
			for k in 8:
				_walk(Vector2.from_angle(k * TAU / 8.0), 0.3)
				free = free or g.pos.distance_to(before) > 0.25
			ok(free, "seed %d, jde se hnout" % seed)


func test_stops_when_released() -> void:
	_empty_room()
	_walk(Vector2.RIGHT, 0.6)
	ok(g.pos.x > 0.6, "%s" % g.pos)
	g.handle_input(g.walker, {x = 0.0, y = 0.0})
	_run(0.5)
	var at: Vector2 = g.pos
	_run(0.5)
	ok(at.distance_to(g.pos) < 0.01)


func test_stutter_changes_nothing() -> void:
	_empty_room()
	_walk(Vector2(1, 0.4), 1.0)
	var smooth: Vector2 = g.pos
	_empty_room()
	g.handle_input(g.walker, {x = 1.0, y = 0.4})
	for i in 4:
		g.tick(0.25)
	ok(smooth.distance_to(g.pos) < 0.05, "%s %s" % [smooth, g.pos])


# --- Rány ---

func test_running_into_a_wall_is_one_bump() -> void:
	_empty_room()
	_walk(Vector2.RIGHT, 4.0)
	eq(g.bumps, 1, "opírat se o zeď není další rána")
	eq(g.view_for(Minigame.PC).bump.kind, "zed")


func test_sliding_along_a_wall_is_one_bump() -> void:
	_empty_room()
	# Zeď ze dvou kusů, spára uprostřed nesmí nic přidat.
	g.flat.walls[1] = Rect2(-4.1, 2.9, 4.1, 0.2)
	g.flat.walls.append(Rect2(0, 2.9, 4.1, 0.2))
	g.pos = Vector2(-3.4, 2.0)
	_walk(Vector2(0.6, 0.8), 3.6)
	ok(g.pos.x > 0.8, "podél zdi se klouže: %s" % g.pos)
	eq(g.bumps, 1)


func test_grace_after_a_bump() -> void:
	_empty_room()
	g.pos = Vector2(3.2, 0)
	_walk(Vector2.RIGHT, 0.5)
	eq(g.bumps, 1)
	_walk(Vector2.LEFT, 0.25)
	_walk(Vector2.RIGHT, 0.4)
	eq(g.bumps, 1, "hned po ráně se druhá odpouští")
	_walk(Vector2.LEFT, 1.0)
	_walk(Vector2.RIGHT, 1.6)
	eq(g.bumps, 2)


func test_third_bump_wakes_mum() -> void:
	_empty_room()
	for i in 3:
		ok(g.phase == "hra")
		_walk(Vector2.LEFT if i % 2 else Vector2.RIGHT, 5.5)
	eq(g.view_for(Minigame.PC).why, "mama")
	eq(g.bumps, 3)
	_run(6.0)
	eq(g.result(), {success = false})


func test_toy_squeaks_once() -> void:
	_empty_room()
	g.flat.toys.assign([{id = 7, kind = "kachna", pos = Vector2(1.5, 0)}])
	_walk(Vector2.RIGHT, 1.2)
	eq(g.bumps, 1)
	eq(g.view_for(Minigame.PC).bump.kind, "kachna")
	eq(g.flat.toys.size(), 0, "odkopnutá hračka zmizí")
	ok(g.pos.x > 1.5, "a nedrží")


func test_time_runs_out() -> void:
	_new()
	_run(Logic.READY + Logic.SECONDS + 0.2)
	eq(g.view_for(Minigame.PC).why, "pozde")
	_run(5.0)
	eq(g.result(), {success = false})
	ok(Logic.READY + Logic.SECONDS + Logic.SHOW_SECONDS < 72.0)


# --- Kocour ---

func test_cat_never_walks_into_a_standing_walker() -> void:
	for seed in 30:
		_start(seed)
		var way: PackedVector2Array = g.cat.way
		if way.is_empty():
			continue
		g.flat.toys.clear()
		g.pos = way[way.size() / 2]
		g.cat.along = 0.0
		var nearest := INF
		for i in 60 * 25:
			g._left = 60.0
			g.tick(STEP)
			nearest = minf(nearest, g.pos.distance_to(g.cat.pos))
		eq(g.bumps, 0, "seed %d" % seed)
		ok(nearest > Logic.RADIUS + ZachodCat.RADIUS, "seed %d, nejblíž %.2f" % [seed, nearest])


func test_stepping_on_the_cat_counts_and_the_cat_leaves() -> void:
	_empty_room()
	g.cat.gone = false
	g.cat.way = PackedVector2Array([Vector2(1.6, 0), Vector2(1.6, 0.1)])
	g.cat.pos = Vector2(1.6, 0)
	_walk(Vector2.RIGHT, 1.4)
	eq(g.bumps, 1)
	eq(g.view_for(Minigame.PC).bump.kind, "kocour")
	ok(g.cat.gone)
	eq(g.view_for(Minigame.PC).cat, null)
	eq(g.view_for(1 - g.walker).cat, null)


func test_most_flats_have_a_cat() -> void:
	var cats := 0
	for seed in 30:
		_new(seed)
		cats += 1 if not g.cat.gone else 0
	ok(cats >= 24, "%d z 30" % cats)


# --- Tajemství a role ---

func test_walker_phone_knows_nothing() -> void:
	_start()
	var v: Dictionary = g.view_for(g.walker)
	eq(v.walking, true)
	for key: String in ["plan", "pos", "heading", "cat", "walls", "items", "floors", "toys", "goal"]:
		ok(not v.has(key), "telefon ve tmě nesmí znát %s" % key)
	_run(Logic.SECONDS + 1.0)
	ok(not g.view_for(g.walker).has("plan"))


func test_guide_sees_the_plan_but_no_toys() -> void:
	_new()
	var v: Dictionary = g.view_for(1 - g.walker)
	eq(v.walking, false)
	eq(v.plan.walls, g.flat.walls, "plán je vidět už při odpočtu")
	ok(v.has("pos") and v.has("cat"))
	ok(not v.has("toys") and not v.plan.has("toys"), "o hračkách ví jen ten, kdo jde")


func test_pc_shows_only_the_lit_circle() -> void:
	for seed in 25:
		_new(seed)
		var spots: Array = Array(g.flat.path(g.flat.start, g.flat.goal))
		for i in range(0, spots.size(), 7):
			g.pos = spots[i]
			var v: Dictionary = g.view_for(Minigame.PC)
			eq(v.plan, null)
			ok(v.floors.size() > 0)
			for w: Rect2 in v.walls:
				for corner: Vector2 in [w.position, w.end]:
					ok(corner.distance_to(g.pos) < Logic.LIGHT + 0.25, "zeď končí se světlem")
			for item: Dictionary in v.items:
				ok(_gap(item.rect, g.pos) < Logic.LIGHT)
			for toy: Dictionary in v.toys:
				ok(toy.pos.distance_to(g.pos) < Logic.LIGHT + 0.3)
			for floor_piece: Dictionary in v.floors:
				ok(Rect2(g.pos, Vector2.ZERO).grow(Logic.LIGHT + 0.01).encloses(floor_piece.rect))
			if v.cat != null:
				ok(v.cat.pos.distance_to(g.pos) < Logic.LIGHT + 0.3)
		if failures.size() > 3:
			return


func test_pc_sees_everything_after_the_end() -> void:
	_new()
	_run(Logic.READY + Logic.SECONDS + 0.2)
	ok(g.view_for(Minigame.PC).plan != null, "po konci se rozsvítí")


func test_roles_take_turns() -> void:
	var data := {}
	_new(1, data)
	var first: int = g.walker
	_new(2, data)
	eq(g.walker, 1 - first)
	_new(3, data)
	eq(g.walker, first)
	for bad: Variant in ["x", 7, null, 1.5]:
		_new(4, {last_walker = bad})
		ok(g.walker in [0, 1])


func test_nonsense_and_foreign_input() -> void:
	_empty_room()
	g.handle_input(1 - g.walker, {x = 1.0, y = 0.0})
	_run(0.5)
	eq(g.pos, Vector2.ZERO, "navigátor nechodí")
	for x: Variant in [NAN, INF, "a", null, [], {}, true]:
		g.handle_input(g.walker, {x = x, y = x})
		_run(0.05)
		ok(g.pos.is_finite())
	g.handle_input(g.walker, {x = 1e9, y = 0.0})
	_run(1.0)
	ok(g.pos.x < Logic.SPEED + 0.2, "rychleji než naplno to nejde")


# --- Obtížnost ---

func _success(skill: float, count: int) -> int:
	var good := 0
	for seed in count:
		_new(seed + 300)
		var pair := ZachodPair.new(skill, seed)
		while g.result().is_empty():
			var data := pair.play(g, STEP)
			if not data.is_empty():
				g.handle_input(g.walker, data)
			g.tick(STEP)
		good += 1 if g.result().success else 0
	return good


func test_pair_that_talks_beats_blind_walking() -> void:
	ok(_success(-1.0, 10) <= 1, "naslepo se nedojde")
	var good := _success(0.95, 10)
	ok(good >= 6, "sehraná dvojice dojde: %d z 10" % good)
