extends MinigameBot
## Bot na střelnici: vybere si terč podle bodů a vzdálenosti, míří před něj a střelí, když na něm je.

const Logic := preload("res://minihry/strelnice/logic.gd")
const SPEED := {"plechovka": 0.0, "kachna": 1.5, "mala": 2.2, "trpaslik": Logic.GNOME_SPEED}

var _pick := -1
var _error := Vector2.ZERO
var _fired := 0
var _rest := 0.0


func pace() -> float:
	return 0.05


func act(phone: Dictionary, pc: Dictionary) -> Array:
	if pc.phase != "hra":
		return [_live(Vector2.ZERO)]
	if pc.fired[me] != _fired:
		_fired = pc.fired[me]
		_pick = -1
		_rest = _between(1.9, 0.3) * _rng.randf_range(0.5, 1.5)
	_rest -= pace()
	if _rest > 0.0:
		return [_live(Vector2.ZERO)]
	var aim: Vector2 = pc.aim[me]
	var t := _target(pc, aim)
	if t.is_empty():
		return [_live(Vector2.ZERO)]
	var lead := Vector2(t.way * SPEED[t.kind] * _between(0.04, 0.1), 0)
	var gap: Vector2 = t.pos + lead + _error - aim
	var out: Array = [_live(_stick(gap, Vector2(t.way * SPEED[t.kind], 0)))]
	if phone.charge[me] >= 1.0 and gap.length() < 0.2:
		out.append({fire = true})
	return out


func _target(pc: Dictionary, aim: Vector2) -> Dictionary:
	for t: Dictionary in pc.targets:
		if t.id == _pick and t.up and absf(t.pos.x) < 5.5:
			return t
	var best := {}
	var most := -INF
	for t: Dictionary in pc.targets:
		if not t.up or absf(t.pos.x + t.way * 0.8) > 5.2:
			continue
		var value: float = Logic.POINTS[t.kind] * _between(0.6, 1.3) - aim.distance_to(t.pos) + _rng.randf() * _between(2.0, 0.4)
		if value > most:
			most = value
			best = t
	if not best.is_empty():
		_pick = best.id
		_error = Vector2(_rng.randfn(), _rng.randfn()) * _between(0.42, 0.14)
	return best


## Výchylka, se kterou zaměřovač terč dožene a drží se ho. Rychlost roste s druhou mocninou výchylky.
func _stick(gap: Vector2, drift: Vector2) -> Vector2:
	var want := (gap * _between(2.2, 5.0) + drift) / Logic.AIM_SPEED
	want = want.limit_length(1.0)
	var way := want.normalized() * sqrt(want.length())
	return Vector2(way.x, -way.y)
