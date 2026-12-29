extends TestCase
## Ovce: utíkají, do ohrady chodí jen vraty a zůstanou v ní.

const Logic := preload("res://minihry/ovce/logic.gd")


func _game(seed := 2) -> Logic:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng})
	g.tick(3.1)
	return g


func _alone(g: Logic, at: Vector2) -> Dictionary:
	g._sheep.assign([g._sheep[0]])
	g._sheep[0].merge({pos = at, vel = Vector2.ZERO, drift = Vector2.ZERO, whim = 99.0, black = false}, true)
	return g._sheep[0]


func test_sheep_runs_away_from_a_shepherd() -> void:
	var g := _game()
	var s := _alone(g, Vector2(2, 2))
	g._pos = [Vector2(1, 2), Vector2(-6, 4)] as Array[Vector2]
	for i in 20:
		g.tick(0.05)
	ok(s.pos.x > 2.5, str(s.pos))


func test_through_the_gate_and_stays() -> void:
	var g := _game()
	var s := _alone(g, Vector2(0, -0.8))
	g._pos = [Vector2(0, 0.6), Vector2(-6, 4)] as Array[Vector2]
	g.handle_input(0, {x = 0.0, y = -0.6})
	for i in 60:
		g.tick(0.05)
	eq(s.home, true)
	eq(g.view_for(0).home, 1)
	for i in 200:
		g.tick(0.05)
	ok(Logic.PEN.has_point(s.pos), "v ohradě zůstane, je v %s" % s.pos)


func test_fence_holds_outside_the_gate() -> void:
	var g := _game()
	var s := _alone(g, Vector2(4, -1.2))
	g._pos = [Vector2(4, 0.4), Vector2(-6, 4)] as Array[Vector2]
	g.handle_input(0, {x = 0.0, y = -1.0})
	for i in 100:
		g.tick(0.05)
		ok(s.home or s.pos.y > Logic.FIELD.position.y, str(s.pos))


func test_success_and_failure() -> void:
	var g := _game()
	for i in Logic.NEED:
		g._sheep[i].home = true
	g.tick(0.1)
	eq(g.view_for(0).over, true)
	for i in 100:
		g.tick(0.05)
	eq(g.result(), {success = true})
	g = _game()
	for i in 1200:
		g.tick(0.05)
	eq(g.result(), {success = false}, "samy domů nepůjdou")


func test_only_one_sheep_is_black() -> void:
	for seed in 5:
		eq(_game(seed).view_for(Minigame.PC).sheep.filter(func(s: Dictionary) -> bool: return s.black).size(), 1)


func test_nonsense_and_small_phone_view() -> void:
	var g := _game()
	for bad: Variant in [null, "x", NAN, INF, [], {}]:
		g.handle_input(0, {x = bad, y = bad})
		g.tick(0.1)
	ok(is_finite(g.view_for(Minigame.PC).pos[0].x))
	ok(not g.view_for(0).has("sheep"), "stádo do telefonu nepatří")
