extends MinigameBot
## Bot na holuby: hejno odhadne od oka, takže se o pár kusů splete.

var _guess := 0


func act(phone: Dictionary, pc: Dictionary) -> Array:
	if phone.phase == "ukaz" and pc.has("count"):
		if _thought([phone.round, "kouka"], 0.3, 0.6) and _guess == 0:
			_guess = clampi(roundi(pc.count * (1.0 + _rng.randfn() * _between(0.17, 0.05))), 1, 150)
	elif phone.phase == "volba" and not phone.ready[me]:
		if _thought([phone.round, "toci"], 2.0, 5.0):
			return [{value = _guess, done = true}]
	elif phone.phase == "priprava":
		_guess = 0
	return []


func tip() -> String:
	return "Bot počítá poctivě. Napiš, kolik jich opravdu bylo."
