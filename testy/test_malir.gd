extends TestCase

const Logic := preload("res://minihry/malir/logic.gd")

var g: Minigame


func _new(twist := "", memory := {last_painter = 1}) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	g.setup({rng = rng, data = memory})
	g.twist = twist


func _drawing(twist := "") -> String:
	_new(twist)
	var word: String = g.view_for(0).words[1]
	g.handle_input(0, {word = 1})
	return word


func test_roles_swap() -> void:
	var memory := {last_painter = 0}
	_new("", memory)
	eq(g.view_for(1).role, "malir")
	eq(g.view_for(0).role, "vestec")
	_new("", memory)
	eq(g.view_for(0).role, "malir")


func test_only_painter_sees_word() -> void:
	_new()
	for w: String in g.view_for(0).words:
		ok(not JSON.stringify(g.view_for(1)).contains(w))
		ok(not JSON.stringify(g.view_for(Minigame.PC)).contains(w))
	var word := _drawing()
	eq(g.view_for(0).word, word)
	ok(not JSON.stringify(g.view_for(1)).contains(word))
	ok(not JSON.stringify(g.view_for(Minigame.PC)).contains(word))


func test_word_chosen_by_timeout() -> void:
	_new()
	var first: String = g.view_for(0).words[0]
	g.tick(10.1)
	eq(g.view_for(0).word, first)


func test_guess_wins() -> void:
	var word := _drawing()
	g.handle_input(1, {guess = "úplná blbost"})
	eq(g.view_for(Minigame.PC).guesses, ["úplná blbost"])
	eq(g.view_for(0).phase, "kresleni")
	g.handle_input(1, {guess = word.to_upper()})
	eq(g.view_for(Minigame.PC).word, word, "po uhodnutí se slovo ukáže")
	g.tick(4.1)
	eq(g.result(), {success = true})


func test_timeout_fails() -> void:
	_drawing()
	g.tick(75.1)
	g.tick(4.1)
	eq(g.result(), {success = false})


func test_painter_cannot_guess() -> void:
	var word := _drawing()
	g.handle_input(0, {guess = word})
	eq(g.view_for(0).phase, "kresleni")
	g.handle_input(1, {points = [[0.5, 0.5]], start = true})
	eq(g.view_for(Minigame.PC).strokes, [], "věštec nekreslí")


func test_points_clamped_and_garbage_skipped() -> void:
	_drawing()
	g.handle_input(0, {start = true, points = [[-3, 0.5], [0.2, 9.0], "x", [1], [NAN, 0.1], [0.3, 0.4]]})
	eq(g.view_for(Minigame.PC).strokes, [PackedVector2Array([Vector2(0, 0.5), Vector2(0.2, 1), Vector2(0.3, 0.4)])])


func test_strokes_and_clear() -> void:
	_drawing()
	g.handle_input(0, {start = true, points = [[0.1, 0.1]]})
	g.handle_input(0, {points = [[0.2, 0.2]]})
	g.handle_input(0, {start = true, points = [[0.5, 0.5]]})
	eq(g.view_for(Minigame.PC).strokes.size(), 2)
	eq(g.view_for(Minigame.PC).strokes[0].size(), 2)
	g.handle_input(0, {clear = true})
	eq(g.view_for(Minigame.PC).strokes, [])


func test_one_stroke_ignores_second() -> void:
	_drawing("jeden_tah")
	g.handle_input(0, {start = true, points = [[0.1, 0.1]]})
	g.handle_input(0, {points = [[0.2, 0.2]]})
	g.handle_input(0, {start = true, points = [[0.5, 0.5]]})
	g.handle_input(0, {points = [[0.6, 0.6]]})
	g.handle_input(0, {clear = true})
	eq(g.view_for(Minigame.PC).strokes.size(), 1)
	eq(g.view_for(Minigame.PC).strokes[0].size(), 2)


func test_vanishing_ink() -> void:
	_drawing("mizejici")
	g.handle_input(0, {start = true, points = [[0.1, 0.1], [0.2, 0.2]]})
	g.tick(3.0)
	g.handle_input(0, {points = [[0.3, 0.3], [0.4, 0.4]]})
	g.tick(1.5)
	eq(g.view_for(Minigame.PC).strokes, [PackedVector2Array([Vector2(0.3, 0.3), Vector2(0.4, 0.4)])])


func test_twist_shares() -> void:
	var n := {}
	for i in 2000:
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var t := Logic.pick_twist(rng)
		n[t] = n.get(t, 0) + 1
	for c in [["", 0.5], ["jeden_tah", 0.2], ["otocene", 0.15], ["mizejici", 0.15]]:
		ok(absf(n.get(c[0], 0) / 2000.0 - c[1]) < 0.04, c[0])


func test_words() -> void:
	var all: Array = Data.read("slova")
	ok(all.size() >= 120, "aspoň 120 slov, je %d" % all.size())
	var seen := {}
	for w: String in all:
		ok(not seen.has(w), "dvakrát " + w)
		seen[w] = true
