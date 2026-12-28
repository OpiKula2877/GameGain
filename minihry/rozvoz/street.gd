class_name RozvozStreet
extends RefCounted
## Co na ulici překáží: zaparkovaná auta, výmoly a štamgasti, kteří přecházejí, kudy je napadne.
## Vždycky zbývá místo na průjezd.

## Nejmenší mezera mezi dvěma překážkami.
const GAP := 7.0
const CAR := Vector2(0.75, 1.5)
const HOLE := 0.75
const PARKED := 2.55
const STROLL := 1.25
const FLEE := 4.6
## Kam štamgast doběhne, když na něj někdo zatroubí, a jak dlouho tam stojí.
const CURB := 3.95
const SCARED := 3.0
## Co se vejde na jednu půlku trasy.
const PER_LEG := ["auto", "auto", "auto", "vymol", "vymol", "vymol", "opilec", "opilec", "opilec"]

## Auta a výmoly: [{s, side}].
var cars: Array[Dictionary] = []
var holes: Array[Dictionary] = []
## Štamgasti: [{s, side, way, pause, scared, down}].
var walkers: Array[Dictionary] = []


static func make(route: RozvozRoute, rng: RandomNumberGenerator) -> RozvozStreet:
	var street := RozvozStreet.new()
	for leg: Array in [[0.0, route.half], [route.half, route.length]]:
		var kinds := Minigame.shuffled(PER_LEG, rng)
		var spots := street._spots(route, leg[0], leg[1], rng)
		for i in mini(kinds.size(), spots.size()):
			street._put(kinds[i], spots[i], rng)
	return street


## Místa na rovinkách. Rozjezd a cíl zůstanou volné.
func _spots(route: RozvozRoute, from: float, to: float, rng: RandomNumberGenerator) -> Array:
	var out := []
	for piece: Array in route.straights(from, to):
		var first := maxf(piece[0] + 2.5, from + 13.0)
		var last := minf(piece[1] - 2.0, to - 9.0)
		if last < first:
			continue
		var count := int((last - first) / GAP) + 1
		var loose := (last - first) - (count - 1) * GAP
		var shift := rng.randf() * loose
		for i in count:
			out.append(first + shift + i * GAP)
	return Minigame.shuffled(out, rng)


func _put(kind: String, s: float, rng: RandomNumberGenerator) -> void:
	var way := 1.0 if rng.randf() < 0.5 else -1.0
	match kind:
		"auto":
			cars.append({s = s, side = way * PARKED})
		"vymol":
			holes.append({s = s, side = rng.randf_range(-1.7, 1.7)})
		"opilec":
			add_walker(s, way * rng.randf_range(0.0, 2.4))
			walkers[-1].way = -way


func add_walker(s: float, side: float) -> void:
	walkers.append({s = s, side = side, way = 1.0, pause = 0.0, scared = 0.0, down = false})


func tick(delta: float) -> void:
	for w in walkers:
		if w.down:
			continue
		if w.scared > 0.0:
			w.scared -= delta
			w.side = move_toward(w.side, CURB * w.way, FLEE * delta)
			continue
		if w.pause > 0.0:
			w.pause -= delta
			continue
		w.side += w.way * STROLL * delta
		if absf(w.side) > RozvozRoute.ROAD - 0.4:
			w.side = clampf(w.side, 0.4 - RozvozRoute.ROAD, RozvozRoute.ROAD - 0.4)
			w.way = -w.way
			w.pause = 0.7


## Klakson vyžene štamgasty před skútrem na nejbližší chodník.
func honk(along: float, reach: float) -> int:
	var scared := 0
	for w in walkers:
		if not w.down and w.s > along - 1.0 and w.s < along + reach:
			w.scared = SCARED
			w.way = 1.0 if w.side >= 0.0 else -1.0
			scared += 1
	return scared
