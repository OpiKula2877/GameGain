class_name EstateGeometry
## Cesta sídlištěm: parkoviště, dvůr, pasáž, lešení a střecha. Divák stojí na straně +Z.

const SECTIONS := ["zastavka", "dvur", "pasaz", "leseni", "strecha"]
const STEP := 0.05

## Výšky: parkoviště, dvůr, pasáž, první a druhé patro lešení, střecha, pódium s gaučem.
const Y_YARD := 0.8
const Y_ARCADE := 1.6
const Y_DECK := 3.8
const Y_DECK2 := 6.0
const Y_ROOF := 8.2
const Y_GOAL := 8.5

## Hrany teras ve směru Z.
const YARD_EDGE := 8.3
const ARCADE_EDGE := 2.0

## Pruhy: pasáž, přední a zadní pruh lešení, zeď paneláku.
const Z_ARCADE := -0.5
const Z_FRONT := -4.0
const Z_BACK := -5.7
const Z_WALL := -7.0

## Kde začínají a končí rovné podlahy lešení.
const DECK_LEFT := -5.5
const DECK_RIGHT := 4.4
const FLIGHT := 2.8
## Rovina na konci schodů, vejde se na ni políčko.
const LANDING := 0.7

static var _line := PackedVector3Array()
static var _lengths := PackedFloat32Array()
static var _starts := PackedFloat32Array()


## Celková délka cesty.
static func total() -> float:
	_prepare()
	return _lengths[-1]


## Bod cesty ve vzdálenosti s od startu.
static func at(s: float) -> Vector3:
	_prepare()
	var i := clampi(_lengths.bsearch(s), 1, _line.size() - 1)
	var span := _lengths[i] - _lengths[i - 1]
	return _line[i - 1].lerp(_line[i], clampf((s - _lengths[i - 1]) / span, 0.0, 1.0))


## Vodorovný směr chůze.
static func heading(s: float) -> Vector3:
	var d := at(minf(s + 0.1, total())) - at(maxf(s - 0.1, 0.0))
	return Vector3(d.x, 0, d.z).normalized()


static func section(s: float) -> String:
	_prepare()
	for i in range(SECTIONS.size() - 1, 0, -1):
		if s >= _starts[i]:
			return SECTIONS[i]
	return SECTIONS[0]


## Vzdálenost začátku části od startu.
static func section_start(name: String) -> float:
	_prepare()
	return _starts[SECTIONS.find(name)]


## Vzdálenosti políček od startu.
static func spots(length: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in length + 1:
		out.append(total() * i / length)
	return out


static func points(length: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for s in spots(length):
		out.append(at(s))
	return out


static func _prepare() -> void:
	if not _line.is_empty():
		return
	_line.append(Vector3(-8.5, 0, 10.6))
	_lengths.append(0.0)
	_begin()
	_straight(Vector3(8.0, 0, 10.6))
	# Schody končí kousek před opěrnou zdí, ať se poslední odpočívadlo nezaboří do dvora.
	_arc(Vector2(8.0, YARD_EDGE), 2.3, PI / 2, 0.0, Y_YARD, 0.8)
	_begin()
	_arc(Vector2(8.0, YARD_EDGE), 2.3, 0.0, -PI / 2, Y_YARD)
	_curve(func(t: float) -> Vector3:
		return Vector3(lerpf(8.0, -8.0, t), Y_YARD,
				lerpf(6.0, 4.5, smoothstep(0.0, 1.0, t)) + 1.35 * sin(TAU * t) * sin(PI * t)))
	_arc(Vector2(-8.0, ARCADE_EDGE), 2.5, PI / 2, PI, Y_ARCADE, 0.8)
	_begin()
	_arc(Vector2(-8.0, ARCADE_EDGE), 2.5, PI, PI * 1.5, Y_ARCADE)
	_straight(Vector3(DECK_RIGHT, Y_ARCADE, Z_ARCADE))
	_begin()
	_first_climb()
	_straight(Vector3(DECK_LEFT, Y_DECK, Z_FRONT))
	_flight(-1.0, Y_DECK, Y_DECK2)
	_curve(func(t: float) -> Vector3:
		return Vector3(lerpf(DECK_LEFT, DECK_LEFT + 3.0, t), Y_DECK2, lerpf(Z_BACK, Z_FRONT, smoothstep(0.0, 1.0, t))))
	_straight(Vector3(DECK_RIGHT, Y_DECK2, Z_FRONT))
	_flight(1.0, Y_DECK2, Y_ROOF)
	_begin()
	var a := Vector2(DECK_RIGHT, Z_BACK)
	_curve(func(t: float) -> Vector3:
		var p := a.bezier_interpolate(Vector2(1.6, Z_BACK), Vector2(3.4, -9.6), Vector2(-0.6, -9.6), t)
		return Vector3(p.x, lerpf(Y_ROOF, Y_GOAL, smoothstep(0.8, 0.95, t)), p.y))


static func _begin() -> void:
	_starts.append(_lengths[-1])


static func _add(p: Vector3) -> void:
	var d := _line[-1].distance_to(p)
	if d > 0.0001:
		_lengths.append(_lengths[-1] + d)
		_line.append(p)


static func _curve(f: Callable) -> void:
	for i in 401:
		_add(f.call(i / 400.0))


static func _straight(to: Vector3) -> void:
	var from := _line[-1]
	var steps := ceili(from.distance_to(to) / STEP)
	for i in range(1, steps + 1):
		_add(from.lerp(to, i / float(steps)))


## Oblouk kolem středu (x, z). Do výšky y vystoupá v části climb své délky.
static func _arc(center: Vector2, r: float, a0: float, a1: float, y: float, climb := 1.0) -> void:
	var y0 := _line[-1].y
	for i in range(1, 81):
		var a := lerpf(a0, a1, i / 80.0)
		_add(Vector3(center.x + cos(a) * r, lerpf(y0, y, minf(i / 80.0 / climb, 1.0)), center.y + sin(a) * r))


## Z pasáže na první patro lešení po třech ramenech věže.
static func _first_climb() -> void:
	var r := (Z_ARCADE - Z_FRONT) / 2
	var out := DECK_RIGHT + FLIGHT
	_straight(Vector3(out, Y_ARCADE + 0.75, Z_ARCADE))
	_arc(Vector2(out, Z_FRONT + r), r, PI / 2, -PI / 2, Y_DECK - 0.75)
	_straight(Vector3(DECK_RIGHT + LANDING, Y_DECK, Z_FRONT))
	_straight(Vector3(DECK_RIGHT, Y_DECK, Z_FRONT))


## O patro výš: předním pruhem ven, zadním zpátky. side = na kterou stranu věž vyčnívá.
static func _flight(side: float, y0: float, y1: float) -> void:
	var r := (Z_FRONT - Z_BACK) / 2
	var out := (DECK_RIGHT if side > 0.0 else DECK_LEFT) + side * FLIGHT
	var back := DECK_RIGHT if side > 0.0 else DECK_LEFT
	_straight(Vector3(out, lerpf(y0, y1, 0.4), Z_FRONT))
	_arc(Vector2(out, Z_BACK + r), r, PI / 2, PI / 2 - side * PI, lerpf(y0, y1, 0.6))
	_straight(Vector3(back + side * LANDING, y1, Z_BACK))
	_straight(Vector3(back, y1, Z_BACK))
