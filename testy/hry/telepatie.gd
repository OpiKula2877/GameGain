extends GameSample


func moments() -> Array:
	var v := {phase = "vyber", index = 2, matches = 1, left = 9.0, answered = [true, false]}
	var a := {options = ["kaktus", "gauc", "kapr", "lucerna"]}
	var b := {options = ["gauc", "lucerna", "kaktus", "kapr"]}
	var hit := v.merged({phase = "odhaleni", choices = ["gauc", "gauc"], matches = 2, left = 3.0}, true)
	var miss := v.merged({phase = "odhaleni", choices = ["kapr", "lucerna"], left = 3.0}, true)
	return [_shot(v, 1.5, a.merged({mine = "gauc"}), b), _shot(hit, 0.5, a.merged({mine = "gauc"}), b.merged({mine = "gauc"})),
		_shot(miss, 1.5, a.merged({mine = "kapr"}), b.merged({mine = "lucerna"}))]


## Scéna na PC má na téhle větvi ještě starý pohled s otázkou.
static func _shot(phone: Dictionary, wait: float, extra_0: Dictionary, extra_1: Dictionary) -> Dictionary:
	var pc := {phase = "otazka" if phone.phase == "vyber" else "odhaleni", q = "?", index = phone.index, matches = phone.matches,
			left = phone.left, options = ["kaktus", "gauc", "kapr", "lucerna"], answered = phone.answered}
	return {pc = pc, phones = [phone.merged(extra_0), phone.merged(extra_1)], wait = wait}


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	return {choice = view.options[rng.randi() % view.options.size()]}
