extends GameSample


func moments() -> Array:
	var v := {phase = "vyber", options = ["kaktus", "gauc", "kapr", "mina"], index = 2, matches = 1, left = 9.0,
			answered = [true, false]}
	var hit := v.merged({phase = "odhaleni", choices = ["kapr", "kapr"], matches = 2, answered = [true, true]}, true)
	var next := v.merged({options = ["revolver", "houba", "babka", "chata"], index = 3, matches = 2}, true)
	var miss := next.merged({phase = "odhaleni", choices = ["revolver", "babka"], answered = [true, true]}, true)
	return [_seen(v, 1.5, "kapr", ""), _seen(hit, 0.5, "kapr", "kapr"), _seen(next, 0.4, "revolver", ""),
		_seen(miss, 1.2, "revolver", "babka")]


## Každý telefon má jiné pořadí a zná jen svou volbu.
func _seen(v: Dictionary, wait: float, a: String, b: String) -> Dictionary:
	var order: Array = v.options.duplicate()
	order.reverse()
	return moment(v, wait, {mine = a} if a != "" else {}, {options = order}.merged({mine = b} if b != "" else {}))


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	return {choice = view.options[rng.randi() % 4]}
