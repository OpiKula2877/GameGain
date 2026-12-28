class_name DrawArea
extends TouchControl
## Plocha na volné tahy prstem.

## Nové body tahu v rozsahu 0 až 1, nejvýš 20 zpráv za sekundu. start = začíná nový tah.
signal stroke(points: PackedVector2Array, start: bool)
signal lifted

## Nejkratší krok mezi body.
const STEP := 3.0

var paper := Ui.PLUM
var width := 12.0
## Kreslit prstem nakreslené tahy? Hry, které kreslí samy, to vypnou.
var show_ink := true

var _fresh := PackedVector2Array()
var _starting := false
var _lines: Array[PackedVector2Array] = []


func _init() -> void:
	super()
	custom_minimum_size = Vector2(200, 200)


func clear() -> void:
	_lines.clear()
	queue_redraw()


func _began(at: Vector2) -> void:
	_starting = true
	_lines.append(PackedVector2Array())
	_add(at)


func _moved(at: Vector2) -> void:
	if at.clamp(Vector2.ZERO, size).distance_to(_lines[-1][-1]) >= STEP:
		_add(at)


func _add(at: Vector2) -> void:
	var p := at.clamp(Vector2.ZERO, size)
	_lines[-1].append(p)
	_fresh.append(p / size)
	if _since >= GAP:
		_flush()


func _ended(at: Vector2, _lost: bool) -> void:
	if at.clamp(Vector2.ZERO, size) != _lines[-1][-1]:
		_add(at)
	_flush()
	lifted.emit()


func _flush() -> void:
	if _fresh.is_empty():
		return
	_since = 0.0
	var out := _fresh
	_fresh = PackedVector2Array()
	stroke.emit(out, _starting)
	_starting = false


func _process(delta: float) -> void:
	super(delta)
	if _since >= GAP:
		_flush()


func _draw() -> void:
	var tint := _tint()
	_plate(Rect2(Vector2.ZERO, size), paper, Color(tint, 0.35 + 0.65 * _press))
	if not show_ink:
		return
	for line in _lines:
		if line.size() > 1:
			draw_polyline(line, tint, width, true)
		for p: Vector2 in [line[0], line[-1]]:
			draw_circle(p, width / 2.0, tint, true, -1.0, true)
	if is_held():
		_glow(_lines[-1][-1], width, tint, 1.0)
