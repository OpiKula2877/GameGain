class_name Dial
extends TouchControl
## Otočné kolečko na celá čísla. Po směru hodin přidává.

signal changed(value: int)

## Kolik čísel je na jednu otáčku.
var per_turn := 24.0
var lowest := 0
var highest := 100
var value := 0

var _exact := 0.0
var _angle := 0.0
var _spin := 0.0


func _init(low := 0, high := 100, start := 0) -> void:
	super()
	custom_minimum_size = Vector2(200, 200)
	lowest = low
	highest = high
	value = clampi(start, low, high)
	_exact = value


## Nastaví číslo bez ohlášení.
func set_value(v: int) -> void:
	value = clampi(v, lowest, highest)
	_exact = value
	queue_redraw()


func _began(at: Vector2) -> void:
	_angle = (at - size / 2.0).angle()


func _moved(at: Vector2) -> void:
	var from_middle := at - size / 2.0
	if from_middle.length() < 12.0:
		return
	var turn := angle_difference(_angle, from_middle.angle())
	_angle = from_middle.angle()
	var before := _exact
	_exact = clampf(_exact + turn / TAU * per_turn, lowest, highest)
	_spin += (_exact - before) / per_turn * TAU
	if roundi(_exact) != value:
		value = roundi(_exact)
		buzz(8)
		_offer(value)


func _ended(_at: Vector2, _lost: bool) -> void:
	_exact = value
	if _pending != null:
		_send_now(value)


func _send(v: Variant) -> void:
	changed.emit(v)


func _draw() -> void:
	var middle := size / 2.0
	var r := minf(size.x, size.y) * 0.5 * 0.86
	var tint := _tint()
	if is_held():
		_glow(middle, r, tint, _press)
	draw_circle(middle + Vector2(0, r * 0.06), r, Color(0, 0, 0, 0.35), true, -1.0, true)
	draw_circle(middle, r, tint.darkened(0.35), true, -1.0, true)
	draw_circle(middle, r * 0.95, tint, true, -1.0, true)
	for i in 24:
		var way := Vector2.from_angle(_spin + i * TAU / 24.0)
		draw_line(middle + way * r * 0.76, middle + way * r * 0.9, Color(Ui.NIGHT, 0.55), 6.0, true)
	draw_circle(middle, r * 0.66, Ui.NIGHT, true, -1.0, true)
	draw_arc(middle, r * 0.66, 0, TAU, 64, tint.lightened(0.3), 4.0, true)
	draw_circle(middle + Vector2.from_angle(_spin - PI / 2.0) * r * 0.56, r * 0.05, tint.lightened(0.3), true, -1.0, true)
	_text(middle, str(value), int(r * 0.5), Ui.CREAM)
