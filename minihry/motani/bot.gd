extends MinigameBot
## Bot na motání: sype tam, kde ještě chybí, křivku objede po svém a na jazyk si chvilku počká.

const Logic := preload("res://minihry/motani/logic.gd")

var _aim := 0.5
var _aim_left := 0.0
var _at := 0.0
var _miss := -1.0
var _ms := 0.0
var _seconds := 0.0


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase == "porota" or phone.rest[me] > 0.0:
		return []
	match phone.step[me]:
		0:
			return _pour(phone)
		1:
			return _trace() if phone.phase == "prace" else []
		2:
			return _lick() if _thought("lepi", 0.5, _between(2.0, 1.0)) else []
	return []


func _pour(phone: Dictionary) -> Array:
	_aim_left -= pace()
	if _aim_left > 0.0:
		return []
	_aim_left = _between(1.1, 0.3)
	var lacking := -INF
	for i in Logic.COLUMNS:
		var gap: float = Logic.target(i) - phone.fill[me][i]
		if gap > lacking:
			lacking = gap
			_aim = (i + 0.5) / Logic.COLUMNS
	var x := clampf(_aim + _rng.randfn() * _between(0.13, 0.02), 0.0, 1.0)
	return [{tilt = x * 2.0 - 1.0, live = true}]


func _trace() -> Array:
	if _miss < 0.0:
		_miss = maxf(0.008, _between(0.055, 0.02) + _rng.randfn() * 0.008)
		_seconds = _between(8.0, 3.8) * _rng.randf_range(0.85, 1.15)
		return []
	_at = minf(1.0, _at + pace() / _seconds)
	_ms += pace() * 1000.0
	return [{roll = [_at, _miss, _ms], live = _at < 1.0}]


func _lick() -> Array:
	return [{seal = [1.0, maxf(0.004, _between(0.04, 0.014) + _rng.randfn() * 0.008), _between(1500.0, 700.0) * _rng.randf_range(0.8, 1.2)]}]
