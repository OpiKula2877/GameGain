extends MinigameBot
## Bot na runy: dívá se na kámen a řadu opakuje. Horší bot delší řady plete.

var _seen: Array[int] = []
var _at := [-1, -1]


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "hra":
		return []
	if phone.lit >= 0 and _at != [phone.row, phone.index]:
		_at = [phone.row, phone.index]
		if phone.index == 0:
			_seen.clear()
		_seen.append(phone.lit)
	if not phone.input or not _thought([phone.row, phone.entered], _between(0.35, 0.2), _between(0.7, 0.35)):
		return []
	var rune: int = _seen[phone.entered] if phone.entered < _seen.size() else 0
	if _chance(_between(0.16, 0.015)):
		rune = (rune + 1 + _rng.randi() % 5) % 6
	return [{rune = rune}]


func pace() -> float:
	return 0.05
