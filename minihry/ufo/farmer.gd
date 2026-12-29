extends RefCounted
## Sedlák s vidlemi. Nikomu nestraní: jde po lodi, která je nízko, tedy svítí paprskem nebo nese krávu.
## Než píchne, napřáhne se.

const WALK := 1.25
const REACH := 1.25
const WINDUP := 0.6
const REST := 2.6

var pos := Vector2(0, 2.6)
var way := Vector2.ZERO
var facing := Vector2.DOWN
var windup := 0.0
## Po bodnutí si chvíli odfrkne.
var rest := 0.0
var asleep := false
var _winding := false
var _goal := Vector2(0, 2.6)
var _rng: RandomNumberGenerator


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng


## low = polohy nízkých lodí podle hráče. Vrátí hráče, které právě píchl.
func tick(delta: float, low: Dictionary) -> Array[int]:
	var out: Array[int] = []
	way = Vector2.ZERO
	if asleep:
		return out
	rest = maxf(0.0, rest - delta)
	if _winding:
		windup += delta
		if windup >= WINDUP:
			_winding = false
			windup = 0.0
			rest = REST
			for p: int in low:
				if pos.distance_to(low[p]) < REACH:
					out.append(p)
		return out
	var target := _nearest(low)
	if rest <= 0.0 and low.has(target):
		facing = (low[target] - pos).normalized() if pos.distance_to(low[target]) > 0.05 else facing
		if pos.distance_to(low[target]) < REACH * 0.85:
			_winding = true
			return out
		_step(low[target], 1.0, delta)
	else:
		if pos.distance_to(_goal) < 0.15:
			_goal = Vector2(_rng.randf_range(-1.6, 1.6), _rng.randf_range(-2.4, 2.8))
		_step(_goal, 0.5, delta)
	return out


func _step(to: Vector2, pace: float, delta: float) -> void:
	way = (to - pos).normalized() * WALK * pace
	facing = way.normalized()
	pos += (way * delta).limit_length(pos.distance_to(to))


## Bližší nízká loď, při shodě rozhodne náhoda.
func _nearest(low: Dictionary) -> int:
	if low.size() < 2:
		return -1 if low.is_empty() else low.keys()[0]
	var gap := pos.distance_to(low[0]) - pos.distance_to(low[1])
	if absf(gap) < 0.01:
		return _rng.randi() % 2
	return 0 if gap < 0.0 else 1
