extends GameSample


static func _m(cell: int, good: bool, age: float) -> Dictionary:
	return {cell = cell, good = good, age = age}


func moments() -> Array:
	var v := {phase = "priprava", left = 0.9, points = 0, player = 0, mushrooms = [], basket = 0, picked = {}}
	var play := v.merged({phase = "hra", left = 7.5, basket = 2, picked = {cell = 2, good = true},
			mushrooms = [_m(0, true, 0.5), _m(5, false, 0.4), _m(7, true, 0.08), _m(9, true, 0.3)]}, true)
	var got := play.merged({left = 7.2, basket = 3, picked = {cell = 9, good = true},
			mushrooms = [_m(0, true, 0.7), _m(5, false, 0.6), _m(7, true, 0.3), _m(10, false, 0.2)]}, true)
	var full := got.merged({left = 2.4, basket = 8, picked = {cell = 1, good = true},
			mushrooms = [_m(3, true, 0.4), _m(4, true, 0.5), _m(6, false, 0.5), _m(11, false, 0.3)]}, true)
	var bad := full.merged({left = 2.1, basket = 6, picked = {cell = 6, good = false},
			mushrooms = [_m(3, true, 0.6), _m(4, true, 0.7), _m(11, false, 0.5)]}, true)
	var end := bad.merged({phase = "vysledek", left = 1.5, basket = 9, points = 3, mushrooms = []}, true)
	var none := end.merged({basket = 1, points = 0}, true)
	return [moment(v, 0.6), moment(play, 0.6), moment(got, 0.25), moment(full, 0.7), moment(bad, 0.3), moment(end, 1.2), moment(none, 1.0)]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.mushrooms.is_empty() or rng.randf() < 0.8:
		return {}
	return {cell = view.mushrooms[rng.randi() % view.mushrooms.size()].cell}
