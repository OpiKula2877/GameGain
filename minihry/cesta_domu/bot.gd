extends MinigameBot
## Bot na cestu domů: zastávky vybírá podle svého vkusu a trasu kreslí postupně jako prst.

var _round := -1
## Kudy: zastávka u hospody a zastávka u vchodu.
var _via: Array = []


func act(phone: Dictionary, _pc: Dictionary) -> Array:
	if phone.phase != "kresli" or phone.answered[me]:
		return []
	if phone.index != _round:
		_round = phone.index
		_via = [_stop(phone.stops, false), _stop(phone.stops, true)]
	if not _thought(phone.index, 1.5, 4.0):
		return []
	if phone.route.is_empty():
		return [{draw = PackedVector2Array([_paper(CestaYard.PUB)]), start = true}]
	var line := CestaRoute.new(PackedVector2Array(phone.stops.map(func(s: Dictionary) -> Vector2: return s.at)), PackedVector2Array())
	line.adopt(phone.route, false)
	var end: Vector2 = phone.route[-1]
	var goal: Vector2 = CestaYard.DOOR if line.ready() else _via[line.missing()]
	return [{draw = PackedVector2Array([_paper(end), _paper(end + (goal - end).limit_length(0.8))]), start = true}]


func _stop(stops: Array, at_door: bool) -> Vector2:
	var half := stops.filter(func(s: Dictionary) -> bool: return CestaYard.far(s.at) == at_door)
	var id := BotTaste.pick(half.map(func(s: Dictionary) -> String: return s.id), BotTaste.PLACES, _skill, _rng)
	return half.filter(func(s: Dictionary) -> bool: return s.id == id)[0].at


static func _paper(at: Vector2) -> Vector2:
	return at / (CestaYard.HALF * 2.0) + Vector2.ONE / 2.0


func tip() -> String:
	return BotTaste.PLACES_TIP
