extends TestCase

const Logic := preload("res://minihry/sekery/logic.gd")
const DT := 1.0 / 60.0


func _new(seed: int, player := 0) -> Minigame:
	var g: Minigame = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, player = player})
	return g


func test_bot_plays_alone_and_better_bot_gets_more() -> void:
	var sums := [0, 0]
	for seed in 20:
		for k in 2:
			var bot := MinigameBot.of("sekery", 0, [0.3, 0.9][k], seed)
			var g := _new(seed)
			var due := 0.0
			var time := 0.0
			while g.result().is_empty() and time < 25.0:
				due -= DT
				if due <= 0.0:
					due += bot.pace()
					for data: Dictionary in bot.act(g.view_for(0), g.view_for(Minigame.PC)):
						g.handle_input(0, data)
				g.tick(DT)
				time += DT
			ok(time < 20.0)
			sums[k] += g.result().points
	print("sekery: lehký bot %.2f, těžký %.2f" % [sums[0] / 20.0, sums[1] / 20.0])
	ok(sums[1] > sums[0])


func test_untouched_and_wrong_player_get_nothing() -> void:
	var g := _new(1, 1)
	for i in 20 * 60:
		g.handle_input(0, {tap = true})
		g.tick(DT)
	eq(g.result(), {points = 0})
