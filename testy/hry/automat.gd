extends GameSample


func moments() -> Array:
	var strips := [[0, 5, 1, 3, 2, 4], [2, 4, 5, 0, 3, 1], [5, 1, 0, 4, 2, 3]]
	var v := {phase = "priprava", left = 0.8, points = 0, player = 0, strips = strips, pos = [0.3, 2.6, 4.2], stopped = [-1, -1, -1], crown = 5}
	var spin := v.merged({phase = "hra", left = 12.0, pos = [3.4, 0.7, 1.2]}, true)
	var one := spin.merged({left = 9.0, pos = [1, 3.5, 2.4], stopped = [5, -1, -1]}, true)
	var two := one.merged({left = 7.0, pos = [1, 2, 4.6], stopped = [5, 5, -1]}, true)
	var win := two.merged({phase = "vysledek", left = 2.0, points = 3, pos = [1, 2, 0], stopped = [5, 5, 5]}, true)
	var pair := win.merged({points = 1, pos = [1, 2, 1], stopped = [5, 5, 1], player = 1}, true)
	var none := pair.merged({points = 0, pos = [1, 1, 1], stopped = [5, 4, 1]}, true)
	return [moment(v, 0.8), moment(spin, 0.6), moment(one, 0.35), moment(two, 0.35), moment(win, 0.7), moment(win, 1.4), moment(pair, 1.0), moment(none, 1.0)]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	return {tap = true} if view.phase == "hra" and rng.randf() < 0.05 else {}
