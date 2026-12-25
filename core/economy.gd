class_name Economy

const FIRST_PRICE := 20
const SECOND_PRICE := 15


static func gain(p: PlayerState, amount: int) -> void:
	p.money += amount
	p.earned += amount


## Vrátí, kolik se opravdu odebralo. Pod nulu se nejde.
static func lose(p: PlayerState, amount: int) -> int:
	var taken := mini(amount, p.money)
	p.money -= taken
	return taken


static func stand_price(s: GameState, stand: int) -> int:
	return FIRST_PRICE if s.stand_bought[stand].is_empty() else SECOND_PRICE


static func can_buy(s: GameState, player: int, stand: int) -> bool:
	return not s.stand_bought[stand].has(player) \
			and s.players[player].money >= stand_price(s, stand)


static func buy(s: GameState, player: int, stand: int) -> bool:
	if not can_buy(s, player, stand):
		return false
	var price := stand_price(s, stand)
	var p := s.players[player]
	p.money -= price
	p.spent += price
	p.clubs += 1
	s.stand_bought[stand].append(player)
	return true
