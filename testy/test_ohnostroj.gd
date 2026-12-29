extends OhnostrojCase
## Pravidla, síť a obtížnost ohňostroje.


# --- Pravidla ---

func test_same_moment_is_a_match() -> void:
	_new()
	_light(0.3, 0.5)
	eq(_pc().phase, "vysledek")
	eq(_pc().matches, 1)
	ok(_pc().history[-1])


func test_different_moment_is_a_miss() -> void:
	_new()
	_light(-0.4, 0.4)
	eq(_pc().matches, 0)
	eq(_pc().history, [false])


func test_letting_go_together_far_from_the_target_does_not_count() -> void:
	_new()
	_light(-2.5, -2.5)
	eq(_pc().matches, 0)


## Zapálí se, až drží oba. Kdo čekal déle, má jen delší stisk.
func test_waiting_for_the_other_does_not_count_into_the_time() -> void:
	_new()
	_wait_for("drzeni")
	var target: float = _pc().target
	_fire([0.2, 2.4], [2.4 + target, 2.4 + target])
	eq(_pc().matches, 1)
	for p in 2:
		ok(absf(_pc().released[p] - target) < 0.03, "%s, zadáno %.1f" % [_pc().released, target])


func test_clock_goes_dark_and_nobody_tells() -> void:
	_new()
	_wait_for("drzeni")
	for p in 2:
		g.handle_input(p, {hold = true, press = 1})
	_run(1.0)
	ok(_pc().clock > 0.5)
	_run(1.5)
	eq(_pc().clock, -1.0)
	eq(_pc().left, 0.0, "ani zbývající čas nic neprozradí")
	var before := [_pc(), g.view_for(1)]
	g.handle_input(0, {hold = false, ms = 2500, echo = 0})
	eq([_pc(), g.view_for(1)], before, "PC ani druhý telefon nepoznají, že někdo pustil")
	eq(g.view_for(0).mine, "pusteno")
	eq(g.view_for(1).mine, "drzi")


func test_three_matches_succeed() -> void:
	_new()
	for i in 3:
		eq(g.result(), {})
		_light(0.0, 0.1)
	_wait_for("konec")
	eq(g.result(), {}, "nejdřív velký ohňostroj")
	_run(Logic.END + 0.1)
	eq(g.result(), {success = true})


func test_three_misses_end_the_game() -> void:
	_new()
	_light(0.0, 0.1)
	for i in 3:
		_light(0.0, 0.9)
	_wait_for("konec")
	_run(Logic.END + 0.1)
	eq(g.result(), {success = false})


func test_who_never_lets_go_misses() -> void:
	_new()
	_wait_for("drzeni")
	_fire([0.1, 0.1], [0.1 + _pc().target, -1.0])
	eq(_pc().released[1], -1.0)
	eq(_pc().matches, 0)
	_wait_for("drzeni")
	eq(g.view_for(1).mine, "ceka", "starý stisk neplatí, musí se pustit a chytit znovu")


func test_letting_go_before_the_other_presses_is_fine() -> void:
	_new()
	_wait_for("drzeni")
	g.handle_input(0, {hold = true, press = 1})
	g.handle_input(0, {hold = false, ms = 300, echo = 0})
	g.handle_input(1, {hold = true, press = 1})
	_run(0.3)
	eq(_pc().phase, "drzeni")
	eq(_pc().holding, [false, true])


func test_nonsense_is_ignored() -> void:
	_new()
	for data: Dictionary in [{}, {hold = 1}, {hold = "ano"}, {hold = null, ms = 5}, {hold = [true]}]:
		g.handle_input(0, data)
	eq(_pc().holding, [false, false])
	g.handle_input(0, {hold = true, press = "x"})
	g.handle_input(1, {hold = true})
	eq(_pc().phase, "hori")
	_run(3.0)
	# Telefon, který si čas vymyslel, se nedostane dál, než kolik opravdu uplynulo.
	g.handle_input(0, {hold = false, ms = 90000, echo = -50})
	g.handle_input(1, {hold = false, ms = 90000, echo = 1e9})
	eq(_pc().phase, "vysledek")
	for p in 2:
		ok(_pc().released[p] <= 3.05, "%s" % [_pc().released])


func test_untouched_game_fails() -> void:
	_new()
	_run(40.0)
	eq(g.result(), {success = false})


# --- Pauza a výpadek ---

## Telefon po pauze ohlásí klid, tedy puštění bez délky stisku.
func test_pause_in_the_middle_of_a_hold_repeats_the_round() -> void:
	_new()
	_light(0.0, 0.1)
	_burning(3.0)
	for p in 2:
		g.handle_input(p, {hold = false})
	eq(_pc().phase, "drzeni")
	eq([_pc().round, _pc().matches, _pc().history], [1, 1, [true]], "nic se neztratilo")
	eq(_pc().relit, 1)
	_light(0.0, 0.1)
	eq(_pc().matches, 2)


func test_rebuilt_phone_that_already_let_go_changes_nothing() -> void:
	_new()
	_burning(3.0)
	g.handle_input(0, {hold = false, ms = 3000, echo = 0})
	g.handle_input(0, {hold = false})
	eq(_pc().phase, "hori")
	eq(g.view_for(0).mine, "pusteno")


func test_twitch_right_after_ignition_repeats_the_round() -> void:
	_new()
	_burning(0.1)
	g.handle_input(1, {hold = false, ms = 100, echo = 0})
	eq(_pc().phase, "drzeni")
	eq(_pc().history, [])


func test_endless_interruptions_run_out() -> void:
	_new()
	var time := 0.0
	while g.result().is_empty() and time < 200.0:
		if _pc().phase == "drzeni":
			_burning(2.0)
			time += 2.0
			g.handle_input(0, {hold = false})
		g.tick(DT)
		time += DT
	ok(time < 100.0, "skončila za %.0f s" % time)
	eq(g.result(), {success = false})


# --- Síť ---

func test_slow_wifi_changes_nothing() -> void:
	for lags: Array in [[[0.0, 0.0], [0.2, 0.2]], [[0.15, 0.15], [0.01, 0.01]], [[0.1, 0.1], [0.1, 0.1]]]:
		for presses: Array in [[0.2, 1.6], [1.6, 0.2], [0.5, 0.52]]:
			_new()
			_wait_for("drzeni")
			var target: float = _pc().target
			_fire(presses, [2.0 + target, 2.0 + target], lags)
			var got: Array = _pc().released
			ok(absf(got[0] - got[1]) < 0.03, "pustili naráz, naměřeno %s při zpoždění %s" % [got, lags])


## Zpráva o puštění se cestou zdrží. Délku stisku změřil telefon, takže na tom nesejde.
func test_a_late_release_message_changes_nothing() -> void:
	_new()
	_wait_for("drzeni")
	var target: float = _pc().target
	for p in 2:
		g.handle_input(p, {hold = true, press = 1})
	_run(target)
	g.handle_input(0, {hold = false, ms = roundi(target * 1000.0), echo = 10})
	_run(0.25)
	g.handle_input(1, {hold = false, ms = roundi(target * 1000.0), echo = 10})
	ok(absf(_pc().released[0] - _pc().released[1]) < 0.02, "%s" % [_pc().released])
	eq(_pc().matches, 1)


# --- Obtížnost ---

## Člověk počítá v hlavě. Dokud hodiny svítí, ví přesně, potom má každý svoje tempo a k tomu
## náhodnou chybu, obojí jako podíl času ve tmě. Tempo si po každém výsledku trochu opraví.
func _pair(tempo_error: float, slip: float, random: RandomNumberGenerator, blind: bool) -> bool:
	var tempo := [random.randfn(1.0, tempo_error), random.randfn(1.0, tempo_error)]
	while g.result().is_empty():
		if _pc().phase == "drzeni":
			var target: float = _pc().target
			var out := [0.0, 0.0]
			for p in 2:
				var dark := target - Logic.CLOCK_SECONDS
				out[p] = Logic.CLOCK_SECONDS + dark * tempo[p] * random.randfn(1.0, slip) + random.randfn(0.0, 0.08)
				if blind:
					out[p] = target + random.randf_range(-Logic.FROM_TARGET, Logic.FROM_TARGET)
			_fire([0.4, 0.4], [0.4 + maxf(0.5, out[0]), 0.4 + maxf(0.5, out[1])])
			for p in 2:
				tempo[p] = lerpf(tempo[p], tempo[p] * (target - 2.0) / maxf(0.5, out[p] - 2.0), 0.25)
		g.tick(DT)
	return g.result().success


func _success(tempo_error: float, slip: float, blind := false) -> int:
	var won := 0
	var random := RandomNumberGenerator.new()
	random.seed = 77
	for seed in 200:
		_new(seed)
		won += 1 if _pair(tempo_error, slip, random, blind) else 0
	return won / 2


func test_difficulty() -> void:
	var good := _success(0.05, 0.05)
	var decent := _success(0.1, 0.08)
	var weak := _success(0.2, 0.12)
	var blind := _success(0.0, 0.0, true)
	print("     ohnostroj: sehraná dvojice %d %%, slušná %d %%, rozhozená %d %%, naslepo %d %%" % [good, decent, weak, blind])
	ok(decent >= 48 and decent <= 68, "slušná dvojice %d" % decent)
	ok(good > decent and decent > weak)
	ok(blind <= 15, "naslepo %d" % blind)
