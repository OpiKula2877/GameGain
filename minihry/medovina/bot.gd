extends MinigameBot
## Bot na medovinu: pustí tam, kde odhaduje rysku bez pěny. Horší bot se v odhadu splete víc.

var _error := INF


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "hra":
		return []
	if _error == INF:
		_error = _rng.randfn() * _between(0.09, 0.012)
	if phone.pouring:
		return [{hold = false}] if phone.level + phone.foam >= phone.target + _error else []
	return [{hold = true}] if phone.level <= 0.0 and _thought("lej", 0.3, 1.0) else []


func pace() -> float:
	return 0.05
