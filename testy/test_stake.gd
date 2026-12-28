extends TestCase


func test_settle_table() -> void:
	# sázka, druh, výsledek, zisk 0, zisk 1, kdo hází
	for c in [["prachy", "duel", {winner = 0}, 10, 2, []], ["vsechno", "duel", {winner = 0}, 10, 2, [1]],
			["huliva", "duel", {winner = 1}, 2, 4, [0]], ["vsechno", "duel", {winner = -1}, 5, 5, []],
			["huliva", "duel", {winner = -1}, 5, 5, []],
			["huliva", "coop", {success = true}, 4, 4, []], ["prachy", "coop", {success = true}, 8, 8, []],
			["vsechno", "coop", {success = true}, 8, 8, []],
			["prachy", "coop", {success = false}, 0, 0, []],
			["huliva", "coop", {success = false}, 0, 0, [0, 1]]]:
		var s := GameState.create({interval = 2}, 1)
		eq(Stake.settle(s, c[0], c[1], c[2]), c[5], str(c))
		eq(s.players[0].money - 10, c[3], str(c))
		eq(s.players[1].money - 10, c[4], str(c))


## Při rvačce po každém kole jsou odměny zhruba poloviční.
func test_settle_table_every_round() -> void:
	for c in [["prachy", "duel", {winner = 0}, 6, 2, []], ["vsechno", "duel", {winner = 0}, 6, 2, [1]],
			["huliva", "duel", {winner = 1}, 1, 3, [0]], ["prachy", "duel", {winner = -1}, 3, 3, []],
			["huliva", "coop", {success = true}, 2, 2, []], ["prachy", "coop", {success = true}, 4, 4, []],
			["vsechno", "coop", {success = false}, 0, 0, [0, 1]]]:
		var s := GameState.create({interval = 1}, 1)
		eq(Stake.settle(s, c[0], c[1], c[2]), c[5], str(c))
		eq(s.players[0].money - 10, c[3], str(c))
		eq(s.players[1].money - 10, c[4], str(c))


## Některé minihry dávají za výkon i Palici, třeba Schody do Valhaly za bránu.
func test_minigame_can_give_a_club() -> void:
	var s := GameState.create({}, 1)
	Stake.settle(s, "huliva", "duel", {winner = 1, clubs = [0, 1]})
	eq([s.players[0].clubs, s.players[1].clubs], [0, 1])
	Stake.settle(s, "prachy", "duel", {winner = 0})
	eq([s.players[0].clubs, s.players[1].clubs], [0, 1])


func test_wins_counted() -> void:
	var s := GameState.create({}, 1)
	Stake.settle(s, "prachy", "duel", {winner = 1})
	Stake.settle(s, "prachy", "coop", {success = true})
	Stake.settle(s, "prachy", "coop", {success = false})
	Stake.settle(s, "prachy", "duel", {winner = -1})
	eq([s.players[0].wins, s.players[1].wins], [1, 2])


func test_shares() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for c in [[1, 0.25, 0.60, 0.15], [2, 0.5, 0.3, 0.2], [3, 0.5, 0.3, 0.2]]:
		var n := {huliva = 0, prachy = 0, vsechno = 0}
		for i in 20000:
			n[Stake.draw(rng, c[0])] += 1
		ok(absf(n.huliva / 20000.0 - c[1]) < 0.015, "huliva %d" % c[0])
		ok(absf(n.prachy / 20000.0 - c[2]) < 0.015, "prachy %d" % c[0])
		ok(absf(n.vsechno / 20000.0 - c[3]) < 0.015, "vsechno %d" % c[0])


func test_handicap() -> void:
	var s := GameState.create({}, 1)
	s.players[1].puffs = 3
	eq(Handicap.factors(s), [0.0, 0.06])
	s.players[1].puffs = 9
	eq(Handicap.factors(s), [0.0, 0.10])
	s.settings.handicap = false
	eq(Handicap.factors(s), [0.0, 0.0])


func test_deck_no_repeat() -> void:
	var ids: Array[String] = ["a", "b", "c", "d", "e"]
	for seed in 20:
		var s := GameState.create({}, seed)
		var drawn: Array[String] = []
		for i in 10:
			drawn.append(MinigameDeck.next(s, ids))
		for i in 9:
			ok(drawn[i] != drawn[i + 1], str(drawn))
		var first := drawn.slice(0, 5)
		first.sort()
		eq(first, ids, "prvních 5 je každá jednou")
	eq(MinigameDeck.next(GameState.create({}, 1), ["x"] as Array[String]), "x")
