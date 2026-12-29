extends Minigame
## Kapr ve vaně: po záběru rychle klepnout a pak držením udržet napětí vlasce v zelené zóně.
##
## Vstup: {hold = bool}. Zásek je nový stisk po záběru a telefon k němu přidá bite (číslo záběru, který
## bylo vidět) a ms (jak dlouho už svítil). Kdo klepe naslepo, kapra odplaší.
## Pohled: ready_in, left, state ("ceka" | "zabral" | "boj" | "prasklo"), tension (0 až 1, v 1 vlasec
## praskne), pulled (0 až 1, kolik je vytaženo), force (jak kapr zrovna táhne, 0 až 1), over,
## bite (kolik bylo záběrů), snaps, scares, hold, bonus (0 až 1, jak rychlý byl poslední zásek).
## Zelená zóna je od GREEN_LOW do GREEN_HIGH.

const READY := 1.5
const SECONDS := 40.0
const SHOW_SECONDS := 2.8
const BITE := 1.2
const GREEN_LOW := 0.42
const GREEN_HIGH := 0.74
## Za jak dlouho v zelené zóně je kapr venku.
const PULL_SECONDS := 13.0
const SNAP_LOSS := 0.25
const SNAP_SECONDS := 1.4
## Náskok za bleskový zásek.
const HOOK_BONUS := 0.12
## Klepnutí, které letělo po síti, se uzná ještě chvilku po záběru.
const LATE := 0.3
const SCARE := 0.9

var _time := -READY
var _state: Array[String] = ["ceka", "ceka"]
var _timer: Array[float] = [0.0, 0.0]
var _hold: Array[bool] = [false, false]
var _tension: Array[float] = [0.0, 0.0]
var _pulled: Array[float] = [0.0, 0.0]
var _bites: Array[int] = [0, 0]
var _missed: Array[float] = [INF, INF]
var _snaps: Array[int] = [0, 0]
var _scares: Array[int] = [0, 0]
var _bonus: Array[float] = [0.0, 0.0]
## Kapři táhnou oba stejně, rozhoduje jen ruka.
var _force := 0.4
var _force_to := 0.4
var _force_in := 0.0
var _over := -1.0


func info() -> Dictionary:
	return {id = "kapr", title = "Kapr ve vaně", kind = "duel", controls = ["podrzeni"],
			rules = "Po záběru rychle klepni. Pak drž a pouštěj, ať je vlasec v zelené."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	var first := rng.randf_range(1.5, 4.0)
	_timer = [first, first]


func handle_input(player: int, data: Dictionary) -> void:
	var hold: Variant = data.get("hold")
	if not hold is bool:
		return
	if hold and not _hold[player] and _time >= 0.0 and _over < 0.0:
		_strike(player, data)
	_hold[player] = hold


func _strike(p: int, data: Dictionary) -> void:
	var ms := clampf(number(data, "ms", BITE * 1000.0), 0.0, BITE * 1000.0)
	var in_time: bool = _missed[p] < LATE and data.has("ms") and ms < BITE * 1000.0 and number(data, "bite", -1.0) == _bites[p]
	if _state[p] == "zabral" or (_state[p] == "ceka" and in_time):
		_state[p] = "boj"
		_tension[p] = 0.45
		_missed[p] = INF
		_bonus[p] = 1.0 - ms / (BITE * 1000.0)
		_pulled[p] = minf(1.0, _pulled[p] + HOOK_BONUS * _bonus[p])
	elif _state[p] == "ceka" and _timer[p] < SCARE:
		_scares[p] += 1
		_timer[p] = SCARE


func tick(delta: float) -> void:
	if _over >= 0.0:
		_over += delta
		return
	_time += delta
	if _time < 0.0:
		return
	_force_in -= delta
	if _force_in <= 0.0:
		_force_in = rng.randf_range(0.7, 1.8)
		_force_to = rng.randf_range(0.05, 1.0)
	_force = move_toward(_force, _force_to, delta * 1.8)
	for p in 2:
		_fish(p, delta)
	if _time >= SECONDS or _pulled.max() >= 1.0:
		_over = 0.0


func view_for(_who: int) -> Dictionary:
	return {ready_in = maxf(0.0, -_time), left = clampf(SECONDS - _time, 0.0, SECONDS),
			state = _state.duplicate(), tension = _tension.duplicate(), pulled = _pulled.duplicate(),
			force = _force, over = _over >= 0.0, bite = _bites.duplicate(), snaps = _snaps.duplicate(),
			scares = _scares.duplicate(), hold = _hold.duplicate(), bonus = _bonus.duplicate()}


func result() -> Dictionary:
	if _over < SHOW_SECONDS:
		return {}
	return {winner = -1 if _pulled[0] == _pulled[1] else (0 if _pulled[0] > _pulled[1] else 1)}


func _fish(p: int, delta: float) -> void:
	if _state[p] == "boj":
		_fight(p, delta)
		return
	_timer[p] -= delta
	_missed[p] += delta
	if _timer[p] > 0.0:
		return
	if _state[p] == "ceka":
		_state[p] = "zabral"
		_timer[p] = BITE
		_bites[p] += 1
		_missed[p] = INF
	else:
		if _state[p] == "zabral":
			_missed[p] = 0.0
		_state[p] = "ceka"
		_timer[p] = rng.randf_range(0.8, 1.7)


## O kolik se napětí změní za sekundu. Držení napíná tím víc, čím víc kapr táhne, puštění povolí.
## Telefon tím dopočítává ručičku mezi zprávami.
static func strain(hold: bool, force: float) -> float:
	return 0.35 + 0.75 * force if hold else -0.95 + 0.5 * force


func _fight(p: int, delta: float) -> void:
	_tension[p] += delta * strain(_hold[p], _force)
	_tension[p] = maxf(0.0, _tension[p])
	if _tension[p] >= 1.0:
		_state[p] = "prasklo"
		_snaps[p] += 1
		_timer[p] = SNAP_SECONDS
		_tension[p] = 0.0
		_pulled[p] = maxf(0.0, _pulled[p] - SNAP_LOSS)
	elif _tension[p] >= GREEN_LOW and _tension[p] <= GREEN_HIGH:
		_pulled[p] = minf(1.0, _pulled[p] + delta / PULL_SECONDS * (1.0 + handicap[p]))
	elif _tension[p] < 0.12:
		_pulled[p] = maxf(0.0, _pulled[p] - delta * 0.04)
