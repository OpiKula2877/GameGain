extends MinigameBot
## Bot na Šerifa: čeká na TEĎ, slabší občas skočí na falešný povel.

var _cue := 0
var _reaction := 0.0
var _seen := 0.0
var _bite := false


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	var id: int = phone.cue.get("id", 0)
	if id == 0:
		return []
	if id != _cue:
		_cue = id
		_seen = 0.0
		_reaction = maxf(0.18, _between(0.56, 0.31) + _rng.randfn() * 0.06)
		_bite = phone.phase == "pravy" or _chance(_between(0.14, 0.02))
	_seen += pace()
	if not _bite or _seen < _reaction:
		return []
	_bite = false
	return [{round = phone.round, cue = id, ms = roundi(_reaction * 1000.0)}]


func pace() -> float:
	return 0.05
