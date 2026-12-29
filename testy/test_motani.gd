extends TestCase

const Logic := preload("res://minihry/motani/logic.gd")
const DT := 1.0 / 60.0

var g: Minigame


func _new(seed := 4) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		g.tick(DT)


func _until(check: Callable) -> void:
	for i in 60 * 80:
		if check.call(_pc()):
			return
		g.tick(DT)
	ok(false, "nenastalo")


func _to_step(player: int, step: int) -> void:
	_until(func(v: Dictionary) -> bool: return v.step[player] == step and v.rest[player] <= 0.0)


## Oba dostanou stejně nasypáno, rozhodnou tahy.
func _finish(first: Array, second: Array) -> void:
	_to_step(0, 1)
	for p in 2:
		g.handle_input(p, {roll = [1.0, [first, second][p][0], 4000.0]})
	_to_step(0, 2)
	for p in 2:
		g.handle_input(p, {seal = [1.0, [first, second][p][1], 700.0]})
	_until(func(_v: Dictionary) -> bool: return not g.result().is_empty())


func test_more_exact_hand_wins_on_both_sides() -> void:
	_new()
	_finish([0.015, 0.01], [0.05, 0.04])
	eq(g.result(), {winner = 0})
	_new()
	_finish([0.05, 0.04], [0.015, 0.01])
	eq(g.result(), {winner = 1})
	_new()
	_finish([0.02, 0.02], [0.02, 0.02])
	eq(g.result(), {winner = -1}, "stejná práce je remíza")


func test_faster_stroke_gets_more_and_pouring_by_the_line_is_worth_it() -> void:
	ok(Logic.roll_points([1.0, 0.02, 3000.0]) > Logic.roll_points([1.0, 0.02, 8000.0]))
	ok(Logic.seal_points([1.0, 0.01, 500.0]) > Logic.seal_points([0.5, 0.01, 500.0]))
	eq(Logic.fill_points(range(Logic.COLUMNS).map(Logic.target)), 100)
	var pile := range(Logic.COLUMNS).map(func(i: int) -> float: return 5.0 if i in [4, 5] else 0.0)
	eq(Logic.fill_points(pile), 0)


func test_tilt_moves_the_bag() -> void:
	_new()
	g.handle_input(0, {tilt = 1.0})
	_run(5.0)
	var fill: Array = _pc().fill[0]
	ok(fill[9] > 1.0 and fill[0] == 0.0)
	ok(_pc().fill[1][9] == 0.0, "druhý sype jinam")


func test_marks_stay_secret_until_the_jury_shows_them() -> void:
	_new()
	_to_step(0, 1)
	eq(_pc().points, [[], []])
	eq(g.view_for(1).points, [[], []])


func test_untouched_game_ends_as_draw() -> void:
	_new()
	_until(func(_v: Dictionary) -> bool: return not g.result().is_empty())
	eq(g.result(), {winner = -1})


func test_nonsense_input_changes_nothing() -> void:
	_new()
	_to_step(0, 1)
	for data: Dictionary in [{}, {roll = 1}, {roll = [1.0]}, {roll = [NAN, 0.0, 0.0]}, {roll = ["a", "b", "c"]}, {seal = [1.0, 0.0, 10.0]}, {tilt = INF}]:
		g.handle_input(0, data)
	eq(_pc().step[0], 1)
	eq(_pc().roll[0], [0.0, 0.0, 0.0])
	g.handle_input(0, {roll = [0.5, 0.01, 900.0]})
	g.handle_input(0, {roll = [0.2, 0.01, 900.0]})
	eq(_pc().roll[0][0], 0.5, "zpátky se nemotá")


# --- Scéna a telefon ---

func test_scene_opened_in_the_middle_shows_the_truth_at_once() -> void:
	_new()
	_to_step(0, 1)
	g.handle_input(0, {roll = [0.6, 0.02, 2000.0]})
	var s: SceneScreen = MinigameRegistry.pc_screen("motani")
	tree.root.add_child(s)
	s.show_view(_pc())
	eq(s._sheets[0]._shown_roll, 0.6)
	eq(s._sheets[1]._shown_roll, 0.0)
	s.free()


func _phone(size: Vector2) -> Array:
	var frame := Control.new()
	frame.size = size
	tree.root.add_child(frame)
	var phone := MinigameRegistry.phone_screen("motani")
	phone.input.connect(func(data: Dictionary) -> void: g.handle_input(0, data))
	frame.add_child(Ui.fill(phone))
	phone.show_view(g.view_for(0))
	return [frame, phone]


func test_finger_along_every_curve_and_line_finishes_the_work() -> void:
	for seed in 6:
		_new(seed)
		_to_step(0, 1)
		var made := _phone(Vector2(360, 640))
		await tree.process_frame
		var pad: RollPad = made[1]._paper
		var curve := Logic.curve(_pc().curve)
		pad._began(pad.spot(curve[0]))
		for p in curve:
			pad._moved(pad.spot(p))
		eq(_pc().step[0], 2, "%s jde dojet" % _pc().curve)
		ok(_pc().roll[0][1] < 0.02, "po čáře je to přesné")
		pad._ended(pad.spot(curve[-1]), false)
		_run(Logic.BREATH + 0.1)
		made[1].show_view(g.view_for(0))
		pad._began(pad.spot(Vector2(0.08, 0.5)))
		pad._moved(pad.spot(Vector2(0.5, 0.5)))
		pad._moved(pad.spot(Vector2(0.93, 0.5)))
		eq(_pc().step[0], 3)
		eq(_pc().seal[0][0], 1.0)
		made[0].free()


func test_returned_phone_continues_the_curve() -> void:
	_new()
	_to_step(0, 1)
	g.handle_input(0, {roll = [0.5, 0.02, 1500.0]})
	var made := _phone(Vector2(360, 640))
	eq(made[1]._paper.progress(), 0.5)
	made[0].free()
