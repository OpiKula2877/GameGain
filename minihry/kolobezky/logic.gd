extends Minigame
## Koloběžky: oba jedou stejnou noční ulicí o 3 pruzích. Kdo je po 35 s dál, vyhrává.
##
## Vstup: {move = "vlevo" | "vpravo" | "nahoru"}.
## Pohled: ready_in, left, pos (metry), lane (0 až 2), air (zbytek skoku v s), speed, crash a boost
## (zbytek v s), falls a cans (kolikrát kdo spadl a kolik sebral plechovek), over. PC má navíc hit (do čeho
## kdo narazil naposled), rows [{at, lanes = 3× "" | druh}] a taken (sebrané plechovky,
## pro každého hráče slovník číslo řady → true).

const READY := 3.0
const SECONDS := 35.0
const SHOW_SECONDS := 2.6
const JUMP := 0.7
const CRASH := 1.0
const BOOST := 1.6
const START_SPEED := 9.0
const END_SPEED := 15.0
const JUMPABLE: Array[String] = ["kanal", "pes"]
## O kolik se smí lišit dojezd, aby to ještě byla remíza.
const EVEN := 0.5

var _rows: Array[Dictionary] = []
var _taken: Array[Dictionary] = [{}, {}]
## Další řada, ke které hráč teprve dojede.
var _next: Array[int] = [0, 0]
var _time := -READY
var _pos: Array[float] = [0.0, 0.0]
var _lane: Array[int] = [1, 1]
var _air: Array[float] = [0.0, 0.0]
var _speed: Array[float] = [0.0, 0.0]
var _crash: Array[float] = [0.0, 0.0]
var _boost: Array[float] = [0.0, 0.0]
var _falls: Array[int] = [0, 0]
var _cans: Array[int] = [0, 0]
var _hit: Array[String] = ["", ""]
var _over := -1.0


func info() -> Dictionary:
	return {id = "kolobezky", title = "Koloběžky", kind = "duel", controls = ["svih"],
			rules = "Švihem měň pruh, švihem nahoru skoč. Kdo dojede dál, vyhrává."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	var at := 24.0
	var safe := 1
	while at < SECONDS * (END_SPEED + 6.0):
		safe = clampi(safe + rng.randi_range(-1, 1), 0, 2)
		_rows.append({at = at, lanes = _row(safe, at)})
		at += rng.randf_range(10.0, 14.0) + at * 0.008


func handle_input(player: int, data: Dictionary) -> void:
	if _time < 0.0 or _over >= 0.0 or _crash[player] > 0.0:
		return
	match data.get("move"):
		"vlevo":
			_lane[player] = maxi(0, _lane[player] - 1)
		"vpravo":
			_lane[player] = mini(2, _lane[player] + 1)
		"nahoru":
			if _air[player] <= 0.0:
				_air[player] = JUMP


func tick(delta: float) -> void:
	if _over >= 0.0:
		_over += delta
		return
	_time += delta
	if _time < 0.0:
		return
	for p in 2:
		_ride(p, delta)
	if _time >= SECONDS:
		_over = 0.0


func view_for(who: int) -> Dictionary:
	var v := {ready_in = maxf(0.0, -_time), left = clampf(SECONDS - _time, 0.0, SECONDS),
			pos = _pos.duplicate(), lane = _lane.duplicate(), air = _air.duplicate(), speed = _speed.duplicate(),
			crash = _crash.duplicate(), boost = _boost.duplicate(),
			falls = _falls.duplicate(), cans = _cans.duplicate(), over = _over >= 0.0}
	if who == PC:
		v.rows = _rows
		v.taken = _taken
		v.hit = _hit.duplicate()
	return v


func result() -> Dictionary:
	if _over < SHOW_SECONDS:
		return {}
	return {winner = -1 if absf(_pos[0] - _pos[1]) < EVEN else (0 if _pos[0] > _pos[1] else 1)}


## Pruh safe jde vždy projet, nanejvýš skokem.
func _row(safe: int, at: float) -> Array[String]:
	var out: Array[String] = ["", "", ""]
	var crowded := clampf(0.45 + at / 600.0, 0.0, 0.9)
	for lane in 3:
		if lane == safe:
			var roll := rng.randf()
			if roll < 0.35:
				out[lane] = JUMPABLE[rng.randi() % JUMPABLE.size()]
			elif roll < 0.55:
				out[lane] = "plechovka"
		elif rng.randf() < crowded:
			out[lane] = "popelnice" if rng.randf() < 0.6 else JUMPABLE[rng.randi() % JUMPABLE.size()]
	return out


func _ride(p: int, delta: float) -> void:
	_air[p] = maxf(0.0, _air[p] - delta)
	_boost[p] = maxf(0.0, _boost[p] - delta)
	if _crash[p] > 0.0:
		_crash[p] = maxf(0.0, _crash[p] - delta)
		_speed[p] = 0.0
		return
	_speed[p] = move_toward(_speed[p], _speed_limit(p), delta * 14.0)
	_pos[p] += _speed[p] * delta
	while _next[p] < _rows.size() and _rows[_next[p]].at <= _pos[p]:
		_meet(p, _next[p])
		_next[p] += 1


func _meet(p: int, row: int) -> void:
	var what: String = _rows[row].lanes[_lane[p]]
	if what == "plechovka":
		_taken[p][row] = true
		_boost[p] = BOOST
		_cans[p] += 1
	elif what == "popelnice" or (what in JUMPABLE and _air[p] <= 0.0):
		_crash[p] = CRASH * (1.0 - handicap[p] * 2.0)
		_boost[p] = 0.0
		_air[p] = 0.0
		_falls[p] += 1
		_hit[p] = what


func _speed_limit(p: int) -> float:
	var top := lerpf(START_SPEED, END_SPEED, clampf(_time / SECONDS, 0.0, 1.0))
	return top + (4.0 if _boost[p] > 0.0 else 0.0)
