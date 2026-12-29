class_name RollMarks
extends Control
## Známky od poroty na telefonu: tři kroky a součet, přibývají spolu s cedulkami na PC.

const STEPS := ["Sypání", "Motání", "Lepení"]

var _mine: Array = []
var _theirs: Array = []
var _me := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(240, 300)
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func show_points(me: int, points: Array) -> void:
	if me == _me and points[me] == _mine and points[1 - me] == _theirs:
		return
	_me = me
	_mine = points[me].duplicate()
	_theirs = points[1 - me].duplicate()
	queue_redraw()


func _draw() -> void:
	var font: Font = load("res://ui/pisma/Bungee-Regular.ttf")
	var gap := 12.0
	var tall := minf(96.0, (size.y - gap * 3.0) / 4.0)
	var top := (size.y - tall * 4.0 - gap * 3.0) / 2.0
	for i in 4:
		var rect := Rect2(0, top + i * (tall + gap), size.x, tall)
		var total := i == 3
		var known: bool = _mine.size() > i if not total else _mine.size() == 3
		draw_style_box(Ui.box(Ui.PLUM if not total else Color(Ui.PLAYER[_me], 0.25), 22, 0), rect)
		var y := rect.get_center().y
		draw_string(font, Vector2(20, y + 9), STEPS[i] if not total else "Celkem", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Ui.CREAM if known else Ui.MUTED)
		for side in 2:
			var from: Array = _mine if side == 0 else _theirs
			var text := "?"
			if known:
				text = str(from[i] if not total else from.reduce(func(a: int, b: int) -> int: return a + b))
			var size_now := 40 if side == 0 else 28
			var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now).x
			draw_string(font, Vector2(size.x * (0.65 if side == 0 else 0.88) - wide / 2.0, y + size_now * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now,
					Ui.PLAYER[_me if side == 0 else 1 - _me] if known else Ui.MUTED)
