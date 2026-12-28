extends RefCounted
## Simulovaný pilot UFO. Hraje z pohledu PC. Dovednost 0 až 1 určuje reakce, přesnost brzdění
## a to, jestli uhýbá sedlákovi a jde soupeři po krávě.

const Logic := preload("res://minihry/ufo/logic.gd")

var me := 0
var skill := 0.6
var rng: RandomNumberGenerator
var _wait := 0.0
var _way := Vector2.ZERO
var _beam := false
var _target := -1
## O kolik se pilot právě plete v odhadu místa.
var _off := Vector2.ZERO


func _init(player: int, how_good: float, random: RandomNumberGenerator) -> void:
	me = player
	skill = how_good
	rng = random


func act(v: Dictionary, delta: float) -> Dictionary:
	_wait -= delta
	if v.phase == "hra" and _wait <= 0.0:
		_wait = lerpf(0.4, 0.06, skill) * rng.randf_range(0.7, 1.3)
		_think(v)
	return {x = _way.x, y = _way.y, beam = _beam, live = true}


func _think(v: Dictionary) -> void:
	var pos: Vector2 = v.pos[me]
	var vel: Vector2 = v.vel[me]
	_beam = false
	if rng.randf() < 0.3:
		_off = Vector2(rng.randfn(), rng.randfn()) * 0.75 * (1.0 - skill)
	var goal := Logic.pad(me)
	if v.cargo[me].is_empty():
		var cow := _choose(v)
		if not v.cargo[1 - me].is_empty() and rng.randf() < 0.9 * skill \
				and pos.distance_to(v.pos[1 - me]) < 5.0 and v.pos[1 - me].distance_to(Logic.pad(1 - me)) > 2.4:
			goal = v.pos[1 - me] + v.vel[1 - me] * 0.3 * skill + _off
		elif not cow.is_empty():
			goal = cow.pos + _off
			_beam = pos.distance_to(cow.pos) < Logic.BEAM * 0.95
			# Dobrý pilot zabrzdí dřív, než krávu přeletí.
			goal -= vel * 0.42 * skill
	var way := (goal - pos) * (2.2 if _beam else 1.4)
	var from: Vector2 = pos - v.farmer.pos
	if from.length() < 1.9 and (_beam or not v.cargo[me].is_empty()) and rng.randf() < skill:
		way = way.normalized() * 0.5 + from.normalized() * 1.2
		_beam = _beam and from.length() > 1.4
	_way = (way + Vector2(rng.randfn(), rng.randfn()) * 0.7 * (1.0 - skill)).limit_length(1.0)


func _choose(v: Dictionary) -> Dictionary:
	var best := {}
	var least := INF
	for id: int in v.cows:
		var c: Dictionary = v.cows[id]
		if c.holder == 1 - me or c.pos.distance_to(v.farmer.pos) < 1.4 * skill:
			continue
		var cost: float = v.pos[me].distance_to(c.pos) + Logic.pad(me).distance_to(c.pos) * 1.3
		if c.fat:
			cost *= 0.65
		if id == _target:
			cost -= 1.0
		if cost < least:
			least = cost
			best = c
			_target = id
	return best
