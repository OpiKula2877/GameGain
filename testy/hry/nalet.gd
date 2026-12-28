extends GameSample

const Logic := preload("res://minihry/nalet/logic.gd")

var _game: Minigame


## Chvíle vznikají z opravdové partie dvou robotů, takže na sebe navazují.
func moments() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_game = Logic.new()
	_game.setup({rng = rng})
	_play(1.2)
	var out := [_now(1.4)]
	_play(5.0)
	out.append(_now(0.5))
	# Kabriolet na dohled a zásah za pět.
	_until(func(v: Dictionary) -> bool: return v.targets.any(
			func(t: Dictionary) -> bool: return t.kind == "kabriolet" and absf(t.at.x) < 6.0))
	out.append(_now(0.5))
	_until(func(v: Dictionary) -> bool: return v.splats.any(func(s: Dictionary) -> bool: return s.points >= 3))
	out.append(_now(0.3))
	_until(func(v: Dictionary) -> bool: return v.left < 6.0)
	out.append(_now(0.5))
	_game._birds[0] = Vector2(-0.7, 2.0)
	_game._birds[1] = Vector2(0.7, 2.4)
	_game._speed[0] = Vector2(6, 0)
	_game._speed[1] = Vector2(-6, 0)
	_game.tick(0.02)
	out.append(_now(0.25))
	_until(func(v: Dictionary) -> bool: return v.phase == "ukaz")
	out.append(_now(1.4))
	return out


func _now(wait: float) -> Dictionary:
	return {pc = _game.view_for(Minigame.PC).duplicate(true), phones = [_game.view_for(0), _game.view_for(1)], wait = wait}


func _until(reached: Callable) -> void:
	for i in 1500:
		if reached.call(_game.view_for(Minigame.PC)):
			return
		_play(0.04)


func _play(seconds: float) -> void:
	for i in ceili(seconds / 0.04):
		var v := _game.view_for(Minigame.PC)
		for p in 2:
			_game.handle_input(p, _fly(v, p))
		_game.tick(0.04)


## Holub letí nad nejbližší čistý cíl na své polovině a nad ním pustí.
func _fly(v: Dictionary, p: int) -> Dictionary:
	var lands: Vector2 = v.birds[p] + v.speed[p] * Logic.FLIGHT
	var best := Vector2(-5 if p == 0 else 5, 0)
	var near := INF
	for t: Dictionary in v.targets:
		var there: Vector2 = t.at + t.move * Logic.FLIGHT
		var far: float = v.birds[p].distance_to(there) - (6.0 if t.kind == "kabriolet" else 0.0)
		if t.dirty < 0 and far < near and there.x * (-1.0 if p == 0 else 1.0) > -1.0:
			near = far
			best = there
	var way := (best - lands).limit_length(1.0)
	return {x = way.x, y = way.y, drop = lands.distance_to(best) < 0.5}


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase == "hra" and rng.randf() < 0.12:
		return {drop = true}
	if rng.randf() < 0.75:
		return {}
	var way := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.5, 1.0)
	return {x = way.x, y = way.y, live = true}
