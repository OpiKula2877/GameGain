class_name MinigameDeck
## Losuje minihry tak, aby se neopakovaly, dokud neproběhnou všechny.


static func next(s: GameState, ids: Array[String]) -> String:
	return draw(s.used_minigames, ids, s.rng)


## Vylosuje z ids a zapíše to do used.
static func draw(used: Array[String], ids: Array[String], rng: RandomNumberGenerator) -> String:
	var left := ids.filter(func(id): return not used.has(id))
	if left.is_empty():
		var last: String = used.back()
		used.clear()
		left = ids.filter(func(id): return id != last or ids.size() == 1)
	var id: String = left[rng.randi() % left.size()]
	used.append(id)
	return id
