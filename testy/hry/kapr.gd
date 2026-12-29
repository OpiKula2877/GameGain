extends GameSample
## Chvíle ze skutečné logiky: čekání, záběr, boj, prasklý vlasec a výhra. Loví za ně roboti.

const Logic := preload("res://minihry/kapr/logic.gd")
const Bot := preload("res://minihry/kapr/bot.gd")
const DT := 1.0 / 60.0

var _g: Logic
var _bots: Array[MinigameBot] = []
var _due := 0.0


func _tick(playing: Array) -> void:
	_due -= DT
	if _due <= 0.0:
		_due = 0.05
		for p: int in playing:
			for data: Dictionary in _bots[p].act(_g.view_for(p), {}):
				_g.handle_input(p, data)
	_g.tick(DT)


func _run(seconds: float, playing := [0, 1]) -> void:
	for i in roundi(seconds / DT):
		_tick(playing)


func _until(check: Callable, playing := [0, 1]) -> void:
	for i in roundi(60.0 / DT):
		if check.call(_g.view_for(Minigame.PC)):
			return
		_tick(playing)


func _shot(wait: float) -> Dictionary:
	return moment(_g.view_for(Minigame.PC), wait)


func moments() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_g = Logic.new()
	_g.setup({rng = rng, handicap = [0.0, 0.0] as Array[float]})
	_bots = [Bot.new(0, 0.95, 3), Bot.new(1, 0.7, 8)]
	_run(0.7)
	out.append(_shot(0.8))
	_run(1.4)
	out.append(_shot(1.0))
	_until(func(v: Dictionary) -> bool: return v.state[0] == "zabral")
	_run(0.1, [])
	out.append(_shot(0.35))
	_until(func(v: Dictionary) -> bool: return v.state == ["boj", "boj"])
	_run(0.05)
	out.append(_shot(0.3))
	_until(func(v: Dictionary) -> bool: return v.pulled[0] > 0.35 and v.tension[0] > 0.5 and v.tension[0] < 0.7)
	out.append(_shot(0.8))
	# Druhý drží, dokud vlasec nepraskne.
	_g.handle_input(1, {hold = true})
	_until(func(v: Dictionary) -> bool: return v.tension[1] > 0.88, [0])
	out.append(_shot(0.7))
	_until(func(v: Dictionary) -> bool: return v.state[1] == "prasklo", [0])
	out.append(_shot(0.35))
	_until(func(v: Dictionary) -> bool: return v.pulled[0] > 0.85)
	out.append(_shot(0.8))
	_until(func(v: Dictionary) -> bool: return v.over)
	out.append(_shot(0.45))
	out.append(_shot(1.9))
	return out


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	var me: int = view.get("me", 0)
	match view.state[me]:
		"zabral":
			return {hold = not view.hold[me], bite = view.bite[me], ms = 300} if rng.randf() < 0.2 else {}
		"boj":
			if view.hold[me] and view.tension[me] > 0.62 + rng.randf() * 0.3:
				return {hold = false}
			if not view.hold[me] and view.tension[me] < 0.5:
				return {hold = true}
	return {hold = false} if view.hold[me] and view.state[me] != "boj" else {}
