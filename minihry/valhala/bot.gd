extends MinigameBot
## Bot na schody: klepe v tempu podle obtížnosti a občas šlápne vedle.

var _due := 0.0


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.over or phone.ready_in > 0.0 or phone.next == "" or phone.stun[me] > 0.0:
		return []
	_due += pace() * _between(2.6, 4.8) * _rng.randf_range(0.6, 1.4)
	if _due < 1.0:
		return []
	_due -= 1.0
	var side: String = phone.next[0]
	if _chance(_between(0.05, 0.015)):
		side = "L" if side == "P" else "P"
	return [{side = side, at = phone.at[me]}]


func pace() -> float:
	return 0.05
