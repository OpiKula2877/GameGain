extends TestCase
## Pojistky na obrazovkách: patra na PC, skříň a návod na telefonech.

const Logic := preload("res://minihry/pojistky/logic.gd")
const Sample := preload("res://testy/hry/pojistky.gd")
const DT := 1.0 / 60.0

var g: Minigame


func _start(seed := 4) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g = Logic.new()
	g.setup({rng = rng, data = {}})
	_run(1.6)


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		g.tick(DT)


func _electrician() -> int:
	return g.view_for(Minigame.PC).electrician


func _phone(p: int) -> PhoneGame:
	var phone := MinigameRegistry.phone_screen("pojistky")
	tree.root.add_child(phone)
	phone.size = Vector2(365, 640)
	phone.input.connect(func(data: Dictionary) -> void: g.handle_input(p, data))
	return phone


## Klepnutí na ploše skříně.
func _tap(box: PojistkyBox, i: int) -> void:
	var at := box.spots()[i].get_center()
	box._began(at)
	box._ended(at, false)


func test_order_of_buttons_is_only_in_the_book() -> void:
	for seed in 6:
		_start(seed)
		for i in 3:
			ok(not g.view_for(_electrician()).box.has("order"))
			Sample.solve(g)
			_run(1.3)


func test_each_module_lights_a_floor_and_failure_turns_them_off() -> void:
	_start()
	var s: SceneScreen = MinigameRegistry.pc_screen("pojistky")
	tree.root.add_child(s)
	for floors in 3:
		s.show_view(g.view_for(Minigame.PC))
		eq(s._house.lit, floors)
		Sample.solve(g)
		s.show_view(g.view_for(Minigame.PC))
		eq(s._house.lit, floors + 1, "patro svítí hned")
		_run(1.3)
	s.show_view(g.view_for(Minigame.PC))
	eq(s._house.lit, 3)
	s.queue_free()
	_start()
	Sample.solve(g)
	_run(1.3)
	s = MinigameRegistry.pc_screen("pojistky")
	tree.root.add_child(s)
	s.show_view(g.view_for(Minigame.PC))
	eq(s._house._on.count(true), 5, "scéna postavená uprostřed hry svítí hned")
	for i in 3:
		Sample.spoil(g)
		_run(0.9)
	s.show_view(g.view_for(Minigame.PC))
	eq(s._house.lit, 0)
	s.queue_free()
	await tree.process_frame


func test_whole_game_is_played_by_fingers() -> void:
	for seed in 4:
		_start(seed)
		var e := _electrician()
		var phone := _phone(e)
		var other := _phone(1 - e)
		await tree.process_frame
		for i in 3:
			phone.show_view(g.view_for(e).merged({me = e}))
			other.show_view(g.view_for(1 - e).merged({me = 1 - e}))
			ok(phone._box.visible and not phone._book.visible)
			ok(other._book.visible and not other._box.visible)
			await tree.process_frame
			var box: Dictionary = g.view_for(e).box
			var book: Dictionary = g.view_for(1 - e).book
			match box.kind:
				"draty":
					_tap(phone._box, box.wires.find(book.draty[box.sign]))
				"jistice":
					for k in 4:
						if book.jistice[box.sign][k]:
							_tap(phone._box, k)
					eq(g.view_for(Minigame.PC).done_in, 0.0, "páčky samy nic nepotvrdí")
					_tap(phone._box, 4)
				"tlacitka":
					for b: String in Sample._order(box, book):
						_tap(phone._box, box.buttons.find(b))
			ok(g.view_for(Minigame.PC).done_in > 0.0, "%s, semínko %d" % [box.kind, seed])
			phone.show_view(g.view_for(e).merged({me = e}))
			_run(1.3)
		_run(3.0)
		eq(g.result(), {success = true})
		phone.queue_free()
		other.queue_free()
		await tree.process_frame


func test_slipped_finger_and_locked_box_do_nothing() -> void:
	_start()
	var e := _electrician()
	var phone := _phone(e)
	await tree.process_frame
	phone.show_view(g.view_for(e).merged({me = e}))
	await tree.process_frame
	var box: PojistkyBox = phone._box
	var sent := []
	box.acted.connect(func(data: Dictionary) -> void: sent.append(data))
	box._began(box.spots()[0].get_center())
	box._moved(box.spots()[3].get_center())
	box._ended(box.spots()[3].get_center(), false)
	eq(sent, [])
	phone.show_view(g.view_for(e).merged({me = e, wrong = 0.5}, true))
	_tap(box, 0)
	eq(sent, [])
	phone.queue_free()
	await tree.process_frame
