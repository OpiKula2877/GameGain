class_name Handicap
## Malá výhoda v reflexních hrách pro toho, kdo má víc hozených potahů.

const PER_PUFF := 0.02
const MAX := 0.10


static func factors(s: GameState) -> Array[float]:
	var out: Array[float] = [0.0, 0.0]
	var diff := s.players[0].puffs - s.players[1].puffs
	if s.settings.handicap and diff != 0:
		out[0 if diff > 0 else 1] = minf(absi(diff) * PER_PUFF, MAX)
	return out
