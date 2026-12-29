class_name RowStrip
extends Control
## Kolik věcí z řady už sedí. Co v řadě je, telefon neví, ukazuje jen počet.

var tint := Ui.GOLD
var length := 0
var done := 0
var failed := false

var _bounce := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(200, 54)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_progress(count: int, right: int, wrong: bool, color: Color) -> void:
	if count == length and right == done and wrong == failed and color == tint:
		return
	_bounce = 1.0 if right > done or wrong != failed else 0.0
	length = count
	done = right
	failed = wrong
	tint = color
	queue_redraw()


func _process(delta: float) -> void:
	if _bounce > 0.0:
		_bounce = maxf(0.0, _bounce - delta * 5.0)
		queue_redraw()


func _draw() -> void:
	if length == 0:
		return
	var step := minf(46.0, size.x / length)
	var r := step * 0.36
	for i in length:
		var at := Vector2(size.x / 2.0 + (i - (length - 1) / 2.0) * step, size.y / 2.0)
		if i < done:
			var grown := r * (1.0 + (0.4 * _bounce if i == done - 1 else 0.0))
			draw_circle(at, grown, tint, true, -1.0, true)
			draw_polyline(PackedVector2Array([at + Vector2(-0.45, 0.02) * r, at + Vector2(-0.1, 0.38) * r, at + Vector2(0.48, -0.36) * r]), Ui.NIGHT, r * 0.24, true)
		elif i == done and failed:
			draw_circle(at, r * (1.0 + 0.4 * _bounce), Ui.ROSE, true, -1.0, true)
			for way in [Vector2(1, 1), Vector2(1, -1)]:
				draw_line(at - way * r * 0.38, at + way * r * 0.38, Ui.NIGHT, r * 0.24, true)
		else:
			draw_circle(at, r, Ui.PLUM, true, -1.0, true)
			draw_arc(at, r, 0, TAU, 32, Color(tint, 0.6), 3.0, true)
