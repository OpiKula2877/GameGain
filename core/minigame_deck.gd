class_name MinigameDeck
## Losuje minihry tak, aby se neopakovaly, dokud neproběhnou všechny.


static func next(s: GameState, ids: Array[String]) -> String:
	var left := ids.filter(func(id): return not s.used_minigames.has(id))
	if left.is_empty():
		var last: String = s.used_minigames.back()
		s.used_minigames.clear()
		left = ids.filter(func(id): return id != last or ids.size() == 1)
	var id: String = left[s.rng.randi() % left.size()]
	s.used_minigames.append(id)
	return id
