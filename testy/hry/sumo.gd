extends GameSample


func moments() -> Array:
	var v := {phase = "pripravit", round = 0, rounds = 3, need = 2, scores = [0, 0], last = -1, left = 15.0, total = 15.0, ready_in = 1.6,
			out = [false, false], hits = [0, 0], charge = [1.0, 1.0], rams = [0, 0], ramming = [false, false], bumps = 0, tilt = 0.0,
			pos = [Vector2(-1.7, 0), Vector2(1.7, 0)], vel = [Vector2.ZERO, Vector2.ZERO], facing = [Vector2.RIGHT, Vector2.LEFT]}
	var chase := v.merged({phase = "hra", ready_in = 0.0, left = 9.0, tilt = 0.35, pos = [Vector2(0.4, 0.3), Vector2(2.2, 0.7)],
			vel = [Vector2(3, 1), Vector2(-2, 0)], charge = [0.0, 0.7], ramming = [true, false], rams = [1, 0]}, true)
	var hit := chase.merged({hits = [0, 1], tilt = 0.6, pos = [Vector2(1.6, 0.6), Vector2(3.1, 0.9)], vel = [Vector2(1, 0), Vector2(5, 1)]}, true)
	var down := hit.merged({phase = "ukaz", scores = [1, 0], last = 0, out = [false, true], left = 0.0, ramming = [false, false],
			pos = [Vector2(1.9, 0.6), Vector2(3.6, 1.0)]}, true)
	var second := v.merged({round = 1, scores = [1, 0], ready_in = 1.0}, true)
	var end := down.merged({round = 1, scores = [2, 0]}, true)
	return [moment(v, 1.5), moment(chase, 0.5), moment(hit, 0.18), moment(down, 0.3), moment(down, 1.0),
			moment(second, 0.7), moment(end, 1.0), moment(end, 1.2)]


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase == "hra" and rng.randf() < 0.2:
		return {ram = true}
	var way := Vector2.from_angle(rng.randf() * TAU) * rng.randf()
	return {x = way.x, y = way.y, live = true}
