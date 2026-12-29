class_name ZabradliBot
extends RefCounted
## Hráč na zábradlí: vidí se zpožděním, vyrovnává s chybou a telefon nenatočí rychleji než ruka.
## skill 0 až 1, záporný kývá telefonem naslepo.

var _me: int
var _skill: float
var _rng := RandomNumberGenerator.new()
var _late: Array[Vector2] = []
var _error := 0.0
var _hand := 0.0


func _init(player: int, skill: float, seed: int) -> void:
	_me = player
	_skill = skill
	_rng.seed = seed * 53 + 11


## Vstup podle toho, co bylo na obrazovce před chvílí.
func play(view: Dictionary, delta: float) -> Dictionary:
	_late.append(Vector2(view.angle[_me], view.swing[_me]))
	if _late.size() > 1 + roundi(lerpf(0.34, 0.17, maxf(0.0, _skill)) / delta):
		_late.pop_front()
	var rough := 1.0 if _skill < 0.0 else lerpf(0.45, 0.12, _skill)
	_error = lerpf(_error, 0.0, delta * 2.0) + _rng.randfn() * rough * sqrt(delta) * 1.6
	var seen := _late[0]
	var goal := _error if _skill < 0.0 else -(seen.x * 2.2 + seen.y * 1.1) + _error
	_hand = move_toward(_hand, clampf(goal, -1.0, 1.0), delta * 5.0)
	return {tilt = _hand, live = true}
