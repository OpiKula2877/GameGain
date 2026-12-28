class_name RozvozRoute
extends RefCounted
## Trasa rozvozu: rovinky a oblouky za sebou. Místo na ulici se udává vzdáleností od startu (along)
## a odstupem od osy (side, kladný je vpravo). Osa y je ve scéně osa z, vyjíždí se proti ní.
## Ulice se střídavě láme do strany a zase rovně, takže se nikdy nepotká sama se sebou.

## Polovina vozovky a odstup zdí domů od osy.
const ROAD := 3.3
const WALL := 4.7
const CORNER := 10.0
## Esíčko v dlouhé rovince: poloměr a úhel jedné zatáčky.
const WIGGLE := 17.0
const WIGGLE_ANGLE := 0.42

## [{start, length, bend, from, angle}], bend je křivost, kladná točí doprava.
var parts: Array[Dictionary] = []
var length := 0.0
## Špatná adresa v půlce.
var half := 0.0


static func make(rng: RandomNumberGenerator) -> RozvozRoute:
	var r := RozvozRoute.new()
	for leg in 2:
		var first := 1.0 if rng.randf() < 0.5 else -1.0
		var second := 1.0 if rng.randf() < 0.5 else -1.0
		var extra := rng.randf_range(0.0, 5.0)
		r._straight(28.0)
		r._corner(first)
		r._straight(25.0 + extra)
		r._corner(-first)
		r._straight(19.0)
		var way := 1.0 if rng.randf() < 0.5 else -1.0
		for k: float in [1.0, -2.0, 1.0]:
			r._add(WIGGLE * WIGGLE_ANGLE * absf(k), signf(k) * way / WIGGLE)
		r._straight(19.0)
		r._corner(second)
		r._straight(30.0 - extra)
		r._corner(-second)
		r._straight(28.0)
		if leg == 0:
			r.half = r.length
	return r


func _straight(distance: float) -> void:
	_add(distance, 0.0)


func _corner(way: float) -> void:
	_add(CORNER * PI / 2.0, way / CORNER)


func _add(distance: float, bend_by: float) -> void:
	var from := Vector2.ZERO
	var turned := 0.0
	if not parts.is_empty():
		from = at(length)
		turned = angle(length)
	parts.append({start = length, length = distance, bend = bend_by, from = from, angle = turned})
	length += distance


func _part(along: float) -> Dictionary:
	for i in range(parts.size() - 1, 0, -1):
		if along >= parts[i].start:
			return parts[i]
	return parts[0]


func bend(along: float) -> float:
	return _part(along).bend if along < length else 0.0


## Směr ulice, 0 je proti ose y, kladný úhel je doprava.
func angle(along: float) -> float:
	var p := _part(along)
	return p.angle + p.bend * clampf(along - p.start, 0.0, p.length)


static func way(turned: float) -> Vector2:
	return Vector2(sin(turned), -cos(turned))


## Místo na mapě. Před startem a za cílem ulice pokračuje rovně.
func at(along: float, side := 0.0) -> Vector2:
	var p := _part(along)
	var gone: float = along - p.start
	var turned := angle(along)
	var spot: Vector2 = p.from
	if p.bend == 0.0:
		spot += way(turned) * gone
	else:
		var inside: float = clampf(gone, 0.0, p.length)
		spot += Vector2(cos(p.angle) - cos(turned), sin(p.angle) - sin(turned)) / p.bend + way(turned) * (gone - inside)
	return spot + Vector2(cos(turned), sin(turned)) * side


## Rovinky [začátek, konec], na kterých můžou stát překážky.
func straights(from: float, to: float) -> Array:
	return parts.filter(func(p: Dictionary) -> bool: return p.bend == 0.0 and p.start >= from - 0.01 and p.start < to - 0.01) \
			.map(func(p: Dictionary) -> Array: return [p.start, p.start + p.length])
