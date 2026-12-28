extends Minigame
## Popelnice: z balkonů se hází pytle do kontejneru, který jezdí po dvoře.
##
## Vstup: {x, y} švih v tisících bodů za sekundu, nahoru je záporné y.
## Pohled: ready_in, left, scores, double (posledních 8 s platí dvojnásob), reload (za kolik sekund bude
## další pytel), throws a hits (kolikrát kdo hodil a trefil), over. PC má navíc bin
## (místo kontejneru: x do stran, y od domu) a bags [{id, owner, to, t, hit}]. t od 0 do 1 je let,
## potom pytel chvíli leží.

const READY := 3.0
const SECONDS := 30.0
const SHOW_SECONDS := 2.6
const DOUBLE_SECONDS := 8.0
const BALCONY: Array[float] = [-3.0, 3.0]
## Kolik metrů doletí pytel na jednotku švihu.
const REACH := 4.0
const FAR := 18.0
const FLIGHT := 0.9
const RELOAD := 0.55
const RADIUS := 1.3
const LIE_SECONDS := 1.5

var _time := -READY
var _scores: Array[int] = [0, 0]
var _reload: Array[float] = [0.0, 0.0]
var _throws: Array[int] = [0, 0]
var _hits: Array[int] = [0, 0]
var _bags: Array[Dictionary] = []
var _next_id := 0
## Rychlosti a posuny vln, ze kterých se skládá jízda kontejneru.
var _waves: Array[float] = []
var _over := -1.0


func info() -> Dictionary:
	return {id = "popelnice", title = "Popelnice", kind = "duel", controls = ["svih"],
			rules = "Švihni pytel do kontejneru. Rychlejší švih letí dál. Na konci platí zásah dvakrát."}


func setup(ctx: Dictionary) -> void:
	super(ctx)
	_waves = [rng.randf_range(0.55, 0.75), rng.randf() * TAU, rng.randf_range(0.35, 0.5), rng.randf() * TAU]


func handle_input(player: int, data: Dictionary) -> void:
	var flick := Vector2(number(data, "x", 0.0), -number(data, "y", 0.0))
	if _time < 0.0 or _over >= 0.0 or _reload[player] > 0.0 or flick.y < 0.4:
		return
	_reload[player] = RELOAD
	_next_id += 1
	_throws[player] += 1
	var to := Vector2(BALCONY[player], 0) + flick * REACH
	_bags.append({id = _next_id, owner = player, to = to.clamp(Vector2(-FAR, 1), Vector2(FAR, FAR)),
			t = 0.0, hit = false})


func tick(delta: float) -> void:
	if _over >= 0.0:
		_over += delta
		return
	_time += delta
	for p in 2:
		_reload[p] = maxf(0.0, _reload[p] - delta)
	for b in _bags:
		var flying: bool = b.t < 1.0
		b.t += delta / FLIGHT
		if flying and b.t >= 1.0 and b.to.distance_to(_bin_at(_time)) <= RADIUS * (1.0 + handicap[b.owner]):
			b.hit = true
			_hits[b.owner] += 1
			_scores[b.owner] += 2 if _is_double() else 1
	_bags = _bags.filter(func(b: Dictionary) -> bool: return b.t < 1.0 + LIE_SECONDS / FLIGHT)
	if _time >= SECONDS:
		_over = 0.0


func view_for(who: int) -> Dictionary:
	var v := {ready_in = maxf(0.0, -_time), left = clampf(SECONDS - _time, 0.0, SECONDS),
			scores = _scores.duplicate(), double = _is_double(),
			reload = _reload.duplicate(), throws = _throws.duplicate(), hits = _hits.duplicate(), over = _over >= 0.0}
	if who == PC:
		v.merge({bin = _bin_at(minf(_time, SECONDS)), bags = _bags})
	return v


func result() -> Dictionary:
	if _over < SHOW_SECONDS:
		return {}
	return {winner = -1 if _scores[0] == _scores[1] else (0 if _scores[0] > _scores[1] else 1)}


func _is_double() -> bool:
	return _time >= SECONDS - DOUBLE_SECONDS


func _bin_at(time: float) -> Vector2:
	return Vector2(5.0 * sin(time * _waves[0] + _waves[1]), 9.0 + 3.2 * sin(time * _waves[2] + _waves[3]))
