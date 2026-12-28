extends GameSample


func moments() -> Array:
	var v := {pos = 0.0, left = 20.0, ready_in = 1.0, over = false}
	var end := v.merged({pos = 100.0, left = 6.0, ready_in = 0.0, over = true}, true)
	return [moment(v, 1.5), moment(v.merged({pos = 45.0, left = 12.0, ready_in = 0.0}, true), 0.7),
		moment(end, 0.35), moment(end, 1.0)]


func input(rng: RandomNumberGenerator, _view: Dictionary) -> Dictionary:
	return {side = "L" if rng.randf() < 0.5 else "P"}
