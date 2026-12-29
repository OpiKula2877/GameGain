class_name StehovaniPeople
extends RefCounted
## Sousedé: na obou podestách občas někdo vyjde ze dveří a posledním ramenem se courá pán s košem.
## Do gauče nikdo nikdy nevleze: kdo má cestu zabranou, počká, nebo to otočí.

const R := 0.3
const WARNING := 1.2
const OUTSIDE := 2.4
const DOOR_SPEED := 1.9
## Jak daleko od dveří si stoupne.
const STEP_OUT := 1.0
const DOORS: Array[Vector2] = [Vector2(StehovaniStairs.HALF, 0.55), Vector2(-StehovaniStairs.HALF, -1.7)]
const WALK_SPEED := 0.75
const WALK := Vector2(-2.7, 2.6)
const PATIENCE := 0.8

## [{state: "zavreno" | "cvak" | "venku", out: 0 až 1, wait}]
var doors: Array[Dictionary] = []
var walker := {}
## Pro zkoušky: schodiště bez lidí.
var gone := false

var _rng: RandomNumberGenerator


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng
	for i in DOORS.size():
		doors.append({state = "zavreno", out = 0.0, wait = rng.randf_range(2.0, 5.0)})
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	walker = {at = Vector2(rng.randf_range(0.0, WALK.y), StehovaniStairs.row_y(2) + side * (StehovaniStairs.WIDTH / 2.0 - R)), way = -1.0, stuck = 0.0}


static func spot(door: int, out: float) -> Vector2:
	var from := DOORS[door]
	return from + Vector2(-signf(from.x) * (out * (STEP_OUT + R) - R), 0)


## Kruhy, do kterých jde vrazit.
func circles() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if gone:
		return out
	for i in doors.size():
		if doors[i].out > 0.0:
			out.append({at = spot(i, doors[i].out), r = R, who = i})
	out.append({at = walker.at, r = R, who = 2})
	return out


func tick(delta: float, couch: StehovaniCouch) -> void:
	if gone:
		return
	for i in doors.size():
		_door(i, delta, couch)
	_walk(delta, couch)


func _door(i: int, delta: float, couch: StehovaniCouch) -> void:
	var d := doors[i]
	d.wait -= delta
	match d.state:
		"zavreno":
			if d.wait <= 0.0:
				d.state = "cvak"
				d.wait = WARNING
		"cvak":
			# Když je za dveřmi gauč, soused jen kouká škvírou a čeká.
			if d.wait <= 0.0 and couch.clear_of(spot(i, 1.0), R + 0.08):
				d.state = "venku"
				d.wait = OUTSIDE
		"venku":
			var goal := 1.0 if d.wait > 0.0 else 0.0
			var next: float = move_toward(d.out, goal, DOOR_SPEED * delta)
			# Ven ani domů nejde přes gauč. Kdo má cestu zabranou, počká.
			if couch.clear_of(spot(i, next), R + 0.02):
				d.out = next
			if goal == 0.0 and d.out <= 0.0:
				d.state = "zavreno"
				d.wait = _rng.randf_range(3.5, 7.0)


func _walk(delta: float, couch: StehovaniCouch) -> void:
	var next: Vector2 = walker.at + Vector2(walker.way * WALK_SPEED * delta, 0)
	if (walker.way > 0.0 and next.x > WALK.y) or (walker.way < 0.0 and next.x < WALK.x):
		walker.way = -walker.way
	elif couch.clear_of(next, R + 0.02):
		walker.at = next
		walker.stuck = 0.0
	else:
		walker.stuck += delta
		if walker.stuck > PATIENCE:
			walker.stuck = 0.0
			walker.way = -walker.way
