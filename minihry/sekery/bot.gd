extends MinigameBot
## Bot na sekery: čeká na volné místo dole. Horší bot si ho hůř hlídá.

var _margin := 4.0


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "hra" or not phone.ready:
		return []
	if not _thought(phone.throws, _between(0.9, 0.4), _between(1.6, 0.8)):
		return []
	# Odhad mezery je pro každý hod nový, po dvou vteřinách marného čekání se mění pořád.
	if _wait_left < -2.0 or _wait_left > -pace():
		_margin = _rng.randf_range(_between(-22.0, 1.0), 9.0)
	for a: float in phone.axes:
		if absf(fposmod(a - phone.aim + 180.0, 360.0) - 180.0) < phone.gap + _margin:
			return []
	return [{tap = true}]


func pace() -> float:
	return 0.05
