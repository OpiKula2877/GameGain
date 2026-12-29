extends GameSample


func moments() -> Array:
	var v := {phase = "priprava", left = 1.0, points = 0, player = 0, level = 0.0, foam = 0.07, target = 0.74, pouring = false, spilled = false}
	var play := v.merged({phase = "hra", left = 11.0, level = 0.25, pouring = true}, true)
	var high := play.merged({left = 8.0, level = 0.62}, true)
	var foam := high.merged({left = 7.5, level = 0.70, foam = 0.03, pouring = false}, true)
	var good := foam.merged({phase = "vysledek", left = 1.2, level = 0.735, foam = 0.0, points = 3}, true)
	return [moment(v, 0.8), moment(play, 0.8), moment(high, 0.8), moment(foam, 0.5), moment(good, 1.2),
			moment(good.merged({level = 1.0, points = 0, spilled = true}, true), 0.3)]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "hra":
		return {}
	if view.pouring:
		return {hold = false} if view.level + 0.07 >= view.target + rng.randf_range(-0.1, 0.02) else {}
	return {hold = true} if view.level <= 0.0 and rng.randf() < 0.1 else {}
