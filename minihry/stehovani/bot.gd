class_name StehovaniBot
extends MinigameBot
## Bot u gauče: ví, kudy má gauč projít, a svůj konec drží tam, kam patří podle toho druhého.
## Tempo tedy určuje člověk, bot jde jen o kousek napřed.

## Kudy přední a zadní konec: [přední, zadní]. Souřadnice nezrcadleného schodiště.
const PLAN: Array[Array] = [
	[Vector2(4.3, 2.25), Vector2(1.5, 2.25)],
	[Vector2(5.75, 1.7), Vector2(3.1, 2.55)],
	[Vector2(5.75, 0.3), Vector2(4.75, 2.9)],
	[Vector2(4.7, -0.25), Vector2(5.6, 2.35)],
	[Vector2(3.1, -0.15), Vector2(5.55, 1.15)],
	[Vector2(1.6, 0.0), Vector2(4.4, 0.05)],
	[Vector2(-4.3, 0.0), Vector2(-1.5, 0.0)],
	[Vector2(-5.75, -0.55), Vector2(-3.1, 0.3)],
	[Vector2(-5.75, -1.95), Vector2(-4.75, 0.65)],
	[Vector2(-4.7, -2.5), Vector2(-5.6, 0.1)],
	[Vector2(-3.1, -2.4), Vector2(-5.55, -1.1)],
	[Vector2(-1.6, -2.25), Vector2(-4.4, -2.2)],
	[Vector2(6.0, -2.25), Vector2(3.4, -2.25)],
]
## O jakou část úseku je bot napřed.
const LEAD := 0.55
const FINE := 6

var _front := -1
var _at := 0.0
var _late: Array[Dictionary] = []
var _error := Vector2.ZERO


func act(_phone: Dictionary, pc: Dictionary) -> Array:
	if pc.phase != "nesou":
		return []
	_late.append({pos = pc.pos, angle = pc.angle})
	if _late.size() > 1 + roundi((1.0 - _skill) * 0.35 / pace()):
		_late.pop_front()
	var mirror := Vector2(pc.mirror, 1.0)
	var center: Vector2 = _late[0].pos * mirror
	var angle: float = _late[0].angle if pc.mirror > 0.0 else PI - _late[0].angle
	var reach := Vector2.from_angle(angle) * StehovaniCouch.ARM
	var ends := [center - reach, center + reach]
	if _front < 0:
		_front = 1 if ends[1].x > ends[0].x else 0
	_find(ends)
	if _chance(0.15):
		_error = Vector2(_rng.randfn(), _rng.randfn()) * 0.4 * (1.0 - _skill)
	if _blocked(pc, center):
		return [_live(Vector2.ZERO)]
	var mine: Vector2 = ends[me]
	var goal := _place(me, _at + LEAD) + _error + Vector2(0, _dodge(pc, mine))
	var way := goal - mine
	way = way.limit_length(1.0) * minf(1.0, 0.35 + way.length())
	return [_live(way * mirror)]


func pace() -> float:
	return 0.05


func tip() -> String:
	return "Bot se drží tebe. Udávej tempo a do zatáček choď širokým obloukem."


## Kde má být konec hráče p v daném místě plánu, i mezi dvěma kroky.
func _place(p: int, at: float) -> Vector2:
	var side := 0 if p == _front else 1
	var i := clampi(floori(at), 0, PLAN.size() - 1)
	var next := mini(i + 1, PLAN.size() - 1)
	return (PLAN[i][side] as Vector2).lerp(PLAN[next][side], clampf(at - i, 0.0, 1.0))


## Najde místo plánu, kterému poloha obou konců odpovídá nejlíp. Hledá jen poblíž toho minulého.
func _find(ends: Array) -> void:
	var best := _at
	var least := INF
	for k in range(-FINE, FINE * 2 + 1):
		var at := clampf(_at + k / float(FINE), 0.0, PLAN.size() - 1.0)
		var off: float = ends[0].distance_to(_place(0, at)) + ends[1].distance_to(_place(1, at))
		if off < least - 0.001:
			least = off
			best = at
	_at = best


## Věc nebo soused u zdi: gauč se posune k té druhé.
func _dodge(pc: Dictionary, at: Vector2) -> float:
	var row := StehovaniStairs.row_of(at)
	for thing: Dictionary in pc.clutter + [pc.walker]:
		var spot: Vector2 = thing.at * Vector2(pc.mirror, 1.0)
		if StehovaniStairs.row_of(spot) == row and absf(spot.x - at.x) < 1.9 and absf(at.x) < 4.0:
			return -signf(spot.y - StehovaniStairs.row_y(row)) * 0.42 * (0.5 + 0.5 * _skill)
	return 0.0


## Na podestu, kde zrovna někdo stojí nebo otevírá, se neleze.
func _blocked(pc: Dictionary, center: Vector2) -> bool:
	for i in 2:
		var turn := Vector2(0.6, 3.5) if i == 0 else Vector2(6.6, 9.5)
		if pc.doors[i].state != "zavreno" and _at >= turn.x and _at <= turn.y:
			var gap := center.distance_to(StehovaniPeople.spot(i, 1.0))
			if gap > 1.3 and gap < 2.4:
				return true
	return false
