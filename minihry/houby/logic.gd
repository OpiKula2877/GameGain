extends Activity
## Houby: na pasece vykukují houby. Jedlá je bod do košíku, muchomůrka dva vezme.
##
## Vstup: {cell = 0 až 11}.
## Pohled: mushrooms [{cell, good, age 0 až 1}], basket, picked {cell, good} naposledy sebraná.

const CELLS := 12
const SPAWN_SECONDS := 0.5
const LIFE := 1.35
const GOOD_SHARE := 0.62
## Kolik hub v košíku stačí na 1, 2 a 3 body.
const NEED: Array[int] = [3, 6, 9]

var _mushrooms: Array[Dictionary] = []
var _basket := 0
var _spawn := 0.0
var _picked := {}


func info() -> Dictionary:
	return {id = "houby", title = "Houby", kind = "solo", maps = ["kopec"], controls = ["klepani"],
			rules = "Sbírej jedlé houby. Muchomůrka ti z košíku dvě vezme."}


func _play(data: Dictionary) -> void:
	var cell: Variant = data.get("cell")
	if not cell is int:
		return
	for m in _mushrooms:
		if m.cell == cell:
			_basket = maxi(0, _basket + (1 if m.good else -2))
			_picked = {cell = m.cell, good = m.good}
			_mushrooms.erase(m)
			return


func _step(delta: float) -> void:
	for m in _mushrooms:
		m.age += delta / LIFE
	_mushrooms = _mushrooms.filter(func(m): return m.age < 1.0)
	_spawn -= delta
	if _spawn <= 0.0:
		_spawn = SPAWN_SECONDS
		var free := range(CELLS).filter(func(c): return not _mushrooms.any(func(m): return m.cell == c))
		_mushrooms.append({cell = free[rng.randi() % free.size()], good = rng.randf() < GOOD_SHARE, age = 0.0})


func _points_at_end() -> int:
	return NEED.filter(func(n): return _basket >= n).size()


func _scene(_who: int) -> Dictionary:
	return {mushrooms = _mushrooms.duplicate(true), basket = _basket, picked = _picked.duplicate()}
