class_name BabkaOknoLane
extends Control
## Cesta ke dveřím: nahoře dveře, dole křoví. Vlastní tečka je velká, soupeřova malá vedle.

var _me := 0
var _part := [0.0, 0.0]


func _init() -> void:
	custom_minimum_size = Vector2(0, 74)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_way(me: int, pos: Array) -> void:
	_me = me
	for p in 2:
		_part[p] = pos[p] / 100.0
	queue_redraw()



func _draw() -> void:
	var from := Vector2(34, size.y / 2.0)
	var to := Vector2(size.x - 40, size.y / 2.0)
	draw_line(from, to, Ui.PLUM, 16.0, true)
	draw_circle(from, 8.0, Ui.PLUM, true, -1.0, true)
	for i in 3:
		draw_circle(from + Vector2(-14 + i * 11, 6 - 9 * (i % 2)), 13.0, Ui.LEAF.darkened(0.35 + 0.1 * i), true, -1.0, true)
	var door := Rect2(to + Vector2(-4, -27), Vector2(34, 54))
	draw_style_box(Ui.box(Ui.GOLD, 8, 0), door)
	draw_style_box(Ui.box(Ui.NIGHT, 5, 0), door.grow(-6))
	draw_circle(door.position + Vector2(10, 29), 3.0, Ui.GOLD, true, -1.0, true)
	for p: int in [1 - _me, _me]:
		var mine := p == _me
		var at := from.lerp(to + Vector2(-20, 0), _part[p]) + Vector2(0, 5.0 if mine else -13.0)
		draw_circle(at, 21.0 if mine else 12.0, Ui.NIGHT, true, -1.0, true)
		draw_circle(at, 17.0 if mine else 9.0, Ui.PLAYER[p], true, -1.0, true)
