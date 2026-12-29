extends TestCase
## Celé partie s náhodnými hráči: nesmí se zaseknout ani porušit pravidla.

const GAMES := 300


func _play(length: int, interval: int, seed: int, sum: Dictionary) -> void:
	var s := GameState.create({length = length, interval = interval}, seed)
	var games := []
	var make := func(id: String) -> Minigame:
		var g := FakeMinigame.new()
		g.kind = "solo" if id == "aktivita" else "coop" if id != "serif" and s.rng.randf() < 0.4 else "duel"
		games.append(g)
		return g
	var f := GameFlow.new(s, make, ["a", "b", "c", "d", "e"] as Array[String],
			["aktivita"] as Array[String])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var takes := [0, 0]
	var steps := 0
	while f.phase != "statistiky" and steps < 5000:
		steps += 1
		var p := rng.randi() % 2
		var a := {step = f.step}
		match f.view_for(p).screen:
			"figurky":
				a.merge({a = "figurka", id = ["bob", "kapr", "pepa"][rng.randi() % 3]})
			"hod":
				a.a = "hod"
			"stanek":
				a.merge({a = "koupit", ano = rng.randf() < 0.9})
			"huliva":
				a.merge({a = "huliva_konec", stopka = rng.randf() < 0.3}
						if f.view_for(p).rolled else {a = "huliva_hod"})
			"pravidla":
				a.a = "pripraven"
			"minihra":
				var r := rng.randf()
				var data := {win = true}
				if games[-1].kind == "coop" and r < 0.45:
					data = {fail = true}
				elif games[-1].kind == "duel" and r < 0.05:
					data = {draw = true}
				elif games[-1].kind == "solo":
					data = {points = rng.randi() % 4}
				a.merge({a = "vstup", data = data})
			"finale":
				a.a = "dalsi"
			_:
				continue
		var events: Array = f.act(p, a)
		if not events.is_typed():
			ok(false, "události bez typu ve fázi %s" % f.phase)
			return
		for e in events:
			if e.e == "huliva":
				takes[e.player] += e.take
			elif e.e == "rvacka":
				sum.brawls += 1
			elif e.e == "aktivita":
				sum.solo += 1
			elif e.e == "stanek":
				sum.stands += 1
				sum.rich += 1 if f.view_for(e.player).missing == 0 else 0
		if s.players[0].money < 0 or s.players[1].money < 0:
			ok(false, "záporné peníze, seed %d" % seed)
			return
	ok(f.phase == "statistiky", "zaseknuto ve fázi %s, seed %d" % [f.phase, seed])
	ok(s.round < 100, "příliš dlouhá hra")
	ok(maxi(takes[0], takes[1]) <= s.settings.cap, "překročený strop %s" % [takes])
	sum.rounds += s.round
	sum.puffs += takes[0] + takes[1]
	sum.first += 1 if s.players[f.finale.winner].at_top else 0


func _batch(length: int) -> void:
	for interval in [1, 2, 3]:
		var sum := {rounds = 0, brawls = 0, puffs = 0, first = 0, stands = 0, rich = 0, solo = 0}
		for i in GAMES:
			_play(length, interval, i * 7 + length + interval, sum)
		var n := float(GAMES)
		var rich: float = sum.rich / float(sum.stands)
		print("mapa %d, rvačka po %d: kol %.1f, rvaček %.1f, potahů %.1f, aktivit %.1f, na Palici má %.0f %%" % [length,
				interval, sum.rounds / n, sum.brawls / n, sum.puffs / n, sum.solo / n, rich * 100.0])
		if length == 45 and interval == 1:
			ok(sum.puffs / n <= 16.0, "potahů nejvýš 16")
			ok(rich >= 0.40 and rich <= 0.55, "Palice není ani zadarmo, ani nedostupná")
		if length == 45 and interval == 2:
			ok(sum.rounds / n > 11.0 and sum.rounds / n < 14.0, "délka střední hry")


func test_short() -> void:
	_batch(30)


func test_medium() -> void:
	_batch(45)


func test_long() -> void:
	_batch(60)
