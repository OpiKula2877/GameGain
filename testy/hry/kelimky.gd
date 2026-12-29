extends GameSample


func moments() -> Array:
	var v := {phase = "ukaz", left = 1.6, total = 3.2, round = 0, count = 3, scores = [0, 0], answered = [false, false], order = [0, 1, 2], ball = 1}
	var plain := v.duplicate()
	plain.erase("ball")
	var mix := plain.merged({phase = "michani", left = 0.0, swap = {a = 0, b = 2, t = 0.5}}, true)
	var pick := plain.merged({phase = "volba", left = 2.6, total = 3.5, order = [2, 0, 1], answered = [true, false]}, true)
	var start := pick.merged({phase = "odhaleni", left = 2.2, total = 2.6, ball = 1, right = 2, guesses = [2, 2], times = [0.62, 0.48], gain = [1, 2], scores = [1, 2], answered = [true, true]}, true)
	var both := start.merged({left = 1.2}, true)
	var four := v.merged({round = 3, count = 4, order = [0, 1, 2, 3], ball = 2, scores = [4, 5], total = 2.0, left = 1.0}, true)
	var mix4 := four.merged({phase = "michani", order = [3, 1, 0, 2], swap = {a = 0, b = 3, t = 0.4}}, true)
	mix4.erase("ball")
	var none := start.merged({round = 3, count = 4, order = [3, 1, 0, 2], ball = 2, right = 3, guesses = [1, -1], times = [0.9, -1.0], gain = [0, 0], scores = [4, 5], left = 1.2}, true)
	var pick4 := none.merged({phase = "volba", round = 4, left = 2.0, total = 3.5, answered = [false, true]}, true)
	for key in ["ball", "right", "guesses", "times", "gain"]:
		pick4.erase(key)
	var last := none.merged({round = 4, guesses = [3, 0], times = [0.55, 0.71], gain = [1, 0], scores = [6, 5]}, true)
	var won := last.merged({phase = "konec", left = 1.5, total = 3.0}, true)
	var draw := won.merged({scores = [5, 5], phase = "konec"}, true)
	return [moment(v, 1.2), moment(mix, 0.6), moment(pick, 0.6, {mine = 2}), moment(start, 0.6, {mine = 2}, {mine = 2}), moment(both, 0.6, {mine = 2}, {mine = 2}),
			moment(four, 1.2), moment(mix4, 0.6), moment(none, 0.8, {mine = 1}), moment(pick4, 0.4, {}, {mine = 0}), moment(last, 0.8, {mine = 3}, {mine = 0}),
			moment(won, 1.2, {mine = 3}, {mine = 0}), moment(draw, 1.2, {mine = 3}, {mine = 0})]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "volba" or view.has("mine") or rng.randf() > 0.08:
		return {}
	return {at = rng.randi() % int(view.count), ms = int((view.total - view.left) * 1000.0)}
