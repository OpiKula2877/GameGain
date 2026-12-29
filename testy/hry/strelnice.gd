extends GameSample
## Střílejí roboti, snímky jsou z opravdové hry.

const Logic := preload("res://minihry/strelnice/logic.gd")
const Bot := preload("res://minihry/strelnice/bot.gd")


func moments() -> Array:
	var g := Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})
	g._gnome_in = 4.0
	var bots := [Bot.new(0, 0.9, 3), Bot.new(1, 0.4, 8)]
	var out := [moment(g.view_for(Minigame.PC), 0.8)]
	var before := [0, 0]
	var gnome := false
	for i in 800:
		for p in 2:
			for data: Dictionary in bots[p].act(g.view_for(p), g.view_for(Minigame.PC)):
				g.handle_input(p, data)
		g.tick(0.05)
		var v := g.view_for(Minigame.PC)
		if v.fired != before and out.size() < 4:
			out.append(moment(v, 0.22 if out.size() > 1 else 0.9))
		before = v.fired
		if not gnome and v.targets[-1].up and absf(v.targets[-1].pos.x) < 3.0:
			gnome = true
			out.append(moment(v, 0.4))
	out.append(moment(g.view_for(Minigame.PC), 0.4))
	out.append(moment(g.view_for(Minigame.PC), 1.6))
	return out


func input(rng: RandomNumberGenerator, _view: Dictionary) -> Dictionary:
	if rng.randf() < 0.1:
		return {fire = true}
	if rng.randf() < 0.85:
		return {}
	var way := Vector2.from_angle(rng.randf() * TAU)
	return {x = way.x, y = way.y, live = true}
