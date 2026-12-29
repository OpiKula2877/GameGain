extends TestCase
## Houby: jedlá přidá, muchomůrka vezme dvě, body podle košíku.

const Logic := preload("res://minihry/houby/logic.gd")


func _game(player := 0) -> Logic:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	g.setup({rng = rng, player = player})
	g.tick(1.3)
	return g


func _place(g: Logic, good: bool) -> void:
	g._mushrooms.assign([{cell = 5, good = good, age = 0.2}])


func test_good_adds_and_bad_takes_two() -> void:
	var g := _game()
	for i in 4:
		_place(g, true)
		g.handle_input(0, {cell = 5})
	eq(g.view_for(0).basket, 4)
	_place(g, false)
	g.handle_input(0, {cell = 5})
	eq(g.view_for(0).basket, 2)
	g.handle_input(0, {cell = 5})
	eq(g.view_for(0).basket, 2, "prázdné místo nic nedělá")
	_place(g, false)
	g._basket = 1
	g.handle_input(0, {cell = 5})
	eq(g.view_for(0).basket, 0, "pod nulu to nejde")


func test_only_the_player_on_turn_picks() -> void:
	var g := _game(1)
	_place(g, true)
	g.handle_input(0, {cell = 5})
	eq(g.view_for(0).basket, 0)
	g.handle_input(1, {cell = 5})
	eq(g.view_for(0).basket, 1)


func test_points_by_basket() -> void:
	for pair: Array in [[0, 0], [2, 0], [3, 1], [6, 2], [9, 3], [15, 3]]:
		var g := _game()
		g._basket = pair[0]
		for i in 200:
			g.tick(0.1)
		eq(g.result(), {points = pair[1]}, str(pair[0]))


func test_bot_alone() -> void:
	var weak := SoloBot.average("houby", 0.3)
	var strong := SoloBot.average("houby", 0.9)
	ok(strong > weak and strong >= 1.5, "%.2f a %.2f" % [weak, strong])
