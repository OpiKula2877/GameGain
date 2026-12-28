extends GameSample
## Chvíle jsou ze skutečného zápasu dvou robotů.

const Logic := preload("res://minihry/rizky/logic.gd")

var _g: Minigame
var _bots: Array[RizkyBot] = []


func moments() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_g = Logic.new()
	_g.setup({rng = rng})
	_bots.assign([RizkyBot.new(0, 0.85, 3), RizkyBot.new(1, 0.6, 5)])
	_play(0.5)
	var out := [_now(0.6)]
	_until(func(v: Dictionary) -> bool: return v.left < 27.0 and v.flying[0].size() >= 2 and v.flying[0][0].age > 0.5)
	out.append(_now(1.2))
	_until(func(v: Dictionary) -> bool: return v.cuts.any(func(c: Dictionary) -> bool: return c.age < 0.05 and c.kind != "budik"))
	out.append(_now(0.25))
	_until(func(v: Dictionary) -> bool: return v.flying[1].size() >= 3 and v.flying[1][-1].age > 0.25)
	out.append(_now(0.3))
	_until(func(v: Dictionary) -> bool: return v.cuts.any(func(c: Dictionary) -> bool: return c.combo and c.age < 0.05))
	out.append(_now(0.3))
	_until(func(v: Dictionary) -> bool: return v.flying[1].any(func(f: Dictionary) -> bool: return f.kind == "budik" and f.age > 0.6 and f.age < 1.2))
	for f: Dictionary in _g.view_for(1).flying:
		if f.kind == "budik":
			_g.handle_input(1, {cut = [f.id]})
			break
	out.append(_now(0.35))
	_until(func(v: Dictionary) -> bool: return v.left < 5.0 and v.flying[0].size() >= 1 and v.stun[1] <= 0.0)
	out.append(_now(0.5))
	_g._scores[1] = _g._scores[0] + 4
	_until(func(v: Dictionary) -> bool: return v.over)
	out.append(_now(1.6))
	return out


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC).duplicate(true), phones = [_g.view_for(0), _g.view_for(1)], wait = wait}


func _until(reached: Callable) -> void:
	for i in 2000:
		if reached.call(_g.view_for(Minigame.PC)):
			return
		_play(RizkyBot.STEP)


func _play(seconds: float) -> void:
	for i in ceili(seconds / RizkyBot.STEP - 0.01):
		for b in _bots:
			for data: Dictionary in b.play(_g.view_for(b.me)):
				_g.handle_input(b.me, data)
		_g.tick(RizkyBot.STEP)


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.flying.is_empty() or rng.randf() < 0.7:
		return {}
	return {cut = [view.flying[rng.randi() % view.flying.size()].id]}
