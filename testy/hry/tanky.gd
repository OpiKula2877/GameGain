extends GameSample


func moments() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var maze := TankMaze.new(rng)
	var v := {phase = "pripravit", round = 0, rounds = 1, need = 5, scores = [0, 0], last = -1, left = 75.0, total = 75.0, ready_in = 1.6,
			charge = [1.0, 1.0], bounce = 0, hits = [0, 0], down = [false, false], safe = [false, false], walls = maze.walls,
			pos = [Vector2(0.5, 3.5), Vector2(12.5, 3.5)], facing = [Vector2.RIGHT, Vector2.LEFT], speed = [0.0, 0.0], fired = [0, 0],
			hit_at = [Vector2.ZERO, Vector2.ZERO], sparks = 0, spark_at = Vector2.ZERO, shots = []}
	var early := v.merged({phase = "hra", ready_in = 0.0, left = 60.0, pos = [Vector2(4.5, 3.5), Vector2(10.5, 3.5)], speed = [2.0, 0.0],
			charge = [0.3, 1.0], fired = [1, 0], shots = [_shot(0, 0, Vector2(6.2, 3.5), 0)]}, true)
	var late := early.merged({left = 28.0, bounce = 3, scores = [2, 1], hits = [1, 2], charge = [1.0, 0.4], speed = [2.0, 2.0],
			facing = [Vector2(0.7, 0.7), Vector2.UP], fired = [4, 4],
			shots = [_shot(3, 0, Vector2(8.5, 5.4), 3), _shot(4, 1, Vector2(11.5, 1.5), 1), _shot(5, 1, Vector2(3.5, 6.5), 0)]}, true)
	var hit := late.merged({left = 26.0, scores = [3, 1], hits = [1, 3], down = [false, true], hit_at = [Vector2.ZERO, Vector2(10.5, 3.5)],
			shots = [_shot(4, 1, Vector2(11.9, 1.5), 1)]}, true)
	var back := hit.merged({left = 24.0, bounce = 5, down = [false, false], safe = [false, true], charge = [1.0, 1.0], shots = [],
			pos = [Vector2(5.5, 4.5), Vector2(11.5, 5.5)]}, true)
	var end := back.merged({phase = "ukaz", left = 0.0, bounce = 0, scores = [5, 1], hits = [1, 5], down = [false, true], safe = [false, false],
			hit_at = [Vector2.ZERO, Vector2(8.5, 4.5)], speed = [0.0, 0.0]}, true)
	return [moment(v, 1.2), moment(early, 0.4), moment(late, 0.4), moment(hit, 0.25), moment(hit, 0.6), moment(back, 0.7), moment(end, 0.4),
			moment(end, 1.8)]


static func _shot(id: int, owner: int, pos: Vector2, left: int) -> Dictionary:
	return {id = id, owner = owner, pos = pos, vel = Vector2.RIGHT, left = left}


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase == "hra" and view.charge[view.get("me", 0)] >= 1.0 and rng.randf() < 0.2:
		return {fire = true}
	if rng.randf() < 0.8:
		return {}
	var way := Vector2.from_angle(rng.randf() * TAU)
	return {x = way.x, y = way.y, live = true}
