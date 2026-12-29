extends GameSample


func moments() -> Array:
	var v := {phase = "priprava", left = 0.8, points = 0, player = 0, need = 0.55, wind = 0.4, ready = true, shots = 0, last = {}, flight = 1.0}
	var aim := v.merged({phase = "hra", left = 14.0}, true)
	var good := {power = 0.56, side = -0.36, hit = true}
	var fly := aim.merged({left = 12.5, ready = false, shots = 1, last = good, flight = 0.6}, true)
	var hit := fly.merged({left = 12.0, ready = true, points = 1, flight = 1.0, need = 0.82, wind = -0.2}, true)
	var bad := {power = 0.6, side = 0.3, hit = false}
	var miss := hit.merged({left = 9.0, ready = false, shots = 2, last = bad, flight = 0.75}, true)
	var off := miss.merged({left = 8.5, ready = true, flight = 1.0, need = 0.42, wind = 0.1}, true)
	var last := off.merged({left = 6.0, ready = false, shots = 3, last = {power = 0.43, side = -0.1, hit = true}, flight = 0.4}, true)
	var end := last.merged({phase = "vysledek", left = 2.0, points = 2, flight = 1.0}, true)
	return [moment(v, 0.8), moment(aim, 1.0), moment(fly, 0.5), moment(hit, 0.3), moment(hit, 1.0), moment(miss, 0.4), moment(off, 0.35),
			moment(last, 0.4), moment(end, 0.8), moment(end, 1.2)]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "hra" or not view.ready or rng.randf() > 0.06:
		return {}
	return {power = view.need + rng.randf_range(-0.15, 0.15), side = -view.wind + rng.randf_range(-0.2, 0.2)}
