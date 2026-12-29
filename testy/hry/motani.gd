extends GameSample
## Chvíle ze skutečné logiky, u obou stolů motají roboti: vlevo mistr, vpravo začátečník.

const Logic := preload("res://minihry/motani/logic.gd")
const Bot := preload("res://minihry/motani/bot.gd")
const DT := 1.0 / 60.0

var _g: Logic
var _bots: Array[MinigameBot] = []
var _due := 0.0


func _until(check: Callable) -> void:
	for i in roundi(90.0 / DT):
		if check.call(_g.view_for(Minigame.PC)):
			return
		_due -= DT
		if _due <= 0.0:
			_due = 0.1
			for p in 2:
				for data: Dictionary in _bots[p].act(_g.view_for(p), {}):
					_g.handle_input(p, data)
		_g.tick(DT)


func _shot(wait: float) -> Dictionary:
	return moment(_g.view_for(Minigame.PC), wait)


func moments() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	_g = Logic.new()
	_g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})
	_bots = [Bot.new(0, 0.95, 4), Bot.new(1, 0.1, 6)]
	_until(func(v: Dictionary) -> bool: return v.ready_in < 0.8)
	out.append(_shot(0.8))
	_until(func(v: Dictionary) -> bool: return v.phase == "prace" and v.limit[0] < 4.5)
	out.append(_shot(0.9))
	_until(func(v: Dictionary) -> bool: return v.step[0] == 1)
	out.append(_shot(0.4))
	_until(func(v: Dictionary) -> bool: return v.roll[0][0] > 0.55)
	out.append(_shot(1.0))
	_until(func(v: Dictionary) -> bool: return v.step[0] == 2 and v.rest[0] <= 0.0)
	out.append(_shot(1.0))
	_until(func(v: Dictionary) -> bool: return v.step[0] == 3)
	out.append(_shot(0.4))
	_until(func(v: Dictionary) -> bool: return v.step[1] == 3)
	out.append(_shot(1.2))
	_until(func(v: Dictionary) -> bool: return v.shown == 1)
	out.append(_shot(1.4))
	_until(func(v: Dictionary) -> bool: return v.shown == 3)
	out.append(_shot(0.9))
	_until(func(v: Dictionary) -> bool: return v.over)
	out.append(_shot(0.6))
	out.append(_shot(2.2))
	return out


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	var me: int = view.get("me", 0)
	if view.phase != "prace" or view.rest[me] > 0.0:
		return {}
	match view.step[me]:
		0:
			return {tilt = rng.randf_range(-1.0, 1.0), live = true} if rng.randf() < 0.2 else {}
		1:
			var at: float = minf(1.0, view.roll[me][0] + 0.012)
			return {roll = [at, 0.03, view.roll[me][2] + 50.0], live = at < 1.0}
		2:
			return {seal = [rng.randf_range(0.6, 1.0), rng.randf() * 0.05, 900.0]} if rng.randf() < 0.05 else {}
	return {}
