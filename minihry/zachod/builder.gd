class_name ZachodBuilder
extends RefCounted
## Postaví náhodný byt: dvě řady po čtyřech pokojích, dveře jako strom bez okruhů, takže špatný pokoj
## je slepá ulička. Nábytek stojí tak, aby se dalo projít všude.

const UNIT := 0.8
const WALL := 0.2
const DOOR := 2
const TRIES := 300
## Jak daleko od mísy smí cesta končit.
const GOAL_REACH := 0.84
## Šířka u zdi a hloubka.
const SIZES := {"zachod": Vector2(1.0, 1.1), "postel": Vector2(1.76, 2.3), "komoda": Vector2(1.45, 0.78), "linka": Vector2(2.76, 0.84),
		"stul": Vector2(1.6, 1.0), "vana": Vector2(2.2, 0.92), "pracka": Vector2(1.0, 1.0), "gauc": Vector2(2.1, 1.0),
		"stolek": Vector2(1.22, 0.84), "skrin": Vector2(2.36, 0.92), "kaktus": Vector2(0.9, 0.6), "susak": Vector2(1.5, 0.66)}
## Co stojí u zdi a co uprostřed. Prostředek je schválně v cestě.
const ROOMS := {"pokojik": [["komoda"], ["kaktus"]], "zachod": [["pracka"], []], "kuchyn": [["linka"], ["stul"]],
		"obyvak": [["gauc", "komoda"], ["stolek", "kaktus"]], "koupelna": [["vana", "pracka"], ["susak"]],
		"satna": [["skrin", "skrin"], ["kaktus"]], "jidelna": [["komoda"], ["stul", "kaktus"]], "pradelna": [["pracka", "pracka"], ["susak", "susak"]],
		"loznice": [["skrin"], ["susak", "stolek"]]}
const TOYS: Array[String] = ["kachna", "auticko", "kostky", "backory"]

var _rng: RandomNumberGenerator
var _flat: ZachodFlat
## Dveře: {a, b, at = střed}
var _doors: Array[Dictionary] = []
var _grid: AStarGrid2D


static func make(rng: RandomNumberGenerator) -> ZachodFlat:
	var best: ZachodFlat = null
	for i in TRIES:
		var b := ZachodBuilder.new()
		b._rng = rng
		if b._build():
			return b._flat
		if best == null and not b._flat.path(b._flat.start, b._flat.goal).is_empty():
			best = b._flat
	return best


func _build() -> bool:
	_flat = ZachodFlat.new()
	var plan := _split()
	_join_rooms(plan)
	_raise_walls(plan)
	_grid = _flat.new_grid(_flat.walls)
	var ends := _choose_ends(plan)
	if ends.is_empty():
		return false
	_name_rooms(ends[0], ends[1])
	if not _put_by_wall("zachod", ends[1]) or not _put_by_wall("postel", ends[0]):
		return false
	_furnish()
	_flat.goal = _beside(ends[1], _flat.items[0].rect, Vector2.ZERO)
	_flat.start = _beside(ends[0], _flat.items[1].rect, _to_middle(ends[0], _flat.items[1].rect))
	if ZachodFlat.gap(_flat.items[0].rect, _flat.goal) > GOAL_REACH:
		return false
	_flat._grid = null
	var route := _flat.path(_flat.start, _flat.goal)
	var far := ZachodFlat.length(route)
	if far < ZachodFlat.SHORTEST or far > ZachodFlat.LONGEST:
		return false
	_flat.seal()
	_spill_toys(route)
	return _flat.toys.size() >= 4


# --- Zdi ---

## Pokoje v jednotkách, nejdřív horní řada zleva doprava, potom dolní.
func _split() -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var top := _rng.randi_range(5, 6)
	for row in 2:
		var widths: Array = Minigame.shuffled([[5, 5, 5, 5], [4, 6, 5, 5], [4, 6, 4, 6], [6, 4, 5, 5]][_rng.randi() % 4], _rng)
		var x := 0
		for w: int in widths:
			out.append(Rect2i(x, 0 if row == 0 else top, w, top if row == 0 else 11 - top))
			x += w
	return out


## Náhodný průchod do hloubky dá dlouhé chodby a slepé konce.
func _join_rooms(plan: Array[Rect2i]) -> void:
	var seen := {}
	var stack: Array[int] = [_rng.randi() % 8]
	seen[stack[0]] = true
	while not stack.is_empty():
		var here: int = stack.back()
		var next: Array = Minigame.shuffled(range(8), _rng).filter(func(i: int) -> bool: return not seen.has(i) and _shared(plan[here], plan[i]).size() > 0)
		if next.is_empty():
			stack.pop_back()
			continue
		var to: int = next[0]
		seen[to] = true
		stack.append(to)
		var edge := _shared(plan[here], plan[to])
		var from: int = _rng.randi_range(edge[1], edge[2] - DOOR)
		_doors.append({a = here, b = to, upright = edge[0], line = edge[3], from = from})


## Společná zeď: [svislá?, od, do, kde], prázdné, když se do ní dveře nevejdou.
static func _shared(a: Rect2i, b: Rect2i) -> Array:
	for upright: bool in [true, false]:
		var along := 1 if upright else 0
		var across := 1 - along
		var line := -1
		if a.end[across] == b.position[across]:
			line = a.end[across]
		elif b.end[across] == a.position[across]:
			line = a.position[across]
		var from := maxi(a.position[along], b.position[along])
		var to := mini(a.end[along], b.end[along])
		if line >= 0 and to - from > DOOR:
			return [upright, from, to, line]
	return []


func _raise_walls(plan: Array[Rect2i]) -> void:
	var h := ZachodFlat.HALF
	var t := WALL / 2.0
	_flat.walls.append(Rect2(-h.x - t, -h.y - t, h.x * 2.0 + WALL, WALL))
	_flat.walls.append(Rect2(-h.x - t, h.y - t, h.x * 2.0 + WALL, WALL))
	_flat.walls.append(Rect2(-h.x - t, -h.y - t, WALL, h.y * 2.0 + WALL))
	_flat.walls.append(Rect2(h.x - t, -h.y - t, WALL, h.y * 2.0 + WALL))
	_wall(false, plan[0].end.y, 0, 20)
	for i in 8:
		if i % 4 < 3:
			_wall(true, plan[i].end.x, plan[i].position.y, plan[i].end.y)
	for r in plan:
		_flat.rooms.append({rect = Rect2(Vector2(r.position) * UNIT - h, Vector2(r.size) * UNIT), kind = ""})


## Zeď po čáře line od from do to, s dírami na dveře.
func _wall(upright: bool, line: int, from: int, to: int) -> void:
	var holes: Array = _doors.filter(func(d: Dictionary) -> bool:
		return d.upright == upright and d.line == line and d.from >= from and d.from + DOOR <= to).map(func(d: Dictionary) -> int: return d.from)
	holes.sort()
	holes.append(to)
	var at := from
	for hole: int in holes:
		if hole > at:
			# U sousední zdi se přesah schová v ní, u dveří zeď končí přesně.
			var a := at * UNIT - (WALL / 2.0 if at == from else 0.0)
			var b := hole * UNIT + (WALL / 2.0 if hole == to else 0.0)
			var r := Rect2(line * UNIT - WALL / 2.0, a, WALL, b - a) if upright else Rect2(a, line * UNIT - WALL / 2.0, b - a, WALL)
			r.position -= ZachodFlat.HALF
			_flat.walls.append(r)
		at = hole + DOOR


func _door_at(d: Dictionary) -> Vector2:
	var middle: float = d.from + DOOR / 2.0
	return (Vector2(d.line, middle) if d.upright else Vector2(middle, d.line)) * UNIT - ZachodFlat.HALF


# --- Pokoje a nábytek ---

## Postel a záchod: dvojice pokojů, mezi kterými je to správně daleko.
func _choose_ends(plan: Array[Rect2i]) -> Array:
	var good := []
	for a in 8:
		for b in 8:
			if a == b:
				continue
			var far := ZachodFlat.length(ZachodFlat._between(_grid, _flat.rooms[a].rect.get_center(), _flat.rooms[b].rect.get_center()))
			if far >= ZachodFlat.SHORTEST and far <= ZachodFlat.LONGEST - 1.0:
				good.append([a, b])
	return good[_rng.randi() % good.size()] if not good.is_empty() else []


func _name_rooms(from: int, to: int) -> void:
	var kinds: Array = Minigame.shuffled(ROOMS.keys().filter(func(k: String) -> bool: return k != "pokojik" and k != "zachod"), _rng)
	for i in 8:
		_flat.rooms[i].kind = "pokojik" if i == from else ("zachod" if i == to else kinds.pop_back())


func _furnish() -> void:
	for i in 8:
		var things: Array = ROOMS[_flat.rooms[i].kind]
		for kind: String in things[0]:
			_put_by_wall(kind, i)
		for kind: String in things[1]:
			_put_in_the_middle(kind, i)


func _put_by_wall(kind: String, room: int) -> bool:
	var inner: Rect2 = (_flat.rooms[room].rect as Rect2).grow(-WALL / 2.0 - 0.02)
	for i in 14:
		var side := _rng.randi() % 4
		var size: Vector2 = SIZES[kind] if side < 2 else Vector2(SIZES[kind].y, SIZES[kind].x)
		if size.x > inner.size.x or size.y > inner.size.y:
			continue
		var slip := inner.position + (inner.size - size) * Vector2(_rng.randf(), _rng.randf())
		match side:
			0: slip.y = inner.position.y
			1: slip.y = inner.end.y - size.y
			2: slip.x = inner.position.x
			3: slip.x = inner.end.x - size.x
		if _put(kind, Rect2(slip, size), [0.0, PI, PI / 2.0, -PI / 2.0][side], room):
			return true
	return false


func _put_in_the_middle(kind: String, room: int) -> void:
	var inner: Rect2 = (_flat.rooms[room].rect as Rect2).grow(-0.75)
	for i in 10:
		var turned := _rng.randi() % 2 == 1
		var size: Vector2 = Vector2(SIZES[kind].y, SIZES[kind].x) if turned else SIZES[kind]
		if size.x > inner.size.x or size.y > inner.size.y:
			continue
		if _put(kind, Rect2(inner.position + (inner.size - size) * Vector2(_rng.randf(), _rng.randf()), size), PI / 2.0 if turned else 0.0, room):
			return


## Postaví věc, když nepřekáží jiné, nestojí ve dveřích a nikoho nezavře.
func _put(kind: String, r: Rect2, turn: float, room: int) -> bool:
	for i in _flat.items:
		if (i.rect as Rect2).grow(0.06).intersects(r):
			return false
	var points: Array[Vector2] = []
	for d in _doors:
		if d.a == room or d.b == room:
			points.append(_door_at(d))
			if ZachodFlat.gap(r, points.back()) < 1.0:
				return false
	# Před záchodem a u postele musí být kde stát.
	var item := {kind = kind, rect = r, turn = turn}
	for i: Dictionary in _flat.items.filter(func(i: Dictionary) -> bool: return i.kind in ["zachod", "postel"]) + [item]:
		if i.kind == "zachod" and (_flat.rooms[room].rect as Rect2).encloses(i.rect):
			points.append((i.rect as Rect2).get_center() + Vector2.DOWN.rotated(-i.turn) * 1.35)
	var closed := ZachodFlat.block(_grid, r)
	if not _all_joined(points):
		for c in closed:
			_grid.set_point_solid(c, false)
		return false
	_flat.items.append(item)
	return true


func _all_joined(points: Array[Vector2]) -> bool:
	for i in range(1, points.size()):
		if ZachodFlat._between(_grid, points[0], points[i]).is_empty():
			return false
	return true


func _to_middle(room: int, r: Rect2) -> Vector2:
	var way: Vector2 = _flat.rooms[room].rect.get_center() - r.get_center()
	return Vector2(signf(way.x), 0) if absf(way.x) > absf(way.y) else Vector2(0, signf(way.y))


## Místo na stání co nejblíž věci, ve stejném pokoji. way říká, na které její straně.
func _beside(room: int, r: Rect2, way: Vector2) -> Vector2:
	var wish := r.get_center() + way * (absf(way.x) * r.size.x + absf(way.y) * r.size.y) * 0.5 + way * 0.55
	var inner: Rect2 = _flat.rooms[room].rect
	var best := Vector2.INF
	for y in range(ZachodFlat.cell(inner.position).y, ZachodFlat.cell(inner.end).y + 1):
		for x in range(ZachodFlat.cell(inner.position).x, ZachodFlat.cell(inner.end).x + 1):
			var at := _grid.get_point_position(Vector2i(x, y))
			if not _grid.is_point_solid(Vector2i(x, y)) and _miss(at, r, wish, way) < _miss(best, r, wish, way):
				best = at
	return best


static func _miss(at: Vector2, r: Rect2, wish: Vector2, way: Vector2) -> float:
	return ZachodFlat.gap(r, at) if way == Vector2.ZERO else at.distance_to(wish)


# --- Hračky ---

## Hračky leží u cesty tak, aby se daly obejít, ale kdo spěchá, šlápne na ně.
func _spill_toys(route: PackedVector2Array) -> void:
	var with_toys := _flat.new_grid(_flat.solids())
	for i in 60:
		if _flat.toys.size() >= 7:
			return
		var k := _rng.randi_range(5, route.size() - 5)
		var at := route[k] + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 0.5)
		if at.distance_to(_flat.start) < 1.6 or at.distance_to(_flat.goal) < 1.0 or not _open(at):
			continue
		var closed := ZachodFlat.block(with_toys, Rect2(at, Vector2.ZERO).grow(ZachodFlat.TOY_RADIUS * 0.8))
		if ZachodFlat._between(with_toys, _flat.start, _flat.goal).is_empty():
			for c in closed:
				with_toys.set_point_solid(c, false)
			continue
		_flat.toys.append({id = _flat.toys.size(), kind = TOYS[_rng.randi() % TOYS.size()], pos = at})


func _open(at: Vector2) -> bool:
	return _flat.toys.all(func(t: Dictionary) -> bool: return t.pos.distance_to(at) > 1.5) \
			and _flat.solids().all(func(r: Rect2) -> bool: return ZachodFlat.gap(r, at) > 0.3)
