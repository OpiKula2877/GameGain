extends MinigameBot
## Bot na med: drží do svého plánu a na zabzučení většinou uteče. Začátečník ho občas přeslechne.

var _plan := -1.0
var _flee := 9.0
var _heard := false


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "hra":
		return []
	if _plan < 0.0:
		_plan = _rng.randf_range(_between(2.0, 4.6), _between(8.0, 6.6))
	if phone.time <= 0.0:
		return [{hold = true}]
	if phone.buzz and not _heard:
		# Prázdná sklenice za útěk nestojí.
		_flee = _between(0.5, 0.2) + _rng.randf() * 0.2 if phone.honey > 0 and _chance(_between(0.6, 0.95)) else 9.0
	_heard = phone.buzz
	if phone.buzz:
		_flee -= pace()
	return [{hold = false}] if phone.time >= _plan or (phone.buzz and _flee <= 0.0) else []
