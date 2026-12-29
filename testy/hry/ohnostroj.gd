extends GameSample
## Chvíle jsou ze skutečné hry, kterou hrají dva roboti podle předpisu.

const Logic := preload("res://minihry/ohnostroj/logic.gd")

var _g: Minigame
## Robot na telefonu: kdy si vyhlédl puštění.
var _plan := -1.0
var _held := 0.0


func moments() -> Array:
	var out := []
	_start(5)
	_run(0.6)
	_press(0)
	_run(0.3)
	out.append(_now(0.6))
	_press(1)
	_run(1.1)
	out.append(_now(0.5))
	_run(1.6)
	out.append(_now(0.5))
	_release(0.1, 0.25)
	out.append(_now(0.45))
	out.append(_now(1.05))
	_round(-0.6, 0.5)
	out.append(_now(0.4))
	out.append(_now(0.95))
	_round(0.0, 0.1)
	_until("drzeni")
	_burn()
	_run(2.5)
	_g.handle_input(0, {hold = false})
	_run(0.2)
	out.append(_now(0.4))
	_round(0.2, 0.1)
	_until("konec")
	out.append(_now(1.6))
	_start(9)
	for i in 3:
		_round(-0.5, 0.6)
	_until("konec")
	out.append(_now(1.4))
	return out


func _start(seed: int) -> void:
	_g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_g.setup({rng = rng})


func _pc() -> Dictionary:
	return _g.view_for(Minigame.PC)


func _press(p: int) -> void:
	_g.handle_input(p, {hold = true, press = 1})


func _burn() -> void:
	_run(0.4)
	_press(0)
	_press(1)


func _round(a: float, b: float) -> void:
	_until("drzeni")
	_burn()
	_run(2.5)
	_release(a, b)


## Oba pustí o tolik vedle, než je zadáno. Do vysledku se dojede.
func _release(a: float, b: float) -> void:
	var off := [a, b]
	var first := 0 if a <= b else 1
	for p: int in [first, 1 - first]:
		while _pc().phase == "hori" and _g._time - _g._lit < _pc().target + off[p]:
			_g.tick(0.01)
		_g.handle_input(p, {hold = false, ms = roundi((_g._time - _g._pressed[p]) * 1000.0), echo = 0})


func _until(phase: String) -> void:
	for i in 3000:
		if _pc().phase in [phase, "konec"]:
			return
		_g.tick(0.02)


func _run(seconds: float) -> void:
	for i in roundi(seconds / 0.02):
		_g.tick(0.02)


func _now(wait: float) -> Dictionary:
	return {pc = _pc().duplicate(true), phones = [_g.view_for(0).duplicate(true), _g.view_for(1).duplicate(true)], wait = wait}


## Robot drží, dokud v hlavě nenapočítá zadaný čas. Vidí jen svůj telefon.
func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	var now := Time.get_ticks_msec() / 1000.0
	if view.phase == "drzeni" and view.mine == "ceka":
		_plan = -1.0
		_held = now
		return {hold = true, press = view.heard + 1} if rng.randf() < 0.4 else {}
	if view.phase == "hori" and view.mine == "drzi":
		if _plan < 0.0:
			_plan = now + view.target + rng.randf_range(-0.3, 0.3)
		if now >= _plan:
			return {hold = false, ms = roundi((now - _held) * 1000.0), echo = 0}
	return {}
