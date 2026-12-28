class_name CestaYard
## Rozkopaný dvůr z ptačí perspektivy: hospoda dole, vchod nahoře, mezi nimi zastávky a překážky.
## Stejné souřadnice používá logika, telefon i scéna. Telefon nic jiného o dvoře neví.
##
## Dvůr je schválně souměrný podle svislé osy: před výkopy je zastávka vlevo a vpravo, za nimi zase.
## Obě strany jsou stejně daleko, takže žádné pravidlo o vzdálenostech neporadí, kudy. Zbývají obrázky.

const HALF := Vector2(5.0, 7.0)
const PUB := Vector2(0, 6.1)
const DOOR := Vector2(0, -6.1)
const STOPS := 4
const BLOCKS := 3
const RADIUS := 1.15
## Trasa se drží aspoň takhle daleko od okraje překážky.
const ROOM := 0.25
## O kolik smí místo uhnout ze souměrnosti, aby dvůr nevypadal jako podle pravítka.
const WOBBLE := 0.15


## {stops = [místo], blocks = [místo]}. První dvě zastávky jsou blíž hospodě, další dvě blíž vchodu.
static func make(rng: RandomNumberGenerator) -> Dictionary:
	var stops := PackedVector2Array()
	for side: int in [1, -1]:
		var at := Vector2(rng.randf_range(2.45, 3.9) * (1 if rng.randi() % 2 else -1), rng.randf_range(1.5, 4.0) * side)
		stops.append(at + _wobble(rng))
		stops.append(Vector2(-at.x, at.y) + _wobble(rng))
	var blocks := PackedVector2Array()
	for y: float in [3.1, 0.0, -3.1]:
		blocks.append(Vector2(0, y) + _wobble(rng))
	return {stops = stops, blocks = blocks}


static func _wobble(rng: RandomNumberGenerator) -> Vector2:
	return Vector2(rng.randf_range(-WOBBLE, WOBBLE), rng.randf_range(-WOBBLE, WOBBLE))


## Leží zastávka v půlce u vchodu?
static func far(stop: Vector2) -> bool:
	return stop.y < 0.0


## Délka cesty přes dvě zastávky, bez překážek.
static func way(first: Vector2, second: Vector2) -> float:
	return PUB.distance_to(first) + first.distance_to(second) + second.distance_to(DOOR)


## Dál nohy neponesou: nejdelší poctivá cesta a něco na zakličkování. Bez stropu by šlo projít obě strany
## dvora a mít společnou cestu vždycky.
static func longest(stops: PackedVector2Array) -> float:
	var most := 0.0
	for a in stops:
		for b in stops:
			if not far(a) and far(b):
				most = maxf(most, way(a, b))
	return most * 1.12 + 1.0
