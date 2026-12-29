class_name PigeonDial
extends Dial
## Kolečko, které při pomalém točení ladí po jednom a při rychlém přeskočí celé hejno.

const FINE := 24.0
## Kolikrát rychleji přibývá při švihu.
const COARSE := 4.0
## Od jaké rychlosti prstu (radiány za sekundu) se zrychluje a kdy už víc ne.
const SLOW := 3.0
const FAST := 11.0

var clock := 0.0

var _moved_at := 0.0
var _turned := 0.0
var _speed := 0.0


static func gear(speed: float) -> float:
	return lerpf(1.0, COARSE, smoothstep(SLOW, FAST, speed))


func _began(at: Vector2) -> void:
	super(at)
	_moved_at = clock
	_turned = 0.0
	_speed = 0.0


func _moved(at: Vector2) -> void:
	_turned += absf(angle_difference(_angle, (at - size / 2.0).angle()))
	if clock > _moved_at:
		_speed = lerpf(_speed, _turned / (clock - _moved_at), 0.4)
		_moved_at = clock
		_turned = 0.0
	per_turn = FINE * gear(_speed)
	super(at)


## Posun o jedničku tlačítkem.
func step(by: int) -> void:
	set_value(value + by)
	_spin += by / FINE * TAU
	_send_now(value)


func _process(delta: float) -> void:
	super(delta)
	clock += delta
