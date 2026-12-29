extends GameSample
## Chvíle ze skutečné logiky, veslují roboti.

const Logic := preload("res://minihry/drakkar/logic.gd")
const DT := 1.0 / 60.0

var _g: Minigame
var _bots: Array[MinigameBot] = []
var _due := 0.0


func _start(seed: int, skill: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_g = Logic.new()
	_g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})
	_bots = [MinigameBot.of("drakkar", 0, skill, 4), MinigameBot.of("drakkar", 1, skill, 9)]


func _until(check: Callable) -> void:
	for i in 70 * 60:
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
	_start(3, 0.9)
	_until(func(v: Dictionary) -> bool: return v.ready_in < 1.5)
	var out := [_shot(0.8)]
	for s in [6.0, 20.0, 29.0, 36.0]:
		_until(func(v: Dictionary) -> bool: return v.s > s)
		out.append(_shot(0.5))
	var strokes: int = _g.view_for(Minigame.PC).strokes[0]
	_until(func(v: Dictionary) -> bool: return v.strokes[0] > strokes)
	out.append(_shot(0.12))
	_g.floes.append({x = _g.x, s = _g.s + 2.2, r = 0.9, hit = false})
	_g._mercy = 0.0
	_until(func(v: Dictionary) -> bool: return v.holes > 0)
	_g.floes.pop_back()
	out.append(_shot(0.2))
	_until(func(v: Dictionary) -> bool: return v.s > 86.0)
	out.append(_shot(0.6))
	_until(func(v: Dictionary) -> bool: return v.phase == "konec")
	out.append(_shot(0.4))
	out.append(_shot(1.4))
	return out


func input(rng: RandomNumberGenerator, _view: Dictionary) -> Dictionary:
	return {row = true} if rng.randf() < 0.05 else {}
