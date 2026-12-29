extends GameSample


func moments() -> Array:
	var v := {phase = "priprava", left = 0.9, points = 0, player = 0, at = -0.7, zone = 0.24, log = 0, ready = true, last = {}}
	var play := v.merged({phase = "hra", left = 11.0, at = 0.6}, true)
	var hit := play.merged({left = 10.0, at = 0.05, ready = false, points = 1, last = {at = 0.05, hit = true}}, true)
	var second := hit.merged({left = 8.0, at = -0.1, ready = true, log = 1, zone = 0.2}, true)
	var miss := second.merged({left = 7.0, at = 0.33, ready = false, last = {at = 0.33, hit = false}}, true)
	var end := miss.merged({phase = "vysledek", left = 1.5, log = 2, zone = 0.17, points = 2, last = {at = 0.02, hit = true}}, true)
	var none := end.merged({points = 0, last = {at = 0.8, hit = false}}, true)
	return [moment(v, 0.6), moment(play, 0.6), moment(hit, 0.22), moment(hit, 0.35), moment(second, 0.6), moment(miss, 0.3), moment(end, 1.2),
			moment(none, 1.0)]


func input(rng: RandomNumberGenerator, _view: Dictionary) -> Dictionary:
	return {tap = true} if rng.randf() < 0.08 else {}
