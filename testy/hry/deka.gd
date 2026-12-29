extends GameSample


func _thing(id: int, kind: String, x: float, level: int, state: String, fall: float) -> Dictionary:
	return {id = id, kind = kind, x = x, level = level, state = state, fall = fall}


func moments() -> Array:
	var v := {phase = "pripravit", ready_in = 1.6, players = [-1.4, 1.4], taut = true, saved = [], lost = 0, need = 8, total = 12, things = [], wrecks = []}
	var a := {aim = 0.38}
	var b := {aim = 0.62}
	var play := v.merged({phase = "hra", ready_in = 0.0}, true)
	var warn := play.merged({players = [-2.0, 0.4], things = [_thing(0, "deka_klavir", -0.9, 2, "okno", 0.0)]}, true)
	var fall := warn.merged({players = [-2.4, 0.6], things = [_thing(0, "deka_klavir", -0.9, 2, "pada", 0.62)]}, true)
	var hit := fall.merged({saved = ["deka_klavir"], things = [_thing(0, "deka_klavir", -0.9, 2, "chyceno", 1.0), _thing(1, "deka_televize", 2.7, 1, "pada", 0.2)]}, true)
	var loose := hit.merged({players = [1.9, 3.3], taut = false, lost = 1, wrecks = [["deka_televize", 2.7]],
			things = [_thing(1, "deka_televize", 2.7, 1, "rozbito", 1.0), _thing(2, "kachna", -2.7, 0, "okno", 0.0)]}, true)
	var late := loose.merged({players = [-4.4, -1.0], taut = true, lost = 3, saved = ["deka_klavir", "kachna", "pracka", "deka_kvetinac", "trpaslik", "gauc", "zachod_misa"],
			wrecks = [["deka_televize", 2.7], ["trpaslik", -4.5], ["pracka", 0.9]], things = [_thing(10, "deka_televize", -2.7, 2, "pada", 0.8)]}, true)
	var end := late.merged({phase = "konec", saved = late.saved + ["deka_televize"], things = []}, true)
	var fail := loose.merged({phase = "konec", things = []}, true)
	return [moment(v, 1.0, a, b), moment(warn, 0.7, a, b), moment(fall, 0.5, a, b), moment(hit, 0.35, a, b), moment(loose, 0.4, a, b),
			moment(late, 1.4, a, b), moment(end, 0.8, a, b), moment(fail, 0.8, a, b)]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "hra" or rng.randf() > 0.08:
		return {}
	return {x = clampf(rng.randf_range(0.15, 0.85) , 0.0, 1.0), live = true}
