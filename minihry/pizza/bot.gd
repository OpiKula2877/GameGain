extends MinigameBot
## Bot na pizzu: objednává podle svého vkusu.


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "volba" or phone.mine != [] or not _thought(phone.index, 1.5, 4.5):
		return []
	return [{pick = BotTaste.ranked(phone.order, BotTaste.FOOD).slice(0, 3)}]


func tip() -> String:
	return BotTaste.FOOD_TIP
