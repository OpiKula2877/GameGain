class_name StehovaniPair
extends RefCounted
## Dva lidé u jednoho gauče. Každý vidí svůj konec se zpožděním a míří s ním tam, kde má podle plánu být.
## skill 0 až 1 je postřeh, přesnost a rozvaha, záporný tahá naslepo.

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
const REACHED := 0.42

var _skill: float
var _rng := RandomNumberGenerator.new()
var _step := 0
## Kdo jde napřed.
var _front := 0
var _seen: Array[Array] = []
var _wait := [0.0, 0.0]
var _error := [Vector2.ZERO, Vector2.ZERO]
var _stuck := 0.0
var _best := INF


func _init(skill: float, seed: int) -> void:
	_skill = skill
	_rng.seed = seed * 31 + 7


func play(g: Minigame, delta: float) -> void:
	if g.phase != "nesou":
		return
	var c: StehovaniCouch = g.couch
	if _seen.is_empty():
		_front = 1 if absf(c.angle) < 0.5 else 0
	_seen.append([c.end(0), c.end(1)])
	if _seen.size() > 1 + roundi(lerpf(0.42, 0.12, maxf(0.0, _skill)) / delta):
		_seen.pop_front()
	_advance(c, delta)
	for p in 2:
		_wait[p] -= delta
		if _wait[p] > 0.0:
			continue
		var way := Vector2.ZERO
		if _skill < 0.0:
			_wait[p] = _rng.randf_range(0.15, 0.7)
			way = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf()
		else:
			_wait[p] = lerpf(0.26, 0.05, _skill) * _rng.randf_range(0.7, 1.3)
			way = _pull(g, p)
		g.handle_input(p, {x = way.x * g.mirror, y = way.y, live = true})

func _goal(p: int, step: int) -> Vector2:
	return PLAN[step][0 if p == _front else 1]


func _advance(c: StehovaniCouch, delta: float) -> void:
	var far := maxf(c.end(0).distance_to(_goal(0, _step)), c.end(1).distance_to(_goal(1, _step)))
	if far < REACHED + 0.12 * float(_step in [0, 5, 6, 11]) and _step < PLAN.size() - 1:
		_step += 1
		_best = INF
		_stuck = 0.0
		return
	# Když to nejde, kousek se vrátí a zkusí to znovu.
	if far < _best - 0.05:
		_best = far
		_stuck = 0.0
	_stuck += delta
	if _stuck > 2.4 and _step > 0:
		_step -= 1
		_best = INF
		_stuck = 0.0


func _pull(g: Minigame, p: int) -> Vector2:
	var at: Vector2 = _seen[0][p]
	if _rng.randf() < 0.22:
		_error[p] = Vector2(_rng.randfn(), _rng.randfn()) * 0.46 * (1.0 - _skill)
	var goal: Vector2 = _goal(p, _step) + _error[p] + Vector2(0, _dodge(g, at))
	var way: Vector2 = goal - at
	if _blocked(g) and _rng.randf() < 0.25 + 0.75 * _skill:
		return Vector2.ZERO
	# U cíle se zpomaluje, netrpělivý méně.
	return way.limit_length(1.0) * minf(1.0, 0.35 + way.length() * lerpf(1.4, 0.9, _skill))


## Věc nebo soused u zdi: gauč se posune k té druhé.
func _dodge(g: Minigame, at: Vector2) -> float:
	var row := StehovaniStairs.row_of(at)
	for c: Dictionary in g.obstacles().circles:
		if c.get("who", 2) == 2 and StehovaniStairs.row_of(c.at) == row and absf(c.at.x - at.x) < 1.9 and absf(at.x) < 4.0:
			return -signf(c.at.y - StehovaniStairs.row_y(row)) * 0.42 * (0.5 + 0.5 * _skill)
	return 0.0


## Na podestu, kde zrovna někdo stojí nebo otevírá, se neleze.
func _blocked(g: Minigame) -> bool:
	for i in 2:
		if g.people.doors[i].state != "zavreno" and _step in ([1, 2, 3] if i == 0 else [7, 8, 9]):
			var spot := StehovaniPeople.spot(i, 1.0)
			if g.couch.clear_of(spot, StehovaniPeople.R + 0.1) and g.couch.pos.distance_to(spot) < 2.4:
				return true
	return false
