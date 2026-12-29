extends TestCase

const Logic := preload("res://minihry/pojistky/logic.gd")

var g: Minigame


func _new(seed := 4, handicap: Array[float] = [0.0, 0.0]) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, handicap = handicap})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _run(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		g.tick(1.0 / 60.0)


## Správné tahy podle návodu, tak jak by je složili dva domluvení hráči.
func _solve() -> void:
	var e: int = _pc().electrician
	var box: Dictionary = g.view_for(e).box
	var book: Dictionary = g.view_for(1 - e).book
	match box.kind:
		"draty":
			g.handle_input(e, {cut = book.draty[box.sign]})
		"jistice":
			g.handle_input(e, {set = book.jistice[box.sign]})
		"tlacitka":
			for row: Array in book.tlacitka:
				if box.buttons.all(func(b: String) -> bool: return row.has(b)):
					for b: String in row:
						if box.buttons.has(b):
							g.handle_input(e, {press = b})
					return


func test_together_it_can_be_solved() -> void:
	for seed in 40:
		_new(seed)
		_run(1.6)
		for i in 3:
			eq(_pc().solved, i)
			_solve()
			_run(1.3)
		_run(3.0)
		eq(g.result(), {success = true}, "semínko %d" % seed)


func test_each_sees_only_a_half() -> void:
	_new()
	var e: int = _pc().electrician
	ok(g.view_for(e).has("box") and not g.view_for(e).has("book"))
	ok(g.view_for(1 - e).has("book") and not g.view_for(1 - e).has("box"))
	ok(not _pc().has("box") and not _pc().has("book"))


func test_only_the_electrician_touches_the_box() -> void:
	_new()
	_run(1.6)
	var e: int = _pc().electrician
	for color in Logic.COLORS:
		g.handle_input(1 - e, {cut = color})
	eq([_pc().solved, _pc().errors], [0, 0])


func test_third_mistake_ends_it() -> void:
	_new()
	_run(1.6)
	var e: int = _pc().electrician
	for i in 3:
		var box: Dictionary = g.view_for(e).box
		var book: Dictionary = g.view_for(1 - e).book
		match box.kind:
			"draty":
				for color: String in box.wires:
					if color != book.draty[box.sign]:
						g.handle_input(e, {cut = color})
						break
			"jistice":
				g.handle_input(e, {set = book.jistice[box.sign].map(func(x: bool) -> bool: return not x)})
			"tlacitka":
				for row: Array in book.tlacitka:
					if box.buttons.all(func(b: String) -> bool: return row.has(b)):
						var order := row.filter(func(b: String) -> bool: return box.buttons.has(b))
						g.handle_input(e, {press = order[1]})
		_run(0.9)
	eq(_pc().errors, 3)
	_run(3.0)
	eq(g.result(), {success = false})


func test_roles_swap_next_time() -> void:
	var memory := {}
	var seen := []
	for i in 4:
		g = Logic.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		g.setup({rng = rng, data = memory})
		seen.append(_pc().electrician)
	eq(seen[0], seen[2])
	ok(seen[0] != seen[1] and seen[2] != seen[3], str(seen))


func test_nonsense_is_not_a_mistake() -> void:
	_new()
	_run(1.6)
	var e: int = _pc().electrician
	for d: Dictionary in [{cut = 5}, {cut = "fialova"}, {set = [1, 2]}, {set = "a"}, {press = "tank"}, {press = null}]:
		g.handle_input(e, d)
	eq(_pc().errors, 0)


func test_time_runs_out() -> void:
	_new()
	_run(66.0)
	eq(g.result(), {success = false})
