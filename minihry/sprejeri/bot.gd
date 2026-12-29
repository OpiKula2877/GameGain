extends MinigameBot
## Bot sprejer: jede po nejbližším nevystříkaném místě a při výstraze sundá prst. Začátečník se třese a zaspí.

const SPEED_LOW := 7.0
const SPEED_HIGH := 12.0

var _cells := PackedByteArray()
var _at := Vector2(-1, -1)
var _danger := 0.0
var _delay := 0.0
var _down := false


func pace() -> float:
	return 0.05


func tip() -> String:
	return "Bot jede pomalu od kraje a při výstraze hned pouští."


func act(phone: Dictionary, pc: Dictionary) -> Array:
	if phone.phase != "hra":
		return []
	if _cells.is_empty():
		_cells = SprayStencil.cells(phone.kind, me)
	if pc.patrol == "klid":
		_danger = 0.0
		_delay = maxf(0.2, _between(1.5, 0.6) + _rng.randfn() * 0.25)
	else:
		_danger += pace()
		if _danger > _delay:
			return _lift()
	var goal := _next(phone.paint)
	if goal.x < 0.0:
		return _lift()
	if _at.x < 0.0 or _at.distance_to(goal) > 4.0:
		_at = goal
		if _down:
			return _lift()
	_at = _at.move_toward(goal, _between(SPEED_LOW, SPEED_HIGH) * pace())
	_down = true
	var shake := Vector2(_rng.randfn(), _rng.randfn()) * _between(0.7, 0.15)
	return [{x = clampf((_at.x + shake.x) / SprayStencil.W, 0.0, 1.0), y = clampf((_at.y + shake.y) / SprayStencil.H, 0.0, 1.0)}]


func _lift() -> Array:
	if not _down:
		return []
	_down = false
	return [{off = true}]


func _next(paint: PackedByteArray) -> Vector2:
	var best := Vector2(-1, -1)
	var near := INF
	var from := _at if _at.x >= 0.0 else Vector2(0, 0)
	for i in _cells.size():
		if _cells[i] != 1 or paint[i] >= 2:
			continue
		var cell := Vector2(i % SprayStencil.W, i / SprayStencil.W) + Vector2(0.5, 0.5)
		var far := from.distance_squared_to(cell)
		if far < near:
			near = far
			best = cell
	return best
