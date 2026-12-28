extends GameSample
## Chvíle jsou ze skutečné hry dvou robotů, kteří házejí jako lidé.

const Logic := preload("res://minihry/popelnice/logic.gd")

var _g: Minigame
var _random := RandomNumberGenerator.new()


func moments() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_random.seed = 4
	_g = Logic.new()
	_g.setup({rng = rng})
	_run(0.6)
	var out := [_now(0.8)]
	_run(Logic.READY)
	_throw(0, Vector2(0.1, 0.1))
	_run(0.35)
	_throw(1, Vector2(-0.3, 0.2))
	_run(0.3)
	out.append(_now(1.4))
	_run(0.15)
	out.append(_now(0.3))
	_throw(0, Vector2(2.4, -1.0))
	_throw(1, Vector2(-1.7, 0.2))
	_run(1.0)
	out.append(_now(0.35))
	_play(16.0)
	out.append(_now(0.7))
	_play(6.0)
	_throw(1, Vector2.ZERO)
	_run(0.85)
	out.append(_now(0.2))
	_run(0.15)
	out.append(_now(0.3))
	_g._scores[1] = _g._scores[0] + 3
	_run(8.0)
	out.append(_now(1.8))
	return out


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC).duplicate(true), phones = [_g.view_for(0), _g.view_for(1)], wait = wait}


func _run(seconds: float) -> void:
	for i in ceili(seconds / 0.03):
		_g.tick(0.03)


func _play(seconds: float) -> void:
	for i in ceili(seconds / 0.03):
		_g.tick(0.03)
		if _random.randf() < 0.05:
			_throw(_random.randi() % 2, Vector2(_random.randfn(0.0, 1.2), _random.randfn(0.0, 1.4)))


## Hod do místa, kde kontejner bude, s danou chybou v metrech.
func _throw(p: int, error: Vector2) -> void:
	var to: Vector2 = _g._bin_at(_g._time + Logic.FLIGHT) + error
	_g.handle_input(p, {x = (to.x - Logic.BALCONY[p]) / Logic.REACH, y = -to.y / Logic.REACH})


func input(rng: RandomNumberGenerator, _view: Dictionary) -> Dictionary:
	if rng.randf() > 0.15:
		return {}
	return {x = rng.randf_range(-1.0, 1.0), y = rng.randf_range(-3.2, -1.2)}
