extends Minigame
## Betonový pinec. Prst posouvá pálku napříč stolem, míček se odráží sám. Kam letí, řekne místo na
## pálce, a pohyb pálky při úderu mu dá faleš, tedy ho v druhé půlce letu stočí.
##
## Osa x vede po délce stolu (hráč 0 vlevo), osa y napříč, záporné y je dál od kamery.
## Vstup: {y = 0 až 1 místo pálky, nula je vzdálený okraj, v = rychlost prstu v šířkách stolu za sekundu,
## at = opsaný čas now z pohledu a k němu, co od té doby uběhlo na telefonu, v milisekundách}.
## Rychlost měří telefon, takže ji nezkreslí, jak pravidelně chodí zprávy. Z at logika zná zpoždění sítě
## a pálce hráče s pomalejší Wi-Fi dá o stejnou chvíli víc času, takže spojení o bodech nerozhoduje.
## Pohled: phase ("pripravit", "podani", "vymena", "bod", "ukaz", "konec"), ready_in, left, scores, need,
## last, server, hits (údery hráčů), over, deciding. Telefon navíc y (svoje místo pálky) a now.
## PC navíc paddles, rally (údery ve výměně) a ball {at, from, aim, bend, t, flight, grace, owner}.
## t je let od 0 do 1, víc znamená, že míček proletěl kolem pálky.

const NEED := 5
const SECONDS := 48.0
const READY := 3.0
const SERVE := 1.0
const POINT := 1.3
const SHOW := 2.8
## Rozehraná výměna se po konci času dohraje, ale ne donekonečna.
const EXTRA := 8.0

## Půlka stolu a kde stojí pálky.
const HALF := Vector2(3.6, 1.7)
const LINE := 3.95
## Jak daleko od středu pálky se míček ještě odrazí.
const REACH := 0.58
## Tak dlouho po příletu smí pálka dorazit, k tomu se přičte zpoždění sítě toho hráče.
const GRACE := 0.1
const MOST_LAG := 0.12
## Míček při čekání na pálku zpomalí, ať se pak nevrací skokem.
const GRACE_PACE := 0.35

const START_FLIGHT := 1.1
const FASTER := 0.93
const LEAST_FLIGHT := 0.6
## Ve dlouhé výměně zrychluje i dál, aby jednou skončila.
const LONG_RALLY := 9
const HARD_FLIGHT := 0.42

const SPREAD := 2.2
const EDGE := 1.55
const BEND := 1.5
## Rychlost prstu, která dá plnou faleš, a pod kterou je to jen třes ruky.
const FULL_SWING := 4.0
const STILL := 0.3
## Pohyb se počítá od chvíle před úderem do chvíle po něm.
const SWING_BEFORE := 0.15
const SWING_AFTER := 0.13

const PADDLE_SPEED := 11.0
const FOLLOW := 24.0
const STEP := 1.0 / 60.0

var phase := "pripravit"

var _time := 0.0
var _lag: Array[float] = [0.05, 0.05]
var _left := READY
var _clock := SECONDS
var _extra := 0.0
var _deciding := false
var _over := false
var _scores: Array[int] = [0, 0]
var _hits: Array[int] = [0, 0]
var _last := -1
var _server := 0
var _rally := 0
var _goal: Array[float] = [0.0, 0.0]
var _paddle: Array[float] = [0.0, 0.0]
## Poslední rychlosti prstu jako [rychlost, stáří].
var _swings: Array[Array] = [[], []]
var _ball := {}
## Čas od posledního úderu a rychlost, která mu dala faleš.
var _since_hit := INF
var _swing := 0.0


func info() -> Dictionary:
	return {id = "pinec", title = "Betonový pinec", kind = "duel", controls = ["posuvnik"],
			rules = "Posouvej pálku prstem. Švih při úderu dá míčku faleš. Hraje se na pět bodů."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_server = rng.randi() % 2
	_hold_ball()


## Strana hráče: −1 vlevo, 1 vpravo.
static func side(player: int) -> float:
	return -1.0 if player == 0 else 1.0


static func to_finger(y: float) -> float:
	return y / (HALF.y * 2.0) + 0.5


static func to_table(finger: float) -> float:
	return (clampf(finger, 0.0, 1.0) - 0.5) * HALF.y * 2.0


## Kde míček protne čáru příjemce.
static func arrival(ball: Dictionary) -> float:
	return ball.aim + ball.bend


## Místo míčku nad stolem. Faleš roste s druhou mocninou, první chvíli letu tedy není vidět.
static func place(ball: Dictionary) -> Vector2:
	var k: float = ball.t
	var wait: float = ball.grace / ball.flight
	if k > 1.0:
		k = 1.0 + (k - 1.0) * GRACE_PACE if k < 1.0 + wait else k - wait * (1.0 - GRACE_PACE)
	var far := -signf(ball.from.x) * LINE
	return Vector2(lerpf(ball.from.x, far, k), lerpf(ball.from.y, ball.aim, k) + ball.bend * k * k)


## Kolik sekund po příletu ještě pálka hráče smí dorazit.
func _grace(player: int) -> float:
	return GRACE + _lag[player]


func handle_input(player: int, data: Dictionary) -> void:
	if data.has("at"):
		var there_and_back := _time - number(data, "at", _time * 1000.0) / 1000.0
		_lag[player] = lerpf(_lag[player], clampf(there_and_back / 2.0, 0.0, MOST_LAG), 0.15)
	if data.has("y"):
		_goal[player] = to_table(number(data, "y", to_finger(_goal[player])))
	if not data.has("v"):
		return
	var v := clampf(number(data, "v", 0.0), -FULL_SWING, FULL_SWING)
	_swings[player].append([v, 0.0])
	if _swings[player].size() > 8:
		_swings[player].pop_front()
	if phase == "vymena" and _ball.owner == player and _since_hit <= SWING_AFTER and absf(v) > absf(_swing):
		_bend(v)


func tick(delta: float) -> void:
	while delta > 0.0 and phase != "konec":
		_advance(minf(delta, STEP))
		delta -= STEP


func _advance(delta: float) -> void:
	_time += delta
	_move_paddles(delta)
	if phase in ["podani", "vymena", "bod"]:
		_clock = maxf(0.0, _clock - delta)
		_extra += delta if _clock <= 0.0 else 0.0
	if phase == "vymena":
		_fly(delta)
		return
	_left -= delta
	match phase:
		"podani":
			_ball.from = Vector2(side(_server) * LINE, _paddle[_server])
			_ball.aim = _paddle[_server]
			if _left <= 0.0:
				_serve()
		"bod":
			_ball.t += delta / _ball.flight
			if _left <= 0.0:
				_next()
		"pripravit":
			if _left <= 0.0:
				_start_serve()
		"ukaz":
			if _left <= 0.0:
				phase = "konec"


func _move_paddles(delta: float) -> void:
	for p in 2:
		var step := (_goal[p] - _paddle[p]) * (1.0 - exp(-FOLLOW * delta))
		_paddle[p] += clampf(step, -PADDLE_SPEED * delta, PADDLE_SPEED * delta)
		for s: Array in _swings[p]:
			s[1] += delta
		_swings[p] = _swings[p].filter(func(s: Array) -> bool: return s[1] <= SWING_BEFORE)


# --- Výměna ---

func _hold_ball() -> void:
	var at := Vector2(side(_server) * LINE, _paddle[_server])
	_ball = {from = at, aim = at.y, bend = 0.0, t = 0.0, flight = START_FLIGHT, owner = _server,
			grace = _grace(1 - _server)}


func _start_serve() -> void:
	phase = "podani"
	_left = SERVE
	_rally = 0
	_last = -1
	_hold_ball()


func _serve() -> void:
	phase = "vymena"
	_hits[_server] += 1
	_launch(_server, Vector2(side(_server) * LINE, _paddle[_server]), _paddle[_server], _strongest(_server))


## Míček vyletí od hráče k soupeři.
func _launch(player: int, from: Vector2, aim: float, swing: float) -> void:
	var flight := maxf(LEAST_FLIGHT, START_FLIGHT * pow(FASTER, _rally))
	if _rally > LONG_RALLY:
		flight = maxf(HARD_FLIGHT, LEAST_FLIGHT - 0.02 * (_rally - LONG_RALLY))
	_ball = {from = from, aim = clampf(aim, -EDGE, EDGE), bend = 0.0, t = 0.0, flight = flight, owner = player,
			grace = _grace(1 - player)}
	_since_hit = 0.0
	_bend(swing)


func _bend(swing: float) -> void:
	_swing = swing
	var power := swing / FULL_SWING * BEND if absf(swing) > STILL else 0.0
	_ball.bend = clampf(_ball.aim + power, -EDGE, EDGE) - _ball.aim


func _strongest(player: int) -> float:
	var best := 0.0
	for s: Array in _swings[player]:
		if absf(s[0]) > absf(best):
			best = s[0]
	return best


func _fly(delta: float) -> void:
	_since_hit += delta
	_ball.t += delta / _ball.flight
	if _extra > EXTRA:
		_finish()
		return
	if _ball.t < 1.0:
		return
	var p: int = 1 - _ball.owner
	var at := place(_ball)
	var off := (at.y - _paddle[p]) / (REACH * (1.0 + handicap[p]))
	if absf(off) <= 1.0:
		_hits[p] += 1
		_rally += 1
		_launch(p, at, at.y + off * SPREAD, _strongest(p))
	elif (_ball.t - 1.0) * _ball.flight > _ball.grace:
		_point(1 - p)


func _point(player: int) -> void:
	phase = "bod"
	_left = POINT
	_last = player
	_scores[player] += 1
	_server = 1 - player


func _next() -> void:
	if _scores.max() >= NEED or _clock <= 0.0 and (_deciding or _scores[0] != _scores[1]):
		_finish()
		return
	_deciding = _clock <= 0.0
	_extra = 0.0
	_start_serve()


func _finish() -> void:
	_over = true
	phase = "ukaz"
	_left = SHOW


# --- Pohledy ---

func view_for(who: int) -> Dictionary:
	var v := {phase = phase, ready_in = maxf(0.0, _left) if phase == "pripravit" else 0.0, left = _clock,
			scores = _scores.duplicate(), need = NEED, last = _last, server = _server, hits = _hits.duplicate(),
			over = _over, deciding = _deciding}
	if who != PC:
		v.y = to_finger(_goal[who])
		v.now = roundi(_time * 1000.0)
		return v
	v.merge({paddles = _paddle.duplicate(), rally = _rally, ball = _ball.merged({at = place(_ball)})})
	return v


func result() -> Dictionary:
	if phase != "konec":
		return {}
	return {winner = -1 if _scores[0] == _scores[1] else (0 if _scores[0] > _scores[1] else 1)}
