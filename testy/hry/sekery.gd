extends GameSample


func moments() -> Array:
	var axes := [2.0, 91.0, 134.0, 226.0, 271.0]
	var v := {phase = "priprava", left = 1.0, points = 0, player = 0, angle = 20.0, axes = axes, aim = 340.0, gap = 28.0,
			ready = true, throws = 0, last = {}}
	var play := v.merged({phase = "hra", left = 11.0, angle = 315.0, aim = 45.0}, true)
	var hit := play.merged({left = 9.6, points = 1, throws = 1, axes = axes + [45.0], last = {at = 45.0, hit = true}, ready = false, angle = 300.0, aim = 60.0}, true)
	var miss := hit.merged({left = 6.0, throws = 2, last = {at = 80.0, hit = false}, angle = 270.0, aim = 90.0}, true)
	var end := miss.merged({phase = "vysledek", left = 1.0, points = 2, throws = 3, axes = axes + [45.0, 180.0], last = {at = 180.0, hit = true}, angle = 180.0, aim = 180.0}, true)
	return [moment(v, 0.8), moment(play, 0.8), moment(hit, 0.3), moment(miss, 0.3), moment(end, 1.2),
			moment(end.merged({points = 0, throws = 3, axes = axes}, true), 1.0)]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	return {tap = true} if view.phase == "hra" and view.ready and rng.randf() < 0.05 else {}
