extends GameSample


func moments() -> Array:
	var a := {order = ["krab", "raketa", "houba", "netopyr", "strom", "kachna"], mine = []}
	var b := {order = ["strom", "netopyr", "kachna", "krab", "houba", "raketa"], mine = ["netopyr"]}
	var v := {phase = "volba", index = 0, rounds = 5, points = 0, need = 3, left = 5.0, total = 7.8, answered = [false, true],
			blot = {a = "netopyr", b = "krab", mix = 0.6, seed = 12.3}}
	var hit := v.merged({phase = "odhaleni", points = 1, gain = 1, left = 4.0, total = 4.2, answered = [true, true], choices = [["netopyr"], ["netopyr"]]}, true)
	var mine := {mine = ["netopyr"]}
	var a2 := {order = ["lebka", "kaktus", "trpaslik", "vejce", "ananas", "mina"], mine = []}
	var b2 := {order = ["mina", "ananas", "vejce", "lebka", "kaktus", "trpaslik"], mine = []}
	var next := v.merged({index = 1, points = 1, answered = [false, false], blot = {a = "ananas", b = "trpaslik", mix = 0.58, seed = 33.1}}, true)
	var miss := next.merged({phase = "odhaleni", gain = 0, answered = [true, true], choices = [["ananas"], ["trpaslik"]]}, true)
	var a3 := {order = ["motyl", "zuby", "chobotnice", "kapr", "lucerna", "pavouk"], mine = []}
	var b3 := {order = ["kapr", "pavouk", "zuby", "lucerna", "motyl", "chobotnice"], mine = []}
	var third := v.merged({index = 2, points = 1, answered = [false, false], blot = {a = "chobotnice", b = "motyl", mix = 0.62, seed = 5.7}}, true)
	var asleep := third.merged({phase = "odhaleni", gain = 0, answered = [true, false], choices = [["chobotnice"], []]}, true)
	var fail := third.merged({phase = "konec", index = 3, gain = 0, answered = [true, true], choices = [["chobotnice"], ["motyl"]]}, true)
	var end := third.merged({phase = "konec", index = 4, points = 3, gain = 1, answered = [true, true], choices = [["chobotnice"], ["chobotnice"]]}, true)
	return [moment(v, 2.0, a, b), moment(hit, 0.7, a.merged(mine, true), b), moment(hit, 1.8, a.merged(mine, true), b),
			moment(next, 1.8, a2, b2), moment(miss, 2.3, a2.merged({mine = ["ananas"]}, true), b2.merged({mine = ["trpaslik"]}, true)),
			moment(third, 1.8, a3, b3), moment(asleep, 2.2, a3.merged({mine = ["chobotnice"]}, true), b3),
			moment(fail, 1.2, a3.merged({mine = ["chobotnice"]}, true), b3.merged({mine = ["motyl"]}, true)),
			moment(end, 1.0, a3.merged({mine = ["chobotnice"]}, true), b3.merged({mine = ["chobotnice"]}, true))]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "volba" or view.mine != [] or rng.randf() > 0.12:
		return {}
	return {pick = [view.order[rng.randi() % view.order.size()]]}
