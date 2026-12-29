extends GameSample


func moments() -> Array:
	var v := {phase = "pripravit", round = 0, rounds = 1, need = 0, scores = [0, 0], last = -1, grade = [0, 0], left = 30.0, total = 30.0, ready_in = 1.6,
			hits = [0, 0], streak = [0, 0], finds = [0, 0], time = 0.0, beats = [], done = [{}, {}]}
	var beats := [{n = 5, at = 6.0}, {n = 6, at = 6.8}, {n = 7, at = 7.55}]
	var play := v.merged({phase = "hra", ready_in = 0.0, left = 24.0, time = 6.0, beats = beats, scores = [6, 4], hits = [4, 4], grade = [2, 1], streak = [2, 0]}, true)
	var hit := play.merged({hits = [5, 5], grade = [2, 0], scores = [8, 4], streak = [3, 0], done = [{5: 2}, {5: 0}], time = 6.05}, true)
	var fast := [{n = 30, at = 22.0}, {n = 31, at = 22.5}, {n = 32, at = 23.0}, {n = 33, at = 23.5}]
	var find := hit.merged({left = 8.0, time = 22.02, beats = fast, hits = [28, 27], grade = [2, -1], scores = [47, 31], finds = [2, 1], done = [{30: 2}, {}]}, true)
	var end := find.merged({phase = "ukaz", left = 0.0, beats = [], done = [{}, {}], scores = [61, 40]}, true)
	return [moment(v, 1.0), moment(play, 0.8), moment(hit, 0.12), moment(hit, 0.3), moment(find, 0.35), moment(find, 0.6), moment(end, 0.5), moment(end, 1.6)]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	return {tap = true} if view.phase == "hra" and rng.randf() < 0.07 else {}
