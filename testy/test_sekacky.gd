extends TestCase
## Sekačky: komu patří tráva, kdo vyhrál a že se dá přesekat.

const Logic := preload("res://minihry/sekacky/logic.gd")


func _game(handicap: Array[float] = [0.0, 0.0]) -> Logic:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	g.setup({rng = rng, handicap = handicap})
	while g.view_for(0).phase == "pripravit":
		g.tick(0.05)
	return g


func _drive(g: Logic, p: int, way: Vector2, seconds: float) -> void:
	g.handle_input(p, {x = way.x, y = way.y})
	for i in roundi(seconds * 20.0):
		g.tick(0.05)
	g.handle_input(p, {x = 0.0, y = 0.0})


func _finish(g: Logic) -> Dictionary:
	for i in 1200:
		g.tick(0.05)
	return g.result()


func test_each_player_can_win() -> void:
	for p in 2:
		var g := _game()
		_drive(g, p, Vector2.RIGHT if p == 0 else Vector2.LEFT, 2.0)
		eq(_finish(g), {winner = p})


func test_untouched_game_ends_as_a_draw() -> void:
	var g := _game()
	# Na startu si každý poseká stejné kolečko.
	eq(_finish(g), {winner = -1})


func test_grass_can_be_taken_over_and_counts_fit() -> void:
	var g := _game()
	_drive(g, 0, Vector2.RIGHT, 1.2)
	var before: int = g.view_for(0).scores[0]
	g._arena.bodies[0].pos = Vector2(0, -3)
	g._arena.bodies[1].pos = Vector2(-1.5, 0)
	_drive(g, 1, Vector2.LEFT, 1.6)
	var v := g.view_for(Minigame.PC)
	ok(v.scores[0] < before, "soupeř přesekal")
	for p in 2:
		eq(v.lawn.count(p + 1), v.scores[p], "součet sedí")


func test_nobody_leaves_the_lawn() -> void:
	var g := _game()
	_drive(g, 0, Vector2(-1, -1), 6.0)
	var at: Vector2 = g.view_for(Minigame.PC).pos[0]
	ok(absf(at.x) <= Logic.SIZE.x / 2.0 and absf(at.y) <= Logic.SIZE.y / 2.0, str(at))


func test_handicap_makes_it_faster() -> void:
	var g := _game([0.1, 0.0])
	g.handle_input(0, {x = 1.0, y = 0.0})
	g.handle_input(1, {x = -1.0, y = 0.0})
	for i in 20:
		g.tick(0.05)
	var v := g.view_for(Minigame.PC)
	ok(v.pos[0].x + 4.8 > 4.8 - v.pos[1].x)


func test_nonsense_and_small_phone_view() -> void:
	var g := _game()
	for bad: Variant in [null, "x", NAN, INF, [], {}]:
		g.handle_input(0, {x = bad, y = bad})
		g.tick(0.1)
	ok(not g.view_for(0).has("lawn"), "louka do telefonu nepatří")
