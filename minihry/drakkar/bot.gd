extends MinigameBot
## Bot na vesla: najde před lodí nejvolnější místo a zabírá, jen když tím loď netočí jinam.

const Logic := preload("res://minihry/drakkar/logic.gd")

var _goal := 0.0
var _think := 0.0
var _rest := 0.0


func pace() -> float:
	return 0.06


func act(_phone: Dictionary, pc: Dictionary) -> Array:
	if pc.phase != "plavba":
		return []
	_think -= pace()
	_rest -= pace()
	if _think <= 0.0:
		_think = _between(0.7, 0.2)
		_goal = _open_place(pc) + _rng.randf_range(-1.0, 1.0) * _between(1.2, 0.1)
	if _rest > 0.0:
		return []
	var want := clampf((_goal - pc.x) * 0.28, -0.6, 0.6)
	var off: float = want - pc.heading
	# Levý bok točí doprava, pravý doleva.
	var helps := off if me == 0 else -off
	if helps < -0.07:
		return []
	_rest = _between(0.75, 0.46) + _rng.randf() * 0.06
	return [{row = true}]


## Místo napříč řekou s největším odstupem od všeho, co je kus před přídí.
func _open_place(pc: Dictionary) -> float:
	var things: Array[Vector3] = []
	for floe: Dictionary in pc.floes:
		if not floe.hit:
			things.append(Vector3(floe.x, floe.s, floe.r))
	for snake: Dictionary in pc.snakes:
		for leg in Logic.legs(snake.shift):
			things.append(Vector3(leg, snake.s, 0.45))
	var best := 0.0
	var most := -INF
	for k in range(-9, 10):
		var place := k * 0.5
		var worth: float = -0.12 * absf(place - pc.x)
		for thing in things:
			var ahead: float = thing.y - pc.s
			if ahead < -1.0 or ahead > 11.0:
				continue
			var gap := absf(thing.x - place) - thing.z - 0.6
			worth += minf(gap - 0.7, 0.0) * (3.0 if ahead < 6.5 else 1.0)
		if worth > most:
			most = worth
			best = place
	return best
