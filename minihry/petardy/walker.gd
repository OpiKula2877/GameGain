extends RefCounted
## Chůze uličkami mřížky. Políčko má stranu 1 a střed v celých číslech. Kdo zatočí o kousek dřív
## nebo později, sklouzne za roh sám.

## O kolik smí být vedle osy uličky, aby už šel rovně dál.
const SLACK := 0.24
## Od jakého vybočení se u zdi obchází roh.
const CORNER := 0.08
const DEAD_ZONE := 0.2

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var facing := Vector2.DOWN
## Hlavní osa směru: 0 = x, 1 = y.
var _main := 0


func cell() -> Vector2i:
	return Vector2i(pos.round())


## open(políčko) říká, jestli se na něj dá vstoupit.
func walk(way: Vector2, speed: float, delta: float, open: Callable) -> void:
	vel = Vector2.ZERO
	if way.length() < DEAD_ZONE:
		return
	var before := pos
	var reach := speed * delta * minf(1.0, way.length() / 0.75)
	# Při šikmém směru se osa nepřeklápí tam a zpátky.
	if absf(way[1 - _main]) > absf(way[_main]) * 1.2:
		_main = 1 - _main
	var side := 1 - _main
	var done := _go(_main, signf(way[_main]), reach, open)
	if done < reach * 0.5:
		if absf(way[side]) > 0.35:
			_go(side, signf(way[side]), reach - done, open)
		else:
			_round_corner(signf(way[_main]), reach - done, open)
	vel = (pos - before) / delta
	facing = vel.normalized() if vel.length() > 0.1 else _step(_main, signf(way[_main]))


static func _step(axis: int, sign: float) -> Vector2:
	return Vector2(sign, 0) if axis == 0 else Vector2(0, sign)


## Posune se po ose a cestou se srovná doprostřed uličky. Vrátí, kolik ušel.
func _go(axis: int, sign: float, reach: float, open: Callable) -> float:
	var here := cell()
	if open.call(here + Vector2i(_step(axis, sign))):
		if absf(pos[1 - axis] - here[1 - axis]) > SLACK:
			pos[1 - axis] = move_toward(pos[1 - axis], here[1 - axis], reach)
			return reach
	else:
		reach = clampf((here[axis] - pos[axis]) * sign, 0.0, reach)
		if reach <= 0.0:
			return 0.0
	pos[axis] += sign * reach
	pos[1 - axis] = move_toward(pos[1 - axis], here[1 - axis], reach * 0.7)
	return reach


## Rovně je zeď, ale kousek vedle je průchod.
func _round_corner(sign: float, reach: float, open: Callable) -> void:
	var here := cell()
	var side := 1 - _main
	var off := pos[side] - here[side]
	if absf(off) < CORNER:
		return
	var beside := here + Vector2i(_step(side, signf(off)))
	if open.call(beside) and open.call(beside + Vector2i(_step(_main, sign))):
		pos[side] += signf(off) * reach
