extends MinigameBot
## Bot na sekačky: zkusí několik směrů a jede tam, kde je nejvíc cizí trávy. Začátečník se rozhlíží
## méně často a hůř odhaduje.

const Logic := preload("res://minihry/sekacky/logic.gd")
const WAYS := 16
const FAR := 3.2

var _way := Vector2.ZERO
var _next := 0.0


func act(_phone: Dictionary, pc: Dictionary) -> Array:
	if pc.phase != "hra":
		_way = Vector2.ZERO
		return [_live(_way)]
	_next -= pace()
	if _next <= 0.0:
		_next = _between(0.7, 0.15)
		_way = _best(pc)
	return [_live(_way)]


func _best(pc: Dictionary) -> Vector2:
	var at: Vector2 = pc.pos[me]
	var out := Vector2.ZERO
	var most := -INF
	for i in WAYS:
		var way := Vector2.from_angle(TAU * i / WAYS)
		var turn := absf(pc.facing[me].angle_to(way))
		var value := _worth(pc, at, way) - turn * 2.2 + _rng.randf() * _between(9.0, 1.0)
		if value > most:
			most = value
			out = way
	return out


## Kolik toho v tomhle směru poseká. Bližší tráva má větší cenu, za překážkou už nic není.
func _worth(pc: Dictionary, at: Vector2, way: Vector2) -> float:
	var sum := 0.0
	var room := Logic.SIZE / 2.0 - Vector2.ONE * 0.45
	for step in range(2, roundi(FAR / Logic.CELL)):
		var p := at + way * step * Logic.CELL
		if absf(p.x) > room.x or absf(p.y) > room.y:
			break
		for g in Logic.GNOMES:
			if p.distance_to(g) < Logic.GNOME + Logic.RADIUS * 0.8:
				return sum - 3.0
		for side in [-0.35, 0.0, 0.35]:
			var c := Vector2i((p + way.orthogonal() * side + Logic.SIZE / 2.0) / Logic.CELL)
			var owner: int = pc.lawn[clampi(c.y, 0, Logic.CELLS.y - 1) * Logic.CELLS.x + clampi(c.x, 0, Logic.CELLS.x - 1)] - 1
			if owner != me:
				sum += (1.0 if owner < 0 else 1.5) * (1.0 - step * Logic.CELL / FAR * 0.5)
	return sum
