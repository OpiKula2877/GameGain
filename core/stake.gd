class_name Stake
## O co se v rvačce hraje a jak se vyrovná výsledek.

const NAMES := {huliva = "O Hulivu", prachy = "O prachy", vsechno = "O všechno",
		rozstrel = "Poslední šluk"}


static func draw(rng: RandomNumberGenerator, interval: int) -> String:
	# Při rvačce po každém kole se hraje víc o peníze, jinak by potahů bylo moc.
	var huliva := 25 if interval == 1 else 50
	var prachy := 60 if interval == 1 else 30
	var r := rng.randi_range(0, 99)
	if r < huliva:
		return "huliva"
	return "prachy" if r < huliva + prachy else "vsechno"


## Rozdá peníze a výhry. Vrátí hráče, kteří házejí Hulivou.
static func settle(s: GameState, stake: String, kind: String, result: Dictionary) -> Array[int]:
	var out: Array[int] = []
	if kind == "coop":
		if result.success:
			for p in s.players:
				p.wins += 1
				Economy.gain(p, 4 if stake == "huliva" else 8)
		elif stake != "prachy":
			out = [0, 1]
		return out
	if result.winner == -1:
		for p in s.players:
			Economy.gain(p, 5)
		return out
	var winner := s.players[result.winner]
	winner.wins += 1
	Economy.gain(winner, 4 if stake == "huliva" else 10)
	Economy.gain(s.players[1 - result.winner], 2)
	if stake != "prachy":
		out = [1 - result.winner]
	return out
