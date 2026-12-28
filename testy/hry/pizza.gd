extends GameSample


func moments() -> Array:
	var offer := ["salam", "ponozka", "syr", "ananas", "zuby", "vejce", "chilli", "kaktus"]
	var a := {order = ["zuby", "syr", "kaktus", "salam", "chilli", "ananas", "ponozka", "vejce"], mine = []}
	var b := {order = ["vejce", "zuby", "ponozka", "chilli", "kaktus", "syr", "salam", "ananas"], mine = ["salam", "syr", "zuby"]}
	var v := {phase = "volba", index = 0, rounds = 3, points = 0, need = 5, left = 9.0, total = 13.0, answered = [false, true], offer = offer}
	var hit := v.merged({phase = "odhaleni", points = 2, gain = 2, left = 6.0, total = 6.4, answered = [true, true],
			choices = [["syr", "salam", "vejce"], ["salam", "syr", "zuby"]]}, true)
	var chosen := {mine = ["syr", "salam", "vejce"]}
	var offer2 := ["klobasa", "krevet", "bota", "knedlik", "cibule", "mina", "rajce", "kachna"]
	var a2 := {order = ["mina", "krevet", "kachna", "klobasa", "rajce", "bota", "knedlik", "cibule"], mine = []}
	var b2 := {order = ["krevet", "bota", "klobasa", "rajce", "kachna", "cibule", "mina", "knedlik"], mine = []}
	var next := v.merged({index = 1, points = 2, answered = [false, false], offer = offer2}, true)
	var miss := next.merged({phase = "odhaleni", points = 2, gain = 0, answered = [true, true],
			choices = [["klobasa", "krevet", "knedlik"], ["bota", "mina", "kachna"]]}, true)
	var fail := miss.merged({phase = "konec", index = 2, points = 3, gain = 1, choices = [["klobasa", "krevet", "knedlik"], ["bota", "klobasa", "kachna"]]}, true)
	var all := miss.merged({index = 2, points = 5, gain = 3, choices = [["klobasa", "cibule", "rajce"], ["rajce", "klobasa", "cibule"]]}, true)
	var end := all.merged({phase = "konec"}, true)
	var mine_a := func(m: Dictionary) -> Dictionary: return a2.merged({mine = m.choices[0]}, true)
	var mine_b := func(m: Dictionary) -> Dictionary: return b2.merged({mine = m.choices[1]}, true)
	var third := next.merged({index = 2}, true)
	return [moment(v, 1.5, a, b), moment(hit, 1.9, a.merged(chosen, true), b), moment(hit, 1.9, a.merged(chosen, true), b),
			moment(next, 1.0, a2, b2), moment(miss, 4.0, mine_a.call(miss), mine_b.call(miss)),
			moment(fail, 1.2, mine_a.call(fail), mine_b.call(fail)), moment(third, 0.8, a2, b2), moment(all, 4.0, mine_a.call(all), mine_b.call(all)),
			moment(end, 0.9, mine_a.call(end), mine_b.call(end))]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "volba" or view.mine != [] or rng.randf() > 0.1:
		return {}
	return {pick = Minigame.shuffled(view.order, rng).slice(0, 3)}
