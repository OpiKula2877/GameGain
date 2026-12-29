extends MinigameBot
## Simulovaný hráč Petard. Hraje z pohledu PC jako člověk před televizí. Dovednost 0 až 1 určuje,
## jak rychle reaguje a jak často si zkontroluje, že má kam utéct.

const Cellar := preload("res://minihry/petardy/cellar.gd")

var _wait := 0.0
var _path: Array[Vector2i] = []
var _v := {}


## Vrátí vstupy pro tenhle okamžik.
func play(view: Dictionary, delta: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_wait -= delta
	if view.phase != "hra":
		return out
	_v = view
	if _wait <= 0.0:
		_wait = lerpf(0.42, 0.08, _skill) * _rng.randf_range(0.7, 1.3)
		if _think():
			out.append({put = true})
	out.append(_steer())
	return out


func _cell() -> Vector2i:
	return Vector2i((_v.pos[me] as Vector2).round())


func _tile(c: Vector2i) -> int:
	return _v.tiles[c.y * Cellar.SIZE.x + c.x] if Cellar.inside(c) else Cellar.PILLAR


func _open(c: Vector2i) -> bool:
	return _tile(c) == Cellar.FLOOR and not _v.bombs.has(c) and not _v.fire.has(c)


func _calm(c: Vector2i, danger: Dictionary) -> bool:
	return not danger.has(c) and not _v.fire.has(c) and not _v.falling.has(c)


## Dosažitelná políčka: políčko → odkud se na něj jde. Neprojde místem, kde to zrovna bouchne.
func _reach(danger: Dictionary) -> Dictionary:
	var speed: float = 3.3 + 0.55 * _v.kit[me].boty
	var from := {_cell(): _cell()}
	var steps := {_cell(): 0}
	var queue: Array[Vector2i] = [_cell()]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for way in Cellar.WAYS:
			# Zrcadlově, jinak by stejně dobré cesty vybíral jeden hráč ke středu a druhý od něj.
			var n := c + (way if me == 0 else -way)
			if from.has(n) or not _open(n):
				continue
			var time: float = (steps[c] + 1) / speed
			if danger.has(n) and danger[n] - time < 0.3 and danger[n] - time > -0.55:
				continue
			from[n] = c
			steps[n] = steps[c] + 1
			queue.append(n)
	return from


func _go(from: Dictionary, target: Vector2i) -> void:
	_path.clear()
	while from[target] != target:
		_path.push_front(target)
		target = from[target]


## Nejbližší políčko, které splní podmínku. from je ve vlnách, takže první je nejbližší.
func _nearest(from: Dictionary, good: Callable) -> Variant:
	for c: Vector2i in from:
		if good.call(c):
			return c
	return null


## Naplánuje cestu, vrátí true, když se má položit petarda.
func _think() -> bool:
	var danger: Dictionary = _v.danger
	var from := _reach(danger)
	var here := _cell()
	if not _calm(here, danger):
		# Slabší hráč si nebezpečí občas nevšimne.
		if _rng.randf() < 0.35 + 0.65 * _skill:
			var refuge: Variant = _nearest(from, func(c: Vector2i) -> bool: return _calm(c, danger))
			if refuge != null:
				_go(from, refuge)
		return false
	var rival := Vector2i((_v.pos[1 - me] as Vector2).round())
	if _worth(here, rival) and _can_flee(here, danger):
		var mine: Dictionary = danger.duplicate()
		for c: Vector2i in _flames(here):
			mine[c] = 2.0
		var out: Variant = _nearest(_reach(mine), func(c: Vector2i) -> bool: return _calm(c, mine))
		if out != null:
			_go(_reach(mine), out)
		return true
	var calm := func(c: Vector2i) -> bool: return _calm(c, danger)
	var goal: Variant = _nearest(from, func(c: Vector2i) -> bool: return calm.call(c) and _v.drops.has(c))
	if goal == null or _rng.randf() < 0.1:
		goal = _nearest(from, func(c: Vector2i) -> bool: return calm.call(c) and _worth(c, rival))
	if goal != null:
		_go(from, goal)
	return false


func _flames(cell: Vector2i) -> Dictionary:
	var out := {cell: true}
	for way in Cellar.WAYS:
		for i in range(1, _v.kit[me].dosah + 1):
			var kind := _tile(cell + way * i)
			if kind != Cellar.FLOOR and kind != Cellar.CRATE:
				break
			out[cell + way * i] = true
			if kind == Cellar.CRATE:
				break
	return out


func _worth(cell: Vector2i, rival: Vector2i) -> bool:
	var flames := _flames(cell)
	# Odříznout úniky se vyplatí, i když soupeř nestojí přímo v ráně.
	if flames.has(rival) or Cellar.WAYS.any(func(way: Vector2i) -> bool: return flames.has(rival + way) and _tile(rival + way) == Cellar.FLOOR):
		return true
	return flames.keys().any(func(c: Vector2i) -> bool: return _tile(c) == Cellar.CRATE)


func _can_flee(cell: Vector2i, danger: Dictionary) -> bool:
	if _v.charge_of[me] < 1.0:
		return false
	if _rng.randf() > 0.55 + 0.45 * _skill:
		return true
	var mine := danger.duplicate()
	for c: Vector2i in _flames(cell):
		mine[c] = 2.0
	return _nearest(_reach(mine), func(c: Vector2i) -> bool: return _calm(c, mine)) != null


func _steer() -> Dictionary:
	var pos: Vector2 = _v.pos[me]
	while not _path.is_empty() and pos.distance_to(_path[0]) < 0.12:
		_path.pop_front()
	if _path.is_empty():
		return {x = 0.0, y = 0.0, live = true}
	if not _open(_path[0]):
		_path.clear()
		_wait = 0.0
		return {x = 0.0, y = 0.0, live = true}
	var way := (Vector2(_path[0]) - pos).normalized()
	way = way.rotated(_rng.randfn() * 0.35 * (1.0 - _skill))
	return {x = way.x, y = way.y, live = true}


## Pro hru jednoho: kdy se petarda nabije, ví telefon, ostatní je na PC.
func act(phone: Dictionary, pc: Dictionary) -> Array:
	var v := pc.duplicate()
	v.charge_of = [0.0, 0.0]
	v.charge_of[me] = phone.get("charge", 0.0)
	return play(v, pace())


func pace() -> float:
	return 0.05
