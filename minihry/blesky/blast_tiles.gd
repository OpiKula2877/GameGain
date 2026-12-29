class_name BlastTiles
## Šestiúhelníkové dlaždice kruhové arény: kde leží, která je pod nohama a kdo ještě stojí.

const RINGS := 4
## Vzdálenost středů sousedů.
const STEP := 1.35
const SIDE := STEP / 1.7320508
## O kolik smí střed figurky přesahovat přes hranu.
const GRACE := 0.14

## Středy dlaždic, pořadí je stejné v logice i ve scéně.
static var CELLS: PackedVector2Array = _cells()


static func _cells() -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in range(-RINGS, RINGS + 1):
		for r in range(maxi(-RINGS, -q - RINGS), mini(RINGS, -q + RINGS) + 1):
			out.append(Vector2(STEP * (q + r / 2.0), SIDE * 1.5 * r))
	return out


## Nejbližší dlaždice, −1 mimo arénu.
static func at(pos: Vector2) -> int:
	var best := -1
	var gap := SIDE + 0.1
	for i in CELLS.size():
		var d := CELLS[i].distance_to(pos)
		if d < gap:
			gap = d
			best = i
	return best


static func holds(tiles: PackedFloat32Array, pos: Vector2) -> bool:
	for i in CELLS.size():
		if tiles[i] > 0.0 and CELLS[i].distance_to(pos) < SIDE * 0.93 + GRACE:
			return true
	return false


static func neighbours(i: int) -> Array[int]:
	var out: Array[int] = []
	for k in CELLS.size():
		if k != i and CELLS[k].distance_to(CELLS[i]) < STEP * 1.1:
			out.append(k)
	return out
