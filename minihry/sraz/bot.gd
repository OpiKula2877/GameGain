extends MinigameBot
## Bot na sraz: chodí na svá oblíbená místa.


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "volba" or phone.mine != [] or not _thought(phone.index, 2.0, 5.0):
		return []
	return [{pick = [BotTaste.pick(phone.places, BotTaste.PLACES, _skill, _rng)]}]


func tip() -> String:
	return BotTaste.PLACES_TIP
