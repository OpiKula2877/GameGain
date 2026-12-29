class_name BotMatch
## Zápas dvou robotů v jedné minihře, přesně tak, jak hrají proti člověku.

const DT := 1.0 / 60.0


## {result, time, sent = kolik vstupů kdo poslal}
static func play(id: String, skills: Array, seed: int, longest := 120.0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var g := MinigameRegistry.create(id)
	g.setup({rng = rng, data = {}, handicap = [0.0, 0.0] as Array[float]})
	var bots: Array[MinigameBot] = [MinigameBot.of(id, 0, skills[0], seed * 7 + 1), MinigameBot.of(id, 1, skills[1], seed * 13 + 5)]
	var due := [0.0, 0.0]
	var sent := [0, 0]
	var time := 0.0
	while g.result().is_empty() and time < longest:
		for i in 2:
			var p := (i + seed) % 2
			due[p] -= DT
			if due[p] <= 0.0:
				due[p] += bots[p].pace()
				for data: Dictionary in bots[p].act(g.view_for(p), g.view_for(Minigame.PC)):
					g.handle_input(p, data)
					sent[p] += 1
		g.tick(DT)
		time += DT
	return {result = g.result(), time = time, sent = sent}
