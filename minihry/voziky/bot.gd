class_name VozikyBot
extends MinigameBot
## Robot na Vozíky pro měření vyváženosti a pro snímky. skill 0 až 1 je postřeh, přesnost a rozvaha.

const Logic := preload("res://minihry/voziky/logic.gd")


var _late: Array[Dictionary] = []
var _wait := 0.0
var _error := Vector2.ZERO


func _init(player := 0, skill := 0.6, seed := 0) -> void:
	super(player, skill, seed * 17 + 3)


## Vstup podle toho, co robot viděl před chvílí. Prázdný slovník = beze změny.
func play(now: Dictionary, delta: float) -> Dictionary:
	_late.append(now)
	if _late.size() > 1 + roundi((0.08 + 0.3 * (1.0 - _skill)) / delta):
		_late.pop_front()
	_wait -= delta
	if now.phase != "hra" or _wait > 0.0:
		return {}
	_wait = lerpf(0.32, 0.07, _skill) * _rng.randf_range(0.7, 1.3)
	var v: Dictionary = _late[0]
	var at: Vector2 = v.pos[me]
	if _rng.randf() < 0.25:
		_error = Vector2(_rng.randfn(), _rng.randfn()) * 0.8 * (1.0 - _skill)
	var push := false
	var goal := _best_coin(v) + _error
	var foe: Vector2 = v.pos[1 - me]
	var gap := foe - at
	# Plný soupeřův košík láká víc než jedna mince.
	if v.scores[1 - me] >= 3 and gap.length() < 1.5 + 2.6 * _skill and not v.dazed[1 - me]:
		goal = foe + v.vel[1 - me] * 0.25 * _skill
		var aim := absf(angle_difference(v.heading[me], gap.angle()))
		push = aim < 0.3 and gap.length() < 2.9 and _rng.randf() < 0.3 + 0.6 * _skill
	var way := (goal - at).normalized()
	way = _around(at, way, v)
	var c: Dictionary = v.car
	if (c.warning > 0.0 or c.driving) and absf(at.x) < 2.0 and _rng.randf() < 0.3 + 0.7 * _skill:
		way = Vector2(1.0 if at.x > 0.0 else -1.0, way.y * 0.3).normalized()
		push = false
	way = way.rotated(_rng.randfn() * 0.35 * (1.0 - _skill))
	var out := {x = way.x, y = way.y}
	if push:
		out.push = true
	return out


func _best_coin(v: Dictionary) -> Vector2:
	var at: Vector2 = v.pos[me]
	var best := Vector2.ZERO
	var least := INF
	for c: Dictionary in v.coins.values():
		var far: float = at.distance_to(c.pos)
		var cost: float = far + absf(angle_difference(v.heading[me], (c.pos - at).angle())) * 0.7 * _skill
		if v.pos[1 - me].distance_to(c.pos) < far:
			cost += 1.4 * _skill
		cost -= 3.0 if c.worth > 1 else 0.0
		if cost < least:
			least = cost
			best = c.pos
	return best


## Sloupku v cestě se vyhne po straně, na které už je.
func _around(at: Vector2, way: Vector2, _v: Dictionary) -> Vector2:
	for post in Logic.POSTS:
		var to := post - at
		var ahead := to.dot(way)
		var aside := to.cross(way)
		if ahead > 0.0 and ahead < 2.4 and absf(aside) < 1.2:
			return way.rotated((0.75 if aside > 0.0 else -0.75) * _skill)
	return way


## Pro hru jednoho: páka jde zvlášť od nárazu, jako z telefonu.
func act(_phone: Dictionary, pc: Dictionary) -> Array:
	var data := play(pc, pace())
	if data.is_empty():
		return []
	var out := [{x = data.x, y = data.y, live = true}]
	if data.has("push"):
		out.append({push = true})
	return out


func pace() -> float:
	return 0.05
