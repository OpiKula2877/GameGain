class_name RozvozPie
extends Control
## Pizza z osmi dílků na telefonu. Ztracené dílky jsou jen obrys.

const SLICES := 8
const CRUST := Color("d98a3a")
const CHEESE := Color("ffc93f")
const SALAMI := Color("d8392f")

var _left := -1
## Právě ztracený dílek ještě chvíli odlétá.
var _fly := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(120, 120)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_slices(left: int) -> void:
	if left == _left:
		return
	_fly = 1.0 if left < _left else 0.0
	_left = left
	queue_redraw()


func _process(delta: float) -> void:
	if _fly > 0.0:
		_fly = maxf(0.0, _fly - delta * 1.6)
		queue_redraw()


func _draw() -> void:
	var middle := size / 2.0
	var r := minf(size.x, size.y) * 0.46
	draw_circle(middle, r * 1.08, Ui.PLUM, true, -1.0, true)
	for i in SLICES:
		var way := Vector2.from_angle((i + 0.5) * TAU / SLICES - PI / 2.0)
		if i < _left:
			_slice(middle + way * 2.5, way, r, 1.0)
		elif i == _left and _fly > 0.0:
			_slice(middle + way * (2.5 + r * 0.5 * (1.0 - _fly)), way, r, _fly)
		else:
			draw_line(middle + way * r * 0.55, middle + way * r * 0.72, Color(Ui.MUTED, 0.3), 4.0, true)


func _slice(tip: Vector2, way: Vector2, r: float, alpha: float) -> void:
	for layer: Array in [[r, CRUST], [r * 0.84, CHEESE]]:
		var points := PackedVector2Array([tip])
		for k in 7:
			points.append(tip + way.rotated((k / 6.0 - 0.5) * (TAU / SLICES - 0.06)) * layer[0])
		draw_colored_polygon(points, Color(layer[1], alpha))
	draw_circle(tip + way.rotated(0.12) * r * 0.62, r * 0.12, Color(SALAMI, alpha), true, -1.0, true)
	draw_circle(tip + way.rotated(-0.1) * r * 0.36, r * 0.08, Color(SALAMI, alpha), true, -1.0, true)
