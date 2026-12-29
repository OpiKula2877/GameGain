extends MinigameBot
## Bot na skvrny: většinou pozná silnější ze dvou obrázků, jinak ten druhý.


func act(phone: Dictionary, pc: Dictionary) -> Array:
	if phone.phase != "volba" or phone.mine != [] or not _thought(phone.index, 1.5, 4.0):
		return []
	return [{pick = [pc.blot.a if _chance(_between(0.65, 0.95)) else pc.blot.b]}]


func tip() -> String:
	return "Bot říká to, co je ve skvrně nejvíc vidět."
