class_name Stake
## O co se v rvačce hraje a jak se vyrovná výsledek.

const NAMES := {huliva = "O Hulivu", prachy = "O prachy", vsechno = "O všechno",
		rozstrel = "Poslední šluk", aktivita = "Až 6 prachů"}
## Odměny. Přípona low platí pro sázku o Hulivu.
const PAY := {win = 10, loss = 2, win_low = 4, loss_low = 2, draw = 5, coop = 8, coop_low = 4}
## Při rvačce po každém kole je miniher dvakrát víc, proto dávají zhruba polovinu.
const PAY_EVERY_ROUND := {win = 6, loss = 2, win_low = 3, loss_low = 1, draw = 3, coop = 4, coop_low = 2}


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
	var pay: Dictionary = PAY_EVERY_ROUND if s.settings.interval == 1 else PAY
	var low := stake == "huliva"
	var clubs: Array = result.get("clubs", [0, 0])
	for i in 2:
		s.players[i].clubs += clubs[i]
	if kind == "coop":
		if result.success:
			for p in s.players:
				p.wins += 1
				Economy.gain(p, pay.coop_low if low else pay.coop)
		elif stake != "prachy":
			out = [0, 1]
		return out
	if result.winner == -1:
		for p in s.players:
			Economy.gain(p, pay.draw)
		return out
	var winner := s.players[result.winner]
	winner.wins += 1
	Economy.gain(winner, pay.win_low if low else pay.win)
	Economy.gain(s.players[1 - result.winner], pay.loss_low if low else pay.loss)
	if stake != "prachy":
		out = [1 - result.winner]
	return out
