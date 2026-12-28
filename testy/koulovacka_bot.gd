class_name KoulovackaBot
extends RefCounted
## Robot na koulovanou pro měření vyváženosti a pro snímky. skill 0 až 1 je přesnost, postřeh a rozvaha.

const Logic := preload("res://minihry/koulovacka/logic.gd")

var me: int

var _skill: float
var _rng := RandomNumberGenerator.new()
var _late: Array[Dictionary] = []
var _holding := false
var _error := 0.0
var _goal := Vector2.ZERO
var _goal_age := 9.0
var _dodge := 0.0
var _dodge_way := 1.0


func _init(player: int, skill: float, seed: int) -> void:
	me = player
	_skill = skill
	_rng.seed = seed


## Volá se 10× za sekundu, vrátí vstupy k odeslání.
func play(now: Dictionary) -> Array:
	_late.append(now)
	if _late.size() > 1 + roundi((1.0 - _skill) * 4.0):
		_late.pop_front()
	var v: Dictionary = _late[0]
	if now.phase != "hra":
		_holding = false
		return [{calm = true, x = 0.0, y = 0.0}]
	var at: Vector2 = now.pos[me]
	if _holding and now.charge[me] < 0.0:
		_holding = false
		return [{hold = false}]
	_watch(v, at)
	if _holding:
		return _aim(v, now)
	if now.snow[me] > 0 and _dodge <= 0.0 and _rng.randf() < 0.16 + 0.12 * _skill:
		_holding = true
		_error = _rng.randfn() * (0.35 + (1.0 - _skill) * 2.4)
		return [{hold = true}]
	return [_walk(now, at)]


## Koule, která dopadne poblíž, se vyhýbá stranou.
func _watch(v: Dictionary, at: Vector2) -> void:
	_dodge -= 0.1
	for b: Dictionary in v.balls:
		if b.owner != me and b.target.distance_to(at) < 1.3 and _dodge <= -0.4 and _rng.randf() < 0.15 + _skill * 0.4:
			_dodge = 0.5
			_dodge_way = -1.0 if at.y < b.target.y else 1.0
			if absf(at.y) > 2.6:
				_dodge_way = -signf(at.y)


func _aim(v: Dictionary, now: Dictionary) -> Array:
	var at: Vector2 = now.pos[me]
	var enemy: Vector2 = v.pos[1 - me]
	var gap := enemy.distance_to(at)
	# Lepší hráč hází před běžícího.
	var target: Vector2 = enemy + v.vel[1 - me] * (Logic.FLIGHT + Logic.FLIGHT_MORE * gap) * _skill * 0.8
	var want: float = target.distance_to(at) + _error
	var side := (enemy - at).normalized().cross((target - at).normalized()) / Logic.BEND
	var to := (enemy - at).normalized().rotated(PI / 2.0) * clampf(side, -1.0, 1.0)
	var reach := lerpf(Logic.NEAR, Logic.FAR, now.charge[me] + 0.05 / Logic.CHARGE_SECONDS)
	if reach >= want or now.charge[me] >= 1.0:
		_holding = false
		return [{x = to.x, y = to.y, live = true}, {hold = false}]
	return [{x = to.x, y = to.y, live = true}]


func _walk(v: Dictionary, at: Vector2) -> Dictionary:
	if _dodge > 0.0:
		return {x = 0.0, y = _dodge_way, live = true}
	_goal_age += 0.1
	if v.snow[me] == 0:
		_goal = _pile(v, at)
	elif _goal_age > 1.1 or at.distance_to(_goal) < 0.3:
		_goal_age = 0.0
		var side := -1.0 if me == 0 else 1.0
		_goal = Vector2(side * _rng.randf_range(3.6, 6.4), _rng.randf_range(-3.0, 3.0))
		if v.snow[me] < Logic.CARRY and _rng.randf() < 0.5:
			_goal = _pile(v, at)
	if at.distance_to(_goal) < 0.25:
		return {x = 0.0, y = 0.0, live = true}
	var way := (_goal - at).normalized()
	# Kolem barikády se jde oklikou.
	for i in KoulovackaYard.BLOCKS.size():
		var gap: Vector2 = KoulovackaYard.BLOCKS[i] - at
		if v.blocks[i] > 0 and gap.length() < 1.0 and way.dot(gap.normalized()) > 0.6:
			way = Vector2(way.x * 0.3, 1.0 if at.y > KoulovackaYard.BLOCKS[i].y else -1.0).normalized()
	return {x = way.x, y = way.y, live = true}


func _pile(v: Dictionary, at: Vector2) -> Vector2:
	var best := at
	var far := INF
	for i in KoulovackaYard.PILES.size():
		var pile := KoulovackaYard.PILES[i]
		if signf(pile.x) == (-1.0 if me == 0 else 1.0) and v.piles[i] > 0 and pile.distance_to(at) < far:
			far = pile.distance_to(at)
			best = pile
	return best
