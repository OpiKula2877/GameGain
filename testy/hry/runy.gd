extends GameSample


func moments() -> Array:
	var v := {phase = "priprava", left = 1.0, points = 0, player = 0, row = 0, length = 3, lit = -1, index = -1, input = false, entered = 0, last = {}}
	var show := v.merged({phase = "hra", left = 14.0, lit = 3, index = 1}, true)
	var type := show.merged({lit = -1, index = -1, input = true, left = 12.0}, true)
	var typed := type.merged({entered = 1, last = {rune = 4, right = true}}, true)
	var wrong := typed.merged({row = 1, length = 4, points = 1, entered = 0, input = false, last = {rune = 0, right = false}, left = 8.0}, true)
	var end := wrong.merged({phase = "vysledek", left = 1.0, row = 2, points = 2, entered = 5, last = {rune = 5, right = true}}, true)
	return [moment(v, 0.6), moment(show, 0.5), moment(type, 0.5), moment(typed, 0.2), moment(wrong, 0.25), moment(end, 1.2)]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	return {rune = rng.randi() % 6} if view.input and rng.randf() < 0.1 else {}
