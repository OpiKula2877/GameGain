extends MinigameBot
## Bot na kelímky: sleduje kelímek s kuličkou, při každém rychlém prohození ho může ztratit z očí.

var _cup := -1
var _swap := {}
var _round := -1
var _at := -1


func act(phone: Dictionary, pc: Dictionary) -> Array:
	match phone.phase:
		"ukaz":
			_cup = pc.ball
			_swap = {}
		"michani":
			_watch(pc)
		"volba":
			if phone.has("mine"):
				return []
			if phone.round != _round:
				_round = phone.round
				_at = pc.order.find(_cup) if _cup >= 0 else _rng.randi() % int(phone.count)
			if _thought(phone.round, _between(0.8, 0.45), _between(1.6, 0.8)):
				return [{at = _at, ms = roundi((phone.total - phone.left) * 1000.0)}]
	return []


## Ztratit se dá jen kelímek, který se zrovna hýbe.
func _watch(pc: Dictionary) -> void:
	var now := {a = pc.swap.a, b = pc.swap.b}
	if now == _swap:
		return
	_swap = now
	if _cup >= 0 and pc.order.find(_cup) in [now.a, now.b] and _chance(_between(0.045, 0.012) * (1.0 + pc.round)):
		_cup = -1


func pace() -> float:
	return 0.05
