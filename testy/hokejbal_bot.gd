class_name HokejbalBot
extends RefCounted
## Robot na hokejbal pro měření vyváženosti a pro snímky. skill 0 až 1 je přesnost, postřeh a rozvaha.

const HALF := HokejbalRink.HALF

var me: int

var _skill: float
var _rng := RandomNumberGenerator.new()
var _hold := 0.0
var _holding := false
var _aim := 0.0
## Horší hráč reaguje na starší obraz.
var _late: Array[Dictionary] = []
var _wobble := Vector2.ZERO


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
		return [{hold = false}]
	_wobble = _wobble.lerp(Vector2(_rng.randfn(), _rng.randfn()) * (1.0 - _skill) * 0.9, 0.4)
	if now.owner == me:
		return _attack(v)
	var out := _chase(v)
	if _holding:
		_holding = false
		out.append({hold = false})
	return out


func _attack(v: Dictionary) -> Array:
	var side := 1.0 if me == 0 else -1.0
	var mine: Vector2 = v.pos[me]
	var foe: Vector2 = v.pos[1 - me]
	var net := Vector2(side * HALF.x, 0)
	if _holding:
		_hold -= 0.1
		if _hold <= 0.0:
			_holding = false
			return [_go(net + Vector2(0, _aim) - mine), {hold = false}]
		return [_go(net + Vector2(0, _aim) - mine)]
	var clear := (foe - mine).normalized().dot((net - mine).normalized()) < 0.8 or foe.distance_to(mine) > 4.0
	if mine.distance_to(net) < 6.0 and (clear or mine.distance_to(net) < 3.0):
		_holding = true
		_hold = _rng.randf_range(0.2, 0.6)
		_aim = (0.75 if foe.y < mine.y else -0.75) + _rng.randfn() * (1.0 - _skill) * 1.6
		return [_go(net + Vector2(0, _aim) - mine), {hold = true}]
	# Obíhá soupeře stranou, kde je víc místa.
	var way := (net - mine).normalized()
	if foe.distance_to(mine) < 2.6 and (foe - mine).dot(way) > 0.0:
		way += Vector2(0, (1.0 if foe.y < mine.y else -1.0) * (0.4 + _skill))
	return [_go(way * 3.0)]


func _chase(v: Dictionary) -> Array:
	var side := -1.0 if me == 0 else 1.0
	var mine: Vector2 = v.pos[me]
	var target: Vector2 = v.ball + v.ball_vel * 0.12
	if v.owner == 1 - me and _skill > 0.5 and (mine.x - target.x) * side < 0.0:
		# Je za útočníkem, běží napřed mezi něj a branku.
		target = target.lerp(Vector2(side * HALF.x, 0), 0.35)
	var out: Array = [_go(target - mine)]
	var gap: Vector2 = v.pos[1 - me] - mine
	if v.owner == 1 - me and gap.length() < 1.9 and v.facing[me].dot(gap.normalized()) > 0.75 and _rng.randf() < _skill * 0.6:
		out.append({hold = true})
		out.append({hold = false})
	return out


func _go(way: Vector2) -> Dictionary:
	var to := (way.normalized() + _wobble).limit_length(1.0)
	return {x = to.x, y = to.y, live = true}
