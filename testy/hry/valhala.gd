extends GameSample

const Logic := preload("res://minihry/valhala/logic.gd")


## Pohled PC. Schody jsou pokaždé stejné.
func _view(at: Array, extra := {}) -> Dictionary:
	var g: Minigame = Logic.new()
	var random := RandomNumberGenerator.new()
	random.seed = 4
	g.setup({rng = random, handicap = [0.0, 0.0] as Array[float]})
	return g.view_for(Minigame.PC).merged({at = at, ready_in = 0.0, left = 27.0}, true).merged(extra, true)


func _moment(view: Dictionary, wait: float) -> Dictionary:
	var m := moment(view, wait, {next = view.steps.substr(view.at[0], 6)}, {next = view.steps.substr(view.at[1], 6)})
	for phone: Dictionary in m.phones:
		phone.erase("steps")
	return m


func moments() -> Array:
	return [_moment(_view([0, 0], {ready_in = 1.2, left = 40.0}), 1.6),
		_moment(_view([6, 5], {left = 37.0}), 1.6),
		_moment(_view([11, 10], {left = 34.0}), 1.2),
		_moment(_view([8, 13], {left = 33.0, stun = [0.5, 0.0], falls = [1, 0]}), 0.45),
		_moment(_view([14, 44], {left = 20.0, falls = [1, 0]}), 2.4),
		_moment(_view([66, 73], {left = 9.0, falls = [1, 0]}), 2.4),
		# Vypršel čas. Musí být před bránou, otevřená už se nezavře.
		_moment(_view([52, 47], {left = 0.0, falls = [1, 3], over = true}), 1.6),
		_moment(_view([70, 80], {left = 7.0, falls = [1, 0], over = true, gate = 1}), 1.3),
		_moment(_view([70, 80], {left = 7.0, falls = [1, 0], over = true, gate = 1}), 1.2),
		_moment(_view([70, 80], {left = 7.0, falls = [1, 0], over = true, gate = 1}), 1.9)]


## Telefon ví, kde stojí oba, ale ne vždycky, který z nich je ten jeho. Klepnutí pro cizí schod se zahodí.
func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.over or view.ready_in > 0.0 or view.next == "" or rng.randf() > 0.4:
		return {}
	var side: String = view.next[0]
	if rng.randf() < 0.05:
		side = "L" if side == "P" else "P"
	return {side = side, at = view.at[view.get("me", rng.randi() % 2)]}
