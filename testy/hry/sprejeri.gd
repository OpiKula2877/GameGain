extends GameSample


## Půlka vystříkaná shora do řádku rows, mess přidá čmáranici vedle.
func _wall(kind: String, half: int, rows: int, mess := false) -> PackedByteArray:
	var cells := SprayStencil.cells(kind, half)
	var out := PackedByteArray()
	out.resize(cells.size())
	for i in cells.size():
		var row := i / SprayStencil.W
		if cells[i] == 1 and row < rows:
			out[i] = 4 if row < rows - 1 else 1
		elif mess and cells[i] == 0 and row > 3 and row < 8:
			out[i] = 3
	return out


func _state(kind: String, a: int, b: int, more: Dictionary, mess := false) -> Dictionary:
	var v := {phase = "hra", ready_in = 0.0, left = 30.0, total = 42.0, kind = kind, done = [a / 25.0, b / 25.0], over = 0.27 if mess else 0.04, caught = [0, 0],
			paint = [_wall(kind, 0, a, mess), _wall(kind, 1, b)], cans = [{at = Vector2(12, a), live = true}, {at = Vector2(6, b), live = true}], patrol = "klid", t = 0.3}
	return v.merged(more, true)


func _moment(v: Dictionary, seconds: float) -> Dictionary:
	return moment(v, seconds, {paint = v.paint[0]}, {paint = v.paint[1]})


func moments() -> Array:
	var rest := [{at = Vector2(12, 9), live = false}, {at = Vector2(6, 9), live = false}]
	var out := [_moment(_state("kocka", 0, 0, {phase = "pripravit", ready_in = 1.6, cans = rest}), 0.8),
			_moment(_state("kocka", 9, 12, {}), 0.7),
			_moment(_state("kocka", 13, 14, {patrol = "varuje", left = 24.0}), 0.8),
			_moment(_state("kocka", 14, 15, {patrol = "sviti", cans = rest, t = 0.3, left = 22.0}), 0.6),
			_moment(_state("kocka", 15, 15, {patrol = "sviti", caught = [0, 1], t = 0.6, left = 17.0}), 0.4),
			_moment(_state("kocka", 25, 25, {phase = "ukaz", left = 0.0, cans = rest}), 1.2)]
	return out


func input(rng: RandomNumberGenerator, view: Dictionary) -> Dictionary:
	if view.phase != "hra" or rng.randf() > 0.3:
		return {}
	return {off = true} if rng.randf() < 0.1 else {x = rng.randf(), y = rng.randf()}
