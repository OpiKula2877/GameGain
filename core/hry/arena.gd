class_name Arena
extends RefCounted
## Pohyb a srážky kruhů při pohledu shora. Počítá se pevným krokem, takže na rychlosti PC nezáleží.
## Osa x míří doprava, y k hráči (ve scéně je to osa z).

const STEP := 1.0 / 60.0


class Body:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var radius := 0.4
	var mass := 1.0
	## Zrychlení, kterým se těleso samo žene.
	var push := Vector2.ZERO
	## Tření za sekundu. Největší rychlost je push / drag.
	var drag := 4.0
	## Nehne se, třeba sloup.
	var fixed := false


var bodies: Array[Body] = []
## Pevné strany obdélníku: "vlevo", "vpravo", "nahore", "dole". Ostatními se dá vypadnout.
var solid: Array = []
## Pružnost nárazů, 0 až 1.
var bounce := 0.6

var _half := Vector2.ZERO
var _radius := 0.0
var _wall := false
var _rest := 0.0


static func rect(size: Vector2, walls := false) -> Arena:
	var a := Arena.new()
	a._half = size / 2.0
	if walls:
		a.solid = ["vlevo", "vpravo", "nahore", "dole"]
	return a


static func circle(radius: float, walls := false) -> Arena:
	var a := Arena.new()
	a._radius = radius
	a._wall = walls
	return a


func add(pos: Vector2, radius: float, mass := 1.0) -> Body:
	var b := Body.new()
	b.pos = pos
	b.radius = radius
	b.mass = mass
	bodies.append(b)
	return b


## Posune všechno o delta. Vrátí nárazy [{a = těleso, b = těleso nebo null pro zeď, power = rychlost nárazu}].
func tick(delta: float) -> Array:
	var hits: Array = []
	_rest += delta
	while _rest >= STEP:
		_rest -= STEP
		_step(hits)
	return hits


## Poloha pro kreslení, dopočítaná mezi kroky.
func shown(b: Body) -> Vector2:
	return b.pos + b.vel * _rest


## Střed tělesa je za okrajem.
func is_out(b: Body) -> bool:
	if _radius > 0.0:
		return b.pos.length() > _radius
	return absf(b.pos.x) > _half.x or absf(b.pos.y) > _half.y


func _step(hits: Array) -> void:
	for b in bodies:
		if b.fixed:
			b.vel = Vector2.ZERO
			continue
		b.vel += b.push * STEP
		b.vel *= exp(-b.drag * STEP)
		b.pos += b.vel * STEP
	for i in bodies.size():
		for j in range(i + 1, bodies.size()):
			_collide(bodies[i], bodies[j], hits)
	for b in bodies:
		if not b.fixed:
			_keep_inside(b, hits)


func _collide(a: Body, b: Body, hits: Array) -> void:
	var gap := b.pos - a.pos
	var depth := a.radius + b.radius - gap.length()
	if depth <= 0.0 or (a.fixed and b.fixed):
		return
	var way := gap.normalized() if gap.length() > 0.001 else Vector2.RIGHT
	var light_a := 0.0 if a.fixed else 1.0 / a.mass
	var light_b := 0.0 if b.fixed else 1.0 / b.mass
	var share := light_a + light_b
	a.pos -= way * depth * light_a / share
	b.pos += way * depth * light_b / share
	var closing := (a.vel - b.vel).dot(way)
	if closing <= 0.0:
		return
	var impulse := way * closing * (1.0 + bounce) / share
	a.vel -= impulse * light_a
	b.vel += impulse * light_b
	if closing > 0.5:
		hits.append({a = a, b = b, power = closing})


func _keep_inside(b: Body, hits: Array) -> void:
	if _radius > 0.0:
		var room := _radius - b.radius
		if _wall and b.pos.length() > room:
			var out := b.pos.normalized()
			b.pos = out * room
			_bump(b, -out, hits)
		return
	var room := _half - Vector2.ONE * b.radius
	if solid.has("vlevo") and b.pos.x < -room.x:
		b.pos.x = -room.x
		_bump(b, Vector2.RIGHT, hits)
	if solid.has("vpravo") and b.pos.x > room.x:
		b.pos.x = room.x
		_bump(b, Vector2.LEFT, hits)
	if solid.has("nahore") and b.pos.y < -room.y:
		b.pos.y = -room.y
		_bump(b, Vector2.DOWN, hits)
	if solid.has("dole") and b.pos.y > room.y:
		b.pos.y = room.y
		_bump(b, Vector2.UP, hits)


func _bump(b: Body, inward: Vector2, hits: Array) -> void:
	var speed := -b.vel.dot(inward)
	if speed <= 0.0:
		return
	b.vel += inward * speed * (1.0 + bounce)
	if speed > 0.5:
		hits.append({a = b, b = null, power = speed})
