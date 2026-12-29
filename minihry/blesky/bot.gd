extends MinigameBot
## Bot na blesky: hledá dlaždici, která vydrží a má kolem sebe další. Šikovný strká soupeře do děr.

var _late: Array[PackedFloat32Array] = []
var _goal := -1
var _think := 0.0


func act(phone: Dictionary, pc: Dictionary) -> Array:
	if pc.phase != "hra" or pc.down[me]:
		_late.clear()
		_goal = -1
		return [_live(Vector2.ZERO)]
	# Pomalejší bot si zčervenání všimne později.
	_late.append(pc.tiles)
	if _late.size() > 1 + roundi((1.0 - _skill) * 5.0):
		_late.pop_front()
	var tiles := _late[0]
	var at: Vector2 = pc.pos[me]
	var here := BlastTiles.at(at)
	_think -= pace()
	if _goal < 0 or _think <= 0.0 or tiles[_goal] < 1.0:
		_think = _rng.randf_range(0.3, 0.8)
		_goal = _best(tiles, at, here)
	var ready: bool = phone.charge[me] >= 1.0
	var foe: Vector2 = pc.pos[1 - me]
	if ready and at.distance_to(foe) < 1.7 and _worth(tiles, at, foe) and _chance(_between(0.03, 0.3)):
		return [_live((foe - at).normalized()), {ram = true}]
	var way := BlastTiles.CELLS[_goal] - at
	if way.length() < 0.2:
		return [_live(Vector2.ZERO)]
	if not BlastTiles.holds(tiles, at + way.normalized() * 0.8) and here != _goal:
		# Přes díru jen rázem, jinak obejít po sousedech.
		if ready and BlastTiles.holds(tiles, at + way.normalized() * 1.9):
			return [_live(way.normalized()), {ram = true}]
		way = _around(tiles, at, here)
	return [_live(way.normalized() * clampf(way.length() * 2.0, 0.3, 1.0))]


## Dlaždice s nejvíc sousedy, která není daleko.
func _best(tiles: PackedFloat32Array, at: Vector2, here: int) -> int:
	var best := maxi(here, 0)
	var most := -INF
	for i in tiles.size():
		if tiles[i] < 1.0:
			continue
		var worth := -BlastTiles.CELLS[i].distance_to(at) * 1.5 + _rng.randf() * _between(4.0, 0.5)
		for k in BlastTiles.neighbours(i):
			worth += 1.0 if tiles[k] >= 1.0 else 0.0
		if worth > most:
			most = worth
			best = i
	return best


func _around(tiles: PackedFloat32Array, at: Vector2, here: int) -> Vector2:
	var best := Vector2.ZERO
	var least := INF
	if here < 0:
		return best
	for k in BlastTiles.neighbours(here):
		var d := BlastTiles.CELLS[k].distance_to(BlastTiles.CELLS[_goal])
		if tiles[k] >= 1.0 and d < least:
			least = d
			best = BlastTiles.CELLS[k] - at
	return best


## Strčit má smysl, když je za soupeřem díra a bot sám do žádné neskočí.
func _worth(tiles: PackedFloat32Array, at: Vector2, foe: Vector2) -> bool:
	var way := (foe - at).normalized()
	return not BlastTiles.holds(tiles, foe + way * 1.6) and BlastTiles.holds(tiles, at + way)


func pace() -> float:
	return 0.06
