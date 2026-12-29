extends MinigameBot
## Bot na koloběžky: kouká na další řadu, vybere si pruh a přes kanál nebo psa skočí.

const Logic := preload("res://minihry/kolobezky/logic.gd")

var _row := -1
var _lane := 1
var _blind := false


func act(_phone: Dictionary, pc: Dictionary) -> Array:
	if pc.ready_in > 0.0 or pc.over or pc.crash[me] > 0.0:
		return []
	var at: float = pc.pos[me]
	var next := -1
	for i: int in pc.rows.size():
		if pc.rows[i].at > at + 0.2:
			next = i
			break
	if next < 0:
		return []
	var time: float = (pc.rows[next].at - at) / maxf(4.0, pc.speed[me])
	if next != _row:
		_row = next
		_lane = _choose(pc.rows, next, pc.lane[me])
		# Občas si překážky všimne pozdě nebo vůbec.
		_blind = _chance(_between(0.2, 0.03))
	if _blind or time > _between(0.62, 0.95):
		return []
	if pc.lane[me] != _lane:
		return [{move = "vlevo" if _lane < pc.lane[me] else "vpravo"}]
	if pc.rows[next].lanes[_lane] in Logic.JUMPABLE and pc.air[me] <= 0.0 and time < 0.45:
		return [{move = "nahoru"}]
	return []


func _choose(rows: Array, next: int, from: int) -> int:
	var best := from
	var most := -INF
	for lane in 3:
		var worth: float = {"plechovka": 2.0, "": 0.0, "popelnice": -9.0}.get(rows[next].lanes[lane], -0.8) - absi(lane - from) * 0.4
		if absi(lane - from) > 1:
			worth -= 1.0
		if next + 1 < rows.size() and _skill > 0.5:
			var reach := range(maxi(0, lane - 1), mini(2, lane + 1) + 1)
			if reach.all(func(l: int) -> bool: return rows[next + 1].lanes[l] == "popelnice"):
				worth -= 2.0
		if worth > most:
			most = worth
			best = lane
	return best


func pace() -> float:
	return 0.05
