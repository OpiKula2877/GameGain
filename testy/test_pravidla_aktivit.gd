extends TestCase
## Pravidla společná všem aktivitám pro jednoho a robot, který každou zahraje naplno.

const IDS: Array[String] = ["automat", "kos", "vytah", "houby", "polena", "med", "sekery", "medovina", "runy"]
const MAPS := {automat = "sidliste", kos = "sidliste", vytah = "sidliste", houby = "kopec",
		polena = "kopec", med = "kopec", sekery = "valhala", medovina = "valhala", runy = "valhala"}
const STEP := 1.0 / 60.0

var _seen: Array = []


func _new(id: String, seed: int, player := 0) -> Minigame:
	var g: Minigame = load("res://minihry/%s/logic.gd" % id).new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, player = player})
	_seen.clear()
	return g


## Hraje, dokud hra neskončí. play(pohled PC, čas) vrací vstup, nebo {}.
func _play(g: Minigame, play: Callable, player := 0) -> int:
	var time := 0.0
	while g.result().is_empty() and time < 25.0:
		var data: Dictionary = play.call(g.view_for(Minigame.PC), time)
		if not data.is_empty():
			g.handle_input(player, data)
		g.tick(STEP)
		time += STEP
	ok(time <= 20.0, "%s trvá %.1f s" % [g.info().id, time])
	return g.result().get("points", -1)


func _perfect(id: String, v: Dictionary) -> Dictionary:
	if v.phase != "hra":
		return {}
	match id:
		"automat":
			var reel: int = v.stopped.find(-1)
			if reel < 0:
				return {}
			var next: int = ceili(v.pos[reel]) % v.strips[reel].size()
			return {tap = true} if v.strips[reel][next] == v.crown else {}
		"kos":
			return {power = v.need, side = -v.wind} if v.ready else {}
		"vytah":
			return {hold = v.height + v.slide < v.target}
		"houby":
			for m: Dictionary in v.mushrooms:
				if m.good:
					return {cell = m.cell}
		"polena":
			return {tap = true} if v.ready and absf(v.at) < v.zone * 0.5 else {}
		"med":
			return {hold = v.time < 6.6}
		"sekery":
			return {tap = true} if v.ready and _gap(v) > v.gap + 8.0 else {}
		"medovina":
			return {hold = v.level + v.foam < v.target}
		"runy":
			if v.lit >= 0 and (_seen.is_empty() or _seen[-1] != [v.row, v.index]):
				_seen.append([v.row, v.index])
				_seen.insert(0, v.lit)
			if v.input:
				var row := _seen.filter(func(x): return x is int)
				row.reverse()
				var at: int = [0, 3, 7][v.row] + v.entered
				return {rune = row[at]}
	return {}


func _gap(v: Dictionary) -> float:
	var out := 360.0
	for a: float in v.axes:
		out = minf(out, absf(rad_to_deg(angle_difference(deg_to_rad(a), deg_to_rad(v.aim)))))
	return out


func test_info() -> void:
	for id in IDS:
		var i := _new(id, 1).info()
		eq([i.id, i.kind, i.maps], [id, "solo", [MAPS[id]]])
		ok(i.title != "" and i.rules.length() <= 90 and not i.controls.is_empty(), id)


func test_untouched_gives_nothing() -> void:
	for id in IDS:
		eq(_play(_new(id, 2), func(_v, _t): return {}), 0, id)


func test_good_player_gets_all_points() -> void:
	for id in IDS:
		var best := 0
		var sum := 0
		for seed in 12:
			var p := _play(_new(id, seed), func(v, _t): return _perfect(id, v))
			best = maxi(best, p)
			sum += p
		eq(best, 3, id)
		ok(sum >= 18, "%s: dobrý hráč má průměr %.1f" % [id, sum / 12.0])


func test_random_tapping_does_not_pay() -> void:
	for id in IDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		var sum := 0
		for seed in 60:
			var wait := [0.0, false]
			var pace := rng.randf_range(0.15, 1.5)
			sum += _play(_new(id, seed), func(_v, t):
				if t < wait[0]:
					return {}
				wait[0] = t + rng.randf_range(0.3, 1.7) * pace
				wait[1] = not wait[1]
				return {tap = true, hold = wait[1], cell = rng.randi() % 12, rune = rng.randi() % 6,
						power = rng.randf(), side = rng.randf_range(-1, 1)})
		print("%s naslepo: %.2f bodu" % [id, sum / 60.0])
		ok(sum <= 60, "%s naslepo %.2f" % [id, sum / 60.0])


func test_only_active_player_controls() -> void:
	for id in IDS:
		eq(_play(_new(id, 3, 1), func(v, _t): return _perfect(id, v), 0), 0, id)


func test_nonsense_is_harmless() -> void:
	for id in IDS:
		var g := _new(id, 4)
		for i in 400:
			for bad: Variant in [null, "x", NAN, INF, -1, 1 << 40, [], {}, 3.5]:
				for key in ["hold", "cell", "rune", "power", "side"]:
					g.handle_input(0, {key: bad})
			g.view_for(0)
			g.tick(0.05)
		ok(g.result().get("points", -1) in [0, 1, 2, 3], id)


func test_phone_does_not_know_secrets() -> void:
	var med := _new("med", 5)
	var runy := _new("runy", 5)
	for i in 120:
		for who in [0, 1, Minigame.PC]:
			ok(not med.view_for(who).has("sting"), "kdy přijde žihadlo, neví nikdo")
			ok(not runy.view_for(who).has("runes"), "řada run v pohledu není")
		med.tick(0.05)
		runy.tick(0.05)
