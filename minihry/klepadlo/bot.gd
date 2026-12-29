extends MinigameBot
## Bot klepe na doby podle fleků na koberci. Začátečník se víc rozchází s rytmem a občas zaspí.

const Logic := preload("res://minihry/klepadlo/logic.gd")

var _n := -1
var _at := 0.0
var _sleeps := false


func pace() -> float:
	return 0.02


func act(_phone: Dictionary, pc: Dictionary) -> Array:
	if pc.phase != "hra":
		return []
	for b: Dictionary in pc.beats:
		if b.n <= _n - 1 or pc.done[me].has(b.n):
			continue
		if b.n != _n:
			_n = b.n
			_at = b.at + Logic.LAG + _rng.randfn() * _between(0.15, 0.05)
			_sleeps = _chance(_between(0.16, 0.02))
		if pc.time >= _at and not _sleeps:
			_sleeps = true
			return [{tap = true}]
		return []
	return []
