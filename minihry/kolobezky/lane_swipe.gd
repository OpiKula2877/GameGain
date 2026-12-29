class_name LaneSwipe
extends SwipeArea
## Plocha na švihy se třemi pruhy a značkou, ve kterém z nich jezdec je.

var _lane := 1
var _x := 1.0
var _air := false
var _crashed := false


func _init() -> void:
	super()
	ways = ["vlevo", "vpravo", "nahoru"]


func show_rider(lane: int, air: bool, crashed: bool) -> void:
	_lane = lane
	_air = air
	_crashed = crashed


func _process(delta: float) -> void:
	super(delta)
	var x := lerpf(_x, _lane, 1.0 - exp(-delta * 18.0))
	if absf(x - _x) > 0.0005 or _air or _crashed:
		_x = x
		queue_redraw()


func _draw() -> void:
	var tint := _tint()
	_plate(Rect2(Vector2.ZERO, size), Ui.PLUM, Color(tint, 0.35 + 0.65 * _press))
	var step := (size.x - 32.0) / 3.0
	for i in 3:
		var lane := Rect2(16 + step * i + 5, 16, step - 10, size.y - 32)
		var near := clampf(1.0 - absf(_x - i), 0.0, 1.0)
		draw_style_box(Ui.box(Ui.NIGHT.lerp(tint, 0.32 * near), 18, 0), lane)
	# Šipky připomínají, co jde švihnout. Nahoru je skok.
	var middle := size / 2.0
	for w: String in ways:
		var way: Vector2 = WAYS[w]
		var lit := _flash if way == _flash_way else 0.0
		_arrow(Vector2(middle.x, size.y * 0.34) + way * (size.x * 0.27 + 18.0 * lit), way.angle(), 24.0 + 12.0 * lit, Color(tint, 0.4 + 0.6 * lit))
	var at := Vector2(16 + step * (_x + 0.5), size.y - 84.0 - (34.0 if _air else 0.0))
	if _crashed:
		at.x += sin(Time.get_ticks_msec() * 0.06) * 5.0
	_knob(at, step * 0.3, Ui.ROSE if _crashed else tint, 0.0)
	for i in range(1, _trail.size()):
		var t := i / float(_trail.size())
		draw_line(_trail[i - 1][0], _trail[i][0], Color(tint.lightened(0.4), t), 4.0 + 16.0 * t, true)
		draw_circle(_trail[i][0], 2.0 + 8.0 * t, Color(tint.lightened(0.4), t), true, -1.0, true)
