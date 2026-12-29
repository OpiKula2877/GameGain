extends GameSample

const Logic := preload("res://minihry/kocour/logic.gd")

var _game: Minigame
var _bots: Array[KocourBot] = []
var _step := 0


## Chvíle vznikají z opravdové hry dvou robotů, takže na sebe navazují.
func moments() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 37
	_game = Logic.new()
	_game.setup({rng = rng, data = {last_mouse = 1}})
	_bots.assign([KocourBot.new(0, 0.75, 3), KocourBot.new(1, 0.6, 4)])
	_play(1.2)
	var out := [_now(1.4)]
	_until(func(v: Dictionary) -> bool: return v.phase == "hra" and v.left < 21.0 and v.mouse == null)
	out.append(_now(0.9))
	_until(func(v: Dictionary) -> bool: return v.cheeses.any(func(c: Dictionary) -> bool: return c.bite > 0.4))
	out.append(_now(0.4))
	var noises: int = _game.view_for(Minigame.PC).noises
	_until(func(v: Dictionary) -> bool: return v.mouse != null and v.mouse.run and v.noises > noises)
	out.append(_now(0.25))
	_until(func(v: Dictionary) -> bool: return v.caught > 0)
	out.append(_now(0.35))
	_until(func(v: Dictionary) -> bool: return v.phase == "ukaz")
	out.append(_now(0.9))
	_until(func(v: Dictionary) -> bool: return v.phase == "pripravit")
	_play(0.3)
	out.append(_now(0.9))
	_until(func(v: Dictionary) -> bool: return v.phase == "hra" and v.left < 9.0)
	out.append(_now(0.6))
	_until(func(v: Dictionary) -> bool: return v.phase == "ukaz")
	out.append(_now(0.5))
	out.append(_now(1.9))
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
				for data: Dictionary in b.play(_game.view_for(Minigame.PC), _game.view_for(b.me)):
					_game.handle_input(b.me, data)
		_game.tick(0.033)


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase == "hra" and rng.randf() < 0.06:
		return {fire = true}
	if rng.randf() < 0.75:
		return {}
	var way := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.4, 1.0)
	return {x = way.x, y = way.y, live = true}
