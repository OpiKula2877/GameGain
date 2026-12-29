extends MinigameBot
## Bot u garáží: otevírá podle svého vkusu.


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "volba" or phone.mine != [] or not _thought(phone.index, 1.5, 4.5):
		return []
	return [{pick = [BotTaste.pick(phone.order, BotTaste.THINGS, _skill, _rng)]}]


func tip() -> String:
	return BotTaste.THINGS_TIP
