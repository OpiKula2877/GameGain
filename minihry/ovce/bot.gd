extends MinigameBot
## Bot na ovce: obejde ovci ze své půlky, postaví se za ni a tlačí ji k bráně.

const Logic := preload("res://minihry/ovce/logic.gd")
const BEHIND := 1.15

var _pick := -1
var _keep := 0.0


func tip() -> String:
	return "Bot nahání ovce v levé půlce, pravá je na tobě." if me == 0 else "Bot nahání ovce v pravé půlce, levá je na tobě."


func act(_phone: Dictionary, pc: Dictionary) -> Array:
	if pc.ready_in > 0.0 or pc.over:
		return [_live(Vector2.ZERO)]
	_keep -= pace()
	if _pick < 0 or pc.sheep[_pick].home or _keep <= 0.0:
		_pick = _choose(pc)
		_keep = _between(3.5, 2.0)
	if _pick < 0:
		return [_live(Vector2.ZERO)]
	var way := _drive(pc.pos[me], pc.sheep[_pick].pos)
	return [_live((way + Vector2(_rng.randfn(), _rng.randfn()) * _between(0.35, 0.04)).limit_length(1.0) * _between(0.8, 1.0))]


## Ovce ze své půlky mají přednost, z nich ta, za kterou je to nejblíž.
func _choose(pc: Dictionary) -> int:
	var side := -1.0 if me == 0 else 1.0
	var best := -1
	var least := INF
	for i in pc.sheep.size():
		var s: Dictionary = pc.sheep[i]
		if s.home:
			continue
		var cost: float = _spot(s.pos).distance_to(pc.pos[me]) + (0.0 if s.pos.x * side > -0.4 else 5.0) + (2.0 if s.black else 0.0)
		cost += s.pos.distance_to(Logic.GATE) * 0.4
		if cost < least:
			least = cost
			best = i
	return best


## Místo za ovcí, ze kterého poběží rovnou k bráně.
static func _spot(at: Vector2) -> Vector2:
	var room := Logic.FIELD.grow(-0.3)
	return (at + (at - Logic.GATE).normalized() * BEHIND).clamp(room.position, room.end)


func _drive(at: Vector2, sheep: Vector2) -> Vector2:
	var spot := _spot(sheep)
	var gap := at - sheep
	var out := (sheep - Logic.GATE).normalized()
	var turn := gap.angle_to(out)
	if absf(turn) > 0.7 and gap.length() < 3.0:
		# Oblouk kolem ovce, ať ji cestou nevyplaší na druhou stranu.
		var around := gap.normalized().rotated(signf(turn) * PI / 2.0)
		return (around + gap.normalized() * clampf(2.3 - gap.length(), -1.0, 1.0)).normalized()
	return ((spot - at) * 2.5).limit_length(1.0)
