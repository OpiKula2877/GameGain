extends MinigameBot
## Bot u deky: běží pod věc, která dopadne nejdřív, a drží deku napnutou.

## Jak daleko od věci stojí každý na své straně.
const SIDE := 1.55

var _error := 0.0
var _thing := -1


func act(_phone: Dictionary, pc: Dictionary) -> Array:
	var next := {}
	for t: Dictionary in pc.things:
		if t.state in ["okno", "pada"] and (next.is_empty() or t.id < next.id):
			next = t
	if next.is_empty() or not _thought(next.id, _between(0.7, 0.2), _between(0.9, 0.3)):
		return []
	if next.id != _thing:
		_thing = next.id
		_error = _rng.randfn() * _between(0.55, 0.1)
	var goal: float = next.x + (-SIDE if me == 0 else SIDE) + _error
	return [{x = clampf((goal + 6.0) / 12.0, 0.0, 1.0), live = true}]


func tip() -> String:
	return "Bot běží vždycky pod věc, která spadne dřív."
