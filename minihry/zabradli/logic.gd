extends Minigame
## Zábradlí: oba balancují na střeše ve stejném větru. Kdo spadne později, vyhrává.
##
## Vstup: {tilt = -1 až 1}, vpravo kladné. {rest = true} hlásí nově postavený telefon, vítr na chvíli ztichne.
## Pohled: ready_in, time, wind (-1 až 1, pro vlajku a prádlo), force (0 až 1, jak moc fouká),
## angle (-1 až 1, na kraji se padá), swing (rychlost náklonu), me, fallen (čas pádu, nebo -1), over.

const READY := 3.0
const SECONDS := 50.0
const SHOW_SECONDS := 3.4
const STEP := 1.0 / 60.0
## Za tuhle dobu vítr zesílí tak, že se neudrží skoro nikdo.
const HARD_SECONDS := 40.0
## Jak dlouho smí přežít druhý, než se zápas utne.
const AFTER_FALL := 1.2
## Oddech po návratu telefonu. Ten si mezitím znovu najde rovinu. Počet je omezený, ať se nedá zdržovat.
const CALM := 1.8
const CALMS := 5
## Síla náklonu telefonu.
const HELP := 4.2
const DAMP := 1.4

var _time := -READY
var _rest := 0.0
var _calm := 0.0
var _calms := CALMS
var _tilt: Array[float] = [0.0, 0.0]
var _angle: Array[float] = [0.0, 0.0]
var _swing: Array[float] = [0.0, 0.0]
var _fallen: Array[float] = [-1.0, -1.0]
var _wind := 0.0
var _gust := 0.0
var _gust_in := 1.0
var _over := -1.0


func info() -> Dictionary:
	return {id = "zabradli", title = "Zábradlí", kind = "duel", controls = ["naklon"],
			rules = "Nakláněj telefon a drž rovnováhu. Vítr sílí. Vyhrává, kdo spadne později."}


func handle_input(player: int, data: Dictionary) -> void:
	_tilt[player] = clampf(number(data, "tilt", _tilt[player]), -1.0, 1.0)
	var fresh: Variant = data.get("rest")
	if fresh is bool and fresh and _time >= 0.0 and _over < 0.0 and _calm <= 0.0 and _calms > 0:
		_calms -= 1
		_calm = CALM


func tick(delta: float) -> void:
	_rest += delta
	while _rest >= STEP:
		_rest -= STEP
		_advance()


func _advance() -> void:
	if _over >= 0.0:
		_over += STEP
		return
	if _calm > 0.0:
		_calm = maxf(0.0, _calm - STEP)
		return
	_time += STEP
	if _time < 0.0:
		return
	_blow(STEP)
	for p in 2:
		if _fallen[p] < 0.0:
			_sway(p, STEP)
	if _fallen.min() >= 0.0 or _time >= SECONDS or (_fallen.max() >= 0.0 and _time - _fallen.max() > AFTER_FALL):
		_over = 0.0


func view_for(who: int) -> Dictionary:
	return {me = who, ready_in = maxf(_calm, -_time), time = maxf(0.0, _time), wind = _wind, force = clampf(_time / HARD_SECONDS, 0.0, 1.0),
			angle = _angle.duplicate(), swing = _swing.duplicate(), fallen = _fallen.duplicate(), over = _over >= 0.0}


func result() -> Dictionary:
	if _over < SHOW_SECONDS:
		return {}
	var a := _fallen[0] if _fallen[0] >= 0.0 else INF
	var b := _fallen[1] if _fallen[1] >= 0.0 else INF
	return {winner = -1 if a == b else (0 if a > b else 1)}


## Poryvy střídají směr a s časem sílí. Vítr se rozfouká plynule, takže jde čekat.
func _blow(delta: float) -> void:
	_gust_in -= delta
	if _gust_in <= 0.0:
		_gust_in = rng.randf_range(0.9, 2.0)
		var way := -signf(_gust) if rng.randf() < 0.7 else signf(_gust)
		_gust = rng.randf_range(0.45, 1.0) * (way if way != 0.0 else (-1.0 if rng.randf() < 0.5 else 1.0))
	_wind = move_toward(_wind, _gust, delta * 2.0)


func _sway(p: int, delta: float) -> void:
	var hard := _time / HARD_SECONDS
	var tip := lerpf(1.2, 4.5, hard) * (1.0 - handicap[p])
	var push := lerpf(0.6, 4.4, hard)
	_swing[p] += delta * (_angle[p] * tip + _wind * push + _tilt[p] * HELP - _swing[p] * DAMP)
	_angle[p] += _swing[p] * delta
	if absf(_angle[p]) >= 1.0:
		_angle[p] = signf(_angle[p])
		_fallen[p] = _time
