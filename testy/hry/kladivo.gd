extends GameSample
## Chvíle ze skutečné logiky, háže za ně dvojice robotů.

const Logic := preload("res://minihry/kladivo/logic.gd")
const DT := 1.0 / 60.0

var _g: Minigame
var _bots: Array[MinigameBot] = []
var _due := 0.0
## Vlastní otáčení pro náhodné zkoušky.
var _a := 0.0


func _until(check: Callable) -> void:
	for i in 60 * 60:
		var v := _g.view_for(Minigame.PC)
		if check.call(v):
			return
		_due -= DT
		if _due <= 0.0:
			_due += 0.05
			for p in 2:
				for data: Dictionary in _bots[p].act(_g.view_for(p), v):
					_g.handle_input(p, data)
		_g.tick(DT)


func _shot(wait: float) -> Dictionary:
	return moment(_g.view_for(Minigame.PC), wait)


func moments() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	_g = Logic.new()
	_g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})
	_bots = [MinigameBot.of("kladivo", 0, 0.9, 4), MinigameBot.of("kladivo", 1, 0.6, 9)]
	_until(func(v: Dictionary) -> bool: return v.ready_in < 1.5)
	var out := [_shot(0.8)]
	_until(func(v: Dictionary) -> bool: return v.power[0] > 0.6 and v.power[1] > 0.4)
	out.append(_shot(0.5))
	_until(func(v: Dictionary) -> bool: return v.flight > 0.45)
	out.append(_shot(0.9))
	_until(func(v: Dictionary) -> bool: return v.flight >= 1.0)
	out.append(_shot(0.6))
	_until(func(v: Dictionary) -> bool: return v.throw == 1 and v.phase == "toc")
	out.append(_shot(1.2))
	_until(func(v: Dictionary) -> bool: return v.throw == 2 and v.flight >= 1.0)
	out.append(_shot(1.0))
	_until(func(v: Dictionary) -> bool: return v.phase == "konec")
	out.append(_shot(0.4))
	out.append(_shot(1.6))
	return out


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "toc":
		return {}
	_a += 0.5
	var data := {a = _a, w = 9.0, live = true}
	if view.power[view.get("me", 0)] > 0.5 and rng.randf() < 0.06:
		data = {a = _a, w = 9.0, let = true}
	return data
