extends MinigameBot
## Bot na taneček: ví, co druhý nemůže, a ze zbytku bere směry pořád ve stejném pořadí.

const ORDER: Array[String] = ["nahoru", "vpravo", "dolu", "vlevo"]


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "doba" or phone.has("mine") or not _thought(phone.beat, 0.5, 1.3):
		return []
	var mine := ORDER.filter(func(m: String) -> bool: return phone.allowed.has(m))
	var both := mine.filter(func(m: String) -> bool: return m != phone.last[1 - me])
	var move: String = (mine if both.is_empty() else both)[0]
	if _chance(_between(0.15, 0.0)):
		move = mine[_rng.randi() % mine.size()]
	return [{move = move, beat = phone.beat, ms = roundi(phone.since * 1000.0)}]


func tip() -> String:
	return "Bot bere první směr, který jde oběma: nahoru, vpravo, dolů, vlevo."
