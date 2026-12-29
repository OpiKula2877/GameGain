class_name SoloBot
## Robot v aktivitě pro jednoho, sám proti hře.

const DT := 1.0 / 60.0


## Průměr bodů z několika her. Hra, která do 20 s neskončí, dá −100.
static func average(id: String, skill: float, games := 20) -> float:
	var sum := 0.0
	for seed in games:
		sum += play(id, skill, seed)
	return sum / games


static func play(id: String, skill: float, seed: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var g := MinigameRegistry.create(id)
	g.setup({rng = rng, player = 1})
	var bot := MinigameBot.of(id, 1, skill, seed * 7 + 1)
	var due := 0.0
	var time := 0.0
	while g.result().is_empty() and time < 20.0:
		due -= DT
		if due <= 0.0:
			due += bot.pace()
			for data: Dictionary in bot.act(g.view_for(1), g.view_for(Minigame.PC)):
				g.handle_input(1, data)
		g.tick(DT)
		time += DT
	return g.result().get("points", -100)
