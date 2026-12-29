class_name ZachodCat
extends RefCounted
## Kocour se v noci prochází po cestě na záchod. Do chodce nikdy nevleze, uhne mu, nebo si sedne.
## Kdo na něj šlápne, ten to slyší. Kocour pak uteče a už se neukáže.

const RADIUS := 0.24
const SPEED := 0.9
const SHY := 1.15
const REST := 1.3
## Zahnaný do kouta se po téhle době urazí a zmizí, takže cestu nezablokuje.
const PATIENCE := 2.0

var gone := true
var pos := Vector2.ZERO
var facing := Vector2.RIGHT
var walking := false
var way := PackedVector2Array()
var along := 0.0

var _turn := 1.0
var _rest := 0.0
var _cornered := 0.0


static func make(flat: ZachodFlat) -> ZachodCat:
	var out := ZachodCat.new()
	var route := flat.path(flat.start, flat.goal)
	if route.size() < 12:
		return out
	out.gone = false
	out.way = route.slice(int(route.size() * 0.35), int(route.size() * 0.8))
	out.pos = out.way[0]
	return out


func tick(delta: float, walker: Vector2) -> void:
	walking = false
	if gone or way.size() < 2:
		return
	_cornered = _cornered + delta if pos.distance_to(walker) < SHY else 0.0
	if _cornered > PATIENCE:
		gone = true
		return
	_rest -= delta
	if _rest > 0.0:
		return
	var next := along + _turn * SPEED * delta
	var far := ZachodFlat.length(way)
	if next <= 0.0 or next >= far:
		along = clampf(next, 0.0, far)
		_turn = -_turn
		_rest = REST
		return
	var to := _at(next)
	var near := to.distance_to(walker)
	if near < SHY and near < pos.distance_to(walker):
		_turn = -_turn
		_rest = 0.35
		return
	if to.distance_to(pos) > 0.0001:
		facing = (to - pos).normalized()
	along = next
	pos = to
	walking = true


func _at(distance: float) -> Vector2:
	for i in range(1, way.size()):
		var part := way[i].distance_to(way[i - 1])
		if distance <= part:
			return way[i - 1].lerp(way[i], distance / maxf(part, 0.0001))
		distance -= part
	return way[-1]
