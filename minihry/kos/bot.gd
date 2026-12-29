extends MinigameBot
## Bot hází podle vzdálenosti a větru. Začátečník má slabou ruku a vítr odhaduje od oka.


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "hra" or not phone.ready or not _thought(phone.shots, 0.8, 1.7):
		return []
	return [{power = clampf(phone.need + _rng.randfn() * _between(0.12, 0.04), 0.0, 1.0),
			side = clampf(-phone.wind + _rng.randfn() * _between(0.2, 0.06), -1.0, 1.0)}]
