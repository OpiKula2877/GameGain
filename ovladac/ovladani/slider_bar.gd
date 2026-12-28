class_name SliderBar
extends TouchControl
## Posuvník. Prst kdekoli na prvku ho hned přitáhne k sobě.

signal slid(value: float)

var vertical := false
## Hodnota 0 až 1. Zápis zvenku nic neposílá.
var value := 0.5:
	set(v):
		v = clampf(v, 0.0, 1.0)
		if value != v:
			value = v
			queue_redraw()
## Kam se vrátí po puštění. NAN = zůstane, kde je.
var home := NAN
## Obrázek z ui/obrazky v jezdci.
var picture := "":
	set(name):
		if picture != name:
			picture = name
			_texture = Ui.picture(name).texture if name != "" else null
			queue_redraw()

var _texture: Texture2D
var _sent := -1.0


func _init() -> void:
	super()
	custom_minimum_size = Vector2(120, 110)


func _thumb() -> float:
	return minf(minf(size.x, size.y) * 0.4, 52.0)


func _began(at: Vector2) -> void:
	buzz(12)
	_moved(at)


func _moved(at: Vector2) -> void:
	var edge := _thumb()
	value = 1.0 - (at.y - edge) / (size.y - edge * 2.0) if vertical else (at.x - edge) / (size.x - edge * 2.0)
	if absf(value - _sent) > 0.004:
		_offer(value)


func _ended(_at: Vector2, _lost: bool) -> void:
	if not is_nan(home):
		value = home
	if value != _sent:
		_send_now(value)


func _send(v: Variant) -> void:
	_sent = v
	slid.emit(v)


func thumb_at() -> Vector2:
	var edge := _thumb()
	return Vector2(size.x / 2.0, lerpf(size.y - edge, edge, value)) if vertical \
			else Vector2(lerpf(edge, size.x - edge, value), size.y / 2.0)


func _draw() -> void:
	var r := _thumb()
	var tint := _tint()
	var track := Rect2(size.x / 2.0 - r * 0.42, 0, r * 0.84, size.y) if vertical \
			else Rect2(0, size.y / 2.0 - r * 0.42, size.x, r * 0.84)
	_plate(track, Ui.PLUM, Color(tint, 0.35 + 0.65 * _press), int(r * 0.42), 3)
	var at := thumb_at()
	for i in 11:
		var t := i / 10.0
		var p := Vector2(size.x / 2.0, lerpf(size.y - r, r, t)) if vertical else Vector2(lerpf(r, size.x - r, t), size.y / 2.0)
		draw_circle(p, 5.0 if i % 5 == 0 else 3.0, Color(Ui.CREAM, 0.28), true, -1.0, true)
	if is_held():
		_glow(at, r, tint, _press)
	var top := _knob(at, r, tint, _press)
	if _texture:
		var side := r * 1.5
		draw_texture_rect(_texture, Rect2(top - Vector2.ONE * side / 2.0, Vector2.ONE * side), false)
		return
	var turn := PI / 2.0 if vertical else 0.0
	for k: float in [-1.0, 1.0]:
		_arrow(top + Vector2.from_angle(turn) * k * r * 0.4, turn + (0.0 if k > 0.0 else PI), r * 0.26, Ui.NIGHT)
