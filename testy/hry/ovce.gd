extends GameSample
## Nahánějí roboti, výhra i prohra jsou z opravdové hry.

const Logic := preload("res://minihry/ovce/logic.gd")
const Bot := preload("res://minihry/ovce/bot.gd")


func moments() -> Array:
	var out := []
	for lazy in [true, false]:
		var g := Logic.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		g.setup({rng = rng})
		var bots := [Bot.new(0, 0.9, 3), Bot.new(1, 0.9, 8)]
		var shots := [58.0] if lazy else [1.5, 5.0, 9.0, 15.0]
		for i in 1150:
			while not shots.is_empty() and i * 0.05 >= shots[0]:
				shots.pop_front()
				if lazy:
					out.append(moment(g.view_for(Minigame.PC), 1.4))
				else:
					out.insert(out.size() - 1, moment(g.view_for(Minigame.PC), 0.7))
			for p in (0 if lazy else 2):
				if i % 2 == p:
					for data: Dictionary in bots[p].act(g.view_for(p), g.view_for(Minigame.PC)):
						g.handle_input(p, data)
			g.tick(0.05)
		if lazy:
			out.append(moment(g.view_for(Minigame.PC), 1.4))
		else:
			for s in g._sheep:
				s.home = true
				if s.pos.y > Logic.PEN.end.y:
					s.pos = Logic.PEN.get_center()
			out.append(moment(g.view_for(Minigame.PC), 1.8))
	return out


func input(rng: RandomNumberGenerator, _view: Dictionary) -> Dictionary:
	if rng.randf() < 0.85:
		return {}
	var way := Vector2.from_angle(rng.randf() * TAU)
	return {x = way.x, y = way.y, live = true}
