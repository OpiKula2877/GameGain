class_name CestaMap
extends DrawArea
## Plánek dvora na telefonu. Trasu počítá hned tady, aby čára držela pod prstem, a PC ji počítá znovu
## ze stejných bodů. Dokud se nic nekreslí, platí trasa z PC, takže rozdělaná čára přežije i výpadek.

const MUD := Color("7d5236")
const PLANK := Color("a8754b")
const EDGE := Color("fff1cf")
const GOLD := Color("ffd23c")
## Barva zastávek v půlce u hospody a v půlce u vchodu.
const HALVES: Array[Color] = [Color("93cc4a"), Color("b58cff")]
## Jak dlouho po zvednutí prstu ještě může přijít pohled, který o poslední čáře neví.
const SETTLE := 0.5

var route: CestaRoute

var _stops: Array = []
var _blocks: Array = []
var _textures := {}
## Odhalení: [[trasa, barva, společné úseky], …]
var _shown: Array = []
var _idle := SETTLE
var _pulse := 0.0


func _init() -> void:
	super()
	show_ink = false
	stroke.connect(func(fingers: PackedVector2Array, start: bool) -> void:
		if route:
			var before := route.visited.size()
			route.stroke(from_paper(fingers), start)
			if route.home:
				buzz(120)
			elif route.visited.size() > before:
				buzz(35))


## Body prstu 0 až 1 na místa dvora.
static func from_paper(fingers: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for f in fingers:
		out.append((f - Vector2.ONE / 2.0) * CestaYard.HALF * 2.0)
	return out


## Nový dvůr zahodí rozdělanou čáru, stejný ji nechá.
func show_yard(stops: Array, blocks: Array) -> void:
	if route and stops == _stops and blocks == _blocks:
		return
	_stops = stops.duplicate(true)
	_blocks = blocks.duplicate(true)
	_drop()
	route = CestaRoute.new(_places(stops), _places(blocks))
	_idle = SETTLE
	for thing: Dictionary in stops + blocks + [{id = "bar"}, {id = "vchod"}]:
		if not _textures.has(thing.id):
			_textures[thing.id] = TouchControl.picture_of("vec_" + thing.id)
	queue_redraw()


static func _places(things: Array) -> PackedVector2Array:
	return PackedVector2Array(things.map(func(t: Dictionary) -> Vector2: return t.at))


## Trasa podle PC. Během kreslení má pravdu prst.
func show_route(line: PackedVector2Array, at_home: bool) -> void:
	if not _shown.is_empty():
		_shown = []
		queue_redraw()
	if is_held() or _idle < SETTLE or (line == route.points and at_home == route.home):
		return
	route.adopt(line, at_home)
	queue_redraw()


func show_result(lines: Array) -> void:
	if lines != _shown:
		_shown = lines.duplicate(true)
		queue_redraw()


func shown() -> Array:
	return _shown


func _process(delta: float) -> void:
	super(delta)
	_idle = 0.0 if is_held() else _idle + delta
	_pulse += delta
	if enabled and is_visible_in_tree():
		queue_redraw()


# --- Kresba ---

func _unit() -> float:
	return size.x / (CestaYard.HALF.x * 2.0)


func at_paper(place: Vector2) -> Vector2:
	return size / 2.0 + place * _unit()


func _draw() -> void:
	var u := _unit()
	_plate(Rect2(Vector2.ZERO, size), MUD, _tint(), 20, 5)
	_mud(u)
	if route == null:
		return
	for b: Dictionary in _blocks:
		_block(b, u)
	for i in 2:
		_house(["bar", "vchod"][i], [CestaYard.PUB, CestaYard.DOOR][i], u)
	if _shown.is_empty():
		_line(route.points, color, u)
	for i in _stops.size():
		_stop(i, u)
	if not _shown.is_empty():
		for one: Array in _shown:
			_shared(one, u)
		for one: Array in _shown:
			_line(one[0], one[1], u)
	elif enabled:
		_guide(u)


## Vyježděné bahno. Vzor je stejný zleva i zprava, aby z něj nebyl orientační bod.
func _mud(u: float) -> void:
	for y in range(-6, 7, 2):
		for x: float in [-3.6, -1.2, 1.2, 3.6]:
			draw_circle(at_paper(Vector2(x, y)), u * (0.55 + 0.15 * (absi(y) % 4) / 2.0), MUD.darkened(0.10), true, -1.0, true)


func _block(b: Dictionary, u: float) -> void:
	var at := at_paper(b.at)
	var r := CestaYard.RADIUS * u
	draw_circle(at, r, MUD.darkened(0.42), true, -1.0, true)
	for i in 10:
		draw_arc(at, r - 2.0, i * TAU / 10.0, (i + 0.55) * TAU / 10.0, 8, Color("ff7a3c"), 5.0, true)
	_icon(b.id, at, r * 0.78, 1.0)


func _house(id: String, place: Vector2, u: float) -> void:
	var at := at_paper(place)
	draw_circle(at, u * 1.02, Color(EDGE, 0.28), true, -1.0, true)
	_icon(id, at, u * 1.0, 1.0)


func _stop(i: int, u: float) -> void:
	var at := at_paper(_stops[i].at)
	var order := route.visited.find(i) if _shown.is_empty() else -1
	var r := u * (1.0 if order < 0 else 1.08)
	draw_circle(at + Vector2(0, 4), r, Color(0, 0, 0, 0.3), true, -1.0, true)
	var half := HALVES[int(CestaYard.far(_stops[i].at))]
	draw_circle(at, r, half if order < 0 else Color.WHITE, true, -1.0, true)
	draw_circle(at, r - 5.0, half.lerp(Ui.NIGHT, 0.62), true, -1.0, true)
	_icon(_stops[i].id, at, r * 0.8, 1.0)
	if order >= 0:
		var badge := at + Vector2(0.72, -0.72) * r
		draw_circle(badge, 13.0, Ui.NIGHT, true, -1.0, true)
		draw_circle(badge, 11.0, color, true, -1.0, true)
		_text(badge, str(order + 1), 16, Ui.NIGHT)


func _icon(id: String, at: Vector2, half: float, alpha: float) -> void:
	var texture: Texture2D = _textures.get(id)
	if texture:
		draw_texture_rect(texture, Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0), false, Color(1, 1, 1, alpha))


func _line(points: PackedVector2Array, tint: Color, _u: float) -> void:
	if points.size() < 2:
		return
	var ink := PackedVector2Array()
	for p in points:
		ink.append(at_paper(p))
	for layer: Array in [[Ui.NIGHT, 15.0], [tint, 9.0]]:
		draw_polyline(ink, layer[0], layer[1], true)
		draw_circle(ink[0], layer[1] / 2.0, layer[0], true, -1.0, true)
		draw_circle(ink[-1], layer[1] / 2.0, layer[0], true, -1.0, true)


func _shared(one: Array, _u: float) -> void:
	var points: PackedVector2Array = one[0]
	for i in mini(one[2].size(), points.size() - 1):
		if one[2][i]:
			draw_line(at_paper(points[i]), at_paper(points[i + 1]), GOLD, 26.0, true)
			draw_circle(at_paper(points[i + 1]), 13.0, GOLD, true, -1.0, true)


## Kde se dá čára chytit, a kousek k prstu, než dorazí další body.
func _guide(u: float) -> void:
	var beat := 0.5 + 0.5 * sin(_pulse * 6.0)
	if route.points.is_empty():
		draw_arc(at_paper(CestaYard.PUB), u * (1.05 + 0.22 * beat), 0, TAU, 48, Color(color, 1.0 - 0.5 * beat), 6.0, true)
		return
	var end := at_paper(route.points[-1])
	if is_held() and _last.distance_to(end) < u * 2.0:
		draw_line(end, _last.clamp(Vector2.ZERO, size), color, 9.0, true)
		_glow(_last, 14.0, color, 1.0)
	elif not is_held():
		draw_circle(end, 11.0 + 5.0 * beat, Color(color, 0.45), true, -1.0, true)
		draw_circle(end, 9.0, Color.WHITE, true, -1.0, true)
	if route.ready():
		draw_arc(at_paper(CestaYard.DOOR), u * (1.05 + 0.22 * beat), 0, TAU, 48, Color(Ui.LEAF, 1.0 - 0.5 * beat), 6.0, true)
