extends GameSample

const Logic := preload("res://minihry/hokejbal/logic.gd")

var _game: Minigame
var _bots: Array[HokejbalBot] = []
var _step := 0


## Chvíle vznikají z opravdového zápasu dvou robotů, takže na sebe navazují.
func moments() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_game = Logic.new()
	_game.setup({rng = rng})
	_bots.assign([HokejbalBot.new(0, 0.75, 3), HokejbalBot.new(1, 0.6, 4)])
	_play(1.2)
	var out := [_now(1.4)]
	_until(func(v: Dictionary) -> bool: return v.phase == "hra" and v.owner >= 0 and v.left < 58.0)
	out.append(_now(0.9))
	_until(func(v: Dictionary) -> bool: return v.charge.max() > 0.35)
	out.append(_now(0.4))
	_until(func(v: Dictionary) -> bool: return v.owner < 0 and v.ball_vel.length() > 11.0)
	out.append(_now(0.15))
	_until(func(v: Dictionary) -> bool: return v.dazed.has(true))
	out.append(_now(0.25))
	_until(func(v: Dictionary) -> bool: return v.phase == "ukaz")
	out.append(_now(0.7))
	_until(func(v: Dictionary) -> bool: return v.phase == "pripravit")
	_play(0.4)
	out.append(_now(0.7))
	_until(func(v: Dictionary) -> bool: return v.over)
	out.append(_now(0.4))
	out.append(_now(1.4))
	return out


func _now(wait: float) -> Dictionary:
	return {pc = _game.view_for(Minigame.PC).duplicate(true), phones = [_game.view_for(0), _game.view_for(1)], wait = wait}


func _until(reached: Callable) -> void:
	for i in 4000:
		if reached.call(_game.view_for(Minigame.PC)):
			return
		_play(0.033)


func _play(seconds: float) -> void:
	for i in ceili(seconds / 0.034):
		_step += 1
		if _step % 3 == 0:
			var v := _game.view_for(Minigame.PC)
			for b in _bots:
				for data: Dictionary in b.play(v):
					_game.handle_input(b.me, data)
		_game.tick(0.033)


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if rng.randf() < 0.18:
		return {hold = rng.randf() < 0.5}
	if rng.randf() < 0.7:
		return {}
	var way := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.5, 1.0)
	return {x = way.x, y = way.y, live = true}
