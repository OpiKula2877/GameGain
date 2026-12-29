extends MinigameBot
## Bot na plameňáka: pustí, když má navrch, jinak podle toho, jak mu drží nervy po zavrzání gumy.

var _nerves := 0.0
var _limit := 1.0
var _round := -1


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase not in ["priprava", "foukani"] or phone.done[me]:
		return []
	if phone.round != _round:
		_round = phone.round
		_nerves = maxf(0.05, _between(0.75, 0.4) + _rng.randfn() * _between(0.45, 0.15))
		# Začátečník se občas lekne dřív, než guma vůbec zavrže.
		_limit = _rng.randf_range(0.3, 0.8) if _chance(_between(0.35, 0.03)) else 1.0
	if not phone.holding[me]:
		return [{hold = true}] if _thought([phone.round, "drzi"], 0.4, 1.0) else []
	if phone.phase == "priprava":
		return []
	var rival := 1 - me
	var ahead: bool = phone.done[rival] and (phone.burst[rival] or phone.size[me] > phone.size[rival] + 0.02) and phone.size[me] > 0.0
	if phone.strain[me]:
		_nerves -= pace()
	if ahead or _nerves <= 0.0 or phone.size[me] >= _limit:
		return [{hold = false}]
	return []
