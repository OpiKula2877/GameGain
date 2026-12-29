extends RefCounted
## Stádo na louce. Krávy se courají, nové přicházejí po zrcadlových dvojicích, takže mají oba
## stejně daleko. Vykrmená chodí jen prostředkem a platí za dvě.

const MOST := 4
const PAIR_EVERY := 3.0
const FAT_FIRST := 8.0
const FAT_EVERY := 13.0
const WALK := 0.45
## Jak daleko do stran se pasou, ať nestojí nikomu u přistávací plochy.
const REACH := Vector2(3.7, 3.2)
## Vyklepnutá kráva chvíli leží a paprsek ji nechytí.
const DOWN := 0.9

## Číslo krávy → {pos, fat, holder, way, down, …}. holder je loď, která ji právě zvedá, nebo −1.
var cows := {}
## Nové krávy nechodí.
var closed := false
var _rng: RandomNumberGenerator
var _next := 0
var _pair_in := PAIR_EVERY
var _fat_in := FAT_FIRST


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng
	for row in 2:
		var at := Vector2(_rng.randf_range(0.9, REACH.x), (row * 2 - 1) * 1.7 + _rng.randf_range(-0.8, 0.8))
		add(at, false)
		add(Vector2(-at.x, at.y), false)


func add(at: Vector2, fat: bool) -> int:
	_next += 1
	cows[_next] = {pos = at, fat = fat, holder = -1, way = Vector2.ZERO, down = 0.0, goal = at, pause = _rng.randf_range(1.6, 4.0)}
	return _next


## Kráva vypadla z lodi.
func drop(at: Vector2, fat: bool, field: Vector2) -> void:
	var edge := field / 2.0 - Vector2.ONE * 0.4
	cows[add(at.clamp(-edge, edge), fat)].down = DOWN


func tick(delta: float) -> void:
	for id: int in cows:
		_stroll(cows[id], delta)
	if closed:
		return
	_pair_in -= delta
	if _pair_in <= 0.0:
		_pair_in = PAIR_EVERY
		if cows.values().filter(func(c: Dictionary) -> bool: return not c.fat).size() <= MOST - 2:
			var x := _rng.randf_range(0.8, REACH.x)
			var y := 4.2 if _rng.randf() < 0.5 else -4.2
			var inside := _rng.randf_range(0.4, 2.6) * signf(y)
			for side in [-1.0, 1.0]:
				_arrive(Vector2(x * side, y), Vector2(x * side, inside), false)
	_fat_in -= delta
	if _fat_in <= 0.0:
		_fat_in = FAT_EVERY
		if not cows.values().any(func(c: Dictionary) -> bool: return c.fat):
			_arrive(Vector2(0, -4.2), Vector2(0, _rng.randf_range(-1.8, 1.8)), true)


func _arrive(from: Vector2, to: Vector2, fat: bool) -> void:
	var c: Dictionary = cows[add(from, fat)]
	c.goal = to
	c.pause = 0.0


func _stroll(c: Dictionary, delta: float) -> void:
	c.way = Vector2.ZERO
	c.down = maxf(0.0, c.down - delta)
	if c.holder >= 0 or c.down > 0.0:
		return
	c.pause -= delta
	if c.pause > 0.0:
		return
	var left: Vector2 = c.goal - c.pos
	if left.length() < 0.1:
		c.pause = _rng.randf_range(1.0, 3.5)
		c.goal = (c.pos + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.5, 1.6)).clamp(-REACH, REACH)
		if c.fat:
			c.goal.x = 0.0
		return
	# Nově příchozí spěchá, na louce už se jen courá.
	c.way = left.normalized() * WALK * (2.6 if absf(c.pos.y) > REACH.y else 1.0)
	c.pos += c.way * delta
