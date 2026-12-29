extends GameSample
## Chvíle jsou ze skutečné hry, kterou tančí dva roboti podle předpisu.

const Logic := preload("res://minihry/tanecek/logic.gd")

var _g: Minigame


func moments() -> Array:
	var out := _dance(12, "ssjs-ssss", [0, 1, 2, 4])
	out.append_array(_dance(7, "jjs-jjs", [6]))
	return out


## Předpis kroků: s = spolu, j = každý jinam, - = jeden zaspal. shots jsou doby, které se vyfotí.
func _dance(seed: int, plan: String, shots: Array) -> Array:
	var out := []
	_g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_g.setup({rng = rng})
	if seed == 12:
		_run(1.2)
		out.append(_now(0.8))
	for i in plan.length():
		_until("doba")
		if _g.view_for(Minigame.PC).phase != "doba":
			break
		var ways := _ways(plan[i])
		_run(0.6)
		_step(0, ways[0])
		_run(0.4)
		if i in shots:
			out.append(_now(0.7))
		_step(1, ways[1])
		_until("ukazka")
		_run(0.55)
		if i in shots:
			out.append(_now(0.75))
	_until("konec")
	_run(0.8)
	out.append(_now(1.4))
	return out


func _ways(kind: String) -> Array:
	var a: Array = _g.view_for(0).allowed
	var b: Array = _g.view_for(1).allowed
	if kind == "-":
		return [a[0], ""]
	for x: String in a:
		for y: String in b:
			if (x == y) == (kind == "s"):
				return [x, y]
	return [a[0], b[0]]


func _step(p: int, way: String) -> void:
	_g.handle_input(p, {move = way, beat = _g.view_for(p).beat, ms = 900})


func _until(phase: String) -> void:
	for i in 400:
		if _g.view_for(Minigame.PC).phase in [phase, "konec"]:
			return
		_g.tick(0.02)


func _run(seconds: float) -> void:
	for i in roundi(seconds / 0.02):
		_g.tick(0.02)


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC).duplicate(true), phones = [_g.view_for(0).duplicate(true), _g.view_for(1).duplicate(true)], wait = wait}


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "doba" or view.has("mine") or rng.randf() > 0.12:
		return {}
	return {move = view.allowed[rng.randi() % view.allowed.size()], beat = view.beat, ms = roundi(view.since * 1000.0)}
