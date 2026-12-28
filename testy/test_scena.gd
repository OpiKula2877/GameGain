extends TestCase
## Pomůcky základu scén a co musí umět scéna i telefon každé minihry.


func _scene() -> SceneScreen:
	var s := SceneScreen.new()
	tree.root.add_child(s)
	s.actor(0, Vector3(-1, 0, 0), 0.0, 1.0)
	s.actor(1, Vector3(1, 0, 0), 0.0, 1.0)
	return s


func _texts(root: Node) -> Array:
	return root.find_children("*", "Label", true, false).filter(
			func(l: Label) -> bool: return l.is_visible_in_tree()).map(func(l: Label) -> String: return l.text)


func test_news_ignores_the_first_view() -> void:
	# Po výpadku se scéna staví uprostřed hry a staré body nesmí spustit oslavu.
	var s := _scene()
	ok(not s.news("body", [2, 1]))
	ok(not s.news("body", [2, 1]))
	ok(s.news("body", [2, 2]))
	ok(not s.news("body", [2, 2]))
	ok(not s.news("jine", 1), "každý údaj se hlídá zvlášť")
	s.queue_free()


func test_countdown() -> void:
	var s := _scene()
	s.countdown(2.4)
	ok(_texts(s.hud).has("3"))
	s.countdown(0.3)
	ok(_texts(s.hud).has("1"))
	s.countdown(0.0)
	ok(_texts(s.hud).has("TEĎ!"))
	await tree.create_timer(1.0).timeout
	eq(_texts(s.hud), [], "povel sám zmizí")
	s.queue_free()
	s = _scene()
	s.countdown(0.0)
	eq(_texts(s.hud), [], "scéna postavená uprostřed hry nestartuje")
	s.queue_free()


func test_rounds_on_screen() -> void:
	var s := _scene()
	var v := Rounds.new(2, 3, 20.0).view()
	s.show_rounds(v)
	ok(_texts(s.hud).has("3"))
	v.merge({phase = "hra", ready_in = 0.0, left = 7.2, scores = [1, 0]}, true)
	s.show_rounds(v)
	ok(_texts(s.hud).any(func(t: String) -> bool: return t.contains("8")), "zbývá 8 s")
	s.queue_free()


func test_present_for_one_player() -> void:
	var s := SceneScreen.new()
	tree.root.add_child(s)
	s.actor(1, Vector3.ZERO, 0.0, 1.0)
	s.present({points = 2}, "Dva body")
	ok(_texts(s.hud).has("Dva body"))
	eq(s.pawns[0]._pose, "nahoru", "kdo něco získal, slaví")
	s.present({})
	s.present({points = 0})
	ok(_texts(s.hud).has("Tak nic."))
	s.queue_free()


func test_present_happens_once_and_can_be_taken_back() -> void:
	var s := _scene()
	var sparks := func() -> int: return s.world.find_children("*", "GPUParticles3D", false, false).size()
	s.present({winner = 1})
	var first: int = sparks.call()
	ok(first > 0)
	s.present({winner = 1})
	eq(sparks.call(), first, "pohled chodí každý snímek, oslava je jedna")
	ok(_texts(s.hud).any(func(t: String) -> bool: return t.contains("Hráč 2")), "je vidět, kdo vyhrál")
	s.present({})
	eq(_texts(s.hud), [])
	s.present({success = false})
	eq(_texts(s.hud).size(), 1)
	s.queue_free()


func test_pawn_arms_exist_for_every_character() -> void:
	for id: String in Pawn.HEAD:
		var p := Pawn.new(id, 0)
		tree.root.add_child(p)
		for pose in ["vpred", "nahoru", "stranou", "dolu", "klid"]:
			p.reach(pose, 0.01)
		for s in 2:
			ok(p._arms.arm(s).get_child_count() > 0, "%s má obě ruce" % id)
			ok(p._arms.turn(s, "nahoru").get_angle() + p._arms.turn(s, "vpred").get_angle() > 0.5, "%s rukou hne" % id)
		p.queue_free()


func test_pawn_calms_down_after_walking() -> void:
	var p := Pawn.new("bob", 0)
	tree.root.add_child(p)
	for i in 20:
		p.stride(3.0, 0.05)
	ok(absf(p._figure.rotation.z) > 0.001 or p._figure.position.y > 0.001)
	for i in 60:
		p.stride(0.0, 0.05)
	eq([p._figure.rotation.z, p._figure.position.y], [0.0, 0.0])
	p.queue_free()


func test_scene_can_be_built_in_the_middle_of_any_moment() -> void:
	for id in games():
		for m: Dictionary in GameSample.of(id).moments():
			var s: SceneScreen = MinigameRegistry.pc_screen(id)
			s.set_cast(["zdenda", "kapr"] as Array[String], ["Zdenda", "Karel"] as Array[String])
			tree.root.add_child(s)
			for i in 3:
				s.show_view(m.pc)
				await tree.process_frame
			s.queue_free()
			await tree.process_frame


## Nejmenší displej 360 × 640 má v bodech hry 405 × 720, na šířku 720 × 405.
func test_every_phone_screen_fits_the_smallest_display() -> void:
	for id in games():
		var display := Vector2(720, 405) if MinigameRegistry.create(id).info().get("landscape", false) else Vector2(405, 720)
		for m: Dictionary in GameSample.of(id).moments():
			for p in 2:
				var frame := Control.new()
				frame.size = display
				tree.root.add_child(frame)
				var s: PhoneScreen = load("res://ovladac/screens/minigame.gd").new()
				frame.add_child(Ui.fill(s))
				s.show_view({id = id, player = p, game = m.phones[p]})
				for i in 2:
					await tree.process_frame
				ok(s.size.x <= display.x and s.size.y <= display.y, "%s: %s" % [id, s.size])
				frame.queue_free()
