class_name KocourFlat
extends RefCounted
## Půdorys bytu pro pravidla, telefon myši, scénu i roboty. Střed bytu je v nule, y míří ke kameře.
##
## Zeď zastaví všechny. Pod nízký nábytek (LOW) myš vleze a není tam vidět, kocour ho obíhá.
## Dírami ve zdi (WALL_HOLES) projde jen myš.

const HALF := Vector2(7.2, 3.8)
const DOOR := 1.6

const WALLS: Array[Rect2] = [
	# Kuchyň a koupelna | obývák: dvoje dveře, mezi nimi díra.
	Rect2(-2.7, -3.8, 0.2, 0.7), Rect2(-2.7, -1.5, 0.2, 0.85), Rect2(-2.7, -0.15, 0.2, 1.15), Rect2(-2.7, 2.6, 0.2, 1.2),
	# Kuchyň | koupelna.
	Rect2(-7.2, 0.0, 0.6, 0.2), Rect2(-5.0, 0.0, 1.1, 0.2), Rect2(-3.4, 0.0, 0.7, 0.2),
	# Obývák | ložnice.
	Rect2(2.5, -3.8, 0.2, 0.9), Rect2(2.5, -1.3, 0.2, 1.1), Rect2(2.5, 0.3, 0.2, 1.1), Rect2(2.5, 3.0, 0.2, 0.8),
]
const WALL_HOLES: Array[Vector2] = [Vector2(-2.6, -0.4), Vector2(-3.65, 0.1), Vector2(2.6, 0.05)]
## Tytéž díry jako překážka pro kocoura i pro jeho pohled. Myš je v nich v bezpečí.
const PLUGS: Array[Rect2] = [Rect2(-2.7, -0.65, 0.2, 0.5), Rect2(-3.9, 0.0, 0.5, 0.2), Rect2(2.5, -0.2, 0.2, 0.5)]

## Linka, lednice, pračka, vana, televize, skříň a komoda.
const SOLID: Array[Rect2] = [
	Rect2(-7.2, -3.8, 2.7, 0.8), Rect2(-4.5, -3.8, 0.9, 0.8),
	Rect2(-5.0, 0.2, 0.9, 0.8), Rect2(-6.6, 2.9, 2.2, 0.9),
	Rect2(-1.0, -3.8, 2.0, 0.6),
	Rect2(4.9, -3.8, 2.3, 0.8), Rect2(6.5, 2.4, 0.7, 1.4),
]
## Gauč, konferenční stolek s dekou, stůl s ubrusem a postel.
const LOW: Array[Rect2] = [
	Rect2(-1.15, 0.9, 2.3, 1.0), Rect2(-0.6, -0.95, 1.2, 0.8),
	Rect2(-6.0, -1.9, 1.5, 0.9), Rect2(4.1, -1.0, 1.7, 2.3),
]

## Světla: x, y a poloměr. Lednice dokořán, zapnutá televize a lampička u postele.
const LAMPS: Array[Vector3] = [Vector3(-4.05, -2.2, 0.85), Vector3(0.0, -2.35, 0.95), Vector3(6.5, 0.4, 0.8)]

const CAT_START := Vector2(0.0, 2.7)
## Díry v obvodové zdi, ze kterých myš začíná.
const HOLES: Array[Vector2] = [Vector2(-6.95, -0.9), Vector2(-6.95, 1.6), Vector2(6.95, -1.6), Vector2(6.95, 1.7)]

const SPOTS: Array[Vector2] = [
	Vector2(-6.6, -2.4), Vector2(-3.9, -1.9), Vector2(-3.4, -0.6), Vector2(-6.7, -0.4),
	Vector2(-3.4, 1.7), Vector2(-5.6, 1.7), Vector2(-3.5, 3.3), Vector2(-6.9, 2.6),
	Vector2(-1.8, -3.2), Vector2(0.2, -2.2), Vector2(1.8, -2.4), Vector2(-1.8, 0.4), Vector2(1.8, 0.6), Vector2(-1.7, 3.2), Vector2(1.7, 3.2),
	Vector2(3.4, -3.2), Vector2(6.4, -2.3), Vector2(3.4, 0.2), Vector2(6.6, 0.6), Vector2(3.6, 3.1), Vector2(5.6, 2.2),
]

const CELL := 0.2


static func blocks(cat: bool) -> Array[Rect2]:
	return WALLS + PLUGS + SOLID + LOW if cat else WALLS + SOLID


## Je bod pod nízkým nábytkem?
static func covered(at: Vector2) -> bool:
	return LOW.any(func(r: Rect2) -> bool: return r.has_point(at))


## Vytlačí kruh ze zdí a nábytku. Díky tomu se po nich klouže.
static func push_out(at: Vector2, radius: float, cat: bool) -> Vector2:
	var room := HALF - Vector2.ONE * radius
	for i in 4:
		at = at.clamp(-room, room)
		for r in blocks(cat):
			var edge := at.clamp(r.position, r.end)
			var gap := at.distance_to(edge)
			if gap >= radius:
				continue
			if gap > 0.0001:
				at = edge + (at - edge) / gap * radius
			else:
				at = _nearest_exit(at, r, radius)
	return at


## Střed je uvnitř obdélníku, ven jde nejbližší stranou.
static func _nearest_exit(at: Vector2, r: Rect2, radius: float) -> Vector2:
	var out := [Vector2(r.position.x - radius, at.y), Vector2(r.end.x + radius, at.y), Vector2(at.x, r.position.y - radius), Vector2(at.x, r.end.y + radius)]
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(at) < b.distance_to(at))
	return out[0]


## Kam až dojde paprsek z místa from, nejvýš far. Pod nízký nábytek nevidí.
static func ray(from: Vector2, way: Vector2, far: float) -> float:
	var best := far
	for r in blocks(true):
		var hit := _enter(from, way, r)
		if hit >= 0.0 and hit < best:
			best = hit
	return best


## Vzdálenost, ve které paprsek vstoupí do obdélníku, −1 mine. Zevnitř nula.
static func _enter(from: Vector2, way: Vector2, r: Rect2) -> float:
	var near := 0.0
	var far := INF
	for axis in 2:
		if absf(way[axis]) < 0.00001:
			if from[axis] < r.position[axis] or from[axis] > r.end[axis]:
				return -1.0
			continue
		var a: float = (r.position[axis] - from[axis]) / way[axis]
		var b: float = (r.end[axis] - from[axis]) / way[axis]
		near = maxf(near, minf(a, b))
		far = minf(far, maxf(a, b))
	return near if near <= far else -1.0


static func sees(from: Vector2, to: Vector2) -> bool:
	var gap := from.distance_to(to)
	return gap < 0.001 or ray(from, (to - from) / gap, gap) >= gap


## Okraj osvětlené plochy: paprsky v kuželu kolem facing.
static func fan(from: Vector2, facing: Vector2, half_angle: float, far: float, rays: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in rays + 1:
		var way := facing.rotated(lerpf(-half_angle, half_angle, i / float(rays)))
		out.append(from + way * minf(ray(from, way, far), _to_edge(from, way)))
	return out


static func _to_edge(from: Vector2, way: Vector2) -> float:
	var out := INF
	for axis in 2:
		if absf(way[axis]) > 0.00001:
			out = minf(out, (signf(way[axis]) * HALF[axis] - from[axis]) / way[axis])
	return out


# --- Hledání cesty, jen pro roboty a testy ---

static func cell(at: Vector2) -> Vector2i:
	return Vector2i(((at + HALF) / CELL).floor()).clamp(Vector2i.ZERO, Vector2i(HALF * 2.0 / CELL) - Vector2i.ONE)


static func nav(role: String) -> AStarGrid2D:
	var cat := role == "kocour"
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, Vector2i(HALF * 2.0 / CELL))
	grid.cell_size = Vector2.ONE * CELL
	grid.offset = Vector2.ONE * CELL / 2.0 - HALF
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var at := grid.get_point_position(Vector2i(x, y))
			# Políčko projde, když by se z něj kruh posunul jen o kousek.
			if push_out(at, 0.42 if cat else 0.2, cat).distance_to(at) > CELL * 0.75:
				grid.set_point_solid(Vector2i(x, y))
	return grid
