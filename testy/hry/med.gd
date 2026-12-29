extends GameSample


func moments() -> Array:
	var v := {phase = "priprava", left = 0.9, points = 0, player = 0, time = 0.0, honey = 0, stung = false, buzz = false}
	var idle := v.merged({phase = "hra", left = 13.5}, true)
	var hold := idle.merged({left = 10.0, time = 3.2, honey = 1}, true)
	var buzz := hold.merged({left = 8.5, time = 4.8, honey = 2, buzz = true}, true)
	var stung := buzz.merged({phase = "vysledek", left = 1.6, time = 5.5, honey = 0, stung = true, buzz = false}, true)
	var full := hold.merged({phase = "vysledek", left = 1.6, time = 6.5, honey = 3, points = 3}, true)
	return [moment(v, 0.6), moment(idle, 0.4), moment(hold, 0.9), moment(buzz, 0.5), moment(stung, 0.4), moment(stung, 0.9), moment(full, 1.2)]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "hra" or rng.randf() > 0.1:
		return {}
	return {hold = view.time < 1.0 or rng.randf() < 0.7}
