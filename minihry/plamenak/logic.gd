extends Minigame
## Plameňák: oba nafukují. Větší neprasklý bere kolo, stačí 2 kola.
##
## Vstup: {hold = bool}. Puštění je konečné, držet se smí už v přípravě.
## Pohled: phase "priprava" | "foukani" | "vysledek" | "konec", left, round, wins, size (0 až 1),
## holding, done, burst, strain (guma vrže, mez je blízko), over (tohle kolo rozhodlo zápas).
## Mez samotná v pohledu není.

const NEED := 2
const MAX_ROUNDS := 5
const FIRST_READY := 3.0
const READY := 1.5
const BLOW_SECONDS := 7.6
## Kdo do téhle doby nezačne, zůstane v kole splasklý. Krátká je schválně: kdo by začal později,
## koukal by na soupeře a věděl, kdy guma vrže.
const START_LIMIT := 1.5
const SHOW_SECONDS := 2.6
## Po posledním kole se ukazuje rovnou vítěz.
const FINAL_SECONDS := 3.0
## Od nuly do plné velikosti. Konec roste rychleji než začátek.
const FILL_SECONDS := 6.0
const LIMIT_MIN := 0.35
const LIMIT_MAX := 1.0

var _phase := "priprava"
var _left := FIRST_READY
var _round := 0
var _wins: Array[int] = [0, 0]
var _time: Array[float] = [0.0, 0.0]
var _holding: Array[bool] = [false, false]
var _done: Array[bool] = [false, false]
var _burst: Array[bool] = [false, false]
var _limit := 1.0
## Podíl meze, od kterého guma vrže. Každé kolo jiný, takže přesnou mez neprozradí.
var _warn := 0.8


func info() -> Dictionary:
	return {id = "plamenak", title = "Plameňák", kind = "duel", controls = ["podrzeni"],
			rules = "Drž a nafukuj, pusť včas. Větší plameňák bere kolo, prasklý nebere nic."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_prepare()
	_left = FIRST_READY


func handle_input(player: int, data: Dictionary) -> void:
	var hold: Variant = data.get("hold")
	if not _phase in ["priprava", "foukani"] or not hold is bool or _done[player]:
		return
	if hold or _phase == "priprava":
		_holding[player] = hold
	elif _holding[player]:
		_finish(player)


func tick(delta: float) -> void:
	_left -= delta
	match _phase:
		"priprava":
			if _left <= 0.0:
				_phase = "foukani"
				_left = BLOW_SECONDS
		"foukani":
			_blow(delta)
		"vysledek":
			if _left <= 0.0:
				_next()


func view_for(who: int) -> Dictionary:
	var v := {phase = _phase, left = maxf(0.0, _left), round = _round, wins = _wins.duplicate(), need = NEED,
			size = [_size(0), _size(1)], holding = _holding.duplicate(), done = _done.duplicate(),
			burst = _burst.duplicate(), strain = [_strains(0), _strains(1)],
			over = _phase == "konec" or (_phase == "vysledek" and _decided())}
	if who != PC:
		v.me = who
	return v


func result() -> Dictionary:
	if _phase != "konec":
		return {}
	return {winner = -1 if _wins[0] == _wins[1] else (0 if _wins[0] > _wins[1] else 1)}


func _prepare() -> void:
	_phase = "priprava"
	_left = READY
	_time = [0.0, 0.0]
	_holding = [false, false]
	_done = [false, false]
	_burst = [false, false]
	_limit = rng.randf_range(LIMIT_MIN, LIMIT_MAX)
	_warn = rng.randf_range(0.62, 0.92)


func _blow(delta: float) -> void:
	for p in 2:
		if _done[p]:
			continue
		if _holding[p]:
			_time[p] += delta
			if _size(p) >= _limit_of(p):
				_burst[p] = true
				_finish(p)
		elif _left <= BLOW_SECONDS - START_LIMIT:
			_finish(p)
	if _left <= 0.0 or not _done.has(false):
		for p in 2:
			_finish(p)
		_score()


func _finish(player: int) -> void:
	_done[player] = true
	_holding[player] = false


func _score() -> void:
	_phase = "vysledek"
	var a := 0.0 if _burst[0] else _size(0)
	var b := 0.0 if _burst[1] else _size(1)
	if a != b:
		_wins[0 if a > b else 1] += 1
	_left = FINAL_SECONDS if _decided() else SHOW_SECONDS


func _decided() -> bool:
	return _wins.max() >= NEED or _round + 1 >= MAX_ROUNDS


func _next() -> void:
	if _decided():
		_phase = "konec"
	else:
		_round += 1
		_prepare()


func _size(player: int) -> float:
	return minf(1.0, pow(_time[player] / FILL_SECONDS, 1.35))


func _limit_of(player: int) -> float:
	return minf(1.0, _limit * (1.0 + handicap[player]))


func _strains(player: int) -> bool:
	return _burst[player] or (_time[player] > 0.0 and _size(player) >= _limit_of(player) * _warn)
