extends TestCase
## Cesta na záchod na PC a na telefonech.

var log: Array[Dictionary] = []


func _game(seed := 5) -> Minigame:
	var g := MinigameRegistry.create("zachod")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, data = {last_walker = 1}})
	g.tick(5.1)
	return g


func _scene(view: Dictionary) -> SceneScreen:
	var s: SceneScreen = MinigameRegistry.pc_screen("zachod")
	s.set_cast(["zdenda", "kapr"] as Array[String], ["Zdenda", "Karel"] as Array[String])
	tree.root.add_child(s)
	s.show_view(view)
	return s


func _phone(g: Minigame, player: int) -> PhoneGame:
	var phone: PhoneGame = load("res://minihry/zachod/phone.gd").new()
	phone.input.connect(func(data: Dictionary) -> void: log.append(data))
	phone.size = Vector2(680, 333)
	tree.root.add_child(phone)
	phone.show_view(g.view_for(player).merged({me = player}))
	return phone


func test_each_role_has_its_own_phone() -> void:
	var g := _game()
	eq(g.walker, 0)
	var walker := _phone(g, 0)
	ok(walker.stick.is_visible_in_tree() and not walker._plan.is_visible_in_tree())
	eq(log.filter(func(d: Dictionary) -> bool: return d.x != 0.0 or d.y != 0.0), [], "po postavení se nikam nejde")
	walker.stick.moved.emit(Vector2(0.5, 0.0))
	eq(log.back(), {x = 0.5, y = 0.0, live = true})
	var guide := _phone(g, 1)
	ok(guide._plan.is_visible_in_tree() and not guide.stick.is_visible_in_tree())
	ok(guide._plan.unit() > 24.0, "plán je dost velký: %.1f" % guide._plan.unit())
	walker.queue_free()
	guide.queue_free()


func test_scene_opened_midgame_is_at_the_right_place() -> void:
	var g := _game()
	var route: PackedVector2Array = g.flat.path(g.flat.start, g.flat.goal)
	g.pos = route[route.size() / 2]
	g.bumps = 2
	var s := _scene(g.view_for(Minigame.PC))
	ok(s.pawns[0].position.distance_to(Vector3(g.pos.x, 0, g.pos.y)) < 0.01)
	ok(absf(s.camera.position.x - g.pos.x) < 0.3, "kamera je u chodce")
	ok(not s.pawns[1].visible, "kdo radí, v bytě není")
	eq(s._mum.stage, 2)
	ok(s._mum.door_angle() > 0.4, "máma už kouká")
	s.queue_free()


func test_door_opens_with_bumps() -> void:
	var g := _game()
	var s := _scene(g.view_for(Minigame.PC))
	eq(s._mum.door_angle(), 0.0)
	g._strike("zed", g.pos)
	s.show_view(g.view_for(Minigame.PC))
	eq(s._mum.stage, 1)
	s.queue_free()


func test_both_celebrate_standing_in_free_space() -> void:
	for seed in 6:
		var g := _game(seed)
		g.pos = g.flat.goal
		g.tick(0.05)
		var s := _scene(g.view_for(Minigame.PC))
		ok(s.pawns[1].visible)
		for p in s.pawns:
			ok(not p.down)
			for r: Rect2 in g.flat.solids():
				ok(ZachodFlat.gap(r, Vector2(p.position.x, p.position.z)) > 0.25, "seed %d, nikdo nestojí v nábytku" % seed)
		s.queue_free()
