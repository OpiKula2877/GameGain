extends MinigameBot
## Bot na sumo: drží se uprostřed gauče, tlačí soupeře ven a ráz si šetří na dobrou chvíli.

const Logic := preload("res://minihry/sumo/logic.gd")

var _late: Array[Dictionary] = []
var _wobble := Vector2.ZERO


func act(phone: Dictionary, pc: Dictionary) -> Array:
	if pc.phase != "hra":
		_late.clear()
		return [_live(Vector2.ZERO)]
	_late.append(pc)
	if _late.size() > 1 + roundi((1.0 - _skill) * 4.0):
		_late.pop_front()
	var v := _late[0]
	_wobble = _wobble.lerp(Vector2(_rng.randfn(), _rng.randfn()) * (1.0 - _skill) * 0.9, 0.35)
	var at: Vector2 = pc.pos[me]
	var foe: Vector2 = v.pos[1 - me]
	var gap := foe - at
	var edge := Logic.SEAT.x * 0.5
	# Pod soupeřem je víc gauče než pode mnou: nejdřív zpátky ke středu.
	var way := gap.normalized()
	if absf(at.x) > edge * _between(0.92, 0.7) and signf(at.x) != signf(gap.x):
		way = Vector2(-signf(at.x), clampf(-at.y, -1.0, 1.0) * 0.5)
	elif absf(at.x) > absf(foe.x) and signf(at.x) == signf(foe.x) and gap.length() < 1.6:
		way = Vector2(-signf(at.x), -signf(gap.y) * 0.8)
	way.x -= v.tilt * _between(0.1, 0.65)
	if at.y > Logic.SEAT.y * 0.28:
		way.y -= _between(0.2, 0.8)
	way = (way + _wobble).limit_length(1.0)
	var out: Array = [_live(way)]
	var outward := gap.x * signf(foe.x) > 0.2 or absf(at.x) < absf(foe.x)
	if phone.charge[me] >= 1.0 and gap.length() < 2.2 and outward and pc.facing[me].dot(gap.normalized()) > 0.8 \
			and _chance(_between(0.1, 0.45)):
		out.append({ram = true})
	return out
