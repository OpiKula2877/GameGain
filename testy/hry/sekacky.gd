extends GameSample
## Louku posekají roboti, takže snímky vypadají jako opravdová hra.

const Logic := preload("res://minihry/sekacky/logic.gd")
const Bot := preload("res://minihry/sekacky/bot.gd")


func moments() -> Array:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})
	var bots := [Bot.new(0, 0.9, 3), Bot.new(1, 0.4, 8)]
	var out := []
	var shots := [[1.0, 0.8], [6.0, 0.4], [16.0, 0.4], [36.0, 0.4], [43.8, 0.5], [44.0, 1.8]]
	for i in 900:
		var time := i * 0.05
		while not shots.is_empty() and time >= shots[0][0]:
			out.append(moment(g.view_for(Minigame.PC), shots.pop_front()[1]))
		for p in 2:
			if i % 2 == p:
				for data: Dictionary in bots[p].act(g.view_for(p), g.view_for(Minigame.PC)):
					g.handle_input(p, data)
		g.tick(0.05)
	return out


func input(rng: RandomNumberGenerator, _view: Dictionary) -> Dictionary:
	if rng.randf() < 0.85:
		return {}
	var way := Vector2.from_angle(rng.randf() * TAU)
	return {x = way.x, y = way.y, live = true}
