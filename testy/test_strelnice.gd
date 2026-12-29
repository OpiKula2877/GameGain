extends TestCase
## Střelnice: body za terče, nabíjení, společné terče a zlatý trpaslík.

const Logic := preload("res://minihry/strelnice/logic.gd")


func _game(handicap: Array[float] = [0.0, 0.0]) -> Logic:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	g.setup({rng = rng, handicap = handicap})
	while g.view_for(0).phase == "pripravit":
		g.tick(0.05)
	return g


func _first(g: Logic, kind: String) -> Dictionary:
	for t in g._targets:
		if t.kind == kind and absf(t.pos.x) < 5.0:
			return t
	return {}


func _shoot(g: Logic, p: int, at: Vector2) -> void:
	g._reload[p] = 0.0
	g._aim[p] = at
	g.handle_input(p, {fire = true})


func _finish(g: Logic) -> Dictionary:
	for i in 1000:
		g.tick(0.05)
	return g.result()


func test_points_by_target() -> void:
	for kind: String in ["plechovka", "kachna", "mala"]:
		var g := _game()
		_shoot(g, 0, _first(g, kind).pos)
		eq(g.view_for(0).scores, [Logic.POINTS[kind], 0], kind)
		eq(g.view_for(0).last[0], kind)


func test_target_belongs_to_the_first_shot() -> void:
	var g := _game()
	var at: Vector2 = _first(g, "plechovka").pos
	_shoot(g, 1, at)
	_shoot(g, 0, at)
	eq(g.view_for(0).scores, [0, 1])
	for i in 90:
		g.tick(0.05)
	_shoot(g, 0, at)
	eq(g.view_for(0).scores, [1, 1], "plechovku zase někdo postavil")


func test_golden_gnome_comes_and_pays_most() -> void:
	var g := _game()
	var gnome := g._targets[-1]
	for i in 400:
		if gnome.down == 0.0 and absf(gnome.pos.x) < 3.0:
			break
		g.tick(0.05)
	eq(gnome.down, 0.0)
	_shoot(g, 1, gnome.pos)
	eq(g.view_for(0).scores, [0, 5])
	ok(gnome.down > 0.0)


func test_reload() -> void:
	var g := _game()
	g.handle_input(0, {fire = true})
	g.handle_input(0, {fire = true})
	eq(g.view_for(0).fired[0], 1)


func test_winner_draw_and_end_without_touch() -> void:
	eq(_finish(_game()), {winner = -1})
	for p in 2:
		var g := _game()
		_shoot(g, p, _first(g, "kachna").pos)
		eq(_finish(g), {winner = p})


func test_aim_stays_in_the_booth_and_nonsense() -> void:
	var g := _game()
	for bad: Variant in [null, "x", NAN, INF, [], {}, 3]:
		g.handle_input(0, {x = bad, y = bad, fire = bad})
		g.tick(0.2)
	eq(g.view_for(0).fired[0], 0)
	g.handle_input(0, {x = 1.0, y = -1.0})
	for i in 100:
		g.tick(0.05)
	eq(g.view_for(Minigame.PC).aim[0], Logic.HIGH)


func test_handicap_reloads_faster() -> void:
	var g := _game([0.1, 0.0])
	for p in 2:
		g.handle_input(p, {fire = true})
	g.tick(0.3)
	var charge: Array = g.view_for(0).charge
	ok(charge[0] > charge[1])


## Terč musí být na obrazovce přesně tam, kde ho má logika.
func test_scene_puts_targets_under_the_crosshair() -> void:
	var s: SceneScreen = MinigameRegistry.pc_screen("strelnice")
	tree.root.add_child(s)
	var g := _game()
	s.show_view(g.view_for(Minigame.PC))
	for at: Vector2 in [Vector2(-5, 4.2), Vector2(3, 2)]:
		var a := s.camera.unproject_position(s._at(at, -1.25))
		var b := s.camera.unproject_position(s._at(at, 1.6))
		ok(a.distance_to(b) < 6.0, "%s a %s" % [a, b])
	s.queue_free()
