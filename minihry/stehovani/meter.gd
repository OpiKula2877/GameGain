class_name StehovaniMeter
extends Control
## Tři ramena schodiště s gaučem na cestě a pod nimi puntíky za nárazy.

var _hits := 0
var _most := 5
var _part := 0.0
var _mirror := 1.0


func _init() -> void:
	custom_minimum_size = Vector2(190, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_state(hits: int, most: int, part: float, mirror: float) -> void:
	_mirror = mirror
	_hits = hits
	_most = most
	_part = part
	queue_redraw()


func _draw() -> void:
	var left := 16.0
	var right := size.x - 16.0
	if _mirror < 0.0:
		left = right
		right = 16.0
	var way := PackedVector2Array([Vector2(left, 98), Vector2(right, 72), Vector2(left, 46), Vector2(right, 20)])
	for k in 3:
		draw_line(way[k], way[k + 1], Ui.PLUM, 12.0, true)
	for point in way:
		draw_circle(point, 6.0, Ui.PLUM, true, -1.0, true)
	draw_circle(way[3], 10.0, Ui.LEAF, true, -1.0, true)
	var along := clampf(_part, 0.0, 1.0) * 3.0
	var i := mini(int(along), 2)
	var at := way[i].lerp(way[i + 1], along - i)
	draw_style_box(Ui.box(Ui.NIGHT, 9, 0), Rect2(at - Vector2(20, 14), Vector2(40, 28)))
	draw_style_box(Ui.box(Ui.GOLD, 7, 0), Rect2(at - Vector2(16, 10), Vector2(32, 20)))
	for k in _most:
		var spot := Vector2(size.x / 2.0 + (k - (_most - 1) / 2.0) * 30.0, 132)
		draw_circle(spot, 11.0, Ui.PLUM, true, -1.0, true)
		if k < _hits:
			draw_circle(spot, 9.0, Ui.ROSE, true, -1.0, true)
