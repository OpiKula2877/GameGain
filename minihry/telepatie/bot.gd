extends MinigameBot
## Bot na telepatii: vybírá podle svého vkusu.


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "vyber" or phone.has("mine") or not _thought(phone.index, 1.5, 4.5):
		return []
	return [{choice = BotTaste.pick(phone.options, BotTaste.THINGS, _skill, _rng)}]


func tip() -> String:
	return BotTaste.THINGS_TIP
