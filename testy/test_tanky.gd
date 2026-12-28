extends TestCase

const Logic := preload("res://minihry/tanky/logic.gd")
const DT := 1.0 / 30.0

var g: Minigame
var rng := RandomNumberGenerator.new()


func _new(seed := 1, handicap: Array[float] = [0.0, 0.0]) -> void:
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng, handicap = handicap})
	_run(3.1)


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		g.tick(DT)


## Hřiště bez zdí uvnitř, tanky na daných místech.
func _open_field(a: Vector2, b: Vector2) -> void:
	_new()
	g._maze.walls.clear()
	g._maze.build_index()
	g._pos = [a, b] as Array[Vector2]


func test_maze_is_fair_and_connected() -> void:
	for seed in 40:
		rng.seed = seed
		var m := TankMaze.new(rng)
		eq(m.distances(Vector2i.ZERO).size(), TankMaze.SIZE.x * TankMaze.SIZE.y, "všude se dá dojet")
		for w: Vector3i in m.walls:
			ok(m.walls.has(TankMaze.mirror(w)), "bludiště je souměrné podle středu")
		ok(m.walls.size() > 38, "je to bludiště, zdí je %d" % m.walls.size())
		var dead := 0
		for x in TankMaze.SIZE.x:
			for y in TankMaze.SIZE.y:
				dead += 1 if m.exits(Vector2i(x, y)).size() == 1 else 0
		ok(dead <= 8, "slepých uliček je málo: %d" % dead)


func test_tank_never_drives_through_a_wall() -> void:
	for seed in 6:
		_new(seed)
		for i in 900:
			if i % 12 == 0:
				for p in 2:
					var way := Vector2.from_angle(rng.randf() * TAU)
					g.handle_input(p, {x = way.x, y = way.y, live = true})
			g.tick(0.1 if i % 50 == 0 else DT)
			for p in 2:
				var at: Vector2 = _pc().pos[p]
				ok(not g._maze.touches(at, Logic.RADIUS - 0.03), "tank %d je ve zdi %s" % [p, at])
		if failures.size() > 3:
			return


func test_small_tilt_only_turns() -> void:
	_open_field(Vector2(7, 4), Vector2(1, 1))
	g.handle_input(0, {x = 0.0, y = -0.3})
	_run(0.6)
	ok(_pc().pos[0].distance_to(Vector2(7, 4)) < 0.05, "stojí")
	ok(_pc().facing[0].dot(Vector2.UP) > 0.99, "míří nahoru")
	g.handle_input(0, {x = 0.0, y = -1.0})
	_run(0.5)
	ok(_pc().pos[0].y < 3.2, "jede")


func test_shot_hits_and_reload_takes_time() -> void:
	_open_field(Vector2(4, 4), Vector2(9, 4))
	g._facing[0] = Vector2.RIGHT
	g.handle_input(0, {fire = true})
	g.handle_input(0, {fire = true})
	eq(_pc().shots.size(), 1, "druhý výstřel čeká na nabití")
	_run(1.6)
	eq(_pc().scores, [1, 0])
	eq(_pc().hits, [0, 1])
	ok(_pc().down[1], "zasažený tank je pryč")
	g.handle_input(1, {fire = true})
	eq(_pc().shots.size(), 0, "a nestřílí")
	_run(Logic.RELOAD)
	g.handle_input(0, {fire = true})
	eq(_pc().shots.size(), 1)


func test_own_shot_is_harmless() -> void:
	_open_field(Vector2(2, 4), Vector2(12, 1))
	_run(26.0)
	g._pos = [Vector2(2, 4), Vector2(12, 1)] as Array[Vector2]
	g._facing[0] = Vector2.LEFT
	g.handle_input(0, {fire = true})
	eq(_pc().shots[0].left, 2)
	_run(1.4)
	eq(_pc().scores, [0, 0])
	ok(_pc().shots[0].pos.x > 2.5, "střela se vrátila a proletěla vlastním tankem")


func test_every_number_of_bounces_has_its_own_color() -> void:
	var colors := range(9).map(func(left: int) -> Color: return BounceColors.of(left))
	for i in 9:
		eq(colors.find(colors[i]), i, "%d odrazů vypadá jako %d" % [i, colors.find(colors[i])])


func test_bounces_grow_with_time() -> void:
	_open_field(Vector2(1, 1), Vector2(12, 6))
	var seen := []
	for i in 74:
		if seen.is_empty() or seen[-1] != _pc().bounce:
			seen.append(_pc().bounce)
		_run(1.0)
	eq(seen, [0, 2, 3, 5, 8])


func test_shot_without_bounces_dies_on_the_wall() -> void:
	_open_field(Vector2(2, 4), Vector2(12, 1))
	g._facing[0] = Vector2.LEFT
	g.handle_input(0, {fire = true})
	_run(0.8)
	eq(_pc().shots.size(), 0)
	eq(_pc().sparks, 1, "scéna ví o nárazu")


func test_shots_destroy_each_other() -> void:
	_open_field(Vector2(3, 4), Vector2(11, 4))
	g._facing = [Vector2.RIGHT, Vector2.LEFT] as Array[Vector2]
	for p in 2:
		g.handle_input(p, {fire = true})
	_run(2.0)
	eq(_pc().shots.size(), 0)
	eq(_pc().scores, [0, 0])


func test_respawn_is_far_and_safe() -> void:
	for seed in 12:
		_new(seed)
		g._hit(1)
		_run(Logic.DOWN_SECONDS + 0.1)
		var v := _pc()
		ok(not v.down[1] and v.safe[1], "tank je zpátky a chvíli nezranitelný")
		ok(v.pos[0].distance_to(v.pos[1]) > 4.0, "daleko od soupeře")
		g._hit(1)
		eq(_pc().scores[0], 1, "nezranitelný tank zásah nepočítá")


func test_five_hits_win() -> void:
	for p in 2:
		_new()
		for i in Logic.NEED:
			eq(g.result(), {})
			g._hit(1 - p)
			_run(Logic.DOWN_SECONDS + Logic.SAFE_SECONDS + 0.2)
		_run(4.0)
		eq(g.result(), {winner = p})


func test_untouched_game_is_a_draw() -> void:
	_new()
	_run(80.0)
	eq(g.result(), {winner = -1})


func test_phone_does_not_get_the_maze() -> void:
	_new()
	var v := g.view_for(0)
	for key in ["pos", "shots", "walls"]:
		ok(not v.has(key), key)
	eq(v.charge.size(), 2)


## Hráč, který jede za soupeřem a střílí, když ho vidí. miss je chyba míření v radiánech.
func _bot(p: int, miss: float, slow: float) -> void:
	var v := _pc()
	if v.phase != "hra" or v.down[p] or rng.randf() < slow:
		return
	var from: Vector2 = v.pos[p]
	var to: Vector2 = v.pos[1 - p]
	if not v.down[1 - p] and g._maze.sees(from, to):
		var way := (to - from).normalized().rotated(rng.randfn(0.0, miss))
		g.handle_input(p, {x = way.x * 0.3, y = way.y * 0.3})
		if v.charge[p] >= 1.0 and v.facing[p].dot(way) > 0.995:
			g.handle_input(p, {fire = true})
		return
	var d: Dictionary = g._maze.distances(Vector2i(to))
	var best := Vector2i(from)
	for c: Vector2i in g._maze.exits(Vector2i(from)):
		if d[c] < d[best]:
			best = c
	var drive := (Vector2(best) + Vector2(0.5, 0.5) - from).normalized()
	g.handle_input(p, {x = drive.x, y = drive.y})


func _match(seed: int, a: Array, b: Array) -> Dictionary:
	_new(seed)
	var time := 0.0
	while g.result().is_empty():
		if fmod(time, 0.1) < DT:
			_bot(0, a[0], a[1])
			_bot(1, b[0], b[1])
		g.tick(DT)
		time += DT
	return {winner = g.result().winner, time = time, hits = _pc().scores[0] + _pc().scores[1]}


func test_better_player_wins_and_length() -> void:
	var better := 0
	var time := 0.0
	var hits := 0
	for i in 24:
		var flip := i % 2 == 1
		var good := [0.03, 0.1]
		var bad := [0.22, 0.65]
		var r := _match(i, bad if flip else good, good if flip else bad)
		better += 1 if r.winner == int(flip) else 0
	for i in 16:
		var r := _match(100 + i, [0.12, 0.4], [0.12, 0.4])
		time += r.time / 16.0
		hits += r.hits
	print("tanky: lepší vyhrál %d z 24, stejně dobří hrají %.0f s, zásahů %.1f" % [better, time, hits / 16.0])
	ok(better >= 17, "lepší hráč vyhrává")
	ok(time > 25.0 and time < 75.0, "délka %.0f s" % time)
