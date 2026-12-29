extends GameSample


func moments() -> Array:
	var v := {phase = "kladeni", left = 20.0, scores = [0, 0], done = [false, false], hit = [-1, -1],
			opened_0 = [], opened_1 = [], placed = [2, 3]}
	var s := v.merged({phase = "hledani", scores = [5, 3], opened_0 = [0, 1, 5, 10, 12], opened_1 = [2, 3, 7]}, true)
	var b := s.merged({hit = [-1, 9], scores = [5, 0], done = [false, true]}, true)
	var end := b.merged({phase = "odhaleni", done = [true, true], mines_0 = [9, 4, 15], mines_1 = [2, 7, 14]}, true)
	return [_seen(v, 1.5), _seen(s, 1.0), _seen(b, 0.2), moment(end, 1.0)]


## Svoje miny vidí každý sám.
func _seen(v: Dictionary, wait: float) -> Dictionary:
	return moment(v, wait, {mines_0 = [9, 4, 15]}, {mines_1 = [2, 7, 14]})


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase == "kladeni":
		return {mine = rng.randi() % 16}
	return {stop = true} if rng.randf() < 0.1 else {cell = rng.randi() % 16}
