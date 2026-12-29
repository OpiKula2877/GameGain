extends GameSample


func moments() -> Array:
	var v := {phase = "priprava", left = 0.8, points = 0, player = 0, height = 0.0, target = 6, speed = 0.0, slide = 0.0}
	var start := v.merged({phase = "hra", left = 12.0, height = 0.6, speed = 1.2, slide = 0.2}, true)
	var ride := start.merged({left = 9.0, height = 3.4, speed = 1.7, slide = 0.42}, true)
	var near := ride.merged({left = 8.0, height = 5.5}, true)
	var end := near.merged({phase = "vysledek", left = 2.0, points = 3, height = 6.04, speed = 0.0, slide = 0.0, error = 0.12}, true)
	var far := end.merged({points = 0, player = 1, height = 6.6, error = 1.8}, true)
	return [moment(v, 0.8), moment(start, 0.9), moment(ride, 0.9), moment(near, 0.6), moment(end, 0.6), moment(end, 1.4), moment(far, 1.0)]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "hra":
		return {}
	if view.speed == 0.0:
		return {hold = true} if rng.randf() < 0.1 else {}
	return {hold = false} if view.height + view.slide > view.target + rng.randf_range(-0.3, 0.1) else {}
