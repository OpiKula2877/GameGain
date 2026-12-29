extends MinigameBot
## Bot na přetahovanou: střídá strany, ke konci se unaví.

var _due := 0.0
var _side := "L"


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.ready_in > 0.0 or phone.over:
		return []
	_due += pace() * _between(5.0, 9.5) * _rng.randf_range(0.6, 1.4) * (1.0 if phone.left > 8.0 else 0.92)
	if _due < 1.0:
		return []
	_due -= 1.0
	_side = "P" if _side == "L" else "L"
	return [{side = _side}]


func pace() -> float:
	return 0.05
