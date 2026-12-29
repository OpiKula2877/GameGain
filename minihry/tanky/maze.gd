class_name TankMaze
extends RefCounted
## Bludiště pro tanky: políčka 1 × 1 a tenké zdi mezi nimi. Je souměrné podle středu, takže
## oba hráči mají stejné podmínky, a skoro nikde nejsou slepé uličky.

const SIZE := Vector2i(13, 7)
## Polovina tloušťky zdi.
const THICK := 0.07
## Podíl zdí, které se po vytvoření bludiště ještě proboří.
const OPEN_SHARE := 0.07

## Zeď (x, y, 0) stojí vpravo od políčka, (x, y, 1) pod ním. Klíče slovníku, hodnota je vždy true.
var walls := {}

## Políčko -> obdélníky zdí v okolí, aby se nárazy nepočítaly proti celému bludišti.
var _near := {}


func _init(rng: RandomNumberGenerator) -> void:
	var order: Array[Vector3i] = []
	for x in SIZE.x:
		for y in SIZE.y:
			if x + 1 < SIZE.x:
				order.append(Vector3i(x, y, 0))
			if y + 1 < SIZE.y:
				order.append(Vector3i(x, y, 1))
	for w in order:
		walls[w] = true
	order.assign(Minigame.shuffled(order, rng))
	_connect(order)
	_open_dead_ends(rng)
	var rest: Array = Minigame.shuffled(walls.keys(), rng)
	for i in int(rest.size() * OPEN_SHARE * 0.5):
		_remove(rest[i])
	build_index()


static func mirror(w: Vector3i) -> Vector3i:
	return Vector3i(SIZE.x - (2 if w.z == 0 else 1) - w.x, SIZE.y - (1 if w.z == 0 else 2) - w.y, w.z)


func _remove(w: Vector3i) -> void:
	walls.erase(w)
	walls.erase(mirror(w))


## Boří zdi mezi částmi, které spolu ještě nesouvisejí.
func _connect(order: Array[Vector3i]) -> void:
	var group := {}
	for x in SIZE.x:
		for y in SIZE.y:
			group[Vector2i(x, y)] = Vector2i(x, y)
	for w in order:
		var joined := false
		for one: Vector3i in [w, mirror(w)]:
			var a: Vector2i = group[Vector2i(one.x, one.y)]
			var b: Vector2i = group[_other(one)]
			if a == b:
				continue
			joined = true
			for c: Vector2i in group:
				if group[c] == b:
					group[c] = a
		if joined:
			_remove(w)


func _open_dead_ends(rng: RandomNumberGenerator) -> void:
	for x in SIZE.x:
		for y in SIZE.y:
			var c := Vector2i(x, y)
			if exits(c).size() > 1:
				continue
			var closed: Array = _around(c).filter(func(w: Vector3i) -> bool: return walls.has(w))
			_remove(closed[rng.randi() % closed.size()])


static func _other(w: Vector3i) -> Vector2i:
	return Vector2i(w.x + 1, w.y) if w.z == 0 else Vector2i(w.x, w.y + 1)


## Místa zdí kolem políčka bez vnějšího okraje.
static func _around(c: Vector2i) -> Array:
	var out := []
	if c.x + 1 < SIZE.x:
		out.append(Vector3i(c.x, c.y, 0))
	if c.x > 0:
		out.append(Vector3i(c.x - 1, c.y, 0))
	if c.y + 1 < SIZE.y:
		out.append(Vector3i(c.x, c.y, 1))
	if c.y > 0:
		out.append(Vector3i(c.x, c.y - 1, 1))
	return out


## Sousední políčka, na která se dá přejet.
func exits(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for w: Vector3i in _around(c):
		if not walls.has(w):
			out.append(_other(w) if Vector2i(w.x, w.y) == c else Vector2i(w.x, w.y))
	return out


## Políčko -> počet kroků od from.
func distances(from: Vector2i) -> Dictionary:
	var out := {from: 0}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for next in exits(c):
			if not out.has(next):
				out[next] = out[c] + 1
				queue.append(next)
	return out


## Volat po každé změně walls.
func build_index() -> void:
	_near.clear()
	var all: Array[Rect2] = [Rect2(-1, -1, SIZE.x + 2, 1 + THICK), Rect2(-1, SIZE.y - THICK, SIZE.x + 2, 1 + THICK),
			Rect2(-1, -1, 1 + THICK, SIZE.y + 2), Rect2(SIZE.x - THICK, -1, 1 + THICK, SIZE.y + 2)]
	for w: Vector3i in walls:
		all.append(rect_of(w))
	for x in SIZE.x:
		for y in SIZE.y:
			var zone := Rect2(x, y, 1, 1).grow(0.5)
			_near[Vector2i(x, y)] = all.filter(func(r: Rect2) -> bool: return r.intersects(zone))


static func rect_of(w: Vector3i) -> Rect2:
	if w.z == 0:
		return Rect2(w.x + 1 - THICK, w.y - THICK, THICK * 2.0, 1.0 + THICK * 2.0)
	return Rect2(w.x - THICK, w.y + 1 - THICK, 1.0 + THICK * 2.0, THICK * 2.0)


func _rects(at: Vector2) -> Array:
	return _near[Vector2i(at).clamp(Vector2i.ZERO, SIZE - Vector2i.ONE)]


func touches(at: Vector2, radius: float) -> bool:
	for r: Rect2 in _rects(at):
		if at.distance_squared_to(at.clamp(r.position, r.end)) < radius * radius:
			return true
	return false


## Vytlačí kruh ze zdí. Díky tomu tank po zdi klouže a nezasekne se o roh.
func push_out(at: Vector2, radius: float) -> Vector2:
	for i in 3:
		for r: Rect2 in _rects(at):
			var wall := at.clamp(r.position, r.end)
			var gap := at.distance_to(wall)
			if gap > 0.0001 and gap < radius:
				at = wall + (at - wall) / gap * radius
	return at


## Je mezi dvěma místy volná přímka?
func sees(from: Vector2, to: Vector2) -> bool:
	var steps := ceili(from.distance_to(to) / 0.08)
	for i in steps:
		if touches(from.lerp(to, i / float(steps)), 0.08):
			return false
	return true
