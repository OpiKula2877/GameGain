extends MinigameBot
## Bot na holubí nálet: vybere si cíl, letí nad místo, kde cíl bude, a shazuje ve směru letu.

const Logic := preload("res://minihry/nalet/logic.gd")

var _late: Array[Dictionary] = []
var _target := -1
var _error := Vector2.ZERO
var _rest := 0.0


func act(phone: Dictionary, pc: Dictionary) -> Array:
	if pc.phase != "hra":
		_late.clear()
		return [_live(Vector2.ZERO)]
	_rest -= pace()
	# Cíle ve hře žijí dál, proto si pamatuje jejich tehdejší místa.
	_late.append({targets = pc.targets.duplicate(true)})
	if _late.size() > 1 + roundi((1.0 - _skill) * 3.0):
		_late.pop_front()
	var at: Vector2 = pc.birds[me]
	var target := _choose(_late[0].targets, at)
	if target.is_empty():
		return [_live(-at.normalized() * 0.5)]
	if target.id != _target:
		_target = target.id
		_error = Vector2(_rng.randfn(), _rng.randfn()) * _between(0.75, 0.15)
	var delay := (_late.size() - 1) * pace()
	var spot: Vector2 = target.at + target.move * (Logic.FLIGHT + delay * _skill) + _error
	var lands: Vector2 = at + pc.speed[me] * Logic.FLIGHT
	var out: Array = [_live(((spot - lands) * 0.9).limit_length(1.0))]
	if phone.load >= 1 and _rest <= 0.0 and lands.distance_to(spot) < Logic.KINDS[target.kind][1] * _between(0.9, 0.7):
		_rest = _between(0.9, 0.35)
		out.append({drop = true})
	return out


func _choose(targets: Array, at: Vector2) -> Dictionary:
	var best := {}
	var most := -INF
	for t: Dictionary in targets:
		var soon: Vector2 = t.at + t.move * 0.8
		if t.dirty >= 0 or absf(soon.x) > Logic.HALF.x:
			continue
		var worth: float = Logic.KINDS[t.kind][0] * 1.6 - at.distance_to(soon) * 0.8 + (1.5 if t.id == _target else 0.0)
		if worth > most:
			most = worth
			best = t
	return best
