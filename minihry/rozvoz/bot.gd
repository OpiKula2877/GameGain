class_name RozvozPair
extends MinigameBot
## Simulovaná dvojice na skútru, každý má vlastní postřeh. skill 0 až 1, záporný mačká naslepo.

var _late: Array[Dictionary] = []
var _wait := [0.0, 0.0]
var _error := 0.0
var _hurry := 1.0
## Hraje jen za sebe, druhý na skútru je člověk.
var _alone := false


func _init(player := 0, skill := 0.6, seed := 0) -> void:
	super(player, skill, seed * 31 + 7)


## Vstup hráče p podle toho, co dvojice viděla před chvílí. Prázdný slovník = beze změny.
func play(p: int, now: Dictionary, route: RozvozRoute, delta: float) -> Dictionary:
	if p == 0 or _alone:
		_late.append({phase = now.phase, driver = now.driver, along = now.along, side = now.side, angle = now.angle,
				speed = now.speed, cars = now.cars, holes = now.holes, walkers = now.walkers})
		if _late.size() > 1 + roundi((0.12 + 0.3 * (1.0 - maxf(0.0, _skill))) / delta):
			_late.pop_front()
	_wait[p] -= delta
	if now.phase != "jizda" or _wait[p] > 0.0:
		return {}
	var v: Dictionary = _late[0]
	if _skill < 0.0:
		_wait[p] = _rng.randf_range(0.15, 0.6)
		return {x = _rng.randf_range(-1.0, 1.0), horn = _rng.randf() < 0.2, gas = _rng.randf() < 0.6, brake = _rng.randf() < 0.25}
	_wait[p] = lerpf(0.3, 0.05, _skill) * _rng.randf_range(0.7, 1.3)
	if now.driver == p:
		if _rng.randf() < 0.2:
			_error = _rng.randfn() * 0.9 * (1.0 - _skill)
		return {x = _steer(v, route), horn = _drunk_ahead(v) and _rng.randf() < 0.15 + 0.5 * _skill}
	if _rng.randf() < 0.12:
		_hurry = 1.0 + _rng.randfn() * 0.3 * (1.0 - _skill)
	var wanted := _speed(v, route) * _hurry
	return {gas = v.speed < wanted, brake = v.speed > wanted + lerpf(2.4, 0.8, _skill)}


## Kam v ulici mířit, aby se minuly překážky.
func _lane(v: Dictionary) -> float:
	var goal := 0.0
	for c: Dictionary in v.cars:
		if c.s > v.along - 2.0 and c.s < v.along + 11.0:
			goal = -signf(c.side) * 0.9
	for h: Dictionary in v.holes:
		if h.s > v.along and h.s < v.along + 9.0 and absf(h.side - v.side) < 1.6:
			goal = h.side - 1.75 if h.side > 0.0 else h.side + 1.75
	for w: Dictionary in v.walkers:
		if not w.down and w.s > v.along and w.s < v.along + 9.0:
			goal = -1.6 if w.side + w.way * 0.8 > 0.0 else 1.6
	return goal


func _steer(v: Dictionary, route: RozvozRoute) -> float:
	var lean: float = v.angle - route.angle(v.along)
	var ahead: float = v.along + v.speed * 0.25
	var need: float = route.bend(ahead) * v.speed
	var goal := clampf((_lane(v) + _error - v.side) * 0.22, -0.4, 0.4)
	return clampf((need + (goal - lean) * 2.3) / RozvozScooter.TURN, -1.0, 1.0)


func _drunk_ahead(v: Dictionary) -> bool:
	return v.walkers.any(func(w: Dictionary) -> bool:
		return not w.down and w.scared <= 0.0 and w.s > v.along and w.s < v.along + 15.0)


func _speed(v: Dictionary, route: RozvozRoute) -> float:
	for i in 5:
		if absf(route.bend(v.along + i * 1.7)) > 0.09:
			return 8.6
	for h: Dictionary in v.holes + v.walkers:
		if h.s > v.along and h.s < v.along + 5.0 and absf(h.side - v.side) < 1.3:
			return 5.5
	return 12.0


## Pro hru jednoho: jen vlastní polovina skútru.
func act(_phone: Dictionary, pc: Dictionary) -> Array:
	_alone = true
	var data := play(me, pc, pc.route, pace())
	if data.is_empty():
		return []
	if data.has("x"):
		return [{x = data.x, live = true}] + ([{horn = true}] if data.horn else [])
	return [{gas = data.gas, brake = data.brake}]


func pace() -> float:
	return 0.05
