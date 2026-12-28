class_name Finale
## Závěrečné sčítání: tři bonusové Palice, potom Palice, prachy a případný rozstřel.

const BONUSES := {
	zhulenec = {title = "Zhulenec večera", field = "puffs", unit = "Hozené potahy"},
	prachova = {title = "Prachová Palice", field = "earned", unit = "Vydělané prachy"},
	rvackova = {title = "Rvačková Palice", field = "wins", unit = "Vyhrané minihry"},
	rozhazovacna = {title = "Rozhazovačná Palice", field = "spent", unit = "Utracené prachy"},
}


## Připíše bonusové Palice do stavu. winner = -1 znamená rozstřel.
static func compute(s: GameState) -> Dictionary:
	var before := _table(s)
	var others := ["prachova", "rvackova", "rozhazovacna"]
	others.remove_at(s.rng.randi() % others.size())
	if s.rng.randi() % 2 == 0:
		others.reverse()
	var bonuses := []
	for id: String in ["zhulenec"] + others:
		var b: Dictionary = BONUSES[id]
		var values := [s.players[0].get(b.field), s.players[1].get(b.field)]
		var best: int = values.max()
		var winners: Array[int] = []
		for i in 2:
			if best > 0 and values[i] == best:
				winners.append(i)
				s.players[i].clubs += 1
		bonuses.append({id = id, title = b.title, unit = b.unit, value = best, winners = winners})
	return {before = before, bonuses = bonuses, after = _table(s), winner = _winner(s)}


## Závod na vrchol: vítěz je jasný hned, bonusy se nerozdávají.
static func race(s: GameState, winner: int) -> Dictionary:
	var table := _table(s)
	return {before = table, bonuses = [], after = table, winner = winner}


static func _winner(s: GameState) -> int:
	var a := s.players[0]
	var b := s.players[1]
	var diff := a.clubs - b.clubs if a.clubs != b.clubs else a.money - b.money
	return -1 if diff == 0 else (0 if diff > 0 else 1)


static func _table(s: GameState) -> Array:
	return s.players.map(func(p): return {clubs = p.clubs, money = p.money})
