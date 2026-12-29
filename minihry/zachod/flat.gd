class_name ZachodFlat
extends RefCounted
## Půdorys bytu 16 × 8,8 m kolem počátku: zdi, nábytek, hračky a cesta z postele na záchod.
## Staví ho ZachodBuilder. Osa y půdorysu je ve scéně osa z.

const HALF := Vector2(8.0, 4.4)
## Meze délky cesty, aby byl každý byt podobně těžký.
const SHORTEST := 19.0
const LONGEST := 28.0
## Rozteč bodů, po kterých se hledá cesta, a kolik místa kolem sebe potřebují.
const GRID := 0.4
const CLEAR := 0.42
const TOY_RADIUS := 0.2

var walls: Array[Rect2] = []
## {kind, rect, turn}, turn je natočení modelu ve scéně. Záchod je vždycky první.
var items: Array[Dictionary] = []
## {rect, kind}
var rooms: Array[Dictionary] = []
## {id, kind, pos}. Na plánu nejsou.
var toys: Array[Dictionary] = []
var start := Vector2.ZERO
var goal := Vector2.ZERO

var _grid: AStarGrid2D


func solids() -> Array[Rect2]:
	var out := walls.duplicate()
	for i in items:
		out.append(i.rect)
	return out


# --- Cesty ---

func new_grid(rects: Array[Rect2]) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, roundi(HALF.x * 2.0 / GRID) + 1, roundi(HALF.y * 2.0 / GRID) + 1)
	grid.cell_size = Vector2.ONE * GRID
	grid.offset = -HALF
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for r in rects:
		block(grid, r)
	return grid


## Zavře body, kde by se postava nevešla. Vrátí, které zavřela nově.
static func block(grid: AStarGrid2D, r: Rect2) -> Array[Vector2i]:
	var fresh: Array[Vector2i] = []
	var area := r.grow(CLEAR)
	var from := cell(area.position).max(Vector2i.ZERO)
	var to := (cell(area.end) + Vector2i.ONE).min(grid.region.size - Vector2i.ONE)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var c := Vector2i(x, y)
			var at := grid.get_point_position(c)
			if not grid.is_point_solid(c) and at.distance_to(at.clamp(r.position, r.end)) < CLEAR:
				grid.set_point_solid(c)
				fresh.append(c)
	return fresh


static func cell(at: Vector2) -> Vector2i:
	return Vector2i(((at + HALF) / GRID).round())


func grid() -> AStarGrid2D:
	if _grid == null:
		_grid = new_grid(solids())
	return _grid


func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	return _between(grid(), from, to)


func path_around_toys() -> PackedVector2Array:
	var all := solids()
	for toy in toys:
		all.append(Rect2(toy.pos, Vector2.ZERO).grow(TOY_RADIUS * 0.8))
	return _between(new_grid(all), start, goal)


static func _between(on: AStarGrid2D, from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := cell(from)
	var b := cell(to)
	if not on.is_in_boundsv(a) or not on.is_in_boundsv(b) or on.is_point_solid(a) or on.is_point_solid(b):
		return PackedVector2Array()
	return on.get_point_path(a, b)


static func length(route: PackedVector2Array) -> float:
	var sum := 0.0
	for i in range(1, route.size()):
		sum += route[i].distance_to(route[i - 1])
	return sum


## Zavře kouty za nábytkem, do kterých se od postele nedá dojít.
func seal() -> void:
	var open := {cell(start): true}
	var queue: Array[Vector2i] = [cell(start)]
	while not queue.is_empty():
		var here: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var c := here + step
			if grid().is_in_boundsv(c) and not grid().is_point_solid(c) and not open.has(c):
				open[c] = true
				queue.append(c)
	for y in grid().region.size.y:
		for x in grid().region.size.x:
			if not open.has(Vector2i(x, y)):
				grid().set_point_solid(Vector2i(x, y))


## Došlo se? Musí to být ve stejném pokoji, přes zeď se to nepočítá.
func at_toilet(at: Vector2, reach: float) -> bool:
	var seat: Rect2 = items[0].rect
	return gap(seat, at) < reach and rooms.any(func(r: Dictionary) -> bool: return r.rect.encloses(seat) and r.rect.has_point(at))


## Nejbližší místo, kde se dá stát.
func free_near(at: Vector2) -> Vector2:
	var middle := cell(at)
	var best := at
	var least := INF
	for y in range(-8, 9):
		for x in range(-8, 9):
			var c := middle + Vector2i(x, y)
			if grid().is_in_boundsv(c) and not grid().is_point_solid(c):
				var spot := grid().get_point_position(c)
				if spot.distance_to(at) < least:
					least = spot.distance_to(at)
					best = spot
	return best


# --- Co je vidět ---

func plan() -> Dictionary:
	return {walls = walls, items = items, rooms = rooms, start = start}


## Jen to, co leží v kruhu světla. Zdi a podlahy se na jeho okraji uříznou, ať scéna neví nic navíc.
func lit(at: Vector2, reach: float) -> Dictionary:
	var out := {walls = [], floors = [], items = [], toys = []}
	for w in walls:
		var piece := cut(w, at, reach)
		if piece.has_area():
			out.walls.append(piece)
	for room in rooms:
		var piece := cut(room.rect, at, reach)
		if piece.has_area():
			out.floors.append({rect = piece, kind = room.kind})
	for i in items:
		if gap(i.rect, at) < reach:
			out.items.append(i)
	for toy in toys:
		if toy.pos.distance_to(at) < reach:
			out.toys.append(toy.duplicate())
	return out


static func gap(r: Rect2, at: Vector2) -> float:
	return at.distance_to(at.clamp(r.position, r.end))


## Nejmenší obdélník kolem průniku obdélníku s kruhem.
static func cut(r: Rect2, at: Vector2, reach: float) -> Rect2:
	var off := at.clamp(r.position, r.end) - at
	if off.length() >= reach:
		return Rect2()
	var wide := sqrt(reach * reach - off.y * off.y)
	var tall := sqrt(reach * reach - off.x * off.x)
	return r.intersection(Rect2(at - Vector2(wide, tall), Vector2(wide, tall) * 2.0))
