extends MinigameBot
## Bot na kapra: zasekne po své reakci a pak drží a pouští kolem středu zelené. Začátečník si mez plete.

const Logic := preload("res://minihry/kapr/logic.gd")
const BITE_MS := Logic.BITE * 1000.0

var _seen := 0.0
var _at := 0.5
var _low := 0.5
var _high := 0.62


func pace() -> float:
	return 0.05


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.ready_in > 0.0 or phone.over:
		return []
	var holding: bool = phone.hold[me]
	match phone.state[me]:
		"ceka", "prasklo":
			_seen = 0.0
			_at = maxf(0.22, _between(0.8, 0.36) + _rng.randfn() * 0.08)
			return [{hold = false}] if holding else []
		"zabral":
			_seen += pace()
			if _seen < _at or _seen * 1000.0 >= BITE_MS:
				return []
			return [{hold = true, bite = phone.bite[me], ms = roundi(_seen * 1000.0)}]
	if holding and phone.tension[me] > _high:
		_low = Logic.GREEN_LOW + 0.08 + _rng.randfn() * _between(0.14, 0.03)
		return [{hold = false}]
	if not holding and phone.tension[me] < _low:
		_high = minf(0.93, Logic.GREEN_HIGH - 0.12 + _rng.randfn() * _between(0.15, 0.03))
		return [{hold = true}]
	return []
