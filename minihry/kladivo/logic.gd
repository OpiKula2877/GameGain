extends Minigame
## Thorovo kladivo: krouživým tahem ho roztoč a pusť, když míří šikmo vzhůru doprava. Tři hody,
## počítá se nejdelší. Hází oba naráz.
##
## Vstup: {a = úhel prstu v radiánech (y míří nahoru), w = otáčení v radiánech za sekundu},
## {a, w, let = true} je puštění.
## Pohled: phase "pripravit" | "toc" | "let" | "konec", ready_in, left, total, throw (0 až 2), angle, power (0 až 1),
## turn (směr otáčení -1, 0, 1), gone (už letí nebo propadl), throws [[metry…], [metry…]], best, flight (0 až 1), rise (úhel odhodu).

const THROWS := 3
const READY := 3.0
const NEXT_READY := 1.0
const WINDUP := 7.0
const FLIGHT := 2.2
const LOOK_SECONDS := 1.3
const SHOW_SECONDS := 3.2
const LONGEST := 100.0
## Při téhle rychlosti prstu má hod plnou sílu.
const FULL_SPIN := 11.0
const GAIN := 0.6
const LOSS := 0.9
## Nejlepší úhel odhodu.
const IDEAL := PI / 4.0

var _phase := "pripravit"
var _left := READY
var _throw := 0
var _angle: Array[float] = [-PI / 2.0, -PI / 2.0]
var _spin: Array[float] = [0.0, 0.0]
var _turn: Array[int] = [0, 0]
var _power: Array[float] = [0.0, 0.0]
var _gone: Array[bool] = [false, false]
var _rise: Array[float] = [0.0, 0.0]
var _throws: Array = [[], []]


func info() -> Dictionary:
	return {id = "kladivo", title = "Thorovo kladivo", kind = "duel", maps = ["valhala"], controls = ["tah"],
			rules = "Krouživým tahem kladivo roztoč a v zeleném oblouku ho pusť. Počítá se nejdelší ze 3 hodů."}


func handle_input(player: int, data: Dictionary) -> void:
	if _phase != "toc" or _gone[player] or not (data.has("a") and data.has("w")):
		return
	_angle[player] = fposmod(number(data, "a", _angle[player]), TAU)
	_spin[player] = clampf(number(data, "w", 0.0), -FULL_SPIN * 1.3, FULL_SPIN * 1.3)
	var way := int(signf(_spin[player])) if absf(_spin[player]) > 1.0 else _turn[player]
	if way != _turn[player]:
		# Obrátit směr znamená začít znova.
		_power[player] = 0.0
		_turn[player] = way
	var let: Variant = data.get("let")
	if let is bool and let and _turn[player] != 0:
		_release(player)


func _release(p: int) -> void:
	_gone[p] = true
	_rise[p] = rise_of(_angle[p], _turn[p])
	_throws[p].append(snappedf(distance(_power[p], _rise[p]) * (1.0 + handicap[p]), 0.1))


## Kladivo odletí po tečně. Vrátí úhel letu, 0 je doprava, 90 stupňů nahoru.
static func rise_of(angle: float, turn: int) -> float:
	return wrapf(angle + PI / 2.0 * turn, -PI, PI)


static func distance(power: float, rise: float) -> float:
	var off := minf(PI / 2.0, 1.5 * absf(angle_difference(rise, IDEAL)))
	return LONGEST * pow(power, 1.3) * cos(off)


func tick(delta: float) -> void:
	while delta > 0.0:
		_advance(minf(delta, 0.05))
		delta -= 0.05


func _advance(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	match _phase:
		"pripravit":
			if _left <= 0.0:
				_phase = "toc"
				_left = WINDUP
		"toc":
			for p in 2:
				_wind(p, delta)
			if _left <= 0.0:
				_drop_the_rest()
			if _gone[0] and _gone[1]:
				_phase = "let"
				_left = FLIGHT + LOOK_SECONDS
		"let":
			if _left <= 0.0:
				_next()


func _wind(p: int, delta: float) -> void:
	if _gone[p]:
		return
	_angle[p] = fposmod(_angle[p] + _spin[p] * delta, TAU)
	var goal := minf(1.0, absf(_spin[p]) / FULL_SPIN)
	_power[p] = move_toward(_power[p], goal, delta * (GAIN * (1.0 + handicap[p]) if goal > _power[p] else LOSS))


## Kdo do konce času nepustil, tomu kladivo spadne na nohu.
func _drop_the_rest() -> void:
	for p in 2:
		if not _gone[p]:
			_gone[p] = true
			_rise[p] = -PI / 2.0
			_throws[p].append(0.0)


func _next() -> void:
	if _throw + 1 >= THROWS:
		_phase = "konec"
		_left = SHOW_SECONDS
		return
	_throw += 1
	_phase = "pripravit"
	_left = NEXT_READY
	_angle = [-PI / 2.0, -PI / 2.0]
	_spin = [0.0, 0.0]
	_turn = [0, 0]
	_power = [0.0, 0.0]
	_gone = [false, false]


func _best(p: int) -> float:
	return _throws[p].max() if not _throws[p].is_empty() else 0.0


func _winner() -> int:
	return -1 if _best(0) == _best(1) else int(_best(1) > _best(0))


func view_for(_who: int) -> Dictionary:
	return {phase = _phase, ready_in = _left if _phase == "pripravit" else 0.0, left = _left if _phase == "toc" else 0.0,
			total = WINDUP, throw = _throw, angle = _angle.duplicate(), power = _power.duplicate(), turn = _turn.duplicate(),
			gone = _gone.duplicate(), throws = _throws.duplicate(true), best = [_best(0), _best(1)], rise = _rise.duplicate(),
			flight = clampf((FLIGHT + LOOK_SECONDS - _left) / FLIGHT, 0.0, 1.0) if _phase == "let" else (1.0 if _phase == "konec" else 0.0)}


func result() -> Dictionary:
	return {winner = _winner()} if _phase == "konec" and _left <= 0.0 else {}
