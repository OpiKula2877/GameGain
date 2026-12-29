extends TestCase

const Logic := preload("res://minihry/kladivo/logic.gd")
const DT := 1.0 / 60.0

var g: Minigame


func _new(handicap: Array[float] = [0.0, 0.0]) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	g.setup({rng = rng, handicap = handicap})


func _run(seconds: float) -> void:
	for i in roundi(seconds / DT):
		g.tick(DT)


## Hráč roztočí kladivo a pustí ho s odchylkou off od nejlepšího úhlu.
func _throw(p: int, off := 0.0, turn := 1, speed := 11.0) -> void:
	g.handle_input(p, {a = 0.0, w = speed * turn})
	_run(2.0)
	g.handle_input(p, {a = Logic.IDEAL - PI / 2.0 * turn + off, w = speed * turn, let = true})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func test_better_angle_and_both_directions() -> void:
	_new()
	_run(3.1)
	_throw(0, 0.0, 1)
	_throw(1, 0.0, -1)
	eq(_pc().throws[0], [100.0])
	eq(_pc().throws[1], [100.0], "druhý směr je stejně dobrý")
	_run(5.0)
	_throw(0, 0.4)
	_throw(1, 0.4, 1, 6.0)
	ok(_pc().throws[0][1] < 90.0 and _pc().throws[0][1] > 60.0)
	ok(_pc().throws[1][1] < _pc().throws[0][1], "pomaleji znamená blíž")


func test_best_of_three_wins() -> void:
	for p in 2:
		_new()
		_run(3.1)
		for i in 3:
			_throw(p, 0.0 if i == 1 else 1.2)
			_throw(1 - p, 0.3)
			_run(5.0)
		_run(4.0)
		eq(g.result(), {winner = p})


func test_untouched_is_a_draw_and_ends() -> void:
	_new()
	_run(50.0)
	eq(g.result(), {winner = -1})
	eq(_pc().throws, [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0]])


func test_nonsense_and_turning_back() -> void:
	_new()
	_run(3.1)
	for bad: Variant in [null, "x", NAN, INF, [], {}]:
		g.handle_input(0, {a = bad, w = bad, let = bad})
	eq(_pc().gone, [false, false])
	g.handle_input(0, {a = 0.0, w = 1e9})
	_run(1.0)
	ok(_pc().power[0] > 0.4 and _pc().power[0] <= 1.0)
	g.handle_input(0, {a = 0.0, w = -9.0})
	eq(_pc().power[0], 0.0, "obrácení směru začíná od nuly")


func test_handicap_helps() -> void:
	_new([0.1, 0.0])
	_run(3.1)
	_throw(0, 0.4)
	_new()
	_run(3.1)
	var helped := 0.0
	_throw(0, 0.4)
	helped = _pc().throws[0][0]
	_new([0.1, 0.0])
	_run(3.1)
	_throw(0, 0.4)
	ok(_pc().throws[0][0] > helped)


func test_finger_circles_become_speed() -> void:
	var pad := SpinPad.new()
	pad.size = Vector2(400, 400)
	tree.root.add_child(pad)
	var got := []
	pad.let_go.connect(func(a: float, w: float) -> void: got.append([a, w]))
	pad._press_at(1, Vector2(350, 200))
	for i in 12:
		await tree.create_timer(0.016).timeout
		pad._drag_to(1, Vector2(200, 200) + Vector2.from_angle(-0.15 * i) * 150.0)
	pad._release(1, Vector2(200, 200) + Vector2.from_angle(-1.65) * 150.0, false)
	eq(got.size(), 1)
	ok(got[0][1] > 3.0, "proti směru hodin je kladné, je %s" % got[0][1])
	ok(absf(got[0][0] - 1.65) < 0.05)
	pad.queue_free()
