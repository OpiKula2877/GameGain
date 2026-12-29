class_name StehovaniCouch
extends RefCounted
## Tuhý gauč, který drží dva lidé za konce. Každý táhne svůj konec, gauč se podle toho posouvá a točí.
##
## Tvar jsou dvě kapsle v jedné ose: tlustá je gauč, tenká a delší i ti, co ho nesou. Krok nikdy neskončí
## ve zdi: co nejde vytlačit, to se vrátí na místo, kde gauč byl. Každá cesta dovnitř proto vede i ven.

const SPEED := 2.2
## Gauč je těžký: rozjíždí se i brzdí pomalu.
const GRIP := 4.0
## Od středu gauče k rukám, tam působí páka.
const ARM := 1.4
const CORE := 0.68
const THICK := 0.42
const PERSON := 0.3
const INERTIA := 0.75
const SLOP := 0.012
## Rychlost proti překážce, která už je náraz. Pomalé opření se odpouští.
const BUMP := 0.6

var pos := StehovaniStairs.START
var angle := 0.0
## Rychlosti konců.
var _vel: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]


func end(p: int) -> Vector2:
	return pos + Vector2.from_angle(angle) * (ARM if p == 1 else -ARM)


func stop() -> void:
	_vel = [Vector2.ZERO, Vector2.ZERO]


## Jeden krok. obstacles = {walls: Array[Rect2], circles: [{at, r, …}]}.
## Vrátí nejprudší náraz {power, at, what} nebo {}, když se nic nestalo.
func step(delta: float, ways: Array[Vector2], obstacles: Dictionary) -> Dictionary:
	for p in 2:
		_vel[p] = _vel[p].lerp(ways[p] * SPEED, 1.0 - exp(-GRIP * delta))
	var axis := Vector2.from_angle(angle)
	var slide := (_vel[0] + _vel[1]) / 2.0
	var spin := (_vel[1] - _vel[0]).dot(axis.orthogonal() * -1.0) / (2.0 * ARM)
	var was := pos
	var was_angle := angle
	pos += slide * delta
	angle += spin * delta
	var hit := {}
	var contacts := _contacts(obstacles)
	if not contacts.is_empty():
		hit = _worst(contacts, slide, spin)
		_push_out(contacts, obstacles)
		if depth(obstacles) > SLOP:
			_fall_back(was, was_angle, slide * delta, spin * delta, obstacles)
	# Dál se pokračuje jen tím, co se opravdu povedlo.
	slide = (pos - was) / delta
	spin = angle_difference(was_angle, angle) / delta
	angle = wrapf(angle, -PI, PI)
	axis = Vector2.from_angle(angle)
	for p in 2:
		_vel[p] = slide + axis.orthogonal() * -1.0 * spin * (ARM if p == 1 else -ARM)
	return hit


func _worst(contacts: Array[Dictionary], slide: Vector2, spin: float) -> Dictionary:
	var out := {}
	for c in contacts:
		var arm: Vector2 = c.at - pos
		var speed: float = -(slide + Vector2(-arm.y, arm.x) * spin).dot(c.normal)
		if speed > BUMP and speed > out.get("power", 0.0):
			out = {power = speed, at = c.at, what = c.what}
	return out


## Postupně vytlačí gauč ze všeho, čeho se dotkl. Rohem se přitom může i pootočit.
func _push_out(contacts: Array[Dictionary], obstacles: Dictionary) -> void:
	for i in 10:
		if contacts.is_empty():
			return
		for c in contacts:
			var turn: float = (c.at - pos).cross(c.normal)
			var share: float = c.depth * 0.7 / (1.0 + turn * turn / INERTIA)
			pos += c.normal * share
			angle += share * turn / INERTIA
		contacts = _contacts(obstacles)


func _fall_back(was: Vector2, was_angle: float, slide: Vector2, turn: float, obstacles: Dictionary) -> void:
	for option: Array in [[slide, 0.0], [Vector2.ZERO, turn], [Vector2(slide.x, 0), 0.0], [Vector2(0, slide.y), 0.0]]:
		pos = was + option[0]
		angle = was_angle + option[1]
		if depth(obstacles) <= SLOP:
			return
	pos = was
	angle = was_angle


## Jak hluboko je gauč v nejhorší překážce.
func depth(obstacles: Dictionary) -> float:
	var most := 0.0
	for c in _contacts(obstacles):
		most = maxf(most, c.depth)
	return most


## Vešel by se vedle gauče ještě kruh?
func clear_of(at: Vector2, r: float) -> bool:
	return _circle(at, r, 0.0, null).is_empty()


func _contacts(obstacles: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var axis := Vector2.from_angle(angle)
	for wall: Rect2 in obstacles.walls:
		if not wall.grow(ARM + PERSON).has_point(pos):
			continue
		for shape: Array in [[ARM, PERSON], [CORE, THICK]]:
			_against_wall(out, wall, axis * shape[0], shape[1])
	for c: Dictionary in obstacles.circles:
		out.append_array(_circle(c.at, c.r, 0.0, c))
	return out


func _against_wall(out: Array[Dictionary], wall: Rect2, half: Vector2, r: float) -> void:
	var a := pos - half
	var b := pos + half
	for tip: Vector2 in [a, b]:
		var near := tip.clamp(wall.position, wall.end)
		_touch(out, tip - near, r, near, null)
	for corner: Vector2 in [wall.position, wall.end, Vector2(wall.position.x, wall.end.y), Vector2(wall.end.x, wall.position.y)]:
		_touch(out, Geometry2D.get_closest_point_to_segment(corner, a, b) - corner, r, corner, null)


func _circle(at: Vector2, r: float, room: float, what: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if pos.distance_squared_to(at) > pow(ARM + THICK + r + room, 2.0):
		return out
	var axis := Vector2.from_angle(angle)
	for shape: Array in [[ARM, PERSON], [CORE, THICK]]:
		var near := Geometry2D.get_closest_point_to_segment(at, pos - axis * shape[0], pos + axis * shape[0])
		_touch(out, near - at, shape[1] + r + room, at + (near - at).normalized() * r, what)
	return out


func _touch(out: Array[Dictionary], away: Vector2, reach: float, at: Vector2, what: Variant) -> void:
	var gap := away.length()
	if gap < reach and gap > 0.0001:
		out.append({normal = away / gap, depth = reach - gap, at = at, what = what})
