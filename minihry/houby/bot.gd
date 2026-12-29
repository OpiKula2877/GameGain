extends MinigameBot
## Bot na houby: všimne si houby po své reakci a sebere ji. Začátečník se občas splete v barvě.

var _busy := 0.0
## Místo -> jestli se tam chystá sáhnout. Rozhodne se jednou za houbu.
var _wants := {}


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "hra":
		return []
	_busy -= pace()
	var now := {}
	for m: Dictionary in phone.mushrooms:
		now[m.cell] = _wants.get(m.cell, m.good if _chance(_between(0.85, 0.99)) else not m.good)
	_wants = now
	if _busy > 0.0:
		return []
	for m: Dictionary in phone.mushrooms:
		if _wants[m.cell] and m.age > _between(0.45, 0.18):
			_busy = _between(1.1, 0.35) + _rng.randf() * 0.25
			return [{cell = m.cell}]
	return []
