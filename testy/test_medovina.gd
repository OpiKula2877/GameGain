extends TestCase

const Logic := preload("res://minihry/medovina/logic.gd")
const DT := 1.0 / 60.0


func _new(seed: int) -> Minigame:
	var g: Minigame = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, player = 0})
	return g


## Pustí, až bude hladina i s pěnou o miss nad ryskou.
func _pour(miss: float) -> int:
	var g := _new(3)
	for i in 20 * 60:
		var v := g.view_for(0)
		g.handle_input(0, {hold = v.level + v.foam < v.target + miss})
		g.tick(DT)
	return g.result().get("points", -1)


func test_points_by_distance() -> void:
	eq(_pour(0.0), 3)
	eq(_pour(-0.04), 2)
	eq(_pour(0.08), 1)
	eq(_pour(-0.3), 0)
	eq(_pour(9.0), 0, "přelitý roh")


func test_bot_plays_alone() -> void:
	var sums := [0, 0]
	for seed in 20:
		for k in 2:
			var bot := MinigameBot.of("medovina", 0, [0.3, 0.9][k], seed)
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
	print("medovina: lehký bot %.2f, těžký %.2f" % [sums[0] / 20.0, sums[1] / 20.0])
	ok(sums[1] > sums[0])
