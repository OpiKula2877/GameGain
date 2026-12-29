extends GameSample

const Logic := preload("res://minihry/paserak/logic.gd")

var _game: Minigame


## Opravdová hra: v prvním kole každý propašuje nebo najde něco jiného, v posledním padne klec.
func moments() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	_game = Logic.new()
	_game.setup({rng = rng})
	var out := []
	_game.tick(1.5)
	_game.handle_input(0, {hide = 1})
	out.append(_now(1.0))
	_game.handle_input(0, {point = 0})
	_game.tick(1.0)
	out.append(_now(0.5))
	_plan(1, 2, 2)
	_game.tick(1.0)
	_game.tick(1.5)
	out.append(_now(1.0))
	_game.handle_input(1, {search = 0})
	_game.tick(0.5)
	out.append(_now(0.5))
	_game.handle_input(0, {search = 2})
	_game.tick(1.0)
	# Rentgen: sjíždí, svítí, ukázal a doznívá.
	for step: Array in [[0.6, 0.3], [1.1, 0.4], [0.75, 0.25], [0.9, 0.9]]:
		_game.tick(step[0])
		out.append(_now(step[1]))
	_game.tick(3.0)
	_round([1, 1], [0, 2], [2, 1])
	_game.tick(2.4)
	_game.tick(1.0)
	out.append(_now(0.8))
	_game.tick(3.0)
	_round([2, 2], [1, 0], [2, 2])
	_game.tick(5.7)
	out.append(_now(0.4))
	out.append(_now(1.2))
	# Druhá hra skončí remízou, protože se nikdo ničeho nedotkl.
	_game = Logic.new()
	_game.setup({rng = rng})
	while _game.view_for(Minigame.PC).phase != "konec":
		_game.tick(1.0)
	out.append(_now(1.2))
	return out


func _plan(player: int, hide: int, point: int) -> void:
	_game.handle_input(player, {hide = hide})
	_game.handle_input(player, {point = point})


## Celé kolo až na začátek rentgenu, plány jsou [schovat, ukázat].
func _round(a: Array, b: Array, search: Array) -> void:
	_plan(0, a[0], a[1])
	_plan(1, b[0], b[1])
	_game.tick(1.0)
	for p in 2:
		_game.handle_input(p, {search = search[p]})
	_game.tick(1.0)


func _now(wait: float) -> Dictionary:
	return {pc = _game.view_for(Minigame.PC), phones = [_game.view_for(0), _game.view_for(1)], wait = wait}


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if rng.randf() > 0.04:
		return {}
	if view.phase == "hledani":
		return {search = rng.randi() % 3} if view.my_search < 0 else {}
	if view.phase != "schovani" or view.my_point >= 0:
		return {}
	return {hide = rng.randi() % 3} if view.mine < 0 else {point = rng.randi() % 3}
