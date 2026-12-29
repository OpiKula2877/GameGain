extends Minigame
## Schody do Valhaly: závod k bránám nahoře. Každý schod je vlevo, nebo vpravo, oba mají schody
## stejné. Kdo dojde první, vyhrává a dostane Palici navíc.
##
## Vstup: {side = "L" | "P", at = číslo schodu, na kterém hráč stojí}. Telefon může běžet napřed,
## klepnutí pro jiný schod se zahodí.
## Pohled: ready_in, left, at, stun, falls, over, gate (kdo otevřel brány, jinak -1). PC má navíc steps, telefon next (dalších 6 schodů).

const READY := 1.5
const SECONDS := 40.0
const FLOORS := 10
const PER_FLOOR := 8
const STEPS := FLOORS * PER_FLOOR
const FALL := 3
const STUN := 0.7
const AHEAD := 6
const SHOW_SECONDS := 2.6
## Otevření bran a obří brko.
const GATE_SECONDS := 5.0

var _steps := ""
var _time := -READY
var _at: Array[int] = [0, 0]
var _stun: Array[float] = [0.0, 0.0]
var _falls: Array[int] = [0, 0]
var _over := -1.0
var _gate := -1


func info() -> Dictionary:
	return {id = "valhala", title = "Schody do Valhaly", kind = "duel", controls = ["klepani"],
			rules = "Klepej vlevo a vpravo podle schodů. První u brány vyhrává a má Palici navíc."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	while _steps.length() < STEPS:
		var side := "L" if rng.randf() < 0.5 else "P"
		_steps += side if not _steps.ends_with(side.repeat(3)) else ("P" if side == "L" else "L")
	for p in 2:
		_at[p] = roundi(handicap[p] * STEPS * 0.5)


func handle_input(player: int, data: Dictionary) -> void:
	var side: Variant = data.get("side")
	if _time < 0.0 or _over >= 0.0 or _stun[player] > 0.0 or not side is String \
			or side not in ["L", "P"] or int(number(data, "at", -1.0)) != _at[player]:
		return
	if side == _steps[_at[player]]:
		_at[player] += 1
		if _at[player] >= STEPS:
			_over = 0.0
			_gate = player
		return
	var landing := _at[player] / PER_FLOOR * PER_FLOOR
	_at[player] = maxi(landing, _at[player] - FALL)
	_stun[player] = STUN * (1.0 - handicap[player])
	_falls[player] += 1


func tick(delta: float) -> void:
	if _over >= 0.0:
		_over += delta
		return
	_time += delta
	for p in 2:
		_stun[p] = maxf(0.0, _stun[p] - delta)
	if _time >= SECONDS:
		_over = 0.0


func view_for(who: int) -> Dictionary:
	var v := {ready_in = maxf(0.0, -_time), left = clampf(SECONDS - _time, 0.0, SECONDS),
			at = _at.duplicate(), stun = _stun.duplicate(), falls = _falls.duplicate(), over = _over >= 0.0, gate = _gate}
	if who == PC:
		v.steps = _steps
	else:
		v.next = _steps.substr(_at[who], AHEAD)
	return v


func result() -> Dictionary:
	if _over < (SHOW_SECONDS if _gate < 0 else GATE_SECONDS):
		return {}
	if _gate >= 0:
		return {winner = _gate, clubs = [1, 0] if _gate == 0 else [0, 1]}
	return {winner = -1 if _at[0] == _at[1] else (0 if _at[0] > _at[1] else 1)}
