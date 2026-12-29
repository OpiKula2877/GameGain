class_name LawnBar
extends Control
## Proužek louky: můj díl zleva, soupeřův zprava, mezi nimi neposekáno.

var _mine := 0
var _theirs := 0
var _color := Ui.GOLD
var _other := Ui.GOLD


func _init() -> void:
	custom_minimum_size = Vector2(180, 34)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_share(mine: int, theirs: int, color: Color, other: Color) -> void:
	if [mine, theirs, color] == [_mine, _theirs, _color]:
		return
	_mine = mine
	_theirs = theirs
	_color = color
	_other = other
	queue_redraw()


func _draw() -> void:
	draw_style_box(Ui.box(Color("3f6b2a"), 10, 0), Rect2(Vector2.ZERO, size))
	if _mine > 0:
		draw_style_box(Ui.box(_color, 10, 0), Rect2(0, 0, maxf(18.0, size.x * _mine / 100.0), size.y))
	if _theirs > 0:
		var wide := maxf(18.0, size.x * _theirs / 100.0)
		draw_style_box(Ui.box(_other, 10, 0), Rect2(size.x - wide, 0, wide, size.y))
