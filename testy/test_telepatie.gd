extends TestCase

const Logic := preload("res://minihry/telepatie/logic.gd")

var g: Minigame


func _new(seed := 2) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng})


## Zvolí obrázky podle pořadí na PC. Záporné číslo znamená bez volby.
func _answer(a: int, b: int) -> void:
	var options: Array = g.view_for(Minigame.PC).options
	if a >= 0:
		g.handle_input(0, {choice = options[a]})
	if b >= 0:
		g.handle_input(1, {choice = options[b]})
	if a < 0 or b < 0:
		g.tick(12.1)


func test_choice_hidden() -> void:
	_new()
	var pick: String = g.view_for(0).options[2]
	g.handle_input(0, {choice = pick})
	ok(not g.view_for(1).has("choices"))
	ok(not g.view_for(Minigame.PC).has("choices"))
	ok(not g.view_for(1).has("mine"))
	eq(g.view_for(0).mine, pick)
	eq(g.view_for(Minigame.PC).answered, [true, false])


func test_choice_is_final_and_checked() -> void:
	_new()
	var options: Array = g.view_for(0).options
	g.handle_input(0, {choice = options[2]})
	g.handle_input(0, {choice = options[3]})
	g.handle_input(1, {choice = "ponorka"})
	g.handle_input(1, {choice = 2})
	eq(g.view_for(0).answered, [true, false])
	g.handle_input(1, {choice = options[2]})
	eq(g.view_for(1).choices, [options[2], options[2]] as Array[String])
	eq(g.view_for(1).matches, 1)


func test_three_matches_succeed() -> void:
	_new()
	for i in 3:
		eq(g.result(), {})
		_answer(1, 1)
		g.tick(3.1)
	eq(g.result(), {success = true})


func test_three_misses_fail_early() -> void:
	_new()
	for i in 3:
		_answer(0, 1)
		g.tick(3.1)
	eq(g.result(), {success = false})


func test_no_answer_is_miss() -> void:
	_new()
	_answer(-1, 1)
	eq(g.view_for(0).phase, "odhaleni")
	eq(g.view_for(0).matches, 0)
	g.tick(3.1)
	_answer(-1, -1)
	eq(g.view_for(0).matches, 0, "dvě chybějící volby nejsou shoda")


func test_no_question_only_pictures() -> void:
	for seed in 20:
		_new(seed)
		var v := g.view_for(0)
		ok(not v.has("q"), "žádná otázka")
		eq(v.options.size(), 4)
		for id: String in v.options:
			ok(Logic.PICTURES.has(id), id)
			eq(v.options.count(id), 1, "každý obrázek jednou")


func test_position_does_not_give_a_match() -> void:
	var same := 0
	for seed in 400:
		_new(seed)
		var a: Array = g.view_for(0).options
		var b: Array = g.view_for(1).options
		same += 1 if a[0] == b[0] else 0
		a = a.duplicate()
		b = b.duplicate()
		a.sort()
		b.sort()
		eq(a, b, "stejné obrázky v jiném pořadí")
	ok(same < 140, "první obrázek bývá na telefonech jiný (%d ze 400 stejný)" % same)
