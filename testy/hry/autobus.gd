extends GameSample


func moments() -> Array:
	var v := {phase = "pripravit", round = 0, rounds = 1, need = 3, scores = [3, 3], last = -1, left = 50.0, total = 50.0, ready_in = 1.6,
			state = "klid", n = 0, falls = [0, 0], holds = [0, 0], kind = "vlevo", t = 0.0}
	var none := {answered = ""}
	var calm := v.merged({phase = "hra", ready_in = 0.0, left = 48.0}, true)
	var warn := calm.merged({state = "varuje", n = 1, t = 0.4}, true)
	var throw := warn.merged({state = "hodi", t = 0.2, falls = [0, 1], holds = [1, 0], scores = [3, 2]}, true)
	var brake := throw.merged({state = "varuje", n = 2, kind = "brzda", t = 0.5, left = 40.0}, true)
	var braked := brake.merged({state = "hodi", t = 0.2, falls = [1, 1], holds = [1, 1], scores = [2, 2]}, true)
	var gas := braked.merged({state = "varuje", n = 3, kind = "plyn", t = 0.3, left = 30.0}, true)
	var right := gas.merged({n = 4, kind = "vpravo"}, true)
	var end := right.merged({phase = "ukaz", left = 0.0, falls = [1, 3], scores = [2, 0], state = "hodi"}, true)
	return [moment(v, 0.8, none, none), moment(calm, 0.9, none, none), moment(warn, 0.5, {answered = "vlevo"}, none), moment(throw, 0.3, {answered = "vlevo"}, none),
			moment(brake, 0.9, none, {answered = "dolu"}), moment(braked, 0.35, {answered = "nahoru"}, {answered = "dolu"}), moment(gas, 1.0, none, none),
			moment(right, 0.4, none, none), moment(end, 0.5, none, none), moment(end, 1.6, none, none)]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "hra" or view.state != "varuje" or view.get("answered", "") != "" or rng.randf() > 0.1:
		return {}
	return {way = ["vlevo", "vpravo", "nahoru", "dolu"][rng.randi() % 4]}
