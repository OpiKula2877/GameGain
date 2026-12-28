class_name SwipeArea
extends TouchControl
## Plocha pro švihy. Směr se pozná už během tahu, na zvednutí prstu se nečeká.

## Směr je "nahoru", "dolu", "vlevo" nebo "vpravo", rychlost v tisících bodů za sekundu.
signal swiped(direction: String, speed: float)
## Hod: rychlost prstu při puštění v tisících bodů za sekundu, y míří dolů.
signal flung(vector: Vector2)

const LENGTH := 44.0
const WAYS := {"vpravo": Vector2.RIGHT, "dolu": Vector2.DOWN, "vlevo": Vector2.LEFT, "nahoru": Vector2.UP}

## Směry, které plocha nabízí šipkami. Hlásí se vždy všechny čtyři.
var ways: Array = WAYS.keys():
	set(value):
		ways = value
		queue_redraw()
var hint := ""

var _start := Vector2.ZERO
var _start_ms := 0
var _fired := false
## Poslední body tahu jako [místo, čas].
var _trail: Array = []
var _flash := 0.0
var _flash_way := Vector2.ZERO


func _init(text := "") -> void:
	super()
	custom_minimum_size = Vector2(150, 150)
	hint = text


func _began(at: Vector2) -> void:
	_start = at
	_start_ms = Time.get_ticks_msec()
	_fired = false
	_trail = [[at, _start_ms]]


func _moved(at: Vector2) -> void:
	_trail.append([at, Time.get_ticks_msec()])
	if _trail.size() > 14:
		_trail.pop_front()
	var way := at - _start
	if _fired or way.length() < LENGTH:
		return
	_fired = true
	var name := "vpravo"
	for w: String in WAYS:
		if way.dot(WAYS[w]) > way.dot(WAYS[name]):
			name = w
	_flash = 1.0
	_flash_way = WAYS[name]
	buzz(18)
	swiped.emit(name, way.length() / maxf(1.0, Time.get_ticks_msec() - _start_ms))


func _ended(at: Vector2, lost: bool) -> void:
	if lost or not _fired:
		return
	# Rychlost za poslední desetinu sekundy, pomalé natahování před hodem se nepočítá.
	var now := Time.get_ticks_msec()
	var from: Array = _trail[0]
	for p: Array in _trail:
		if now - p[1] <= 100:
			from = p
			break
	var way: Vector2 = at - from[0]
	if way.length() < 4.0:
		way = at - _start
	flung.emit(way / maxf(8.0, now - from[1]))


func _process(delta: float) -> void:
	super(delta)
	if not is_held() and not _trail.is_empty():
		_trail.pop_front()
		queue_redraw()
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 3.0)
		queue_redraw()


func _draw() -> void:
	var tint := _tint()
	_plate(Rect2(Vector2.ZERO, size), Ui.PLUM, Color(tint, 0.35 + 0.65 * _press))
	var middle := size / 2.0
	var reach := minf(size.x, size.y) * 0.34
	for w: String in ways:
		var way: Vector2 = WAYS[w]
		var lit := _flash if way == _flash_way else 0.0
		_arrow(middle + way * (reach + 16.0 * lit), way.angle(), reach * (0.26 + 0.16 * lit), Color(tint, 0.35 + 0.65 * lit))
	if hint != "":
		_text(middle, hint, 24, Color(Ui.CREAM, 0.7))
	for i in range(1, _trail.size()):
		var t := i / float(_trail.size())
		draw_line(_trail[i - 1][0], _trail[i][0], Color(tint.lightened(0.4), t), 4.0 + 16.0 * t, true)
		draw_circle(_trail[i][0], 2.0 + 8.0 * t, Color(tint.lightened(0.4), t), true, -1.0, true)
