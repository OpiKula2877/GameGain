extends MinigameBot
## Bot u automatu: první válec zkusí na korunu, další na totéž, co už stojí. Začátečník mačká o kus vedle.

var _error := 0.0
var _reel := -1


func pace() -> float:
	return 0.03


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	var reel: int = phone.stopped.find(-1)
	if phone.phase != "hra" or reel < 0:
		return []
	if reel != _reel:
		_error = _rng.randfn() * _between(0.9, 0.3)
		_reel = reel
	if not _thought(reel, 0.7, 1.6):
		return []
	var wanted: int = phone.crown if reel == 0 else phone.stopped[0]
	var strip: Array = phone.strips[reel]
	# Válec dojede na další symbol, nejjistější je tedy klepnout půl políčka před ním.
	var goal := strip.find(wanted) - 0.5 + _error
	return [{tap = true}] if absf(fposmod(phone.pos[reel] - goal + 3.0, 6.0) - 3.0) < 0.12 else []
