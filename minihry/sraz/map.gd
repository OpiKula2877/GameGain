class_name SrazMap
extends TouchControl
## Mapa náměstí na telefonu. Prst drží špendlík nad nejbližším místem a puštěním ho zapíchne.
##
## Kresba je po osminách stejná. Jediný rohlík navíc by byl orientační bod a šlo by se domluvit
## „u toho rohlíku“, i když má každý mapu natočenou jinak.

signal chosen(ids: Array[String])

const GRASS := Color("3d8a5f")
const PATH := Color("d9c3a5")
const HOUSE := Color("6d5aa8")
const ROOF := Color("8a76c8")
const WATER := Color("5cc4e0")
## Jak daleko od místa se ještě trefí.
const NEAR := 66.0

var _places: Array = []
var _turn := 0.0
var _textures := {}
## [id, barva] zapíchnutých špendlíků, první je vždycky můj.
var _pins: Array = []
var _aim := ""
var _good := false


func _init() -> void:
	super()
	custom_minimum_size = Vector2(320, 320)
	clip_contents = true


func show_map(places: Array, turn: float) -> void:
	if places == _places and turn == _turn:
		return
	_places = places.duplicate()
	_turn = turn
	_aim = ""
	_drop()
	for id: String in _places:
		if not _textures.has(id):
			_textures[id] = TouchControl.picture_of("vec_" + id)
	queue_redraw()


## Špendlíky podle PC. good je rozsvítí jako setkání.
func show_pins(pins: Array, good := false) -> void:
	if pins != _pins or good != _good:
		_pins = pins.duplicate(true)
		_good = good
		queue_redraw()


func pins() -> Array:
	return _pins


func _ring() -> float:
	return minf(size.x, size.y) / 2.0 - 54.0


func _way(slot: float) -> Vector2:
	return Vector2.from_angle((slot + _turn) * TAU / maxi(1, _places.size()) - PI / 2.0)


## Střed místa uvnitř prvku.
func place_of(id: String) -> Vector2:
	return size / 2.0 + _way(_places.find(id)) * _ring()


func _under(at: Vector2) -> String:
	var best := ""
	for id: String in _places:
		if at.distance_to(place_of(id)) < minf(NEAR, INF if best == "" else at.distance_to(place_of(best))):
			best = id
	return best


func _began(at: Vector2) -> void:
	_moved(at)


func _moved(at: Vector2) -> void:
	var to := _under(at)
	if to != _aim:
		_aim = to
		if to != "":
			buzz(12)


func _ended(at: Vector2, lost: bool) -> void:
	var id := "" if lost else _under(at)
	_aim = ""
	if id != "":
		buzz(35)
		chosen.emit([id] as Array[String])


# --- Kresba ---

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), GRASS)
	if _places.is_empty():
		return
	_square()
	for id: String in _places:
		if id != _aim:
			_place(id)
	if _aim != "":
		_place(_aim)
	for i in _pins.size():
		# Na společném místě stojí špendlíky vedle sebe.
		var shared: bool = _pins.size() == 2 and _pins[0][0] == _pins[1][0]
		_pin(place_of(_pins[i][0]) + Vector2((i * 2 - 1) * 17.0 if shared else 0.0, -6.0), _pins[i][1])
	if _aim != "":
		_pin(place_of(_aim) + Vector2(0, -20), color)
	# Okraj až nakonec, cesty vedou z papíru ven.
	draw_rect(Rect2(Vector2.ZERO, size).grow(-3.0), _tint().lerp(Ui.CREAM, 0.5 * _press), false, 6.0)


func _square() -> void:
	var middle := size / 2.0
	var ring := _ring()
	var n := _places.size()
	for i in n:
		var way := _way(i + 0.5)
		_house(middle + way * (ring + 104.0), way.angle(), 62.0)
		_house(middle + way * (ring + 196.0), way.angle(), 92.0)
		_tree(middle + way * (ring + 46.0), 15.0)
		_tree(middle + way * (ring * 0.68), 13.0)
	for i in n:
		draw_line(middle, middle + _way(i) * (ring + 400.0), PATH, 24.0, true)
	draw_arc(middle, ring, 0.0, TAU, 96, PATH, 30.0, true)
	draw_circle(middle, ring * 0.44, PATH, true, -1.0, true)
	draw_circle(middle, ring * 0.29, Color.WHITE.lerp(PATH, 0.4), true, -1.0, true)
	draw_circle(middle, ring * 0.24, WATER, true, -1.0, true)
	draw_circle(middle, ring * 0.08, Color.WHITE.lerp(PATH, 0.4), true, -1.0, true)


func _house(at: Vector2, angle: float, wide: float) -> void:
	draw_set_transform(at, angle)
	draw_rect(Rect2(-26, -wide / 2.0, 52, wide), HOUSE)
	draw_rect(Rect2(-26, -wide / 2.0, 40, wide), ROOF)
	draw_set_transform(Vector2.ZERO)


func _tree(at: Vector2, r: float) -> void:
	draw_circle(at + Vector2(0, 3), r, GRASS.darkened(0.35), true, -1.0, true)
	draw_circle(at, r, GRASS.lightened(0.25), true, -1.0, true)


func _place(id: String) -> void:
	var at := place_of(id)
	var mine: Array = _pins.filter(func(pin: Array) -> bool: return pin[0] == id)
	var aimed := id == _aim
	var r := 56.0 if aimed else 47.0
	var edge := Color(Ui.CREAM, 0.85)
	if aimed:
		edge = color
	elif not mine.is_empty():
		edge = Ui.LEAF if _good and mine.size() == 2 else mine[0][1]
	draw_circle(at + Vector2(0, 5), r, Color(0, 0, 0, 0.3), true, -1.0, true)
	draw_circle(at, r, edge, true, -1.0, true)
	draw_circle(at, r - (4.0 if edge.a < 1.0 else 6.0), Ui.PLUM.lightened(0.14), true, -1.0, true)
	var faded := mine.is_empty() and not _pins.is_empty()
	var texture: Texture2D = _textures.get(id)
	if texture:
		draw_texture_rect(texture, Rect2(at - Vector2.ONE * r * 0.78, Vector2.ONE * r * 1.56), false, Color(1, 1, 1, 0.35 if faded else 1.0))


func _pin(tip: Vector2, tint: Color) -> void:
	var head := tip + Vector2(0, -44)
	draw_line(tip, head, Color.WHITE, 5.0, true)
	draw_circle(head, 20.0, Ui.NIGHT, true, -1.0, true)
	draw_circle(head, 17.0, tint, true, -1.0, true)
	draw_circle(head + Vector2(-5, -6), 5.0, Color(1, 1, 1, 0.75), true, -1.0, true)
