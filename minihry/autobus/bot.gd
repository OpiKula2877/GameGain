extends MinigameBot
## Bot v autobuse: přečte tabuli, chvíli mu to dojde a švihne. Začátečník je pomalý a občas si splete strany.

const Logic := preload("res://minihry/autobus/logic.gd")

var _n := 0
var _seen := 0.0
var _needs := 0.0
var _way := ""


func pace() -> float:
	return 0.03


func act(_phone: Dictionary, pc: Dictionary) -> Array:
	if pc.phase != "hra" or pc.state == "klid":
		return []
	if pc.n != _n:
		_n = pc.n
		_seen = 0.0
		_needs = maxf(0.2, _between(0.62, 0.36) + _rng.randfn() * _between(0.17, 0.08))
		_way = Logic.RIGHT_WAY[pc.kind]
		if _chance(_between(0.13, 0.02)):
			_way = ["vlevo", "vpravo", "nahoru", "dolu"][_rng.randi() % 4]
	_seen += pace()
	if _way == "" or _seen < _needs:
		return []
	var way := _way
	_way = ""
	return [{way = way}]
