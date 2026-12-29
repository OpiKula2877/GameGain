class_name StehovaniStairs
extends RefCounted
## Půdorys schodiště: tři ramena nad sebou, mezi nimi zeď a na koncích podesty. Jde se zleva doprava,
## zpátky a zase doprava, kde jsou dveře nového bytu. Osa y míří k divákovi, ve scéně je to osa z.

const HALF := 6.4
const WIDTH := 2.0
const WALL := 0.25
const ROW := WIDTH + WALL
## Kde končí schody a začíná podesta.
const FLIGHT := 3.8
## O kolik výš je další podesta.
const RISE := 1.15
const ROOM := Rect2(-HALF, -ROW - WIDTH / 2.0, HALF * 2.0, ROW * 2.0 + WIDTH)
const START := Vector2(-4.7, ROW)
## Za touhle čarou v posledním rameni je byt.
const HOME := 3.2
const KINDS: Array[String] = ["pracka", "kytka", "boty", "kocarek"]

## Zdi: dvě mezi rameny a čtyři kolem.
static var walls: Array[Rect2] = [
	Rect2(-HALF - 1.0, ROW / 2.0 - WALL / 2.0, HALF + 1.0 + FLIGHT, WALL),
	Rect2(-FLIGHT, -ROW / 2.0 - WALL / 2.0, HALF + 1.0 + FLIGHT, WALL),
	Rect2(-HALF - 1.0, ROOM.position.y - 1.0, HALF * 2.0 + 2.0, 1.0),
	Rect2(-HALF - 1.0, ROOM.end.y, HALF * 2.0 + 2.0, 1.0),
	Rect2(-HALF - 1.0, ROOM.position.y - 1.0, 1.0, ROOM.size.y + 2.0),
	Rect2(HALF, ROOM.position.y - 1.0, 1.0, ROOM.size.y + 2.0),
]

## Co si sousedé odložili na chodbu: {kind, at, r}.
var clutter: Array[Dictionary] = []


static func make(rng: RandomNumberGenerator) -> StehovaniStairs:
	var s := StehovaniStairs.new()
	var kinds := Minigame.shuffled(KINDS, rng)
	# Jedna věc v prvním rameni, dvě proti sobě v druhém. Ve třetím chodí soused.
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	s._drop(kinds[0], rng.randf_range(-1.2, 1.6), 0, side)
	side = -side if rng.randf() < 0.5 else side
	s._drop(kinds[1], rng.randf_range(1.5, 2.3), 1, side)
	s._drop(kinds[2], rng.randf_range(-2.4, -1.6), 1, -side)
	return s


func _drop(kind: String, x: float, row: int, side: float) -> void:
	var r := 0.28
	clutter.append({kind = kind, at = Vector2(x, row_y(row) + side * (WIDTH / 2.0 - r)), r = r})


## Střed ramene, 0 je dolní.
static func row_y(row: int) -> float:
	return (1 - row) * ROW


static func row_of(at: Vector2) -> int:
	return clampi(1 - roundi(at.y / ROW), 0, 2)


## Výška podlahy.
static func height(at: Vector2) -> float:
	var along := clampf((at.x + FLIGHT) / (FLIGHT * 2.0), 0.0, 1.0)
	# Podesta je jedna rovina pro obě ramena, i když se zrovna prochází kolem zdi.
	if at.x >= FLIGHT:
		return RISE if at.y > -ROW / 2.0 else RISE * 3.0
	if at.x <= -FLIGHT:
		return 0.0 if at.y > ROW / 2.0 else RISE * 2.0
	return RISE * [along, 2.0 - along, 2.0 + along][row_of(at)]


## Jak daleko je to od startu k bytu, 0 až 1.
static func progress(at: Vector2) -> float:
	var row := row_of(at)
	var along := (at.x + HALF) / (HALF * 2.0)
	if row == 1:
		along = 1.0 - along
	var start := (START.x + HALF) / (HALF * 2.0)
	var home := 2.0 + (HOME + 1.4 + HALF) / (HALF * 2.0)
	return clampf((row + along - start) / (home - start), 0.0, 1.0)
