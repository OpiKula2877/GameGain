extends GameSample
## Chvíle jsou ze skutečného zápasu dvou robotů.

const Logic := preload("res://minihry/pinec/logic.gd")

var _g: Minigame
var _bots: Array[PinecBot] = []


func moments() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_g = Logic.new()
	_g.setup({rng = rng})
	_bots.assign([PinecBot.new(0, 0.8, 3), PinecBot.new(1, 0.7, 5)])
	_play(1.2)
	var out := [_now(1.2)]
	_until(func(v: Dictionary) -> bool: return v.phase == "podani")
	_play(0.5)
	out.append(_now(0.8))
	_until(func(v: Dictionary) -> bool: return v.rally == 1 and v.ball.t > 0.3)
	out.append(_now(0.4))
	_until(func(v: Dictionary) -> bool: return v.phase == "vymena" and absf(v.ball.bend) > 0.8 and v.ball.t > 0.75 and v.ball.t < 1.0)
	out.append(_now(0.4))
	_until(func(v: Dictionary) -> bool: return v.phase == "vymena" and v.ball.flight < 0.75 and v.ball.t > 0.5)
	out.append(_now(0.4))
	_until(func(v: Dictionary) -> bool: return v.phase == "bod")
	_play(0.35)
	out.append(_now(0.5))
	_play(0.75)
	out.append(_now(0.3))
	_g._scores.assign([4, 3])
	_until(func(v: Dictionary) -> bool: return v.phase == "podani")
	_play(0.3)
	out.append(_now(0.6))
	_until(func(v: Dictionary) -> bool: return v.over)
	out.append(_now(1.6))
	return out


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC).duplicate(true), phones = [_g.view_for(0), _g.view_for(1)], wait = wait}


func _until(reached: Callable) -> void:
	for i in 4000:
		if reached.call(_g.view_for(Minigame.PC)):
			return
		_play(PinecBot.STEP)


func _play(seconds: float) -> void:
	for i in ceili(seconds / PinecBot.STEP - 0.01):
		var v := _g.view_for(Minigame.PC)
		for b in _bots:
			for data: Dictionary in b.play(v):
				_g.handle_input(b.me, data)
		_g.tick(PinecBot.STEP)


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if rng.randf() < 0.75:
		return {}
	return {y = clampf(view.y + rng.randfn() * 0.2, 0.0, 1.0), v = rng.randfn() * 1.5, at = view.now, live = true}
