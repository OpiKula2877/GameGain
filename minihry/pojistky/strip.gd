class_name PojistkyStrip
extends Control
## Stav na telefonu: vlevo žárovky za hotové moduly, uprostřed čas, vpravo pojistky, které ještě drží.

var _solved := 0
var _errors := 0
var _left := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 46


func show_state(solved: int, errors: int, left: int) -> void:
	if [solved, errors, left] != [_solved, _errors, _left]:
		_solved = solved
		_errors = errors
		_left = left
		queue_redraw()


func _draw() -> void:
	var y := size.y / 2.0
	for i in 3:
		var at := Vector2(20 + i * 36, y)
		var on := i < _solved
		if on:
			draw_circle(at + Vector2(0, -4), 19.0, Color(Ui.GOLD, 0.25), true, -1.0, true)
		draw_circle(at + Vector2(0, -4), 13.0, Ui.GOLD if on else Ui.PLUM.lightened(0.12), true, -1.0, true)
		draw_style_box(Ui.box(Ui.MUTED, 3, 0), Rect2(at + Vector2(-6, 8), Vector2(12, 9)))
	for i in 3:
		var r := Rect2(size.x - 24 - i * 32, y - 17, 20, 34)
		var burnt := i < _errors
		draw_style_box(Ui.box(Color("55423f") if burnt else Ui.CREAM, 5, 0), r)
		draw_style_box(Ui.box(Ui.MUTED.darkened(0.2), 3, 0), Rect2(r.position, Vector2(20, 7)))
		draw_style_box(Ui.box(Ui.MUTED.darkened(0.2), 3, 0), Rect2(r.position + Vector2(0, 27), Vector2(20, 7)))
		if burnt:
			draw_line(r.position + Vector2(4, 10), r.end - Vector2(4, 10), Ui.ROSE, 4.0, true)
			draw_line(r.position + Vector2(16, 10), r.end - Vector2(16, 10), Ui.ROSE, 4.0, true)
		else:
			draw_line(r.position + Vector2(10, 9), r.end - Vector2(10, 9), Ui.EMBER, 3.0, true)
	var font := Ui.sign_font()
	var text := str(_left)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	draw_string(font, Vector2((size.x - wide) / 2.0, y + 12), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Ui.ROSE if _left <= 10 else Ui.CREAM)
