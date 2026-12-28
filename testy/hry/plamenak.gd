extends GameSample
## Chvíle vznikají ze skutečné logiky, jen se zvolí, kdo kdy pustí.

const Logic := preload("res://minihry/plamenak/logic.gd")

var _g: Logic


func _run(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		_g.tick(1.0 / 60.0)


func _until(phase: String) -> void:
	while _g.view_for(Minigame.PC).phase != phase and _g.result().is_empty():
		_g.tick(1.0 / 60.0)


func _hold(a: bool, b: bool) -> void:
	_g.handle_input(0, {hold = a})
	_g.handle_input(1, {hold = b})


func _shot(wait: float) -> Dictionary:
	return moment(_g.view_for(Minigame.PC), wait)


func moments() -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	_g = Logic.new()
	_g.setup({rng = rng})
	_run(1.0)
	out.append(_shot(0.9))
	# První kolo: druhý pustí dřív, prvnímu to vrže a nakonec vyhraje.
	_until("foukani")
	_hold(true, true)
	_g._limit = 0.95
	_g._warn = 0.75
	_run(2.6)
	out.append(_shot(0.9))
	_g.handle_input(1, {hold = false})
	while not _g.view_for(Minigame.PC).strain[0]:
		_g.tick(1.0 / 60.0)
	_run(0.35)
	out.append(_shot(0.7))
	_g.handle_input(0, {hold = false})
	_run(0.05)
	out.append(_shot(0.7))
	# Druhé kolo: prvnímu praskne, druhý to má v kapse.
	_until("foukani")
	_hold(true, true)
	_g._limit = 0.6
	_run(2.0)
	_g.handle_input(1, {hold = false})
	_until("vysledek")
	out.append(_shot(0.25))
	out.append(_shot(1.0))
	_until("priprava")
	_run(0.2)
	out.append(_shot(0.6))
	# Třetí kolo rozhodne o zápase.
	_until("foukani")
	_hold(true, true)
	_g._limit = 1.0
	_run(5.2)
	out.append(_shot(0.6))
	_g.handle_input(0, {hold = false})
	_run(0.2)
	_g.handle_input(1, {hold = false})
	_run(0.05)
	out.append(_shot(1.9))
	return out


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "foukani" or view.done[view.get("me", 0)]:
		return {}
	var me: int = view.get("me", 0)
	if not view.holding[me]:
		return {hold = true}
	return {hold = false} if rng.randf() < (0.12 if view.strain[me] else 0.004) else {}
