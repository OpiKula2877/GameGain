extends MinigameBot
## Bot na kladivo: roztočí ho svou rychlostí a pustí, když je kolem správného úhlu.

const Logic := preload("res://minihry/kladivo/logic.gd")

var _angle := -PI / 2.0
var _throw := -1
var _speed := 0.0
var _hold := 0.0
var _miss := 0.0


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "toc" or phone.gone[me]:
		return []
	if phone.throw != _throw:
		_throw = phone.throw
		_angle = -PI / 2.0
		_speed = Logic.FULL_SPIN * _rng.randf_range(_between(0.55, 0.85), _between(0.8, 1.05)) * (1.0 if _chance(0.5) else -1.0)
		_hold = _rng.randf_range(_between(1.4, 2.0), _between(3.0, 2.8))
		_miss = _rng.randfn() * _between(0.55, 0.16)
	_hold -= pace()
	_angle += _speed * pace()
	var off := angle_difference(Logic.rise_of(_angle, int(signf(_speed))), Logic.IDEAL + _miss)
	if _hold <= 0.0 and absf(off) < absf(_speed) * pace() * 0.6:
		return [{a = _angle, w = _speed, let = true}]
	return [{a = _angle, w = _speed, live = true}]


func pace() -> float:
	return 0.05
