extends MinigameBot
## Bot na minové pole: miny hází náhodně, odkrývá po jednom a ví, kdy se vyplatí přestat.

const CELLS := 16
const MINES := 3

var _courage := 0


func act(phone: Dictionary, pc: Dictionary) -> Array:
	if phone.phase == "kladeni":
		var mine: Array = phone["mines_%d" % me]
		if mine.size() >= MINES or not _thought(["mina", mine.size()], 0.6, 1.8):
			return []
		return [{mine = _free(mine)}]
	if phone.phase != "hledani" or phone.done[me]:
		return []
	var opened: Array = phone["opened_%d" % me]
	if not _thought(["pole", opened.size()], 0.9, 2.4):
		return []
	if opened.is_empty():
		# Nejlepší je přestat po čtyřech, slabší bot riskuje moc nebo málo.
		_courage = clampi(roundi(4.0 + _rng.randfn() * _between(2.2, 0.6)), 1, 9)
	var rival := 1 - me
	var score := opened.size()
	var enough := score >= _courage
	if pc.done[rival]:
		enough = score > pc.scores[rival]
	return [{stop = true}] if enough else [{cell = _free(opened)}]


func _free(taken: Array) -> int:
	var cells := range(CELLS).filter(func(c: int) -> bool: return not taken.has(c))
	return cells[_rng.randi() % cells.size()]
