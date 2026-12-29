extends Minigame
## Minové pole: každý schová 3 miny a pak odkrývá soupeřovo pole.

const CELLS := 16
const MINES := 3
const PLACE_SECONDS := 30.0
const SEARCH_SECONDS := 45.0
const SHOW_SECONDS := 4.0

var _phase := "kladeni"
var _left := PLACE_SECONDS
## Miny, které hráč položil soupeři.
var _mines: Array = [[], []]
## Políčka soupeře, která hráč odkryl.
var _opened: Array = [[], []]
var _hit: Array[int] = [-1, -1]
var _done: Array[bool] = [false, false]


func info() -> Dictionary:
	return {id = "minove_pole", title = "Minové pole", kind = "duel", controls = ["vyber"],
			rules = "Schovej 3 miny. Pak odkrývej soupeřovo pole: každé políčko je bod, mina bere všechno. Přestat jde kdykoli."}


func handle_input(player: int, data: Dictionary) -> void:
	if _phase == "kladeni":
		var cell := int(number(data, "mine", -1))
		if cell < 0 or cell >= CELLS:
			return
		if _mines[player].has(cell):
			_mines[player].erase(cell)
		elif _mines[player].size() < MINES:
			_mines[player].append(cell)
		if _mines[0].size() == MINES and _mines[1].size() == MINES:
			_start_search()
	elif _phase == "hledani" and not _done[player]:
		if data.get("stop") is bool and data.stop:
			_finish(player)
			return
		var cell := int(number(data, "cell", -1))
		if cell < 0 or cell >= CELLS or _opened[player].has(cell):
			return
		if _mines[1 - player].has(cell):
			_hit[player] = cell
			_finish(player)
			return
		_opened[player].append(cell)
		if _opened[player].size() == CELLS - MINES:
			_finish(player)


func tick(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	match _phase:
		"kladeni":
			for p in 2:
				while _mines[p].size() < MINES:
					var cell := rng.randi() % CELLS
					if not _mines[p].has(cell):
						_mines[p].append(cell)
			_start_search()
		"hledani":
			_reveal()
		"odhaleni":
			_phase = "konec"


func view_for(who: int) -> Dictionary:
	var v := {phase = _phase, left = maxf(0.0, _left), scores = [_points(0), _points(1)],
			done = _done.duplicate(), hit = _hit.duplicate()}
	var shown := _phase in ["odhaleni", "konec"]
	for p in 2:
		if who == PC or who == p or shown:
			v["opened_%d" % p] = _opened[p].duplicate()
		if who == p or shown:
			v["mines_%d" % p] = _mines[p].duplicate()
	if _phase == "kladeni":
		v.placed = [_mines[0].size(), _mines[1].size()]
	return v


func result() -> Dictionary:
	if _phase != "konec":
		return {}
	var a := _points(0)
	var b := _points(1)
	return {winner = -1 if a == b else (0 if a > b else 1)}


func _points(player: int) -> int:
	return 0 if _hit[player] >= 0 else _opened[player].size()


func _start_search() -> void:
	_phase = "hledani"
	_left = SEARCH_SECONDS


func _finish(player: int) -> void:
	_done[player] = true
	if not _done.has(false):
		_reveal()


func _reveal() -> void:
	_done = [true, true]
	_phase = "odhaleni"
	_left = SHOW_SECONDS
