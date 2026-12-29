extends TestCase
## Výtah: puštění je konečné, dojezd odpovídá pohledu a robot dojede sám.

const Logic := preload("res://minihry/vytah/logic.gd")
const STEP := 1.0 / 60.0


func _new(seed: int) -> Logic:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, player = 0})
	while g.phase != "hra":
		g.tick(STEP)
	return g


func test_release_with_the_right_slide_is_exact() -> void:
	for seed in 5:
		var g := _new(seed)
		while g.phase == "hra":
			var v := g.view_for(0)
			g.handle_input(0, {hold = v.height + v.slide < v.target})
			g.tick(STEP)
		eq(g.points, 3, "chyba %.2f m" % g._error())


func test_second_press_does_not_help() -> void:
	var g := _new(1)
	g.handle_input(0, {hold = true})
	for i in 60:
		g.tick(STEP)
	g.handle_input(0, {hold = false})
	g.handle_input(0, {hold = true})
	for i in 60:
		g.tick(STEP)
	eq([g.phase, g.points], ["vysledek", 0])


func test_untouched_and_never_released() -> void:
	for hold in [false, true]:
		var g := _new(2)
		var time := 0.0
		while g.result().is_empty() and time < 25.0:
			if hold:
				g.handle_input(0, {hold = true})
			g.tick(0.05)
			time += 0.05
		eq(g.result(), {points = 0})
		ok(time < 20.0)


func test_bot_finishes_alone() -> void:
	var sums := [0, 0]
	for seed in 20:
		for level in 2:
			var m := BotMatch.play("vytah", [[0.3, 0.9][level], 0.6], seed)
			ok(m.time < 20.0 and m.sent[0] == 2, "%s" % m)
			sums[level] += m.result.points
	ok(sums[1] > sums[0], "těžký %d, lehký %d" % [sums[1], sums[0]])
