extends RefCounted
## Půdorys sklepa: mřížka se sloupy, zamčenými kójemi a bednami. Všechno je souměrné podle středu,
## takže oba hráči mají stejnou cestu i stejný obsah beden.

const SIZE := Vector2i(13, 9)
const FLOOR := 0
const PILLAR := 1
const LOCKER := 2
const CRATE := 3
const PIPE := 4

const WAYS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
## Volná políčka u startu hráče 0 vlevo dole. Ať položí petardu na kterékoli z nich, má se kam schovat.
const START_ROOM: Array[Vector2i] = [Vector2i(0, 8), Vector2i(1, 8), Vector2i(2, 8), Vector2i(2, 7), Vector2i(0, 7)]

const LOCKER_PAIRS := 3
const CRATE_PAIRS := 22
## Co se skrývá v bednách každé poloviny.
const LOOT: Array[String] = ["petarda", "petarda", "petarda", "petarda", "dosah", "dosah", "dosah", "dosah", "boty", "boty"]

var _tiles := PackedByteArray()
## Skrytý obsah beden: políčko → druh.
var loot := {}


func _init(rng: RandomNumberGenerator) -> void:
	_tiles.resize(SIZE.x * SIZE.y)
	for y in SIZE.y:
		for x in SIZE.x:
			if x % 2 == 1 and y % 2 == 1:
				set_at(Vector2i(x, y), PILLAR)
	_add_lockers(rng)
	_add_crates(rng)


static func inside(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, SIZE).has_point(cell)


## Protější políčko, které patří druhému hráči.
static func mirror(cell: Vector2i) -> Vector2i:
	return SIZE - Vector2i.ONE - cell


static func start(player: int) -> Vector2i:
	return START_ROOM[0] if player == 0 else mirror(START_ROOM[0])


func at(cell: Vector2i) -> int:
	return _tiles[cell.y * SIZE.x + cell.x] if inside(cell) else PILLAR


func set_at(cell: Vector2i, kind: int) -> void:
	_tiles[cell.y * SIZE.x + cell.x] = kind


## Kopie do pohledu, po řádcích.
func tiles() -> PackedByteArray:
	return _tiles.duplicate()


## Kam dosáhne plamen: kříž, který zastaví zeď a první bedna v cestě. Políčko → směr plamene.
func blast(cell: Vector2i, reach: int) -> Dictionary:
	var out := {cell: Vector2i.ZERO}
	for way in WAYS:
		for i in range(1, reach + 1):
			var c := cell + way * i
			var kind := at(c)
			if kind != FLOOR and kind != CRATE:
				break
			out[c] = way
			if kind == CRATE:
				break
	return out


## Políčka, na která postupně padají trubky, po dvojicích naproti sobě. Kruh od kraje dovnitř.
func collapse() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for ring in 3:
		var low := Vector2i.ONE * ring
		var high := SIZE - Vector2i.ONE * (ring + 1)
		# Polovina obvodu, druhou doplní zrcadlo.
		for x in range(low.x, high.x):
			_fall(out, Vector2i(x, low.y))
		for y in range(low.y, high.y):
			_fall(out, Vector2i(high.x, y))
	return out


func _fall(out: Array[Vector2i], cell: Vector2i) -> void:
	if at(cell) == FLOOR or at(cell) == CRATE:
		out.append(cell)


func _free_pairs(rng: RandomNumberGenerator) -> Array:
	var out: Array[Vector2i] = []
	for i in _tiles.size() / 2:
		var c := Vector2i(i % SIZE.x, i / SIZE.x)
		if at(c) == FLOOR and not START_ROOM.has(c) and not START_ROOM.has(mirror(c)):
			out.append(c)
	return Minigame.shuffled(out, rng)


## Zamčená kóje uzavře průchod mezi dvěma sloupy. Nikde nesmí vzniknout slepá ulička.
func _add_lockers(rng: RandomNumberGenerator) -> void:
	var left := LOCKER_PAIRS
	for c: Vector2i in _free_pairs(rng):
		if left == 0:
			return
		if (c.x + c.y) % 2 == 0 or c.x in [0, SIZE.x - 1] or c.y == 0:
			continue
		_set_pair(c, LOCKER)
		if _passages_ok():
			left -= 1
		else:
			_set_pair(c, FLOOR)


func _set_pair(cell: Vector2i, kind: int) -> void:
	set_at(cell, kind)
	set_at(mirror(cell), kind)


func _passages_ok() -> bool:
	var seen := {Vector2i.ZERO: true}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		var exits := 0
		for way in WAYS:
			if at(c + way) != FLOOR:
				continue
			exits += 1
			if not seen.has(c + way):
				seen[c + way] = true
				queue.append(c + way)
		if exits < 2:
			return false
	return seen.size() == _tiles.count(FLOOR)


func _add_crates(rng: RandomNumberGenerator) -> void:
	var places := _free_pairs(rng).slice(0, CRATE_PAIRS)
	for i in places.size():
		_set_pair(places[i], CRATE)
		if i < LOOT.size():
			loot[places[i]] = LOOT[i]
			loot[mirror(places[i])] = LOOT[i]
