extends GameSample

const Logic := preload("res://minihry/sraz/logic.gd")

var _game: Minigame


## Opravdová hra: setkání, dva nesousedé, a nakonec se dvojice aspoň zaslechne.
func moments() -> Array:
	_new(7)
	var out := [_now(1.4)]
	_game.handle_input(1, {pick = [_place(3)]})
	_game.tick(4.0)
	out.append(_now(1.0))
	_game.handle_input(0, {pick = [_place(3)]})
	for step: Array in [[0.7, 0.5], [1.2, 0.5], [0.7, 0.3], [0.9, 1.1], [1.9, 0.3]]:
		_game.tick(step[0])
		out.append(_now(step[1]))
	_game.tick(1.0)
	_pick(1, 4)
	for step: Array in [[1.7, 0.6], [1.9, 1.1]]:
		_game.tick(step[0])
		out.append(_now(step[1]))
	_game.tick(3.0)
	_pick(6, 7)
	for step: Array in [[2.4, 0.5], [1.3, 1.1], [3.0, 1.2]]:
		_game.tick(step[0])
		out.append(_now(step[1]))
	# Druhá hra: jeden zaspal a na nikoho se nedostalo.
	_new(8)
	_pick(0, 4)
	_game.tick(6.1)
	_game.handle_input(0, {pick = [_place(2)]})
	_game.tick(10.1)
	_game.tick(4.2)
	out.append(_now(1.3))
	_game.tick(2.0)
	out.append(_now(1.2))
	return out


func _new(seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	_game = Logic.new()
	_game.setup({rng = rng})


func _place(index: int) -> String:
	return _game.view_for(0).places[index]


func _pick(a: int, b: int) -> void:
	_game.handle_input(0, {pick = [_place(a)]})
	_game.handle_input(1, {pick = [_place(b)]})


func _now(wait: float) -> Dictionary:
	return {pc = _game.view_for(Minigame.PC), phones = [_game.view_for(0), _game.view_for(1)], wait = wait}


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "volba" or view.mine != [] or rng.randf() > 0.05:
		return {}
	return {pick = [view.places[rng.randi() % view.places.size()]]}
