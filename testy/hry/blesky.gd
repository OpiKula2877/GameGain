extends GameSample
## Chvíle ze skutečné logiky, hrají za ně roboti.

const Logic := preload("res://minihry/blesky/logic.gd")
const DT := 1.0 / 60.0

var _g: Minigame
var _bots: Array[MinigameBot] = []
var _due := 0.0


func _until(check: Callable) -> void:
	for i in 100 * 60:
		var v := _g.view_for(Minigame.PC)
		if check.call(v) or not _g.result().is_empty():
			return
		_due -= DT
		if _due <= 0.0:
			_due += 0.06
			for p in 2:
				for data: Dictionary in _bots[p].act(_g.view_for(p), v):
					_g.handle_input(p, data)
		_g.tick(DT)


func _shot(wait: float) -> Dictionary:
	return moment(_g.view_for(Minigame.PC), wait)


func moments() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	_g = Logic.new()
	_g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})
	_bots = [MinigameBot.of("blesky", 0, 0.9, 4), MinigameBot.of("blesky", 1, 0.8, 9)]
	_until(func(v: Dictionary) -> bool: return v.ready_in < 1.5)
	var out := [_shot(0.8)]
	_until(func(v: Dictionary) -> bool: return v.phase == "hra" and v.left < 31.0)
	out.append(_shot(0.7))
	_until(func(v: Dictionary) -> bool: return v.left < 25.0)
	var before: int = _g.view_for(Minigame.PC).strikes
	_until(func(v: Dictionary) -> bool: return v.strikes > before)
	out.append(_shot(0.05))
	_until(func(v: Dictionary) -> bool: return v.phase == "ukaz" or (v.rams[0] + v.rams[1] > 2 and v.air.max() > 0.1))
	out.append(_shot(0.15))
	_until(func(v: Dictionary) -> bool: return v.phase == "ukaz")
	out.append(_shot(0.45))
	out.append(_shot(1.0))
	_until(func(v: Dictionary) -> bool: return v.round == 1 and v.phase == "hra")
	out.append(_shot(0.5))
	_until(func(v: Dictionary) -> bool: return v.phase == "konec")
	out.append(_shot(0.4))
	out.append(_shot(1.4))
	return out


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase == "hra" and view.charge[view.get("me", 0)] >= 1.0 and rng.randf() < 0.05:
		return {ram = true}
	if rng.randf() < 0.85:
		return {}
	var way := Vector2.from_angle(rng.randf() * TAU) * 0.7
	return {x = way.x, y = way.y, live = true}
