extends MinigameBot
## Bot na tanky: bludištěm jede za soupeřem, a když ho vidí, zamíří před něj a střelí. Před střelou uhýbá.

const Logic := preload("res://minihry/tanky/logic.gd")

var _maze: TankMaze
var _late: Array[Dictionary] = []
var _error := 0.0
var _fired := 0
var _bored := 0.0


func act(phone: Dictionary, pc: Dictionary) -> Array:
	if pc.phase != "hra" or pc.down[me]:
		_late.clear()
		return [_live(Vector2.ZERO)]
	if _maze == null:
		# Zdi jsou vidět na PC, bludiště z nich jen počítá cestu a výhled.
		_maze = TankMaze.new(RandomNumberGenerator.new())
		_maze.walls = pc.walls
		_maze.build_index()
	_late.append(pc)
	if _late.size() > 1 + roundi((1.0 - _skill) * 4.0):
		_late.pop_front()
	var v := _late[0]
	var at: Vector2 = pc.pos[me]
	var foe: Vector2 = v.pos[1 - me]
	if pc.fired[me] != _fired:
		_fired = pc.fired[me]
		_error = _rng.randfn() * _between(0.22, 0.03)
	var dodge := _dodge(v, at)
	if dodge != Vector2.ZERO:
		return [_live(dodge)]
	if not v.down[1 - me] and _maze.sees(at, foe):
		return _attack(phone, pc, v, at, foe)
	var out: Array = [_live(_toward(at, foe))]
	# Když se střely odrážejí, vyplatí se občas střelit i za roh.
	if phone.charge[me] >= 1.0 and pc.bounce >= 2 and at.distance_to(foe) < 6.0 and _chance(_between(0.01, 0.05)):
		out.append({fire = true})
	return out


func _attack(phone: Dictionary, pc: Dictionary, v: Dictionary, at: Vector2, foe: Vector2) -> Array:
	var flight := at.distance_to(foe) / Logic.SHOT_SPEED
	var lead: Vector2 = foe + v.facing[1 - me] * v.speed[1 - me] * flight * _skill * 0.8
	var aim := (lead - at).normalized().rotated(_error)
	var ready: bool = phone.charge[me] >= 1.0
	var off := absf(pc.facing[me].angle_to(aim))
	if ready and not v.safe[1 - me] and off < _between(0.16, 0.06):
		return [_live(aim * 0.3), {fire = true}]
	# Bez náboje nestojí na ráně, s nábojem se jen otáčí.
	return [_live(aim * 0.4 if ready else _toward(at, foe).rotated(PI * 0.5) * _skill)]


## Další políčko na nejkratší cestě k soupeři.
func _toward(at: Vector2, foe: Vector2) -> Vector2:
	var far := _maze.distances(_cell(foe))
	var here := _cell(at)
	var next := here
	for c in _maze.exits(here):
		if far.get(c, 999) < far.get(next, 999):
			next = c
	# Nejdřív do osy chodby, ať tank nedrhne o roh.
	var goal := Vector2(next) + Vector2(0.5, 0.5)
	return (goal - at).normalized() if goal.distance_to(at) > 0.05 else Vector2.ZERO


static func _cell(at: Vector2) -> Vector2i:
	return Vector2i(at).clamp(Vector2i.ZERO, TankMaze.SIZE - Vector2i.ONE)


func _dodge(v: Dictionary, at: Vector2) -> Vector2:
	for s: Dictionary in v.shots:
		if s.owner == me:
			continue
		var to: Vector2 = at - s.pos
		var way: Vector2 = s.vel.normalized()
		var ahead := to.dot(way)
		var aside := way.cross(to)
		if ahead > 0.0 and ahead < 3.2 and absf(aside) < 0.55 and _chance(_between(0.15, 0.85)) and _maze.sees(s.pos, at):
			var side := way.orthogonal() * (-1.0 if aside > 0.0 else 1.0)
			return side if not _maze.touches(at + side * 0.5, Logic.RADIUS * 0.9) else -side
	return Vector2.ZERO
