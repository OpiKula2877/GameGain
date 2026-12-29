extends GameSample

const Logic := preload("res://minihry/koulovacka/logic.gd")

var _game: Minigame
var _bots: Array[KoulovackaBot] = []
var _step := 0


## Chvíle vznikají z opravdové hry dvou robotů, takže na sebe navazují.
func moments() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_game = Logic.new()
	_game.setup({rng = rng})
	_bots.assign([KoulovackaBot.new(0, 0.8, 3), KoulovackaBot.new(1, 0.55, 4)])
	_play(1.2)
	var out := [_now(1.4)]
	_until(func(v: Dictionary) -> bool: return v.phase == "hra" and v.charge[0] > 0.5)
	out.append(_now(0.8))
	_until(func(v: Dictionary) -> bool: return not v.balls.is_empty() and v.balls[0].done > 0.45)
	out.append(_now(0.4))
	_until(func(v: Dictionary) -> bool: return v.scores[0] + v.scores[1] > 0)
	out.append(_now(0.25))
	_until(func(v: Dictionary) -> bool: return v.gather[0] > 0.4 or v.gather[1] > 0.4)
	out.append(_now(0.5))
	_until(func(v: Dictionary) -> bool: return v.falls > 0)
	out.append(_now(0.3))
	_until(func(v: Dictionary) -> bool: return v.charge[0] > 0.3 and v.charge[1] > 0.3)
	out.append(_now(0.5))
	_until(func(v: Dictionary) -> bool: return v.over)
	out.append(_now(0.9))
	out.append(_now(2.2))
	return out


func _now(wait: float) -> Dictionary:
	return {pc = _game.view_for(Minigame.PC).duplicate(true), phones = [_game.view_for(0), _game.view_for(1)], wait = wait}


func _until(reached: Callable) -> void:
	for i in 3000:
		if reached.call(_game.view_for(Minigame.PC)):
			return
		_play(0.033)


func _play(seconds: float) -> void:
	for i in ceili(seconds / 0.034):
		_step += 1
		if _step % 3 == 0:
			for b in _bots:
				for data: Dictionary in b.play(_game.view_for(Minigame.PC)):
					_game.handle_input(b.me, data)
		_game.tick(0.033)


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase == "hra" and rng.randf() < 0.12:
		return {hold = view.charge < 0.0}
	if rng.randf() < 0.75:
		return {}
	var way := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.4, 1.0)
	return {x = way.x, y = way.y, live = true}
