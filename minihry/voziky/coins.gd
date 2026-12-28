class_name VozikyCoins
extends RefCounted
## Mince na parkovišti. Nové přibývají po zrcadlových dvojicích, takže je to spravedlivé.
## Občas se uprostřed objeví prasátko za pět.

const MOST := 12
const EVERY := 1.35
const PIG := 5
const PIG_FIRST := 7.0
const PIG_EVERY := 11.0
## Vysypaná mince chvíli letí a nejde sebrat.
const FLIGHT := 0.55
const RADIUS := 0.3

## Číslo mince → {pos, worth, from, fly}. fly je zbývající let, from odkud letí.
var lying := {}
## Nové mince nepřibývají.
var closed := false
var _rng: RandomNumberGenerator
var _half: Vector2
var _posts: Array[Vector2]
var _next := 0
var _in := EVERY
var _pig_in := PIG_FIRST


func _init(rng: RandomNumberGenerator, field: Vector2, posts: Array[Vector2], start: Vector2) -> void:
	_rng = rng
	_half = field / 2.0 - Vector2.ONE * 0.6
	_posts = posts
	for i in 4:
		_pair(start)


func add(at: Vector2, worth: int) -> int:
	_next += 1
	lying[_next] = {pos = at, worth = worth, from = at, fly = 0.0}
	return _next


func tick(delta: float) -> void:
	for id: int in lying:
		lying[id].fly = maxf(0.0, lying[id].fly - delta)
	if closed:
		return
	_in -= delta
	if _in <= 0.0:
		_in = EVERY
		if lying.size() <= MOST - 2:
			_pair()
	_pig_in -= delta
	if _pig_in <= 0.0:
		_pig_in = PIG_EVERY
		if not lying.values().any(func(c: Dictionary) -> bool: return c.worth == PIG):
			add(Vector2(0.0, _rng.randf_range(-2.6, 2.6)), PIG)


## Pod vozíkem na startu mince neleží.
func _pair(start := Vector2.INF) -> void:
	for attempt in 12:
		var at := Vector2(_rng.randf_range(0.8, _half.x), _rng.randf_range(-_half.y, _half.y))
		if at.distance_to(start) > 1.6 and _free(at) and _free(Vector2(-at.x, at.y)):
			add(at, 1)
			add(Vector2(-at.x, at.y), 1)
			return


func _free(at: Vector2) -> bool:
	return _posts.all(func(p: Vector2) -> bool: return p.distance_to(at) > 1.0) \
			and lying.values().all(func(c: Dictionary) -> bool: return c.pos.distance_to(at) > 0.8)


## Rozsype mince kolem místa, hlavně ve směru nárazu.
func scatter(from: Vector2, way: Vector2, count: int) -> void:
	for i in count:
		var angle := way.angle() + (i - (count - 1) / 2.0) * minf(0.7, 3.4 / count) + _rng.randf_range(-0.25, 0.25)
		var to := (from + Vector2.from_angle(angle) * _rng.randf_range(1.5, 3.0)).clamp(-_half, _half)
		for p in _posts:
			if p.distance_to(to) < 0.95:
				to = p + (to - p).normalized() * 0.95 if to != p else p + Vector2(0.95, 0)
		var c: Dictionary = lying[add(to, 1)]
		c.from = from
		c.fly = FLIGHT
