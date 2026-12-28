extends GameSample


func moments() -> Array:
	var v := {phase = "cekani", round = 1, cue = {}, score = [1, 1], need = 3, message = ""}
	var hit := v.merged({phase = "vyhodnoceni", score = [2, 1], message = "212 ms proti 305 ms"}, true)
	return [moment(v, 1.5),
		moment(v.merged({phase = "falesny", cue = {id = 1, text = "TED BUNDY", green = false}}, true), 0.4),
		moment(v.merged({phase = "pravy", cue = {id = 2, text = "TEĎ", green = true}}, true), 0.4),
		moment(hit, 0.12), moment(hit, 1.0)]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "pravy" and rng.randf() > 0.1:
		return {}
	return {round = view.round, cue = view.cue.get("id", 0), ms = rng.randi_range(150, 600)}
