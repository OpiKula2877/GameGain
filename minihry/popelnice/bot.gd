extends MinigameBot
## Bot na popelnice: z toho, jak kontejner popojel, odhadne, kde bude, a hodí tam pytel.

const Logic := preload("res://minihry/popelnice/logic.gd")

var _seen: Array[Vector2] = []
var _throws := 0


func act(phone: Dictionary, pc: Dictionary) -> Array:
	_seen.append(pc.bin)
	if _seen.size() > 5:
		_seen.pop_front()
	if phone.over or phone.ready_in > 0.0 or phone.reload[me] > 0.0 or _seen.size() < 5:
		return []
	if not _thought(phone.throws[me], _between(0.9, 0.25), _between(1.8, 0.6)):
		return []
	var speed := (_seen[-1] - _seen[0]) / (pace() * (_seen.size() - 1))
	var goal := _seen[-1] + speed * Logic.FLIGHT * _between(0.6, 1.0)
	goal += Vector2(_rng.randfn(), _rng.randfn()) * _between(1.7, 0.75)
	var flick := (goal - Vector2(Logic.BALCONY[me], 0)) / Logic.REACH
	return [{x = flick.x, y = -maxf(0.45, flick.y)}]
