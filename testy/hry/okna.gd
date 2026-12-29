extends GameSample
## Chvíle jsou ze skutečné hry dvou robotů.

const Logic := preload("res://minihry/okna/logic.gd")

var _g: Minigame
var _random := RandomNumberGenerator.new()


func moments() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	_random.seed = 3
	_g = Logic.new()
	_g.setup({rng = rng})
	_play(1.0)
	var out := [_now(1.0)]
	_play(6.0)
	out.append(_now(0.8))
	_play(5.0)
	_until("zlate")
	_g._windows[13].merge({kind = "soused", lit = 900, owner = -1, left = 1.0, life = 1.0, age = 0.4}, true)
	out.append(_now(0.6))
	_tap(1, "zlate")
	_play_idle(0.2)
	out.append(_now(0.3))
	_tap(0, "soused")
	_tap(1, "")
	out.append(_now(0.45))
	_play(14.0)
	out.append(_now(0.8))
	_g._scores[0] = _g._scores[1] + 4
	_play(12.0)
	out.append(_now(1.7))
	return out


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC).duplicate(true), phones = [_g.view_for(0), _g.view_for(1)], wait = wait}


func _until(kind: String) -> void:
	for i in 1500:
		if _g._windows.any(func(w: Dictionary) -> bool: return w.kind == kind and w.age > 0.1):
			return
		_play_idle(0.03)


func _play_idle(seconds: float) -> void:
	for i in ceili(seconds / 0.03):
		_g.tick(0.03)


func _play(seconds: float) -> void:
	for i in ceili(seconds / 0.03):
		_g.tick(0.03)
		var p := _random.randi() % 2
		if _random.randf() < 0.09:
			_tap(p, "svetlo")


func _tap(p: int, kind: String) -> void:
	for i in Logic.COUNT:
		var w: Dictionary = _g.view_for(p).windows[i]
		if w.kind == kind and (kind != "" or _g._windows[i].age > 1.0):
			_g.handle_input(p, {at = i, lit = w.lit, ms = 300})
			return


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if rng.randf() > 0.12:
		return {}
	var at := rng.randi() % Logic.COUNT
	for i in Logic.COUNT:
		if view.windows[i].lit != 0 and (view.windows[i].kind != "soused" or rng.randf() < 0.2):
			at = i
	return {at = at, lit = view.windows[at].lit, ms = rng.randi_range(200, 700)}
