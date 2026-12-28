extends GameSample


func moments() -> Array:
	var ids := ["kaktus", "kachna", "krava", "zachod", "raketa", "palice", "gauc", "mina"]
	var v := {phase = "volba", index = 0, rounds = 4, points = 0, need = 2, left = 7.0, total = 9.0, answered = [false, true],
			garages = ids.map(func(id: String) -> Dictionary: return {id = id, closed = false})}
	var a := {order = ["krava", "mina", "kaktus", "palice", "zachod", "raketa", "kachna", "gauc"], mine = []}
	var b := {order = ["gauc", "raketa", "mina", "zachod", "kachna", "krava", "palice", "kaktus"], mine = ["krava"]}
	var miss := v.merged({phase = "odhaleni", left = 4.0, answered = [true, true], choices = [["raketa"], ["krava"]], gain = 0}, true)
	var second := v.merged({index = 1, answered = [true, false]}, true)
	second.garages = v.garages.map(func(g: Dictionary) -> Dictionary: return {id = g.id, closed = g.id in ["raketa", "krava"]})
	var hit := second.merged({phase = "odhaleni", points = 1, answered = [true, true], choices = [["gauc"], ["gauc"]], gain = 1}, true)
	var end := hit.merged({phase = "konec", index = 2, points = 2}, true)
	var left := func(who: Dictionary) -> Array: return who.order.filter(func(id: String) -> bool: return not id in ["raketa", "krava"])
	return [moment(v, 1.5, a, b), moment(miss, 0.6, a.merged({mine = ["raketa"]}, true), b), moment(miss, 1.6, a.merged({mine = ["raketa"]}, true), b),
			moment(second, 1.2, {order = left.call(a), mine = ["gauc"]}, {order = left.call(b), mine = []}),
			moment(hit, 2.3, {order = left.call(a), mine = ["gauc"]}, {order = left.call(b), mine = ["gauc"]}),
			moment(end, 0.8, {order = left.call(a), mine = ["gauc"]}, {order = left.call(b), mine = ["gauc"]})]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "volba" or view.mine != [] or rng.randf() > 0.15:
		return {}
	return {pick = [view.order[rng.randi() % view.order.size()]]}
