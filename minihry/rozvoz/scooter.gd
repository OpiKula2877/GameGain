class_name RozvozScooter
extends RefCounted
## Jízda skútru se sajdkárou. Poloha je relativní k ulici (along, side) a lean je natočení proti
## jejímu směru, takže se nedá otočit do protisměru ani zaseknout o dům.

const FASTEST := 11.5
const GAS := 5.0
const BRAKE := 13.0
const COAST := 1.6
const PARK := 11.0
const TURN := 2.1
## Víc bočního zrychlení pneumatiky neudrží a skútr jede ven ze zatáčky.
const GRIP := 13.5
## Jak rychle řidič přehodí řídítka.
const STEER := 7.0
const WIDTH := 0.85
const LONG := 1.2
const LEAN_MOST := 1.15

## Pizza klouže po víku: od kolika bočního přetížení, jak rychle a jak se zase usadí.
const HOLD := 9.5
const SLIDE := 0.22
const SETTLE := 0.7
const RUMBLE := 0.45
## Od jaké rychlosti do zdi je to náraz a ne jen škrábnutí.
const CRASH := 3.2

var along := 0.0
var side := 0.0
var lean := 0.0
var speed := 0.0
var steer := 0.0
## 0 pizza leží, 1 kousek letí ven. Znaménko je strana, na kterou ujíždí.
var slip := 0.0
var slide_way := 1.0
## Boční odskok po nárazu do auta.
var _shove := 0.0


## Posune skútr. Vrátí, co se stalo: "klouzla", "zed", "auto", "vymol", "opilec", "skrabnuti".
func tick(delta: float, wheel: float, gas: bool, brake: bool, route: RozvozRoute, street: RozvozStreet) -> Array[String]:
	var out: Array[String] = []
	steer = move_toward(steer, wheel, STEER * delta)
	if brake:
		speed = move_toward(speed, 0.0, BRAKE * delta)
	elif gas:
		speed = move_toward(speed, FASTEST, GAS * delta)
	else:
		speed = move_toward(speed, 0.0, COAST * delta)
	var turn := steer * minf(TURN, GRIP / maxf(absf(speed), 0.1)) * clampf(speed / 3.0, 0.0, 1.0)
	var bend := route.bend(along)
	var gone := speed * cos(lean) / (1.0 - side * bend) * delta
	along = maxf(0.0, along + gone)
	side += (speed * sin(lean) + _shove) * delta
	_shove = move_toward(_shove, 0.0, 6.0 * delta)
	lean = clampf(lean + turn * delta - bend * gone, -LEAN_MOST, LEAN_MOST)
	_slide(delta, speed * turn)
	if slip >= 1.0:
		slip = 0.35
		out.append("klouzla")
	_wall(delta, out)
	_cars(street, out)
	for h in street.holes:
		if not h.get("hit", false) and absf(h.s - along) < 0.5 and absf(h.side - side) < RozvozStreet.HOLE + 0.35 and speed > 5.0:
			h.hit = true
			out.append("vymol")
	for w in street.walkers:
		if not w.down and absf(w.s - along) < 0.9 and absf(w.side - side) < WIDTH + 0.2 and speed > 2.0:
			w.down = true
			w.way = 1.0 if w.side >= side else -1.0
			speed *= 0.5
			out.append("opilec")
	return out


func _slide(delta: float, load: float) -> void:
	if absf(load) > HOLD:
		slide_way = -signf(load)
		slip += (absf(load) - HOLD) * SLIDE * delta
	elif absf(side) > RozvozRoute.ROAD - 0.35 and speed > 3.0:
		slip += RUMBLE * delta
	else:
		slip = maxf(0.0, slip - SETTLE * delta)


func _wall(delta: float, out: Array[String]) -> void:
	var room := RozvozRoute.WALL - WIDTH
	if absf(side) <= room:
		return
	var out_way := signf(side)
	var into := speed * sin(lean) * out_way
	side = out_way * room
	if into > CRASH:
		speed *= 0.4
		out.append("zed")
	elif into > 0.0:
		speed *= exp(-1.2 * delta)
		out.append("skrabnuti")
	if lean * out_way > 0.0:
		# Zeď skútr srovná a trochu odrazí zpátky do ulice.
		lean = -out_way * 0.12


func _cars(street: RozvozStreet, out: Array[String]) -> void:
	for c in street.cars:
		var long: float = RozvozStreet.CAR.y + LONG - absf(c.s - along)
		var wide: float = RozvozStreet.CAR.x + WIDTH - absf(c.side - side)
		if long <= 0.0 or wide <= 0.0:
			continue
		var away := -signf(c.side)
		if wide < long and wide < 0.45:
			side += away * wide
			if lean * away < 0.0:
				lean *= 0.3
				speed *= 0.93
				out.append("skrabnuti")
			continue
		along += long * signf(along - c.s)
		_shove = away * 4.2
		lean = away * 0.25
		if speed > CRASH:
			out.append("auto")
		speed = minf(speed * 0.2, 1.5)


## Jak daleko od teď skútr zaparkuje.
func parking() -> float:
	return along + speed * speed / (2.0 * PARK)


## Sám zastaví uprostřed ulice, třeba na adrese.
func park(delta: float) -> void:
	speed = move_toward(speed, 0.0, PARK * delta)
	along += speed * delta
	steer = 0.0
	slip = 0.0
	side = move_toward(side, 0.0, 2.5 * delta)
	lean = move_toward(lean, 0.0, 1.5 * delta)
