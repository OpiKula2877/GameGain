extends TestCase

const Logic := preload("res://minihry/kelimky/logic.gd")

var g: Minigame


func _new(seed := 4, handicap: Array[float] = [0.0, 0.0]) -> void:
	g = Logic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	g.setup({rng = rng, handicap = handicap})


func _pc() -> Dictionary:
	return g.view_for(Minigame.PC)


func _run(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		g.tick(1.0 / 60.0)


func _wait_for(phase: String) -> void:
	for i in 60 * 30:
		if _pc().phase == phase:
			return
		g.tick(1.0 / 60.0)
	ok(false, "nikdy: " + phase)


## Počká na volbu a vrátí správné místo. Kelímek s míčkem si pamatuje z ukázky, jako hráč.
func _follow() -> int:
	_wait_for("ukaz")
	var cup: int = _pc().ball
	_wait_for("volba")
	return _pc().order.find(cup)


func test_ball_moves_with_its_cup() -> void:
	_new()
	var order: Array = _pc().order.duplicate()
	var at := _follow()
	ok(_pc().order != order, "pořadí se zamíchalo")
	g.handle_input(0, {at = at})
	g.handle_input(1, {at = at})
	eq([_pc().right, _pc().order.find(_pc().ball)], [at, at], "míček zůstává pod svým kelímkem")


func test_phone_never_knows_the_ball() -> void:
	_new()
	_wait_for("volba")
	var v := g.view_for(0)
	for key in ["ball", "order", "swap", "right", "guesses"]:
		ok(not v.has(key), key)


func test_ball_is_nowhere_between_the_show_and_the_reveal() -> void:
	_new()
	for phase in ["michani", "volba"]:
		_wait_for(phase)
		for who in [0, 1, Minigame.PC]:
			for key in ["ball", "right", "guesses", "gain", "times"]:
				ok(not g.view_for(who).has(key), "%s ve fázi %s" % [key, phase])


func test_guess_is_secret_until_the_reveal() -> void:
	_new()
	_wait_for("volba")
	var before := [var_to_str(g.view_for(1)), var_to_str(_pc())]
	g.handle_input(0, {at = 2, ms = 100})
	eq(g.view_for(0).mine, 2)
	for i in 2:
		var v := g.view_for([1, Minigame.PC][i])
		eq(v.answered, [true, false])
		(v.answered as Array).fill(false)
		eq(var_to_str(v), before[i])


func test_right_guess_scores_and_faster_gets_more() -> void:
	_new()
	var at := _follow()
	g.handle_input(1, {at = at})
	_run(0.3)
	g.handle_input(0, {at = at})
	eq(_pc().phase, "odhaleni")
	eq(_pc().scores, [1, 2])


func test_wrong_and_missing_guess() -> void:
	_new()
	var at := _follow()
	g.handle_input(0, {at = (at + 1) % 3})
	g.handle_input(0, {at = at})
	_wait_for("odhaleni")
	eq(_pc().scores, [0, 0], "volba je konečná, bez volby není bod")


func test_guess_before_the_end_is_ignored() -> void:
	_new()
	g.handle_input(0, {at = 0})
	_wait_for("michani")
	g.handle_input(0, {at = 0})
	_wait_for("volba")
	eq(_pc().answered, [false, false])


func test_five_rounds_get_harder() -> void:
	_new()
	var cups := []
	for i in 5:
		var at := _follow()
		cups.append(_pc().order.size())
		g.handle_input(0, {at = at})
		_wait_for("odhaleni")
	eq(cups, [3, 3, 3, 4, 4])
	eq(Logic.SWAP_SECONDS, _sorted_down(Logic.SWAP_SECONDS), "každé kolo rychlejší")
	eq(g.result(), {})
	_wait_for("konec")
	eq(g.result(), {}, "nejdřív se výsledek ukáže")
	_run(Logic.END + 0.1)
	eq(g.result(), {winner = 0})


func test_untouched_game_ends_as_draw_in_time() -> void:
	_new()
	_run(60.0)
	eq(g.result(), {winner = -1})


func _sorted_down(list: Array[float]) -> Array[float]:
	var out := list.duplicate()
	out.sort()
	out.reverse()
	return out


# --- Rychlost měří telefon ---

## Oba reagují na zastavené kelímky na PC. Každý telefon má jinou cestu tam a zpátky (v sekundách).
func _race(reactions: Array[float], trips: Array[float]) -> Array:
	_new()
	var at := _follow()
	var arrive := [reactions[0] + trips[0], reactions[1] + trips[1]]
	for p: int in ([0, 1] if arrive[0] <= arrive[1] else [1, 0]):
		var since: float = Logic.GUESS_SECONDS - _pc().left
		g.tick(arrive[p] - since)
		# Telefon se probudí až po cestě tam, takže naměří o ni míň.
		g.handle_input(p, {at = at, ms = int((reactions[p] - trips[p]) * 1000.0)})
	return _pc().scores


func test_slow_wifi_does_not_decide() -> void:
	eq(_race([0.6, 0.65], [0.12, 0.01]), [2, 1], "zpráva pozdě, reakce dřív")
	eq(_race([0.65, 0.6], [0.01, 0.12]), [1, 2])
	eq(_race([0.6, 0.65], [0.01, 0.12]), [2, 1], "pomalá síť ani nepomáhá")
	eq(_race([0.65, 0.6], [0.12, 0.01]), [1, 2])


func test_same_time_is_a_point_each() -> void:
	eq(_race([0.6, 0.6], [0.02, 0.02]), [1, 1])


func test_phone_cannot_claim_an_impossible_time() -> void:
	for junk: Variant in [0, -500, INF, NAN, "rychle", null, 1e12]:
		_new()
		var at := _follow()
		_run(0.5)
		g.handle_input(0, {at = at, ms = 480})
		_run(1.0)
		g.handle_input(1, {at = at, ms = junk})
		eq(_pc().scores, [2, 1], "tvrdí %s" % [junk])


func test_nonsense_place_is_ignored() -> void:
	_new()
	_wait_for("volba")
	for junk: Variant in [-1, 3, 99, 1.0, "1", null, true, [1], INF]:
		g.handle_input(0, {at = junk, ms = 100})
	eq(_pc().answered, [false, false])


# --- Míchání ---

func test_shuffle_is_fair_and_readable() -> void:
	var places := {}
	for seed in 60:
		_new(seed)
		for i in 5:
			_wait_for("ukaz")
			var cup: int = _pc().ball
			_wait_for("michani")
			var last := []
			var swaps := 0
			var moved := 0
			while _pc().phase == "michani":
				var now := [_pc().swap.a, _pc().swap.b]
				if _pc().swap.t == 0.0:
					ok(now != last, "stejná dvojice dvakrát za sebou")
					last = now
					swaps += 1
					moved += int(now.has(_pc().order.find(cup)))
				g.tick(0.02)
			eq(swaps, Logic.SWAPS[i])
			ok(moved * 2 >= swaps, "míček se hýbe aspoň každé druhé prohození")
			var at: int = _pc().order.find(cup)
			places[[_pc().order.size(), at]] = places.get([_pc().order.size(), at], 0) + 1
			_wait_for("odhaleni")
	for key: Array in places:
		var share: float = places[key] / (180.0 if key[0] == 3 else 120.0)
		ok(share > 0.6 / key[0] and share < 1.5 / key[0], "místo %s vychází v %.0f %%" % [key, share * 100])


# --- Síla hráčů ---

## Hráč při každém prohození ztratí kelímek s šancí lose / délka prohození a pak tipuje.
func _match(rng: RandomNumberGenerator, lose: Array, react: Array) -> int:
	while g.result().is_empty():
		var i: int = _pc().round
		var at := _follow()
		var cups: int = _pc().order.size()
		var taps := []
		for p in 2:
			var keeps := pow(1.0 - minf(1.0, lose[p] / Logic.SWAP_SECONDS[i]), Logic.SWAPS[i])
			var seconds: float = maxf(0.2, rng.randfn(react[p], 0.12))
			taps.append([seconds, p, at if rng.randf() < keeps else rng.randi() % cups])
		taps.sort()
		var since := 0.0
		for tap: Array in taps:
			g.tick(tap[0] - since)
			since = tap[0]
			g.handle_input(tap[1], {at = tap[2], ms = int(tap[0] * 1000.0)})
		g.tick(Logic.REVEAL_SECONDS + 0.01)
		if i == 4:
			g.tick(Logic.END + 0.01)
	return g.result().winner


func _wins(games: int, lose: Array, react: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var out := [0, 0, 0]
	for seed in games:
		_new(seed)
		out[_match(rng, lose, react)] += 1
	return out


func test_better_eye_usually_wins_and_sides_are_even() -> void:
	var games := 60
	var better := _wins(games, [0.012, 0.03], [0.55, 0.65])
	var even := _wins(games, [0.02, 0.02], [0.6, 0.6])
	print("     kelímky: lepší vyhraje %d, horší %d, remíz %d; vyrovnaní %s" % [better[0], better[1], better[2], even])
	ok(better[0] > games * 0.65 and better[0] < games * 0.95)
	ok(absi(even[0] - even[1]) < games * 0.35)
