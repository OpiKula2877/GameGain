class_name CestaRoute
extends RefCounted
## Jedna trasa kreslená prstem. Vede ji logika na PC a úplně stejně i telefon, aby čára nečekala na síť.
##
## Začíná se u hospody. Zvednutý prst smí pokračovat od konce čáry, dotyk na čáře ji od toho místa smaže.
## Překážky trasa obejde sama. Domů dojde, jakmile se po zastávce v obou půlkách dvora dostane ke vchodu.

const STEP := 0.3
const VISIT := 0.9
const REACH := 1.35
## Od takové vzdálenosti už člověk vidí na zvonky a je doma. Mezi vchodem a posledním výkopem se tak nedá
## projít na druhou stranu dvora.
const HOME := 1.75
const RUBBER := 0.65

var points := PackedVector2Array()
## Čísla zastávek v pořadí, v jakém na ně přišla řada.
var visited: Array[int] = []
var home := false
var length := 0.0

## Dál nohy neponesou.
var longest := INF

var _stops: PackedVector2Array
var _blocks: PackedVector2Array
var _finger := Vector2.ZERO
var _drawing := false


func _init(stops: PackedVector2Array, blocks: PackedVector2Array) -> void:
	_stops = stops
	_blocks = blocks
	if not stops.is_empty():
		longest = CestaYard.longest(stops)


## Převezme trasu podle PC, třeba po výpadku telefonu.
func adopt(other: PackedVector2Array, at_home: bool) -> void:
	points = other.duplicate()
	home = at_home
	_drawing = false
	_count()


## Další body prstu. start = prst právě dopadl.
func stroke(fingers: PackedVector2Array, start: bool) -> void:
	if home or fingers.is_empty():
		return
	if start:
		_drawing = _grab(fingers[0])
	if not _drawing:
		return
	for f in fingers:
		_follow(f, longest)
		if home:
			return


## Vypršel čas. Kdo má obě zastávky, dojde domů po slepu, ostatní usnou, kde jsou.
func finish() -> void:
	if not home and ready():
		_finger = points[-1]
		_follow(CestaYard.DOOR, INF)


func tired() -> bool:
	return length > longest - STEP * 2.0


## Byla zastávka v půlce u hospody (false), nebo u vchodu (true)?
func has_half(at_door: bool) -> bool:
	return visited.any(func(i: int) -> bool: return CestaYard.far(_stops[i]) == at_door)


## Co ještě chybí: 0 zastávka u hospody, 1 zastávka u vchodu, 2 už jen domů.
func missing() -> int:
	return 0 if not has_half(false) else 1 if not has_half(true) else 2


func ready() -> bool:
	return has_half(false) and has_half(true)


func _grab(at: Vector2) -> bool:
	if at.distance_to(CestaYard.PUB) < REACH:
		points = PackedVector2Array([CestaYard.PUB])
	elif points.is_empty():
		return false
	elif at.distance_to(points[-1]) > REACH:
		var nearest := 0
		for i in points.size():
			if at.distance_to(points[i]) < at.distance_to(points[nearest]):
				nearest = i
		if at.distance_to(points[nearest]) > RUBBER:
			return false
		points.resize(nearest + 1)
	_count()
	_finger = points[-1]
	return true


func _count() -> void:
	visited.clear()
	length = 0.0
	for i in points.size():
		length += points[i].distance_to(points[i - 1]) if i > 0 else 0.0
		_visit(points[i])


func _visit(at: Vector2) -> void:
	for i in _stops.size():
		if not visited.has(i) and at.distance_to(_stops[i]) < VISIT:
			visited.append(i)


## Jde po malých krocích za prstem, i když mezi dvěma zprávami přeskočil půl dvora.
func _follow(to: Vector2, most: float) -> void:
	var limit := CestaYard.HALF - Vector2.ONE * 0.25
	to = to.clamp(-limit, limit)
	var from := _finger
	_finger = to
	var steps := maxi(1, ceili(from.distance_to(to) / 0.2))
	for k in range(1, steps + 1):
		_go(_outside(from.lerp(to, k / float(steps))), most)
		if home:
			return


func _outside(at: Vector2) -> Vector2:
	for b in _blocks:
		var r := CestaYard.RADIUS + CestaYard.ROOM
		if at.distance_to(b) < r:
			at = b + (at - b).normalized() * r if at != b else b + Vector2(r, 0)
	return at


func _go(to: Vector2, most: float) -> void:
	for b in _blocks:
		# Prst přejel překážku skrz, trasa ji obejde kratší stranou.
		if Geometry2D.get_closest_point_to_segment(b, points[-1], to).distance_to(b) < CestaYard.RADIUS:
			var from := (points[-1] - b).angle()
			var turn := angle_difference(from, (to - b).angle())
			var r := CestaYard.RADIUS + CestaYard.ROOM
			var steps := ceili(absf(turn) * r / STEP)
			for k in range(1, steps):
				_add(b + Vector2.from_angle(from + turn * k / steps) * r, most)
	if points[-1].distance_to(to) >= STEP:
		_add(to, most)


func _add(at: Vector2, most: float) -> void:
	var step := points[-1].distance_to(at)
	if home or length + step > most:
		return
	points.append(at)
	length += step
	_visit(at)
	if ready() and at.distance_to(CestaYard.DOOR) < HOME:
		length += at.distance_to(CestaYard.DOOR)
		points.append(CestaYard.DOOR)
		home = true
		_drawing = false


# --- Porovnání dvou tras ---

## Pro každý úsek trasy a: 1, když kousek vedle vede trasa b stejným směrem. Kdo se jen potkají v protisměru,
## nejdou spolu. Jinak by stačilo projít obě strany dvora, každý z jiného konce.
static func common(a: PackedVector2Array, b: PackedVector2Array, near: float) -> PackedByteArray:
	var out := PackedByteArray()
	for i in range(1, a.size()):
		var middle := (a[i] + a[i - 1]) / 2.0
		var close := false
		for k in range(1, b.size()):
			if (a[i] - a[i - 1]).dot(b[k] - b[k - 1]) > 0.0 and Geometry2D.get_closest_point_to_segment(middle, b[k - 1], b[k]).distance_squared_to(middle) < near * near:
				close = true
				break
		out.append(int(close))
	return out


## Jaká část trasy je společná, 0 až 1.
static func part(a: PackedVector2Array, flags: PackedByteArray) -> float:
	var whole := 0.0
	var both := 0.0
	for i in flags.size():
		var step := a[i].distance_to(a[i + 1])
		whole += step
		both += step * flags[i]
	return both / whole if whole > 0.0 else 0.0
