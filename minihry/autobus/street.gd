class_name NightStreet
extends Node3D
## Noční ulice za okny autobusu. Běží dozadu, v zatáčce se stočí a při brzdě se zastaví.

const LONG := 90.0
const HOUSES := ["popelnice_dum", "hokejbal_dum", "garaz", "panelak_velky", "vecerka", "strom", "kolobezky_dum_a", "strom"]

var _things: Array[Node3D] = []
var _speed := 9.0


func _init() -> void:
	var road := Look.plate(self, "asfalt", Vector2(11, 200), 0.3, Color("6a6d88"))
	road.position = Vector3(0, -0.9, -40)
	var grass := Look.plate(self, "trava", Vector2(160, 200), 0.3, Color("50644e"))
	grass.position = Vector3(0, -0.95, -40)
	for i in 15:
		_put(Shapes.add(self, Shapes.box(Vector3(0.25, 0.02, 2.4)), Color("e8e2d0")), Vector3(0, -0.88, -i * 6.0))
	for i in 18:
		var side := -1.0 if i % 2 else 1.0
		if i % 3 == 0:
			_put(Look.add(self, "lampa", Vector3.ZERO, 0.0, 2.4), Vector3(side * 6.6, -0.9, -i * 5.0))
			_put(Shapes.add(self, Shapes.ball(0.35), Color("ffd890"), Vector3.ZERO, Vector3.ZERO, 3.0), Vector3(side * 6.2, 3.6, -i * 5.0))
		else:
			_put(Look.add(self, HOUSES[(i * 5) % HOUSES.size()], Vector3.ZERO, -side * PI / 2.0, 1.4), Vector3(side * (13.0 + i % 3), -0.9, -i * 5.0))
	for t in _things:
		Look.shadowless(t)


func _put(thing: Node3D, at: Vector3) -> void:
	thing.position = at
	_things.append(thing)


## turn: -1 vlevo až 1 vpravo, speed v metrech za sekundu.
func drive(turn: float, speed: float, delta: float) -> void:
	_speed = Smooth.num(_speed, speed, 5.0, delta)
	rotation.y = Smooth.num(rotation.y, turn * 0.42, 5.0, delta)
	for t in _things:
		t.position.z += _speed * delta
		if t.position.z > 12.0:
			t.position.z -= LONG
