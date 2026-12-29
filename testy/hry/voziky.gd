extends GameSample

const Logic := preload("res://minihry/voziky/logic.gd")

var _g: Minigame
var _bots: Array[VozikyBot] = []


## Skutečná hra dvou robotů, zastavená v zajímavých chvílích.
func moments() -> Array:
	_new(5, [0.8, 0.7])
	_play(1.4)
	var out := [_now(1.0)]
	_until(func(v: Dictionary) -> bool: return v.phase == "hra")
	_play(3.0)
	out.append(_now(0.4))
	_until(func(v: Dictionary) -> bool: return v.coins.values().any(func(c: Dictionary) -> bool: return c.worth > 1))
	out.append(_now(0.5))
	_until(func(v: Dictionary) -> bool: return v.car.warning > 0.0 and v.car.warning < 0.9)
	out.append(_now(0.5))
	_until(func(v: Dictionary) -> bool: return v.car.driving and absf(v.car.y) < 1.5)
	out.append(_now(0.3))
	var hits: int = _g._hits[0] + _g._hits[1]
	_until(func(v: Dictionary) -> bool: return v.hits[0] + v.hits[1] > hits and v.scores[0] + v.scores[1] > 4)
	out.append(_now(0.12))
	_play(0.25)
	out.append(_now(0.3))
	_until(func(v: Dictionary) -> bool: return v.left < 7.0)
	out.append(_now(0.4))
	_until(func(v: Dictionary) -> bool: return v.phase == "ukaz")
	out.append(_now(0.3))
	_play(2.0)
	out.append(_now(1.6))
	_g._rounds.scores = [9, 9] as Array[int]
	out.append(_now(1.6))
	return out


func _new(seed: int, skills: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_g = Logic.new()
	_g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})
	_bots = [VozikyBot.new(0, skills[0], seed), VozikyBot.new(1, skills[1], seed + 9)]


func _play(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		_step()


func _until(done: Callable) -> void:
	for i in 60 * 60:
		if done.call(_g.view_for(Minigame.PC)):
			return
		_step()


func _step() -> void:
	var v := _g.view_for(Minigame.PC)
	for b in _bots:
		var data := b.play(v, 1.0 / 60.0)
		if not data.is_empty():
			_g.handle_input(b.me, data)
	_g.tick(1.0 / 60.0)


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC), phones = [_g.view_for(0), _g.view_for(1)], wait = wait}


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase == "hra" and view.get("charge", 0.0) >= 1.0 and rng.randf() < 0.1:
		return {push = true}
	if rng.randf() < 0.75:
		return {}
	var way := Vector2.from_angle(rng.randf() * TAU)
	return {x = way.x, y = way.y, live = true}
