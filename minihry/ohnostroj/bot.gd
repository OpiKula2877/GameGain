extends MinigameBot
## Bot na ohňostroj: podrží a v hlavě odpočítá zadaný čas, podle obtížnosti víc nebo míň přesně.

var _press := 0
var _held := 0.0
var _burned := 0.0
var _plan := 0.0


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	_held += pace()
	if phone.phase == "drzeni":
		_burned = 0.0
		_plan = phone.target * (1.0 + _rng.randfn() * _between(0.08, 0.02))
		if phone.mine == "ceka" and _thought([phone.round, phone.relit], 0.4, 1.2):
			_press += 1
			_held = 0.0
			return [{hold = true, press = _press}]
	elif phone.phase == "hori" and phone.mine == "drzi":
		_burned += pace()
		if _burned >= _plan:
			return [{hold = false, ms = roundi(_held * 1000.0), echo = 0}]
	return []


func pace() -> float:
	return 0.05


func tip() -> String:
	return "Bot počítá v hlavě celkem přesně. Drž se zadaného času."
