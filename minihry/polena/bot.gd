extends MinigameBot
## Bot na polena: seká, když je sekera u středu. Začátečník má roztřesenou ruku a seká dřív nebo pozdě.

var _aim := INF
var _wait := 0.0


func pace() -> float:
	return 0.025


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "hra" or not phone.ready:
		_aim = INF
		return []
	if _aim == INF:
		_aim = _rng.randfn() * _between(0.34, 0.09)
		_wait = _rng.randf_range(0.5, 1.4)
	_wait -= pace()
	if _wait > 0.0 or absf(phone.at - _aim) > 0.06:
		return []
	_aim = INF
	return [{tap = true}]
