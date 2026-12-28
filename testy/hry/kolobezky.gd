extends GameSample
## Chvíle jsou ze skutečné jízdy dvou robotů, jen se jim občas podstrčí překážka.

const Logic := preload("res://minihry/kolobezky/logic.gd")

var _g: Minigame


func moments() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	_g = Logic.new()
	_g.setup({rng = rng})
	_ride(1.0)
	var out := [_now(1.0)]
	_ride(5.2)
	out.append(_now(0.9))
	# Oba ve vzduchu nad psem a kanálem.
	_put(0, ["popelnice", "pes", ""], 1, 1.2)
	_put(1, ["", "popelnice", "kanal"], 2, 1.4)
	for p in 2:
		_g._air[p] = Logic.JUMP * 0.5
	out.append(_now(0.5))
	_ride(1.5)
	out.append(_now(0.5))
	_g._meet(0, _put(0, ["", "popelnice", "pes"], 1, 0.2))
	out.append(_now(0.4))
	_ride(3.0)
	_g._meet(1, _put(1, ["", "plechovka", "popelnice"], 1, -0.3))
	out.append(_now(0.35))
	_ride(12.0)
	_g._pos[1] = _g._pos[0] + 31.0
	out.append(_now(0.8))
	_ride(16.0)
	out.append(_now(1.6))
	return out


## Dá hráči do cesty vlastní řadu a vrátí její číslo.
func _put(player: int, lanes: Array, lane: int, ahead: float) -> int:
	var i: int = _g._next[player]
	_g._rows = _g._rows.duplicate(true)
	_g._rows[i] = {at = _g._pos[player] + ahead, lanes = Array(lanes, TYPE_STRING, "", null)}
	_g._lane[player] = lane
	return i


func _now(wait: float) -> Dictionary:
	return {pc = _g.view_for(Minigame.PC).duplicate(true), phones = [_g.view_for(0), _g.view_for(1)], wait = wait}


func _ride(seconds: float) -> void:
	for i in roundi(seconds * 30.0):
		for p in 2:
			_dodge(p, 7.5 - p)
		_g.tick(1.0 / 30.0)


func _dodge(p: int, look: float) -> void:
	for row: Dictionary in _g._rows:
		var ahead: float = row.at - _g._pos[p]
		if ahead <= 0.0 or ahead > look:
			continue
		var what: String = row.lanes[_g._lane[p]]
		if what in Logic.JUMPABLE and ahead < 3.5:
			_g.handle_input(p, {move = "nahoru"})
		elif what == "popelnice":
			for l in 3:
				if row.lanes[l] != "popelnice":
					_g.handle_input(p, {move = "vlevo" if l < _g._lane[p] else "vpravo"})
					break
		return


func input(rng: RandomNumberGenerator, _view: Dictionary) -> Dictionary:
	return {move = ["vlevo", "vpravo", "nahoru"][rng.randi() % 3]} if rng.randf() < 0.07 else {}
